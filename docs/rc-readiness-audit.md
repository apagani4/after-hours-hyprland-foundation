# Auditoría de preparación para Beta pública / RC

La preparación actual ya incluye [LICENSE](../LICENSE) y
[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md). Sigue pendiente la
confirmación de derechos de varios medios y la decisión sobre los
metadatos Git y la rama por defecto. Los apartados fechados conservan
los resultados de sus respectivas revisiones.

## Alcance y método

Lectura de la rama `experiment/foundation-noctalia` después de la fase 6
(`8c5fd10`). Se revisaron las cadenas y perfiles de Noctalia versionados,
las traducciones de los tres plugins, las rutas absolutas rastreadas, la
lógica de salidas, los registros de procedencia de fondos y la transacción
de STUDIO. La referencia de Noctalia es el checkout upstream v5.6.0 en
`a5444b9a2c2bc7c1aed5c59298a268e45de14055`, fuera del repositorio.

Esto es una lista de trabajo previa a Beta, no una revisión legal ni una
declaración de compatibilidad general. No se modificaron assets, releases ni
licencias durante esta fase.

## Cadenas en inglés

| Área | Evidencia actual | Estado y trabajo pendiente |
| --- | --- | --- |
| After Hours: `ambient-instrument` | `translations/en.json` y `translations/es.json` contienen 401 claves equivalentes. | `Functional`. No faltan claves españolas. Mantener el chequeo de paridad al añadir cadenas; revisar textos visibles mediante captura además de comparar claves. |
| After Hours: `window-tools` | 12 claves equivalentes en inglés y español. | `Functional`. Sin claves ausentes en español. |
| System Atlas | 37 claves equivalentes en inglés y español. | `Functional`. Sin claves ausentes en español. |
| Accesos propios | `integrations/noctalia/applications/after-hours-settings.desktop` declara `Name[es]` y `Comment[es]`; `After Hours` se conserva como nombre propio. | `Functional`. Verificar instalación y locale en una instalación limpia, donde pueden influir las reglas de resolución de `.desktop`. |
| Etiquetas y títulos de aplicaciones | Los nombres de productos y títulos proceden de cada `.desktop` o cliente; algunos pueden seguir en inglés aun con el shell en español. | Fuera del catálogo de traducciones de After Hours. No renombrar aplicaciones ajenas en esta auditoría. |
| Interfaz nativa de Noctalia | La traducción upstream española de v5.6.0 contiene, entre otros, `providers` como «Proveedores» y `system-monitor` como «Monitor de sistema» (`assets/translations/es.json`, revisión upstream citada arriba). El título de Settings y textos nativos pueden depender de locale, del catálogo de escritorio y de la ruta que abra el panel. | Reproducir cada cadena residual en la candidata con locale español y atribuirla antes de cambiarla. El plugin no puede traducir ni sustituir de forma mantenible todos los textos internos del launcher, calendario y Settings. |

La paridad de claves no prueba que cada etiqueta de cada pantalla esté traducida:
los nombres de proveedores, la lista de aplicaciones y el contenido de clientes
externos tienen fuentes distintas. Para Beta conviene conservar una lista de
cadenas con captura, locale, ventana/proveedor y propietario del texto.

## Rutas absolutas personales

Una búsqueda de rutas absolutas con nombre de usuario no encontró coincidencias
en los archivos rastreados en la revisión de `8c5fd10`. Las rutas de captura
en los fixtures son relativas al entorno
efímero o se reciben como argumentos. Los archivos externos de estado/build y
los informes ignorados no forman parte de esta comprobación del código
versionado. Repetirla antes de publicar un tarball y escanear también los
artefactos exportados.

## Suposiciones de GPU y monitores

- No se encontró una dependencia NVIDIA en el código ejecutable versionado de
  `scripts/`, `config/` o los plugins. Las menciones a NVIDIA están en
  auditorías históricas del equipo y describen observaciones host-wide; no
  atribuyen uso o VRAM a After Hours.
- El arranque lee `hyprctl monitors -j`, transforma la geometría lógica y
  recorre las salidas detectadas (`scripts/noctalia-session.sh:525-532,
  824-852`). El modelo espacial agrupa y ordena monitores por geometría y nombre
  (`workspace-model.luau:100-116`). Esas rutas usan los nombres detectados.
- Los modos `1366x768` y `1920x1080` en `tests/fixtures/` son fixtures
  reproducibles. Sirven para revisar layouts, escalas y etiquetas, pero no
  prueban todas las resoluciones, escalas, transformaciones o drivers.
