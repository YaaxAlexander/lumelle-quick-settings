# Auditoría Técnica Exhaustiva: Lumelle Quick Settings

**Fecha:** 2026-11-29  
**Auditado por:** Gemini 4 Neon (High)  
**Repositorio auditado:** `lumelle-quick-settings/` (rama `main`, commit `11f006d`, base upstream `4fb53d1` de Laetum Control Center 0.5.2; 58 commits del fork sobre 15 commits de upstream)  
**Entorno de verificación estática y offscreen:** KDE Plasma `6.8.3`, `plasma-workspace 6.8.3-1`, Qt `6.12.1`, Kirigami `6.32.0`, `qmllint 6.12.1`  
**Alcance revisado:** 100 % de los archivos de código QML, configuración KConfig/XML, metadatos JSON, licencias y documentación en `lumelle-quick-settings/` (78 archivos, ~8 000 LOC de QML/config/docs).  
**Archivos no revisados línea por línea:** imágenes binarias en `docs/*.png`, archivos de referencia no trasplantados dentro de `org.community.quicksettings/` (solo se contrastaron cabeceras SPDX y `metadata.json` de los 6 archivos trasplantados) y `prototypes/getlayout/`.

---

## 1. Resumen ejecutivo

**Lumelle Quick Settings** (`local.lumelle.quicksettings`, v0.1.0) es un plasmoide puro de QML para el panel superior de KDE Plasma 6 que consolida tres widgets: un centro de controles rápidos (heredado de **Laetum Control Center 0.5.2**), la estética tipo píldora y la bandeja de sistema (`StatusNotifierItem` + `DBusMenu` nativo) adaptadas de **Quick Settings 0.13.1**, y la retención en proceso de **Klipper** para prescindir del `System Tray` oficial conservando únicamente el widget independiente de Notificaciones.

La ejecución técnica del fork es **notablemente disciplinada** en los puntos más difíciles del trasplante: migró el menú SNI de `busctl` a `DBus.SessionBus.asyncCall` con control de seriales, protegió el ciclo de vida de `Klipper` fuera de `plasmashell`, implementó un manejo de rueda/touchpad en Wayland bien fundamentado en `PowerProfileTile.qml`, y mantuvo un historial de Git granular con documentación honesta y trazabilidad de pruebas.

Sin embargo, la auditoría detecta **defectos objetivos que impiden considerarlo listo para producción general**:

- **Seguridad (1 HIGH, 1 MEDIUM):** heredados de Laetum, la copia de la contraseña del hotspot la almacena en texto plano dentro del historial persistente de Klipper (`history3.sqlite`), y la generación automática de contraseñas WPA2 usa `Math.random()`.
- **Fiabilidad y ciclo de vida QML (2 HIGH, 4 MEDIUM):** 9 `Loader` controlados por `active` desreferencian `item` sin comprobar `item !== null` (error confirmado empíricamente en Qt 6.12.1 al desactivar ajustes en vivo); `SniMenu.qml` carece de `Component.onDestruction` sobre `QMenuItem` creados sin padre y no valida destrucción de `anchorItem` ni formato de `reply.values`; `TrayModelBackend.qml` tiene condición de carrera en `remove(rowKey)` y fuga de clave si cambia `source`; `ConfigGeneral.qml` rompe bindings declarativos que impiden funcionar al botón «Defaults».
- **Rendimiento y reposo (2 MEDIUM):** múltiples forks de `sh`/`kreadconfig6` en cada apertura del popup, `ClipboardPage` sin virtualización (`Repeater` en lugar de `ListView`), duplicación de modelos pesados de `PlasmaNM`/UPower/Notificaciones, páginas drill-in retenidas en memoria tras cerrar el popup y dos fugas de actividad en reposo (`PrintQueueCard` timer de 10 s y `VpnControl.onConnectedChanged` sin verificar `root.expanded`).
- **Fragilidad de plataforma y testing (2 MEDIUM):** dependencia directa de **10 módulos privados de Plasma**, `plasma5support` heredado de Plasma 5 y la propiedad interna `parent.extraWidth` de `CompactApplet.qml`; **cero tests automatizados versionados**, sin CI ni linter configurado, y pruebas de Fase 5 en panel real todavía incompletas.

**Veredicto preliminar:** Proyecto en etapa **Beta temprana (personal / daily-driver controlado)**, no **production-ready** para distribución amplia.

---

## 2. Descripción técnica del proyecto

| Dimensión | Detalle |
| --- | --- |
| **Tipo** | Plasma 6 Applet (`KPackageStructure: Plasma/Applet`, QML puro sin C++ propio) |
| **Identificador / Versión** | `local.lumelle.quicksettings` · `0.1.0` · `X-Plasma-API-Minimum-Version: 6.0` |
| **Lenguajes y frameworks** | QML / JavaScript (Qt 6.12 / QtQuick / QtQuick.Layouts / QtQuick.Templates), Kirigami 6, Plasma Components 3, Plasma Extras, KConfigXT (`main.xml`) |
| **Punto de entrada** | [`contents/ui/main.qml`](../contents/ui/main.qml) (`PlasmoidItem` global `root`), con [`contents/ui/CompactRepresentation.qml`](../contents/ui/CompactRepresentation.qml) para el panel y [`contents/ui/Panel.qml`](../contents/ui/Panel.qml) para el popup |
| **Configuración** | [`contents/config/config.qml`](../contents/config/config.qml), [`contents/config/main.xml`](../contents/config/main.xml), [`contents/ui/ConfigGeneral.qml`](../contents/ui/ConfigGeneral.qml), [`contents/ui/ConfigCustom.qml`](../contents/ui/ConfigCustom.qml) |
| **Integración con Plasma / Sistema** | `plasma-nm`, `bluedevil`, `plasma-pa`, `powerdevil`, `kwin` (NightLight, ColorPicker), `kglobalaccel` (DND, Spectacle), `kdeconnect`, `print-manager`, `notificationmanager`, `klipper`, `StatusNotifierModel`, `udisks2`/`lsblk`, `kreadconfig6`/`kwriteconfig6` |
| **Licencias** | `GPL-3.0-or-later` global ([`LICENSE`](../LICENSE)); 6 archivos trasplantados de Quick Settings en `GPL-2.0-or-later` ([`LICENSES/GPL-2.0-or-later.txt`](../LICENSES/GPL-2.0-or-later.txt)) |

### Flujo de ejecución principal

1. **Instanciación en el panel:** `main.qml` carga permanentemente `nightLightLoader` ([`NightLightControl.qml`](../contents/ui/NightLightControl.qml)), `trayModelLoader` ([`TrayModelBackend.qml`](../contents/ui/backends/TrayModelBackend.qml)), `TrayControl` ([`TrayControl.qml`](../contents/ui/TrayControl.qml)), un `DBusServiceWatcher` para Klipper, y (solo cuando `Qt.application.name === "plasmashell"`) [`KlipperHolder.qml`](../contents/ui/KlipperHolder.qml). También ejecuta `refreshAccent()` en `Component.onCompleted`.
2. **Representación compacta:** `CompactRepresentation.qml` posiciona los indicadores (`network`, `volume`, `battery`, `notifications`) y opcionalmente [`TrayIcons.qml`](../contents/ui/TrayIcons.qml) en un `GridLayout` configurable según `panelIndicators`. La rueda sobre el botón delega en `VolumeIndicator.step()`.
3. **Representación expandida (popup):** `Panel.qml` gestiona una cabecera sin banda opaca (píldoras de batería e idioma + botones redondos de captura, ajustes y energía), pestañas (`Controls` y opcionalmente `Notifications` vía `StackLayout`) y un `Loader` animado de 12 páginas drill-in (`pages/*.qml`) con fallback a KCMs si falta el módulo QML.
4. **Pestaña Controls:** [`ControlsTab.qml`](../contents/ui/tabs/ControlsTab.qml) carga mediante `Loader` individuales los deslizadores (volumen, micrófono, brillo o fila Display), la cuadrícula adaptable de 2–4 columnas con tiles configurables (`tiles/*.qml`) + píldoras SNI ([`SniTile.qml`](../contents/ui/SniTile.qml)), la fila `TrayRow` y tarjetas opcionales (Media, Devices, PrintQueue).

---

## 3. Evaluación de la arquitectura

