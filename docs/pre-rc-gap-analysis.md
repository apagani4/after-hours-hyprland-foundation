# Auditoría de brechas antes de RC

**Base revisada:** `5c4dc3931ff6b7ddddef9675069255a056d1dcd5`, rama
`experiment/foundation-noctalia`, Noctalia v5.6.0 parcheado 0001–0019.

Esta auditoría contrasta `docs/roadmap.md`, `docs/rc-readiness-audit.md`, el
informe local anterior y las rutas presentes en el checkout. `Funciona bien`
significa que hay una ruta implementada y evidencia aislada acorde a su alcance;
no equivale a aceptación física. `Parcial` indica que la función existe, pero
falta un caso importante o una puerta de producto. `Con defectos` nombra una
regresión o un fallo concreto observado. `Falta` es una capacidad aún ausente.
`Simplificar` señala una ruta duplicada o con más complejidad que la evidencia
actual justifica.

## 1. Sesión, recuperación y XDG

**Estado: Con defectos.** `scripts/session-guard.py` comprueba identidad del
compositor, firma, listener y dueño del socket; la recuperación conserva los
marcadores ambiguos y las pruebas anidadas cubren muerte del supervisor,
reintento e idempotencia. `scripts/beta-stage.py` conserva el entorno XDG del
llamante para restaurar servicios y cambiar de modo. Sin embargo,
`noctalia-session.sh` ejecuta Noctalia con `XDG_CONFIG_HOME`, `XDG_STATE_HOME`,
`XDG_DATA_HOME` y `XDG_CACHE_HOME` privados, y los procesos de aplicaciones
iniciados desde la shell heredan ese entorno. La entrada personal temporal de
Firefox fue una mitigación local, no una solución general. El CLI tampoco
ofrece aún `doctor` como inspección consolidada.

## 2. Ventanas, escritorios y controles

**Estado: Parcial.** `spatial_overview.luau` comparte una instantánea de
monitores, espacios y clientes, comprueba identidad antes de acciones y ofrece
foco, mover, cerrar, maximizar, minimizar/restaurar y una bandeja separada de
minimizadas. `window-tools` conserva origen y vuelve a comprobar PID y address.
El patch 0019 hace funcionar el clic del dock bajo fullscreen en las tres
variantes XWayland/Wayland probadas; A4 es una política optativa, desactivada
por defecto.

El modelo `workspace-model.luau` usa un `id` numérico como identidad de espacio.
Un `special:*` con `id = nil`, como `special:magic`, no entra en ese modelo y
puede dejar sus clientes fuera de la vista. Las tres vistas actuales de
Overview funcionan en las pruebas recogidas, pero `lanes` y `storyboard` pueden
desplazarse verticalmente y la jerarquía se queda corta cuando se combinan
espacios ocupados, vacíos y varias salidas. Las acciones del sistema especial
no deben mezclarse con la restauración de ventanas minimizadas.

## 3. Preferencias, displays y transacciones

**Estado: Funciona bien, con límites.** `compositor-preferences.py` aplica un
conjunto tipado y limitado, usa preview/Keep/Revert y protege cambios externos.
VRR por salida y edición de binds siguen fuera porque no existe una lectura del
baseline que permita una reversión exacta. `monitor-layout.py` ofrece preview,
confirmación, persistencia explícita, undo y watchdog; la topología y los
widgets siguen siendo propiedad de sus rutas nativas.

STUDIO escribe en Noctalia Settings y usa un diario para Apply/Undo y
recuperación condicional. `desktop_compositions.luau` puede ordenar o reubicar
widgets reconocidos; no crea widgets ausentes ni sustituye el editor nativo.
La importación/exportación está acotada y probada, aunque la prueba anterior
cubrió más rutas de guardado/importación que la copia por botón.

## 4. Instrumentos y rutas de uso

**Estado: Funciona bien.** Ambient Instrument, Media Ribbon, System Atlas,
Guide, Launcher, Desktop Tools y Control Center están integrados sin un daemon
paralelo de medios o monitorización. System Atlas usa el servicio nativo de
Noctalia y deja métricas opcionales fuera cuando el host no las proporciona.
MPRIS sintético valida estados y acciones.