- La asignación de fondos emparejados usa la primera salida como izquierda y
  las demás como derecha (`noctalia-session.sh:836-849`). Con tres o más
  salidas, el diseño visual de fondos no es una composición independiente por
  salida. La disposición de `Overview` se calcula con salidas activas, pero la
  composición de fondos requiere una decisión de producto para más de dos.
- Se han usado uno, dos y tres monitores sintéticos en tests separados; falta
  prueba física del propietario con un monitor y tres o más monitores. Ninguna
  observación en la GPU NVIDIA del equipo certifica otras GPU o configuraciones.

## Observatorio y Viaduct: procedencia y licencias

| Asset | Registro presente | Pendiente para distribución pública |
| --- | --- | --- |
| Observatory | `assets/backgrounds/noctalia-creative/observatory.SOURCES.md` nombra NASA Earth Observatory / Black Marble 2016, registra URL, tres crops y una nota de dominio público sujeta a la guía de medios de NASA. | Revisar la guía de medios aplicable a redistribución, atribución, marcas y uso de NASA; conservar la fuente original y documentar el proceso/hash de cada crop. La nota local no sustituye una revisión de licencia para el paquete. |
| Viaduct | `viaduct.SOURCES.md` dice que la ilustración es ficticia, generada con la herramienta de imagen incorporada de OpenAI, describe el prompt y declara que no se suministró referencia externa. | Registrar fecha/herramienta y hash del original/crop si están disponibles; revisar términos de uso pertinentes para redistribución y confirmar que no hay assets de terceros incorporados. El documento no concede ni afirma una licencia de terceros. |
| Repositorio completo | MIT raíz y avisos de terceros versionados en la preparación actual. | Confirmar titular y revisar por separado recursos pendientes e historial. |

No se emite una conclusión legal en esta auditoría. No se cambiaron los archivos
de procedencia ni se añadió una licencia raíz.

## Transacciones interrumpidas de STUDIO

La implementación actual ya usa un diario pequeño en el directorio de datos
del plugin (`theme_picker_panel.luau:19-20, 320-340`). Persiste `{version,
phase, steps, count}` y operaciones tipadas con valor anterior y posterior;
valida claves permitidas y limita el registro a 80 pasos. Escribe un archivo
temporal y lo renombra antes de mandar cambios (`:320-328`). En la reapertura,
compara la configuración efectiva con el estado objetivo para distinguir una
aplicación completa interrumpida por recarga del plugin (`:280-295, 967-999`).
La reversión comprueba que el valor aún coincide con el que aplicó STUDIO antes
de restaurar el valor anterior, de modo que no pisa un cambio externo
posterior (`:343-373, 597-624`). La interfaz ofrece recuperación o conservar el
estado actual si queda una transacción incompleta.

Diseño mínimo recomendado para Beta: mantener esta transacción versionada,
pequeña y con allowlist; registrar identidad de operación, fase, claves
permitidas y pares before/after; escribir atómicamente antes de cada mutación;
hacer reintento idempotente; revertir solo si el valor presente aún coincide
con el escrito por la transacción; y exponer una elección explícita cuando una
escritura externa diverja. Añadir tests de interrupción después de cada límite
de persistencia/IPC, diario ausente o corrupto, claves de versión desconocida y
recarga tras `config-set`. No convertir el diario en historial general ni
guardar credenciales.

La revisión anidada probó Draft/Apply/Undo y el caso de recarga durante el
cambio del ajuste de Overview. Es evidencia funcional del flujo sintético,
no una prueba de corte de energía o de todos los puntos de fallo.

## Estado para la siguiente puerta

| Tema | Estado |
| --- | --- |
| Traducciones propias en inglés/español | `Functional`; paridad de claves, falta revisión de toda la superficie de runtime. |
| Caminos absolutos personales en archivos rastreados | No encontrados en esta búsqueda; repetir sobre el tarball final. |
| GPU y topologías | `Experimental`; no hay bloqueo NVIDIA en código, pero falta prueba física en hardware diverso. |
| Observatory / Viaduct | Pendiente de revisión de distribución y procedencia final. |
| Recuperación STUDIO | `Functional` en flujo sintético; quedan pruebas de interrupción exhaustivas antes de RC. |

Nada se clasifica como `Accepted`; hace falta uso físico del propietario.

## Revisión de esta sesión — 2026-12-26

Checkout revisado: `experiment/restyle-phase2`, con base `e424357` y commits
locales `fd19725` (Fase 1), `e453c5e` (Fase 2) y `e2c14c6` (cursor de captura).
El commit `3532e01` completa el locale español de esos fixtures. Se usó el
runtime existente Noctalia v5.6.0; la auditoría `noctalia-build.py audit
phase1-xdg-app-launch-79218f6` reprodujo y comparó la serie fijada de 20
parches. No se recompiló ni modificó C++ o el binario staged.