### Fortalezas estructurales
- **Aislamiento de fallos mediante `Loader`:** casi cada dependencia opcional/privada de Plasma está encapsulada en su propio archivo detrás de un `Loader`. Si falta `print-manager`, `kdeconnect`, `bluedevil` o un módulo privado cambia en una actualización de Plasma, el resto del plasmoide sigue cargando.
- **Modelo único de bandeja desacoplado de las vistas:** `TrayModelBackend.qml` vive en `main.qml` y proyecta `StatusNotifierModel` en objetos JS planos + un `ListModel` de claves (`keys`), permitiendo que `TrayIcons`, `ControlsTab` (`SniTile`) y `TrayPage` compartan estado sin duplicar el modelo ni destruir delegados ante actualizaciones frecuentes de iconos.
- **Extracción pragmática de lógica compartida en el fork:** el fork extrajo acertadamente [`BatteryStatus.qml`](../contents/ui/BatteryStatus.qml), [`PowerProfileControl.qml`](../contents/ui/PowerProfileControl.qml), [`DarkModeControl.qml`](../contents/ui/DarkModeControl.qml) y [`ScreenshotControl.qml`](../contents/ui/ScreenshotControl.qml) para evitar duplicación entre tiles, cabecera y páginas.

### Debilidades arquitectónicas
- **Acoplamiento implícito por scope dinámico (`root` global):** la mayoría de componentes hijos (`Tile.qml`, `AccentSlider.qml`, `ListRow.qml`, páginas, filas y tiles) acceden directamente a propiedades/métodos de `root` (`root.accentColor`, `root.expanded`, `root.tray`, `root.pageRequested`, `root.copyText`, `root.nightLight`, `root.run`) sin declarar propiedades explícitas ni `pragma ComponentBehavior: Bound` (solo 4 archivos del fork/QS lo usan). Esto produce **644 advertencias `[unqualified]` en `qmllint`**, impide compilar o probar componentes aislados fácilmente y acopla fuertemente la jerarquía.
- **Duplicación de backends nativos frente a aislamiento por tile:** la estrategia «un archivo = sus propios modelos» provoca múltiples instancias vivas de `PlasmaNM.Handler`/`NetworkModel`, `BatteryControlModel`, `PowerProfilesControl`, `DarkModeControl` y `NotificationManager.Notifications`. En lugar de compartir un backend por dominio (como sí se hizo con `root.nightLight` y `root.tray`), cada consumidor vuelve a instanciar los bindings C++/D-Bus.
- **Gestión de tamaño del popup acoplada a la carcasa interna de Plasma:** para lograr ancho arrastrable con alto autoajustado sin saltar durante cambios de columna, [`Panel.qml`](../contents/ui/Panel.qml#L202-L227) depende de `parent.extraWidth` (no documentado, interno a `CompactApplet.qml`) y muta `Window.window.height` vía `Qt.callLater`. Esto introduce complejidad incidental y un bug visual reconocido en Wayland/KWin.
- **Inconsistencia en el ciclo de vida de páginas drill-in:** `Panel.qml` destruye la página al *reabrir* el popup (`if (root.expanded) panel.reset()`), no al cerrarlo, dejando modelos activos innecesariamente mientras el popup está oculto.

---

## 4. Aspectos positivos respaldados por evidencia

1. **Transporte D-Bus del tray bien resuelto sin polling ni `busctl`:** [`SniMenu.qml`](../contents/ui/SniMenu.qml#L118-L210) sustituye el subproceso `busctl` de Quick Settings por `DBus.SessionBus.asyncCall` con firmas explícitas entre paréntesis (`"(iias)"`, `"(isvu)"`, `new DBus.variant("")`), soporte para `AboutToShow` + `Event(0, "opened")` (compatibilidad Firefox + Qt), conversión de mnemónicos `_` → `&` fiel a `libdbusmenuqt` (`mnemonicLabel`), y control por `serial` contra respuestas obsoletas.
2. **Protección deliberada contra corrupción de Klipper fuera de `plasmashell`:** [`main.qml`](../contents/ui/main.qml#L138-L141) y [`ClipboardTile.qml`](../contents/ui/tiles/ClipboardTile.qml#L14-L16) restringen `KlipperHolder` y el acceso a `ClipboardPage` a `Qt.application.name === "plasmashell"`, evitando la escritura concurrente sobre `~/.local/share/klipper/history3.sqlite` desde `plasmoidviewer`.
3. **Respeto estricto de `effectiveStatus` en `StatusNotifierModel`:** [`TrayModelBackend.qml`](../contents/ui/backends/TrayModelBackend.qml#L39-L49) evita leer `effectiveStatus` y aísla la importación privada `org.kde.plasma.private.systemtray` en un único archivo.
4. **Manejo sólido de gestos de touchpad vs rueda de ratón en Wayland:** [`PowerProfileTile.qml`](../contents/ui/tiles/PowerProfileTile.qml#L90-L116) separa correctamente rueda y touchpad por `event.phase` (`Qt.NoScrollPhase` vs `ScrollBegin`/`ScrollUpdate`, ignorando `ScrollMomentum`) y usa `pixelDelta` para sortear el escalado ×12 de `angleDelta` en QtWayland.
5. **Accesibilidad y convenciones visuales de KDE bien cuidadas:** uso consistente de `Kirigami.Theme` y `Kirigami.Units`, `Accessible.role`/`name`/`description` en tiles, filas, pestañas y píldoras, `textFormat: Text.PlainText` en etiquetas con datos externos (mitigando inyección de rich text en títulos SNI/SSIDs/nombres de dispositivos), `i18n`/`i18nc`/`i18ncp`, y anillos de foco por teclado.
6. **Cumplimiento serio de licencias y transparencia de IA:** los 6 archivos procedentes de Quick Settings preservan `SPDX-License-Identifier: GPL-2.0-or-later`, se incluye el texto completo de GPL-2.0 en [`LICENSES/GPL-2.0-or-later.txt`](../LICENSES/GPL-2.0-or-later.txt) (compatible con `GPL-3.0-or-later`), y [`README.md`](../README.md#L152-L168) documenta con precisión el origen, versión base, limitaciones conocidas y el rol exacto de la IA y de las pruebas humanas.

---

## 5. Tabla general de hallazgos

| ID | Gravedad | Categoría | Estado | Origen (Git) | Ubicación principal | Resumen |
| --- | --- | --- | --- | --- | --- | --- |
| **AUD-01** | **HIGH** | Seguridad | Confirmado | Upstream (Laetum) | `pages/HotspotPage.qml:102`, `main.qml:115-132` | Contraseña del hotspot copiada en texto claro al historial persistente de Klipper |
| **AUD-02** | **HIGH** | Fiabilidad / QML | Confirmado (test Qt 6.12) | Mixto (Laetum + fork) | `Panel.qml:32,41`, `tabs/ControlsTab.qml:51,59,67,131,139,148,156` | 9 `Loader` activos desreferencian `item` nulo al desactivarse (`TypeError`) |
| **AUD-03** | **HIGH** | Ciclo de vida / Tray | Confirmado (estático) | Fork (`c714804`) | `SniMenu.qml:120-134,195,233,240,300,361`, `TrayControl.qml:92-98` | Sin `onDestruction` sobre objetos sin padre, `anchor` destruido en vuelo y `reply.values` sin validar |
| **AUD-04** | **MEDIUM** | Seguridad | Confirmado | Upstream (Laetum) | `HotspotControl.qml:21-29`, `pages/HotspotPage.qml:43-46` | Contraseña WPA2 generada con `Math.random()` no criptográfico (+ efecto secundario al abrir) |
| **AUD-05** | **MEDIUM** | Fiabilidad / Tray | Confirmado (estático) | Fork (`c714804`, QS) | `backends/TrayModelBackend.qml:122-150,181,185,205-215` | Race condition en `remove(rowKey)`, fuga de clave si cambia `source` y entidades HTML sin decodificar |
| **AUD-06** | **MEDIUM** | Arquitectura / Wayland | Confirmado | Fork (`1815c80..3e5544b`) | `Panel.qml:188-227` | Dependencia de `parent.extraWidth` interno y parpadeo/despegue en Wayland al arrastrar |
| **AUD-07** | **MEDIUM** | Fiabilidad / Config | Confirmado (estático) | Mixto (Laetum + fork) | `ConfigGeneral.qml:230-280,367-371,466-479` | Bindings rotos impiden restaurar «Defaults»; `OrderedList` destruye delegados y foco |
| **AUD-08** | **MEDIUM** | Reposo / Ciclo de vida | Confirmado | Upstream (Laetum) | `Panel.qml:116-120`, `PrintQueueCard.qml:32-37`, `VpnControl.qml:53`, `NightLightPage.qml:158-169` | Páginas drill-in retenidas con popup cerrado, timer CUPS e IPv6 shell activos en reposo, preview sin limpiar |
| **AUD-09** | **MEDIUM** | Correctitud / Concurrencia | Confirmado | Mixto (Laetum + fork) | `main.qml:54`, `DarkModeControl.qml:51-89,127`, `CustomTile.qml:52-86,119-123` | Colisiones de `Date.now()` en `P5Support`, doble clic concurrente sin serialización y errores silenciados |
| **AUD-10** | **MEDIUM** | Compatibilidad Plasma 6 | Confirmado | Mixto (Laetum + fork) | 10 módulos `private.*` + `plasma5support` | Alta superficie de APIs privadas de Plasma 6 y DataEngines legados de Plasma 5 (`hotplug`/`soliddevice`) |
| **AUD-11** | **MEDIUM** | Rendimiento | Confirmado | Mixto (Laetum + fork) | `main.qml:26-31`, `BrightnessRows.qml:21-34`, `DarkModeControl.qml:34-40`, `ClipboardPage.qml:45-142` | Hasta 10+ procesos shell por apertura del popup, `ClipboardPage` sin virtualización y modelos duplicados |
| **AUD-12** | **MEDIUM** | Correctitud / Wayland | Confirmado | Mixto (Laetum + fork/QS) | `VpnControl.qml:92-100`, `VolumeRow.qml`, `MicrophoneRow.qml`, `AudioPage.qml`, `NotificationCard.qml:109`, `KeyboardLayoutIndicator.qml:95,205`, `VolumeIndicator.qml:17-30` | Falta de null-checks, `decodeURIComponent` sin `try/catch`, `closeMenu` sin serial y rueda/touchpad inconsistente |
| **AUD-13** | **MEDIUM** | Testing / Tooling | Confirmado | Mixto (Laetum + fork) | Repo completo, `TESTING.md` y registro local de Fase 5 | Cero pruebas automatizadas versionadas, sin CI ni `.qmllint.ini`; Fase 5 aún sin cerrar |
| **AUD-14** | **LOW** | Calidad QML (`qmllint`) | Confirmado (`qmllint 6.12.1`) | Upstream (Laetum) | `DevicesCard.qml:21`, `KdeConnectTile.qml:54,61`, `ConfigGeneral.qml:297`, `ConfigCustom.qml:116`, otros | `property-override` de `states`, `id-shadows-member`, imports sin usar, señales deprecadas |
| **AUD-15** | **LOW** | Mantenibilidad | Confirmado | Mixto (Laetum + fork) | `ConfigGeneral.qml`, `ConfigCustom.qml`, `VolumeRow.qml`/`MicrophoneRow.qml`, `ClipboardTile.qml` | ~60 `cfg_*` duplicadas, filas de audio duplicadas, contador Clipboard desactualizado tras Clear |
| **AUD-16** | **LOW** | Docs / Metadatos / Licencias | Confirmado | Fork (`77248a5`, `071cfb4`) | `metadata.json`, `docs/TESTING.md:71` | `BugReportUrl` eliminado (contradice `TESTING.md`), falta «Quick Settings contributors» en `Authors`, SPDX parcial |
| **AUD-17** | **INFO** | Seguridad / Detalles UI | Confirmado | Mixto (Laetum + fork) | `NotificationCard.qml:220`, `ScreenshotControl.qml:27-33`, `CompactRepresentation.qml:105-106`, `Panel.qml:401` | Enlaces de notificaciones sin vista previa/filtro, errores de Spectacle silenciados, celda `(0,0)` compartida, ancho negativo transitorio |

---

## 6. Análisis detallado de cada hallazgo

### AUD-01 · Contraseña del hotspot persistida en el historial de Klipper
- **Gravedad:** `HIGH` · **Confianza:** Alta (confirmado por inspección directa) · **Origen:** Heredado de Laetum (`4fb53d1`, sin cambios en el fork).
- **Archivos afectados:** [`contents/ui/pages/HotspotPage.qml`](../contents/ui/pages/HotspotPage.qml#L98-L106), [`contents/ui/main.qml`](../contents/ui/main.qml#L115-L132).
- **Descripción:** El botón «Copy password» invoca `root.copyText(passwordField.text)`. `copyText()` escribe directamente mediante `org.kde.klipper.klipper.setClipboardContents`, diseñado explícitamente para que el valor «lands in the clipboard history».
- **Evidencia concreta:**
  - `HotspotPage.qml:102`: `onClicked: root.copyText(passwordField.text)`
  - `main.qml:113-131`: envía `setClipboardContents` sin metadato MIME `x-kde-passwordManagerHint = "secret"`.
- **Impacto real:** La contraseña WPA2 del hotspot se guarda en texto claro en `~/.local/share/klipper/history3.sqlite` y aparece expuesta en la página Clipboard de Lumelle y en el menú `Meta+V` de Plasma, incluso después de cerrar el hotspot o reiniciar sesión.
- **Solución recomendada:** Usar una vía de copia separada para secretos que no persista en Klipper (estableciendo `x-kde-passwordManagerHint` cuando sea posible, o evitando `setClipboardContents` y validando que Klipper ignore el secreto).

### AUD-02 · Desreferencia de `Loader.item` nulo al desactivar Loaders dinámicos
- **Gravedad:** `HIGH` · **Confianza:** Alta (confirmado empíricamente con `/usr/lib/qt6/bin/qml` en Qt 6.12.1) · **Origen:** Mixto — heredado de Laetum en `Panel.qml:32,41` y 5 Loaders de `ControlsTab.qml`, replicado por el fork en `microphoneRow` (`5743fa3`) y `TrayRow` (`888fc95`).
- **Archivos afectados:** [`contents/ui/Panel.qml`](../contents/ui/Panel.qml#L32-L41), [`contents/ui/tabs/ControlsTab.qml`](../contents/ui/tabs/ControlsTab.qml#L51-L156).
- **Descripción:** En Qt 6, cuando un `Loader` con `active` pasa de `true` a `false`, `Loader.item` se vuelve `null` **antes** de que `Loader.status` deje de reportar `Loader.Ready`. El propio código del fork documenta y corrige esto en [`Panel.qml`](../contents/ui/Panel.qml#L275-L276) y [`ControlsTab.qml`](../contents/ui/tabs/ControlsTab.qml#L76-L78), pero deja sin protección 9 expresiones equivalentes.
- **Evidencia concreta:** Reproducido con Qt 6.12.1 offscreen:
  ```text
  file:///tmp/audit_loader_test4.qml:9: TypeError: Cannot read property 'available' of null
  ```
  Afecta a:
  - `Panel.qml:32`: `notificationsLoader.status === Loader.Ready && notificationsLoader.item.available`
  - `Panel.qml:41`: `notificationsLoader.status === Loader.Ready ? notificationsLoader.item.unreadCount : 0`
  - `ControlsTab.qml`: líneas `51`, `59`, `67`, `131`, `139`, `148`, `156` (todos `Loader` con `active:` dinámico).
- **Impacto real:** Cada vez que el usuario desmarca en Ajustes «Notifications» (pestaña), «Sliders», «Media player», «Removable devices» o «Print queue» y pulsa Aplicar, QML lanza `TypeError` en `plasmashell` y puede dejar evaluaciones de bindings en estado inconsistente durante la transición.
- **Solución recomendada:** Añadir `item !== null` (o `Boolean(item?.available)`) en los 9 sitios.
- **Ejemplo de corrección:**
  ```qml
  readonly property bool shown: status === Loader.Ready && item !== null && item.available
  ```
  ```qml
  readonly property int unreadCount: notificationsLoader.status === Loader.Ready && notificationsLoader.item !== null
      ? notificationsLoader.item.unreadCount : 0
  ```

### AUD-03 · Fugas de ciclo de vida y desreferencias en la integración asíncrona del Tray (`SniMenu.qml` y `TrayControl.qml`)
- **Gravedad:** `HIGH` · **Confianza:** Alta (confirmado por lectura exhaustiva del ciclo de vida QML/D-Bus) · **Origen:** Introducido por el fork (`c714804`, reescritura de `SniMenu.qml` de QS a `DBus.SessionBus.asyncCall` y creación de `TrayControl.qml`).
- **Archivos afectados:** [`contents/ui/SniMenu.qml`](../contents/ui/SniMenu.qml#L118-L134) (también líneas [`192-197`](../contents/ui/SniMenu.qml#L192-L197), [`232-260`](../contents/ui/SniMenu.qml#L232-L260), [`268-286`](../contents/ui/SniMenu.qml#L268-L286), [`299-306`](../contents/ui/SniMenu.qml#L299-L306), [`358-371`](../contents/ui/SniMenu.qml#L358-L371)), [`contents/ui/TrayControl.qml`](../contents/ui/TrayControl.qml#L82-L99).
- **Descripción:** Cuatro fallos de robustez y ciclo de vida en el subsistema D-Bus del tray:
  1. **Sin `Component.onDestruction` en `SniMenu.qml`:** `sepComp.createObject(null)` y `entryComp.createObject(null, ...)` crean `QMenuItem` **sin padre QObject** (`objects`). Si Lumelle se elimina del panel mientras un menú está abierto o construyéndose, `teardown()` nunca se ejecuta: los `QMenuItem` sin padre fugan memoria y los callbacks de `DBus.SessionBus.asyncCall` pueden dispararse tras destruir `menu`.
  2. **Destrucción de `anchor` en vuelo (`TrayControl.qml:92-98`):** el callback de error de `Activate` captura `anchor` (p. ej. un `ListRow` de `TrayPage` o un icono de `TrayIcons`) y llama `openMenu(current, anchor, ...)` → `anchor.mapToGlobal(...)`. Si el usuario cerró `TrayPage` o desactivó los iconos del panel antes de llegar el error D-Bus, `anchor` es un `QQuickItem` destruido y lanza excepción.
  3. **`anchorItem` nulo en `SniMenu.commit()` (`SniMenu.qml:361`):** aunque `property Item anchorItem` se pone a `null` automáticamente al destruirse el ítem, `commit()` no verifica `if (!anchorItem || !anchorItem.visible)` y abre `rootProxy.openRelative()` con `visualParent: null` (menú desanclado o mal colocado). Además, `teardown()` no limpia `anchorItem = null`.
  4. **Acceso sin guardia a `reply.values` (`SniMenu.qml:195,300`):** `reply.values[1]` y `reply.values[0]` lanzan `TypeError` si una aplicación SNI responde con una firma inesperada o respuesta vacía.
- **Impacto real:** Excepciones no controladas en `plasmashell`, menús huérfanos en Wayland al navegar rápido en el popup, y fuga de `QMenuItem` al eliminar/recargar el widget.
- **Solución recomendada:** Añadir `property bool dying: false` + `Component.onDestruction: { dying = true; teardown() }` en `SniMenu.qml` (comprobando `!dying` en callbacks D-Bus y limpiando `anchorItem = null` en `teardown()`), validar `anchorItem && anchorItem.visible` antes de `openRelative()`, validar `reply && reply.values && reply.values.length >= ...`, y en `TrayControl.activate` guardar el `anchor` en una `property Item` (QPointer) o comprobar validez antes de `mapToGlobal`.
- **Ejemplo de corrección (extracto `SniMenu.qml`):**
  ```qml
  property bool dying: false
  Component.onDestruction: {
      dying = true
      teardown()
  }
  // En call():
  }, reply => {
      if (!dying && request === menu.serial && onReply)
          onReply(reply)
  }
  // En commit():
  if (!anchorItem || !anchorItem.visible) {
      teardown()
      return
  }
  ```

### AUD-04 · Contraseña WPA2 del hotspot generada con `Math.random()`
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado) · **Origen:** Heredado de Laetum (`4fb53d1`).
- **Archivos afectados:** [`contents/ui/HotspotControl.qml`](../contents/ui/HotspotControl.qml#L21-L29), [`contents/ui/pages/HotspotPage.qml`](../contents/ui/pages/HotspotPage.qml#L43-L46).
- **Descripción:** `randomPassword()` usa `Math.random()` del motor JS V4 para generar contraseñas Wi-Fi WPA2 de 12 caracteres. Adicionalmente, `HotspotPage.qml:43-46` sobreescribe `PlasmaNM.Configuration.hotspotPassword` automáticamente en `Component.onCompleted` por el simple hecho de abrir la página.
- **Impacto real:** `Math.random()` no es un CSPRNG; genera credenciales con menor entropía y estado potencialmente predecible. Aunque el riesgo práctico para un hotspot personal temporal es moderado, generar credenciales con `Math.random()` es un defecto de seguridad clásico.
- **Solución recomendada:** Usar una fuente criptográfica del sistema (`/dev/urandom` o delegar la generación en `plasma-nm` / KCM cuando esté vacía en lugar de autogenerar con `Math.random()`). También evitar mutar `PlasmaNM.Configuration.hotspotPassword` al abrir la vista sin confirmación del usuario.

### AUD-05 · Condición de carrera, fuga de clave y entidades HTML en `TrayModelBackend.qml`
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado por análisis estático) · **Origen:** Introducido por el fork (`c714804`, trasplantado de QS `0.13.1`, corregido parcialmente en `1fdd968`).
- **Archivos afectados:** [`contents/ui/backends/TrayModelBackend.qml`](../contents/ui/backends/TrayModelBackend.qml#L122-L150) (también líneas [`180-186`](../contents/ui/backends/TrayModelBackend.qml#L180-L186) y [`205-215`](../contents/ui/backends/TrayModelBackend.qml#L205-L215)).
- **Descripción:**
  1. En el delegado del `Repeater`, `sync()` hace `rowKey = source; bridge.upsert(row)` sin borrar el `rowKey` anterior si `source` cambió en un delegado existente, dejando una entrada zombi permanente en `rows`.
  2. `Component.onDestruction: bridge.remove(rowKey)` borra `rows[source]` sin comprobar si el registro en `rows[source]` sigue perteneciendo a ese delegado. Si un cliente SNI se desconecta y re-registra inmediatamente bajo el mismo `service/path`, la destrucción diferida del delegado antiguo puede eliminar la entrada recién insertada por el nuevo delegado (sospecha ya apuntada sin corregir en el registro local de pruebas `REGISTRO-PRUEBAS.md`).
  3. `itemDescription` limpia etiquetas HTML con `.replace(/<[^>]*>/g, "")`, dejando entidades como `&amp;`, `&lt;`, `&quot;` o `&nbsp;` visibles literalmente en tooltips y subtítulos de píldoras.
- **Impacto real:** Desaparición intermitente de una app del tray tras reconexiones rápidas (p. ej. apps Electron/Chromium o reinicio de servicio), entradas fantasma improbables pero irrecuperables sin reiniciar `plasmashell`, y texto mal formateado en apps con tooltips rich text.
- **Solución recomendada:** Guardar referencia al delegado (`owner: row`) dentro de `rows[source]`, comprobar `if (rowKey && rowKey !== source) bridge.remove(rowKey, row)` en `sync()`, y en `remove(source, owner)` borrar únicamente si `rows[source]?.owner === owner`. Para entidades HTML, decodificar al menos las básicas (`&amp;`, `&lt;`, `&gt;`, `&quot;`, `&#39;`, `&nbsp;`).

### AUD-06 · Acoplamiento a `parent.extraWidth` interno y parpadeo/despegue de geometría en `Panel.qml`
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado en pruebas reales registradas en `REGISTRO-PRUEBAS.md`) · **Origen:** Introducido por el fork (`1815c80`, `37e0e28`, `ffb962f`, `3e5544b`).
- **Archivos afectados:** [`contents/ui/Panel.qml`](../contents/ui/Panel.qml#L188-L227).
- **Descripción:** Para permitir redimensionar el ancho del popup desde el borde manteniendo altura dinámica en `ControlsTab`, `Panel.qml:205` calcula `parent.width - (parent.extraWidth ?? 0)` (accediendo a una propiedad interna no documentada de `CompactApplet.qml` en `plasma-desktop`) y `Panel.qml:217-227` fuerza `Window.window.height = h` vía `Qt.callLater` en cada `onHeightChanged`.
- **Impacto real:**
  - En Wayland/KWin real, cruzar un cambio de número de columnas durante el arrastre causa parpadeo y desprendimiento del panel hasta cerrar y reabrir el popup.
  - Regresión prevista en paneles inferiores (no probados).
  - Si `plasma-desktop` renombra o elimina `extraWidth` en una actualización, vuelve el bug de crecimiento espontáneo del popup en paneles laterales flotantes.
- **Solución recomendada (recomendación de diseño):** Evaluar desacoplar el cambio de columnas del arrastre en vivo (p. ej., recalcular columnas al abrir el popup o tras un debounce corto al finalizar el redimensionado, o exponer el número de columnas como ajuste) para evitar mutar `Window.window.height` durante una secuencia interactiva de `xdg_toplevel.configure` de KWin.

### AUD-07 · Bindings rotos al pulsar «Defaults» en `ConfigGeneral.qml` y destrucción de foco en `OrderedList`
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado por análisis de bindings QML/QQC2) · **Origen:** Mixto — `OrderedList` y `iconSizeCombo` heredados de Laetum (`4fb53d1`), extendidos por el fork en `trayRow` (`94a1477`), `OrderedList` para indicadores (`0825624`) y `compactHeaderCheck` (`1ed7f6e`).
- **Archivos afectados:** [`contents/ui/ConfigGeneral.qml`](../contents/ui/ConfigGeneral.qml#L230-L280) (también líneas [`367-371`](../contents/ui/ConfigGeneral.qml#L367-L371) y [`466-479`](../contents/ui/ConfigGeneral.qml#L466-L479)).
- **Descripción:**
  1. `compactHeaderCheck` (`checked: page.cfg_headerHeight === 1` + `onToggled`), `iconSizeCombo` (`currentIndex: page.cfg_headerIconSize >= 2 ? 1 : 0` + `onActivated`), y `trayRow` CheckBox (`checked: trayRow.hidden` + `onToggled`) son controles QQC2 que asignan imperativamente su propia propiedad `checked`/`currentIndex` al interactuar con ellos, **destruyendo el binding declarativo** hacia `cfg_*`. Si el usuario hace clic después en el botón «Defaults» del diálogo de configuración de Plasma, `cfg_*` vuelve al valor por defecto, pero la interfaz no refleja el cambio.
  2. `OrderedList` enlaza `Repeater { model: list.order }` a un array JS. Cada vez que se marca/desmarca o se pulsa «Move up/down», `list.order` es un array nuevo y `Repeater` destruye y recrea todas las filas, perdiendo el foco del teclado (impidiendo mover un elemento varias posiciones con Enter/Espacio).
- **Impacto real:** Botón «Defaults» visualmente desincronizado tras ediciones, mala usabilidad con teclado al reordenar tiles/indicadores.
- **Solución recomendada:** Restablecer el binding en `onToggled`/`onActivated` (o usar `Binding` explícito, tal como ya hace [`Panel.qml`](../contents/ui/Panel.qml#L391) y [`DisplayPage.qml`](../contents/ui/pages/DisplayPage.qml#L51)). Para `OrderedList`, usar un `ListModel` con `move()` (o restaurar el foco por `id`).

### AUD-08 · Páginas drill-in retenidas tras cerrar el popup y actividad residual en reposo
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado) · **Origen:** Heredado de Laetum (`4fb53d1`).
- **Archivos afectados:** [`contents/ui/Panel.qml`](../contents/ui/Panel.qml#L116-L120), [`contents/ui/rows/PrintQueueCard.qml`](../contents/ui/rows/PrintQueueCard.qml#L32-L37), [`contents/ui/VpnControl.qml`](../contents/ui/VpnControl.qml#L44-L61), [`contents/ui/pages/NightLightPage.qml`](../contents/ui/pages/NightLightPage.qml#L150-L170), [`contents/ui/pages/KdeConnectPage.qml`](../contents/ui/pages/KdeConnectPage.qml#L236-L240).
- **Descripción:**
  1. `Panel.qml:116-120` solo llama `panel.reset()` cuando `root.expanded` cambia a `true`. Al cerrar el popup, cualquier página abierta (`WifiPage`, `VpnPage`, `KdeConnectPage`, `BatteryPage`, `ClipboardPage`, `DisplayPage`) permanece instanciada indefinidamente hasta la próxima apertura (manteniendo sus modelos C++ y suscripciones D-Bus vivos).
  2. `PrintQueueCard.qml:35`: el `Timer` de 10 s tiene `running: activeJobs.activeCount > 0` **sin `&& root.expanded`**, ejecutando `jobs.getJobs()` con el popup cerrado (contraviene el objetivo de cero timers en reposo).
  3. `VpnControl.qml:53`: `onConnectedChanged: Qt.callLater(checkIpv6)` ejecuta `sh -c 'ip -6 route get ...; nmcli ...'` incluso con el popup cerrado — y dos veces si `VpnPage` quedó retenida al cerrar.
  4. `NightLightPage.qml`: carece de `Component.onDestruction` para llamar `stopPreview()` si se cierra el popup mientras se arrastra el slider, y pierde cambios pendientes en `saveDelay` (600 ms) si el usuario ajusta con teclado/rueda y cierra enseguida.
- **Impacto real:** Consumo innecesario de memoria y procesos shell esporádicos con el popup cerrado; preview de temperatura potencialmente atascado temporalmente; en `KdeConnectPage.qml:238-239`, abrir el popup mientras `fileDialog` está abierto destruye el diálogo silenciosamente.
- **Solución recomendada:** Añadir `&& root.expanded` en `PrintQueueCard.qml:35` y `if (!root.expanded) return;` en `VpnControl.checkIpv6()`; añadir `Component.onDestruction` en `NightLightPage.qml` para detener preview y guardar si `saveDelay.running`; considerar descargar `pageLoader` al cerrar el popup (moviendo `FileDialog` de KDE Connect fuera de la página o usando `KIO`/servicio para enviar archivos sin depender de que la página sobreviva).

### AUD-09 · Colisiones de `Date.now()` en `P5Support` (`executable`), concurrencia sin serialización y fallos silenciosos
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado) · **Origen:** Mixto — `main.qml`, `NightLightControl.qml`, `CustomTile.qml` heredados de Laetum (`4fb53d1`); `DarkModeControl.qml` extraído y ampliado por el fork (`99e8b4f..5effae3`).
- **Archivos afectados:** [`contents/ui/main.qml`](../contents/ui/main.qml#L52-L55), [`contents/ui/DarkModeControl.qml`](../contents/ui/DarkModeControl.qml#L46-L89), [`contents/ui/NightLightControl.qml`](../contents/ui/NightLightControl.qml#L114-L117), [`contents/ui/tiles/CustomTile.qml`](../contents/ui/tiles/CustomTile.qml#L52-L86).
- **Descripción:**
  1. `P5Support.DataSource` (`executable`) ignora `connectSource(s)` si `s` ya está conectado. Cuatro componentes usan `" # " + Date.now()` para hacer única cada ejecución; si dos llamadas ocurren dentro del mismo milisegundo (p. ej. acciones encadenadas o scripts rápidos), la segunda se descarta silenciosamente.
  2. `CustomTile.qml` no deshabilita ni encola clics mientras `running === true`; pulsar dos veces lanza dos `sh -c` paralelos y al acabar el primero pone `running = false`. Además, `commandRunner.onNewData` descarta `data["exit code"]` y `data.stderr`, sin feedback si el comando falla.
  3. `DarkModeControl.qml` permite doble clic rápido lanzando dos secuencias `plasma-apply-*` en paralelo sin serializar (riesgo de tema híbrido ya documentado como sospecha en `REGISTRO-PRUEBAS.md`). Adicionalmente, si `DarkModeTile` y `DisplayPage` coexisten, ambos ejecutan 6 `kreadconfig6` en cada `darkModeApplied` (12 procesos por cambio).
- **Impacto real:** Comandos descartados en ráfagas rápidas, estados visuales híbridos en Dark Mode, y falta de diagnóstico en custom tiles que fallan.
- **Solución recomendada:** Sustituir `Date.now()` por un contador monotónico (`property int runSeq: 0`, `++runSeq`). Centralizar `DarkModeControl` en `main.qml` (una sola instancia, como `root.nightLight`) y serializar cambios pendientes en vez de lanzar dos procesos `plasma-apply-*` a la vez. En `CustomTile`, bloquear doble activación mientras `running` o reflejar error si `exit code !== 0`.

### AUD-10 · Superficie amplia de APIs privadas de Plasma 6 y DataEngines heredados de Plasma 5
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado) · **Origen:** Mixto — 8 módulos privados + `plasma5support` heredados de Laetum; el fork añade `org.kde.plasma.private.systemtray` (`StatusNotifierModel`) y `org.kde.plasma.private.kcm_keyboard` (ambos de QS).
- **Archivos afectados:** Múltiples archivos en `contents/ui/`.
- **Inventario verificado de módulos privados/internos:**
  1. `org.kde.plasma.private.systemtray` (`StatusNotifierModel`) — [`TrayModelBackend.qml`](../contents/ui/backends/TrayModelBackend.qml#L54)
  2. `org.kde.plasma.private.clipboard` (`KlipperInterface`, `HistoryModel`) — [`KlipperHolder.qml`](../contents/ui/KlipperHolder.qml#L2), [`ClipboardPage.qml`](../contents/ui/pages/ClipboardPage.qml#L6)
  3. `org.kde.plasma.private.volume` — indicadores, filas y `AudioPage`
  4. `org.kde.plasma.private.battery` — `BatteryStatus`, `BatteryPage`
  5. `org.kde.plasma.private.batterymonitor` — `PowerProfileControl`, `KeepAwakeTile`, `BatteryPage`
  6. `org.kde.plasma.private.brightnesscontrolplugin` — `NightLightControl`, `BrightnessRows`
  7. `org.kde.plasma.private.bluetooth` — `BluetoothPage`
  8. `org.kde.plasma.private.mpris` — `MediaCard`
  9. `org.kde.plasma.private.sessions` — `Panel`
  10. `org.kde.plasma.private.kcm_keyboard` — `KeyboardLayoutIndicator`
  - Más `org.kde.plasma.plasma5support` (`executable`, `hotplug`, `soliddevice`) en 7 archivos, y número mágico `wireGuardType: 19` en [`VpnControl.qml`](../contents/ui/VpnControl.qml#L117).
- **Impacto real:** Aunque el uso de `Loader` evita que un cambio rompa todo el widget y está bien documentado en el README, la sustitución del `System Tray` y `Klipper` depende directamente de módulos privados sin estabilidad entre versiones menores de Plasma (6.8 → 6.9 / 7), y `plasma5support` está en vías de retirada progresiva en KDE Frameworks 6/Plasma 6.
- **Solución recomendada:** Mantener la cuarentena actual por `Loader`, añadir tests de humo automatizados en cada actualización de Plasma, y planificar la migración progresiva de `hotplug`/`soliddevice` (`DevicesCard.qml`) fuera de `plasma5support`.

### AUD-11 · Sobrecarga de subprocesos shell al abrir el popup, `ClipboardPage` sin virtualización y modelos duplicados
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado) · **Origen:** Mixto (heredado de Laetum + amplificado por `DarkModeControl`, `BatteryStatus`, `PowerProfileControl` en el fork).
- **Archivos afectados:** [`contents/ui/main.qml`](../contents/ui/main.qml#L26-L43), [`contents/ui/rows/BrightnessRows.qml`](../contents/ui/rows/BrightnessRows.qml#L21-L43), [`contents/ui/DarkModeControl.qml`](../contents/ui/DarkModeControl.qml#L34-L40), [`contents/ui/NightLightControl.qml`](../contents/ui/NightLightControl.qml#L139-L143), [`contents/ui/pages/ClipboardPage.qml`](../contents/ui/pages/ClipboardPage.qml#L34-L143).
- **Descripción:**
  1. **Forks al abrir el popup:** cada apertura lanza `sh` + 2× `kreadconfig6` (`main.qml:refreshAccent`), `kreadconfig6` (`BrightnessRows.qml:readIconTheme`), y si `DarkModeTile` está activo, `sh` + 6× `kreadconfig6` (`DarkModeControl.qml`). Además, `NightLightControl` en `main.qml` lanza `kreadconfig6` al arrancar `plasmashell` aunque el usuario no use Night Light.
  2. **Sin virtualización en `ClipboardPage.qml`:** usa `ScrollView + ColumnLayout + Repeater` en lugar de `ListView`. Con historiales grandes de Klipper (50–200 entradas, especialmente con imágenes/capturas), se crean todos los delegados y decodifican todas las miniaturas `Image` a la vez al abrir la página.
  3. **Duplicación de modelos nativos:** simultáneamente pueden coexistir 4+ `PlasmaNM.Handler`, 3 `AvailableDevices`, 2–3 `BatteryControlModel` (`BatteryIndicator`, `BatteryPill`, `BatteryPage`), 2 `PowerProfilesControl`, 2 `NotificationManager.Notifications` (`NotificationIndicator` y `NotificationsTab`), y 2 `DBusServiceWatcher("org.kde.klipper")` (`main.qml` y `ClipboardTile`).
- **Impacto real:** Latencia perceptible y picos breves de CPU al abrir el popup o la página Clipboard; mayor huella de memoria en `plasmashell`.
- **Solución recomendada:** Migrar `ClipboardPage` a `ListView` (como ya hacen `WifiPage`, `BluetoothPage` y `NotificationsTab`); unificar las lecturas de `kreadconfig6` (o reaccionar a `Kirigami.Theme` / `darkModeApplied` en lugar de leer en cada apertura); compartir `klipper.registered` desde `main.qml` y centralizar `DarkModeControl` / `BatteryStatus`.

### AUD-12 · Falta de validación de nulos, `decodeURIComponent` sin protección, cierre de menú sin serial y rueda/touchpad inconsistente
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado) · **Origen:** Mixto (heredado de Laetum + fork `MicrophoneRow.qml` + trasplante QS `KeyboardLayoutIndicator.qml`).
- **Archivos afectados:** [`contents/ui/VpnControl.qml`](../contents/ui/VpnControl.qml#L90-L106), [`contents/ui/rows/VolumeRow.qml`](../contents/ui/rows/VolumeRow.qml#L22-L42), [`contents/ui/rows/MicrophoneRow.qml`](../contents/ui/rows/MicrophoneRow.qml#L23-L42), [`contents/ui/pages/AudioPage.qml`](../contents/ui/pages/AudioPage.qml#L78-L85), [`contents/ui/tabs/NotificationCard.qml`](../contents/ui/tabs/NotificationCard.qml#L108-L111), [`contents/ui/KeyboardLayoutIndicator.qml`](../contents/ui/KeyboardLayoutIndicator.qml#L95-L107) (y líneas [`200-207`](../contents/ui/KeyboardLayoutIndicator.qml#L200-L207)), [`contents/ui/indicators/VolumeIndicator.qml`](../contents/ui/indicators/VolumeIndicator.qml#L17-L30).
- **Descripción:**
  - `VpnControl.quickToggle()` usa `connections.objectAt(i)` sin verificar `if (!c)` (mientras que `connected`/`connecting` sí comprueban `if (c && ...)`).
  - `VolumeRow`, `MicrophoneRow` y `AudioPage` acceden a `row.sink`, `row.source` y `device` en handlers y bindings sin comprobar `null` ante desconexión de audio en caliente.
  - `NotificationCard.fileName(url)` ejecuta `decodeURIComponent(...)` sin `try/catch` (lanza `URIError` ante un `%` inválido en la URL de un adjunto).
  - `KeyboardLayoutIndicator.qml:205` programa `Qt.callLater(root.closeMenu)` al cerrarse `layoutMenu` **sin control de serial** (a diferencia de `SniMenu.qml:392-396`): reabrir el menú en el mismo tick hace que el `closeMenu` diferido cierre el menú nuevo.
  - `VolumeIndicator.step()` fija el techo en `100` (ignorando el ajuste de Plasma «Raise maximum volume» >100 %, retrocediendo a 100 % al hacer scroll) y desmutea incondicionalmente (`sink.muted = false`) incluso al bajar volumen con la rueda. Además, ni `VolumeIndicator` ni `KeyboardLayoutIndicator` manejan el escalado de `angleDelta` de touchpad en Wayland como `PowerProfileTile`.
- **Impacto real:** Errores JS esporádicos en hot-unplug o URLs malformadas, cierre inmediato del menú de idioma al reabrir rápido, y saltos bruscos de volumen/idioma al usar touchpad en Wayland.
- **Solución recomendada:** Añadir guardias nulas, envolver `decodeURIComponent` en `try/catch`, añadir un `serial` en `KeyboardLayoutIndicator`, respetar `sink.muted` al bajar volumen, y evaluar compartir la lógica de fases de touchpad en un helper o componente.

### AUD-13 · Ausencia de pruebas automatizadas en el repositorio, linter configurado, CI/CD y cierre pendiente de Fase 5
- **Gravedad:** `MEDIUM` · **Confianza:** Alta (confirmado) · **Origen:** Heredado de Laetum y mantenido en el fork.
- **Archivos afectados:** Raíz del repositorio, [`docs/TESTING.md`](TESTING.md) y lista de comprobación local de Fase 5 (`FASE5-COMPROBACION.md`, fuera del repo Git).
- **Descripción:** Aunque el registro de pruebas local (`REGISTRO-PRUEBAS.md`) muestra que durante el desarrollo se ejecutaron pruebas offscreen y arneses con `dbus-run-session` (41 pruebas de tray), **ninguno de esos tests ni arneses quedó versionado en el repositorio**. No existe configuración `.qmllint.ini`, `qmlformat`, ni CI (GitHub Actions). Además, la lista local `FASE5-COMPROBACION.md` confirma que las verificaciones críticas de sesión real (ciclo de vida completo del tray, cierre de app con menú abierto, Klipper + Color Picker end-to-end, Notificaciones + DND, reposo y journal en `11f006d`) siguen pendientes o incompletas.
- **Impacto real:** Alta probabilidad de regresiones silenciosas ante cualquier cambio futuro o actualización de Plasma 6, y validación final en panel real aún inconclusa.
- **Solución recomendada:** Versionar en `tests/` el arnés `dbus-run-session` del tray y tests QML offscreen (`qmltestrunner` / `qml`), añadir un `.qmllint.ini` que filtre los globales esperados de Plasma (`i18n`, `Plasmoid`, `root`) y configurar un workflow de CI básico con `qmllint` y validación de `metadata.json`/`main.xml`.

### AUD-14 · Defectos detectados por `qmllint 6.12.1` (override de `states`, shadowing, imports muertos, señales deprecadas)
- **Gravedad:** `LOW` · **Confianza:** Alta (confirmado directamente con `/usr/lib/qt6/bin/qmllint`) · **Origen:** Heredado de Laetum (`4fb53d1`).
- **Archivos afectados:**
  - [`contents/ui/rows/DevicesCard.qml`](../contents/ui/rows/DevicesCard.qml#L21): `property var states: ({})` sobrescribe `QQuickItem.states` (`[property-override]`).
  - [`contents/ui/tiles/KdeConnectTile.qml`](../contents/ui/tiles/KdeConnectTile.qml#L54-L61): `id: device` sombrea la propiedad `PluginChecker.device` (`[id-shadows-member]`).
  - [`contents/ui/ConfigGeneral.qml`](../contents/ui/ConfigGeneral.qml#L297) y [`contents/ui/ConfigCustom.qml`](../contents/ui/ConfigCustom.qml#L116): `onIconNameChanged` usa parámetro inyectado obsoleto en Qt 6 (warning real observado en logs).
  - Imports sin usar (`[unused-imports]`): [`contents/ui/main.qml`](../contents/ui/main.qml#L2-L4) (`QtQuick.Layouts`, `PlasmaCore`), [`contents/ui/pages/ClipboardPage.qml`](../contents/ui/pages/ClipboardPage.qml#L7), [`contents/ui/pages/ColorsPage.qml`](../contents/ui/pages/ColorsPage.qml#L7), [`contents/ui/pages/KdeConnectPage.qml`](../contents/ui/pages/KdeConnectPage.qml#L8).
  - [`contents/ui/Panel.qml`](../contents/ui/Panel.qml#L355) y [`contents/ui/pages/KdeConnectPage.qml`](../contents/ui/pages/KdeConnectPage.qml#L416): acceso a `Qt.application.layoutDirection` reportado por `qmllint` como miembro ausente en `QQmlApplication` (preferible `LayoutMirroring.enabled`).
- **Impacto real:** Ruido en logs de `plasmashell`, riesgo de colisión con animaciones/estados de Qt Quick (`states`) y menor higiene para herramientas estáticas.
- **Solución recomendada:** Renombrar `states` → `deviceStates` en `DevicesCard.qml` (y limpiar entradas de dispositivos desconectados), renombrar `id: device` → `id: devItem` en `KdeConnectTile.qml`, usar `iconDialog.iconName` / `dialog.iconName` explícito, y eliminar imports sin usar.

### AUD-15 · Duplicación de código y pequeñas inconsistencias funcionales
- **Gravedad:** `LOW` · **Confianza:** Alta (confirmado) · **Origen:** Mixto (Laetum + fork).
- **Archivos afectados:** [`contents/ui/ConfigGeneral.qml`](../contents/ui/ConfigGeneral.qml#L15-L96), [`contents/ui/ConfigCustom.qml`](../contents/ui/ConfigCustom.qml#L35-L91), [`contents/ui/rows/VolumeRow.qml`](../contents/ui/rows/VolumeRow.qml), [`contents/ui/rows/MicrophoneRow.qml`](../contents/ui/rows/MicrophoneRow.qml), [`contents/ui/tiles/ClipboardTile.qml`](../contents/ui/tiles/ClipboardTile.qml#L45-L54).
- **Descripción:**
  - ~60 propiedades `cfg_*` / `cfg_*Default` se mantienen duplicadas a mano entre `ConfigGeneral.qml` y `ConfigCustom.qml`.
  - `VolumeRow.qml` (70 LOC) y `MicrophoneRow.qml` (71 LOC) duplican casi línea por línea la misma fila de deslizador.
  - `ClipboardTile.qml` solo refresca `itemCount` al abrir el popup (`root.expanded`), por lo que vaciar o borrar entradas en `ClipboardPage` y volver atrás deja un conteo desactualizado hasta reabrir el popup.
  - Formato menor de porcentaje de batería inconsistente: `"%1 %"` en [`BatteryIndicator.qml`](../contents/ui/indicators/BatteryIndicator.qml#L35) frente a `"%1%"` en [`BatteryPill.qml`](../contents/ui/BatteryPill.qml#L50) y [`BatteryPage.qml`](../contents/ui/pages/BatteryPage.qml#L88).
- **Impacto real:** Mayor costo de mantenimiento al agregar nuevas opciones de configuración y pequeñas fricciones de UX.
- **Solución recomendada:** Extraer un componente común `AudioSliderRow.qml`, refrescar `ClipboardTile` al cerrar `ClipboardPage` (o leer el conteo compartido), y unificar formato porcentual.

### AUD-16 · `BugReportUrl` omitido en `metadata.json` y atribución parcial en metadatos/SPDX
- **Gravedad:** `LOW` · **Confianza:** Alta (confirmado mediante `git show 77248a5` y `071cfb4`) · **Origen:** Introducido por el fork.
- **Archivos afectados:** [`metadata.json`](../metadata.json#L1-L22), [`docs/TESTING.md`](TESTING.md#L71).
- **Descripción:** El commit `77248a5` retiró `Website` y `BugReportUrl` hasta tener remoto propio; `071cfb4` añadió `Website`, pero olvidó restaurar `BugReportUrl`, contradiciendo directamente [`docs/TESTING.md`](TESTING.md#L71) (*`About page: the website links to GitHub, "Report an issue" to the GitHub issues`*). Adicionalmente, `Authors` en `metadata.json` incluye a `Yaax` y `pcmciakai` pero omite a `Quick Settings contributors` (aunque sí figuran correctamente en `README.md` y en los encabezados de los 6 archivos trasplantados), y solo los 6 archivos GPL-2.0-or-later llevan cabecera `SPDX-License-Identifier` (no los GPL-3.0-or-later).
- **Impacto real:** La página «About» del diálogo de configuración de Plasma no muestra el enlace esperado a GitHub Issues.
- **Solución recomendada:** Añadir `"BugReportUrl": "https://github.com/YaaxAlexander/lumelle-quick-settings/issues"` y `"Quick Settings contributors"` en `metadata.json`; opcionalmente añadir encabezados `SPDX-License-Identifier: GPL-3.0-or-later` al resto de archivos para claridad REUSE.

### AUD-17 · Observaciones menores de seguridad y layout
- **Gravedad:** `INFO` · **Confianza:** Alta (confirmado) · **Origen:** Mixto (Laetum + fork).
- **Detalles:**
  1. [`NotificationCard.qml`](../contents/ui/tabs/NotificationCard.qml#L220): `onLinkActivated: link => Qt.openUrlExternally(link)` no muestra el destino en tooltip (`hoveredLink`) ni restringe esquemas no web (`file://`, `smb://`, etc.) procedentes de notificaciones de terceros.
  2. [`ScreenshotControl.qml`](../contents/ui/ScreenshotControl.qml#L27-L33): el error callback vacío `() => {}` silencia fallos si Spectacle no está instalado.
  3. [`CompactRepresentation.qml`](../contents/ui/CompactRepresentation.qml#L105-L106): cuando `volume` se excluye de `panelIndicators`, `slot` vale `0` y el `Loader` invisible ocupa la celda `(0,0)` junto a `trayIcons` (sin warning en Qt 6.12 según prueba offscreen, pero mejor aislarlo fuera de la celda de `trayIcons`).
  4. [`Panel.qml`](../contents/ui/Panel.qml#L401): `Math.min(panel.width - panel.pad * 2, contentWidth)` puede ser negativo cuando `panel.width === 0`; usar `Math.max(0, panel.width - panel.pad * 2)`.
  5. [`SniMenu.qml`](../contents/ui/SniMenu.qml#L321-L356): `fillEmptySubmenus` solo resuelve un nivel de submenús vacíos bajo demanda (limitación conocida y documentada).

### Aspectos que no pudieron verificarse en esta auditoría
Debido a la naturaleza no destructiva/sandbox sin compositor Wayland activo ni sesión interactiva:
- Comportamiento en vivo bajo KWin/Wayland (arrastre de ancho, posicionamiento de menús nativos `QMenuProxy` sobre el popup, activación de ventanas sin token `xdg-activation`, escalado fraccional HiDPI y paneles inferior/lateral).
- Operación real contra `plasmashell --replace`, persistencia de `popupWidth`, `KlipperHolder` en sesión limpia, y `PrintQueueCard` (el paquete `print-manager` no está instalado en el entorno, confirmado por `qmllint`).
- Consumo real de CPU/RAM en reposo prolongado y comportamiento con múltiples monitores DDC/CI o hardware Bluetooth/KDE Connect conectado.

---

## 7. Deuda técnica acumulada

1. **Dependencia estructural de `plasma5support` y APIs privadas:** 7 archivos ejecutan comandos shell/DataEngines de Plasma 5 (`executable`, `hotplug`, `soliddevice`) y 10 módulos `private.*` carecen de contrato estable.
2. **Acoplamiento implícito por scope QML (`root`) sin `ComponentBehavior: Bound`:** 644 advertencias `[unqualified]` en `qmllint` dificultan la comprobación estática y el aislamiento de componentes.
3. **Infraestructura de pruebas ausente del repo:** todo el valor de los arneses D-Bus/offscreen usados durante el desarrollo se perdió al no commitearse.
4. **Configuración KConfigXT con boilerplate duplicado y bindings frágiles:** cualquier nueva clave exige tocar `main.xml`, `ConfigGeneral.qml` y `ConfigCustom.qml` manualmente, y varios controles no sobreviven al botón «Defaults».
5. **Concurrencia y duplicación en controles de estado:** `DarkModeControl`, `VpnControl`, `BatteryStatus`, `PlasmaNM.Handler` y `NotificationManager.Notifications` se instancian múltiples veces en lugar de centralizar servicios por dominio.

---

## 8. Plan de remediación priorizado

### Prioridad 1 — Correcciones inmediatas (Seguridad y Fiabilidad crítica)
1. **AUD-02 (`Loader.item !== null`):** proteger los 9 `Loader` en `Panel.qml` y `ControlsTab.qml` (esfuerzo: 15 min, riesgo: nulo).
2. **AUD-03 (Ciclo de vida `SniMenu` y `TrayControl`):** añadir `dying` + `Component.onDestruction: teardown()`, validar `anchorItem && anchorItem.visible` en `commit()`, validar `reply?.values`, y proteger `anchor` en `TrayControl.activate()` (esfuerzo: 1–2 h).
3. **AUD-01 y AUD-04 (Seguridad de Hotspot):** impedir que «Copy password» envíe la contraseña WPA2 al historial persistente de Klipper y reemplazar `Math.random()` por generación criptográfica (esfuerzo: 1–2 h).

### Prioridad 2 — Estabilidad en producción diaria y reposo
4. **AUD-05 (`TrayModelBackend.qml`):** asociar `owner` en `rows[source]`, borrar clave antigua si cambia `source` y decodificar entidades HTML básicas (esfuerzo: 1 h).
5. **AUD-08 (Reposo y páginas drill-in):** añadir `&& root.expanded` a `PrintQueueCard` y `VpnControl.checkIpv6()`, limpiar `stopPreview()`/`saveDelay` en `NightLightPage.onDestruction`, y decidir descarga limpia de páginas al cerrar el popup (esfuerzo: 1–2 h).
6. **AUD-07 (`ConfigGeneral.qml`):** preservar bindings en `compactHeaderCheck`, `iconSizeCombo` y `trayRow` para que funcione «Defaults» (esfuerzo: 30 min).
7. **AUD-09 (Concurrencia `P5Support` / `DarkModeControl` / `CustomTile`):** reemplazar `Date.now()` por contador monotónico, compartir una sola instancia de `DarkModeControl` en `main.qml` con serialización de cambios, y proteger doble clic/errores en `CustomTile` (esfuerzo: 2–3 h).
8. **AUD-12 (Robustez UI/Wayland):** null-checks en audio/VPN, `try/catch` en `decodeURIComponent`, `serial` en `KeyboardLayoutIndicator.closeMenu`, respetar `muted` y límite de volumen en `VolumeIndicator` (esfuerzo: 1–2 h).

### Prioridad 3 — Rendimiento, Tooling y Documentación
9. **AUD-11:** migrar `ClipboardPage` de `Repeater` a `ListView` y reducir invocaciones redundantes de `kreadconfig6` al abrir el popup (esfuerzo: 2–3 h).
10. **AUD-13:** commitear una suite mínima automatizada (arnés D-Bus del tray + smoke tests offscreen + `.qmllint.ini` + CI) y completar las casillas pendientes de Fase 5.
11. **AUD-14, AUD-15 y AUD-16:** corregir `qmllint` (`states` → `deviceStates`, `id: device`, imports, `onIconNameChanged`), restaurar `BugReportUrl` en `metadata.json` y extraer `AudioSliderRow.qml` (esfuerzo: 1–2 h).
12. **AUD-06 (Diseño):** si se busca soporte fiable en paneles inferiores/laterales y eliminar el parpadeo al arrastrar en Wayland, replantear el reflow de columnas para que no altere la altura de ventana en mitad de un arrastre de KWin.

---

## 9. Evaluación cuantitativa

| Categoría | Calificación (0–10) | Justificación respaldada por evidencia |
| --- | :---: | :--- |
| **Arquitectura** | **7.0 / 10** | Aislamiento muy acertado mediante `Loader`, modelo compartido de tray limpio (`TrayModelBackend` → `TrayControl`) y buena extracción de lógica compartida en el fork. Penalizado por acoplamiento implícito a `root` (644 `[unqualified]`), duplicación de modelos nativos (`PlasmaNM`, batería, notificaciones) y acoplamiento a `parent.extraWidth`. |
| **Calidad del código** | **7.2 / 10** | QML idiomático, limpio, bien comentado (explicando *por qué* y límites de API) y consistente. Penalizado por 9 `Loader` sin guard `item !== null`, `property-override` de `states`, `id-shadows-member`, duplicación de ~60 `cfg_*` y `VolumeRow`/`MicrophoneRow`, y parámetros de señal deprecados. |
| **Mantenibilidad** | **6.8 / 10** | Historial Git ejemplar (commits atómicos y claros) y estructura modular comprensible en minutos. Penalizado por boilerplate de configuración duplicado, ausencia de `.qmllint.ini`/formateador, y alta dependencia de 10 APIs privadas de Plasma sin tests de regresión versionados. |
| **Rendimiento** | **6.5 / 10** | Buen comportamiento general en reposo para el tray (100 % orientado a señales D-Bus, cero `busctl`). Penalizado por hasta 10+ forks de `sh`/`kreadconfig6` al abrir el popup, `ClipboardPage` con `Repeater` sin virtualizar, páginas retenidas tras cerrar el popup, y 2 fugas de actividad en reposo (`PrintQueueCard` timer y `VpnControl`). |
| **Seguridad** | **5.5 / 10** | Escapado de comillas shell correcto en `quoted()`/`shell()`, `Text.PlainText` en campos externos y advertencia clara en Custom Tiles. Penalizado significativamente por **AUD-01** (contraseña del hotspot en texto plano en el historial SQLite de Klipper) y **AUD-04** (`Math.random()` para WPA2), ambos heredados de Laetum. |
| **Fiabilidad** | **6.3 / 10** | Excelente manejo de seriales en `SniMenu` y fases touchpad en `PowerProfileTile`. Penalizado por `TypeError` confirmado en 9 `Loader` al desactivar opciones, falta de `onDestruction` y validación de `anchor`/`reply.values` en `SniMenu`/`TrayControl`, race condition en `TrayModelBackend.remove`, bindings rotos en «Defaults» y parpadeo reconocido en Wayland. |
| **Testing** | **3.5 / 10** | Lista manual excepcionalmente detallada (`docs/TESTING.md`) y rigor envidiable registrando evidencia (`REGISTRO-PRUEBAS.md`), pero **0 pruebas automatizadas en el repositorio**, sin CI/CD, sin linter configurado, Fase 5 incompleta y solo probado en una máquina/versión (Plasma 6.8.3, panel superior). |
| **Documentación** | **8.5 / 10** | README sobresaliente, honesto con estado y límites, tabla completa de dependencias, sección de licencias y AI Disclosure ejemplar. Penalizado levemente por la discrepancia `BugReportUrl` vs `TESTING.md:71`, omisión de «Quick Settings contributors» en `metadata.json` y capturas offscreen no reales en el popup. |
| **Madurez general** | **6.4 / 10** | Fork muy bien enfocado y funcional para el entorno objetivo del autor, pero con defectos de ciclo de vida, seguridad heredada, dependencia de internos de Plasma y falta de automatización de pruebas que impiden declararlo maduro para terceros. |

---

## 10. Veredicto final

**Etapa de madurez:** **Beta temprana** (apto como *daily driver* personal bajo supervisión en Plasma 6.8.3 / panel superior, **no production-ready** para publicación general).

El proyecto demuestra un criterio de ingeniería superior a la media de plasmoides comunitarios de Plasma 6: las decisiones del fork (reemplazar `busctl` por `DBus.SessionBus.asyncCall`, aislar `KlipperHolder` a `plasmashell`, resolver el scroll de touchpad en Wayland por fases, aislar módulos privados tras `Loader`, y documentar con rigor qué se probó y qué no) están bien fundamentadas. Sin embargo, para alcanzar un nivel **Beta sólida / Production-ready** es imprescindible:

1. Cerrar las dos brechas heredadas de seguridad del hotspot (**AUD-01**, **AUD-04**).
2. Corregir los 9 `Loader` sin guardia de nulo (**AUD-02**) y blindar el ciclo de vida/errores del tray (**AUD-03**, **AUD-05**).
3. Eliminar las fugas en reposo y los bindings rotos de configuración (**AUD-07**, **AUD-08**, **AUD-09**).
4. Versionar una batería mínima de verificación automatizada (`qmllint` + tests offscreen/D-Bus) y completar la verificación de Fase 5 en sesión real (**AUD-13**).