**Parcial:** Overview tiene tres layouts, pero todavía no hay una ruta rápida
de ventana reciente que quepa sin scroll en el escenario de uso comunicado.
Algunos textos de diagnóstico describen la ausencia de miniaturas en el API
del plugin en vez de dejar que icono, título y geometría sean la interfaz.
Las cadenas upstream del launcher, calendario y Settings no están bajo el
control de estos plugins.

## 5. Español, primer uso, accesibilidad y atajos

**Estado: Parcial.** Los catálogos propios de `ambient-instrument`,
`window-tools` y `system-atlas` mantienen paridad EN/ES comprobada por
`tests/validate.sh`. Hay revisión nested en español para Guide, preferencias,
Displays y varios paneles. La paridad de claves no cubre nombres de
aplicaciones, textos upstream ni calidad natural de todas las frases.

Los atajos reales cubren launcher, Overview, movimiento y selección de
espacios, captura y ciclo de ventanas; hay pruebas separadas de tap/chord de
Super, reload y binds con handles. Falta que Guide sea una referencia única y
coherente para todos los atajos efectivos. El primer uso depende aún de
recorrer Launcher/Guide/Settings; no existe una aceptación física de foco,
teclado o movimiento reducido.

## 6. Integración de aplicaciones

**Estado: Con defectos.** El perfil de GTK/Kitty es opcional y de alcance de
sesión; Qt/KDE conserva su tema nativo, y los tests usan perfiles aislados.
Firefox puede lanzarse con perfil efímero. La herencia de XDG desde Noctalia
hace que la integración de aplicaciones no sea todavía fiable: además de
Firefox, afecta a cualquier app que dependa de esas rutas. No debe arreglarse
editando dotfiles personales ni generalizando el override de Firefox.

Las capturas de Dolphin, Kitty, Firefox y Kate son referencias aisladas; no
prueban compatibilidad universal, ajustes globales ni preservación de GNOME o
KDE fuera del límite descrito.

## 7. Portabilidad, instalador y publicación

**Estado: Parcial.** El instalador local hace preflight, stage, backup,
rollback y comprobaciones de identidad del manifiesto. El trabajo reciente
mantiene la candidata privada separada y detenida. El código ejecutable no
depende de una GPU concreta y las reglas de monitores recorren salidas
detectadas; quedan límites de composición visual con tres o más salidas y
validación física de otras topologías.

La auditoría de la rama no encontró rutas personales absolutas rastreadas,
pero eso no constituye una auditoría de todos los objetos del historial ni de
un tarball futuro. Faltan instalación limpia fuera de CachyOS/Arch, revisión
de procedencia/redistribución de assets y una licencia raíz decidida por el
propietario. La preparación pública no se debe inferir de que una release
privada arranque en nested.

## Mejoras priorizadas: impacto alto y riesgo bajo

1. Cortar la herencia de XDG privado para toda aplicación lanzada por Noctalia,
   con prueba del entorno efectivo de un proceso sintético y sin tocar el
   perfil personal.
2. Añadir `doctor` de solo lectura y un aviso claro al CLI cuando sus rutas XDG
   ya apunten al perfil beta, para evitar crear una raíz duplicada.
3. Incluir `special:*` con identidad no numérica en la instantánea del
   Overview; mantener acciones no disponibles deshabilitadas y separarlo de
   `special:after-hours-minimized`.
4. Dar a Super+Tab una única vista de cambio de ventana sin scroll y mantener
   la vista espacial como modo explícito, conservando el cierre/selección por
   teclado y sin inventar una API de miniaturas.
5. Corregir sólo textos propios y truncamientos demostrados mediante revisión
   en español y capturas anidadas; conservar cadenas upstream como límite
   documentado cuando no haya una ruta pequeña de traducción.

Estas prioridades corresponden a Fases 1–3 del plan. No justifican habilitar
servicios al inicio, escribir configuración personal, ampliar compatibilidad o
promover una apariencia antes de su revisión física.