### Resuelto y probado en esta sesión

| Área | Estado | Evidencia y límite |
| --- | --- | --- |
| Estado de recuperación y backups | `Functional` | `status`/`doctor` señalan registros pendientes; copias de perfil omiten sockets, FIFOs y dispositivos y limpian solo el temporal propio si falla una copia. `./tests/validate.sh` pasó los tests aislados de punteros, recuperación y backups. |
| `Alt+Tab` nativo | `Experimental` | El modo `--native-window-switcher` reemplaza solo los dos handles portables identificados, re-aplica tras `configreloaded` y restaura el ciclo al salir. Nested verificó selección siguiente/anterior y 1366×768/1920×1080. Un tap muy rápido puede soltar Alt antes del traspaso de foco y dejar el overlay abierto hasta Escape; no es default ni se considera resuelto para uso diario. |
| `Overview` y espacios especiales | `Functional` | Nested confirmó clic real en `+`, `special:magic` con `id: null`, etiqueta española y acción no disponible para usarlo como destino. La bandeja conserva una fila accionable con datos compactos; no se rediseñó la superficie. |
| Dusk, Paper y Viaduct | `Functional` | Capturas sintéticas a 1366×768 y 1920×1080 revisadas a tamaño nativo con barra/calendario en español; capturas de Kitty, Dolphin y Firefox sintéticos a 1366×768. No constituyen revisión de hardware ni aprobación estética. |
| Apps y esquema oscuro | `Functional` | En nested, libadwaita cambió de fondo claro a oscuro con el portal privado `color-scheme=1`; los lanzamientos de terminal por `--app-colors` mantuvieron el proceso Kitty anterior y aplicaron Paper al nuevo. Qt/Firefox no heredaron una paleta global. Kitty negro sobre Paper queda como contraste duro observable, sin cambiar preferencias personales. |

Los valores heredados `storyboard`, `lanes` y `focus_strip` siguen siendo
reconocidos por el lector de preferencias, pero `spatial_overview.luau`
resuelve los tres al `quick_switcher`. Settings solo ofrece
`quick_switcher` y `desktop_strip`; no hay una vista storyboard independiente
en el flujo actual ni se revisó una superficie separada.

### Bloqueantes y pendientes hacia Beta pública

- La preparación actual resolvió la ausencia de licencia raíz y avisos.
  La decisión de redistribución para Dusk, Observatory/NASA, Viaduct y sus
  capturas sigue pendiente.
- El `main` local sigue en `d2a7b37` y contiene rutas heredadas de
  Quickshell/Atlas (`scripts/desktop-action.sh`, `install.sh`, `rollback.sh`,
  `shell-mode.sh`). No es antecesor de `experiment/restyle-phase2`; elegir una
  base de publicación o migrar la rama requiere una decisión separada. No se
  publicó ni se hizo push.
- Falta reproducir una instalación limpia fuera de CachyOS, cubrir otras
  distribuciones, GPU, drivers y topologías reales. Los nombres de conectores observados pertenecen al equipo de prueba; la prueba anidada no
  certifica VRR, frametimes ni juegos.
- Las pruebas anidadas con `shell.lang=es` y locale `es_ES.utf8` muestran
  `Guía` y calendario en español. `Ambient Instrument` permanece como nombre
  propio del módulo (`studio.widget_ambient_instrument` en el catálogo local);
  no se inventó un alias español. En el catálogo upstream v5.6.0,
  `assets/translations/es.json` no define cadenas de `launcher.browser` que
  están en inglés en `en.json`. Cuando esas vistas se abren, los fallbacks
  exactos incluyen `All`, `All Apps`, `Categories`, `Pinned`, `Providers`,
  `Recent`, `Power`, `Settings`, `Show Grid View`, `Show List View`,
  `Prioritize Frequent Results`, `Use Default Ordering`, `Other Apps` y
  `Search Results`. Es un hallazgo del catálogo; el launcher no se abrió en
  esta tanda para verificar cada etiqueta a la vista. No se añadieron parches
  C++ de traducción. Apps GTK/Qt,
  Firefox, nombres de apps/proveedores y contenido de clientes mantienen sus
  catálogos y desktop entries propios.
- `Alt+Tab` optativo necesita una solución o criterio de aceptación para el
  tap breve y revisión física de teclado, foco y varias apps. Fase 3 del
  roadmap de preferencias/STUDIO se omitió por esta válvula: la Fase 2 no quedó
  limpia para avanzar con margen.
- La búsqueda versionada de rutas de hogar no halló una ruta personal en
  archivos del proyecto; la única coincidencia observada fue el patrón de
  higiene en `tests/validate.sh`. Repetir el escaneo sobre el artefacto final.

Se dejó staged la candidata `21a192a11ecb-432f3217a5d3` en el prefijo privado
de releases, sin seleccionarla ni iniciar sesión. `Current`/`Previous` se
mantuvieron intactos y el perfil personal continúa `stopped`, sin registros de
recuperación. No se clasifica nada como `Accepted`.

## Consolidación sobre `1a960ab` · 2027-01-02

| Área | Estado y evidencia |
| --- | --- |
| Sesión y releases | **Functional** en pruebas aisladas. `fd19725` cubre diagnóstico de recuperación e inodos especiales. `1a960ab` acepta exactamente un sufijo ` (deleted)` en el ejecutable Hyprland. `after-hours.py` delega al gestor, que distingue inicio, restauración y recuperación y compara el inventario y los hashes del manifiesto con la revisión de destino antes de stage. 0020 conserva el XDG del llamante en lanzamientos nativos. Se mantiene la decisión de no migrar diarios activos entre releases. |
| STUDIO y Composiciones | **Functional** en pruebas aisladas. STUDIO registra apply/undo e identifica cambios externos. Composiciones opera sobre instancias existentes, guía al editor nativo cuando faltan widgets y mantiene Apply inactivo sin cambios aplicables. Se unificaron los límites de lectura y escritura del diario (64 KiB y 160 operaciones) y se verificó la restauración de un diario interrumpido sintético de 40 KiB a 931×511. Falta cobertura exhaustiva de fallos de persistencia e interrupciones simultáneas. |
| Preferencias Tanda 1 y 2 | **Functional** para aceleración `adaptive/flat`, desplazamiento, XKB, delay/rate de repetición, Num Lock y foco en fullscreen. El inventario de atajos es de lectura. Los atajos portables concretos tienen handles reversibles, incluida la prueba optativa de Alt+Tab. Queda abierta la edición general de atajos. VRR muestra el estado observado por salida. Falta conocer la regla configurada por monitor para ofrecer reversión segura. Véase [ADR 0086](decisions/0086-compositor-preferences-phase3.md). |
| Español | Los tres plugins locales tienen paridad de claves (572, 12 y 59). El catálogo fijado de Noctalia tiene 18 claves `launcher.browser.*` sin ES, correspondientes a 14 textos ingleses distintos de la revisión histórica. Son recursos nativos en `assets/translations/es.json`, con consumidores en `src/shell/launcher/launcher_panel.cpp:1630`. Completar la traducción requiere cambiar los recursos del runtime y empaquetarlos. |
| Apps y portabilidad | **Functional** para el alcance validado en CachyOS. Los fragmentos Kitty por apariencia son optativos y acotados al nuevo terminal de la Guía. Dolphin conserva su tema Qt del entorno. La comparación de hardware y distro sigue abierta. Los ejemplos de hardware y los tamaños sintéticos de prueba no son selectores de producción. |
| A1.3 y A2 | A1.3 quedó **Functional** en las tres variantes sintéticas desde [ADR 0084](decisions/0084-a13-dock-input-region-commit.md). A2 conserva la supresión del OSD LockKeys en fullscreen/Gaming de 0018. La política de capas del equipo, fullscreen real y comportamiento con el segundo monitor requieren prueba física. Véase [protocolo de gaming](development/gaming-benchmark.md). |
| Alt+Tab breve | **Experimental**. Sigue pendiente confirmar tap breve y transferencia de foco en el runtime exacto. Los puntos a contrastar son `scripts/noctalia-session.sh:285–287` y `:425–434` (ruta inicial frente a reaplicación), y `src/shell/switcher/window_switcher_shortcut_state.h:27–30,58–71` en la base fijada (Alt puede soltarse antes de que llegue el foco). Reproducir ambos recorridos antes de decidir si basta el comando de apertura o requiere ajuste nativo. |

### Auditoría de procedencia

`scripts/noctalia-build.py audit phase1-xdg-app-launch-79218f6 --read-only`
reproduce los 20 parches en un directorio temporal y compara la fuente, los
recursos y el binario existente. No escribe el manifiesto del build.
Verificado sobre upstream `a5444b9`, diff de fuente
`09a935fce967487b506e6a8b8b987deb26cb91ad708b7082f4bf988bc5e7ae4b`
y binario SHA-256
`432f3217a5d3c6e902a994bde0e7ec9ab64760804f691ccb2bd4fbc9b8338066`.
No se recompiló. El [estado pre-público](audit/pre-public-verification.md)
mantiene abiertos activos, historial e instalación portable.
