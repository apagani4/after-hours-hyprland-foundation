# Auditoría — Reconstruction Next / Night Assembly

## Alcance

La ronda se ejecutó en una rama y worktree independientes a partir del estado
experimental `cda9193`. La shell activa, Waybar, Hyprland y la configuración
personal no fueron sustituidos. No se instalaron paquetes ni se ejecutaron
instaladores de terceros.

## Resultado implementado

`prototypes/reconstruction-next/` contiene una superficie Quickshell real por
monitor y una composición Night Assembly. El prototipo consume:

- `DesktopEntries.applications` para búsqueda, lanzamiento e iconos;
- modelos de workspaces y toplevels de Hyprland para las tarjetas de ventana;
- `Mpris.players` para detectar reproductores reales;
- `Pipewire.defaultAudioSink` y `defaultAudioSource` para volumen, silencio y
  estado del micrófono;
- `IpcHandler` para cambiar escenarios sin reiniciar la shell.

El dock agrupa favoritos de estudio y aplicaciones abiertas, activa ventanas
cuando existe una dirección válida y lanza DesktopEntries. No se añadió un
daemon ni un analizador de audio permanente.

## Iteración visual

La primera revisión mostró dos defectos observables: el buscador no explicaba
qué escribir y el botón de silencio no mostraba su texto por una referencia de
anclaje incorrecta. Se corrigieron ambos problemas, se limitó la lista visible
para evitar recortes y se sustituyó el fallback de punto por un glifo genérico
para iconos genuinamente no resolubles.

La propuesta actual tiene estado **Experimental**. No se presenta como diseño
final ni como reemplazo de Night Press.

## Evidencia

Las capturas se guardaron fuera de Git en
`/tmp/after-hours-previews/reconstruction-next/night-assembly/`.

Cuatro capturas recomendadas para revisión humana:

1. `empty.png` — composición completa de ambos monitores en vacío.
2. `apps-refined-dp1.png` — navegador sintético visible y tarjetas basadas en
   ventanas reales, con iconos reconocibles y workspaces.
3. `launcher-refined3-dp1.png` — búsqueda, iconos, resultados y fallback
   visible sin recorte.
4. `controls-refined2-dp1.png` — hoja MIX con volumen PipeWire, silencio,
   disponibilidad de micrófono y ausencia honesta de reproductor MPRIS.

Las capturas con contenido privado de la sesión real no se recomiendan ni se
incluyen en el repositorio. La página del navegador de demostración utiliza
contenido sintético mediante un perfil temporal.

## Pruebas ejecutadas

- `bash -n scripts/reconstruction-next.sh`.
- `git diff --check`.
- Carga de los escenarios `empty`, `apps`, `launcher`, `controls`, `media` y
  `overview` con Quickshell.
- Cambio de escenario mediante `qs ipc` e `IpcHandler`.
- Inspección visual a resolución completa después de corregir los defectos.
- Validación de higiene del repositorio mediante `tests/validate.sh`.
- Comprobación de configuración de Hyprland y estado de monitores al restaurar
  la shell anterior.

Estas pruebas prueban carga, modelos y acciones del prototipo. No equivalen a
aceptación física completa de teclado y puntero ni a una prueba de gaming.

## Rendimiento y compatibilidad

No se declara una mejora de rendimiento: esta misión no realizó un benchmark
controlado frente a la shell anterior. La medición futura debe separar RSS,
PSS y CPU en vacío, superficie abierta y cierre repetido.

La advertencia permanece: Quickshell 0.3.2 fue compilado contra Qt 6.12.0 y
el runtime instalado es Qt 6.12.1. No se hizo downgrade, actualización parcial
ni recompilación sin autorización. También se observó que algunos iconos
instalados no pueden resolverse por el tema disponible; el fallback se usa
solo en esos casos y no sustituye la investigación del tema de iconos.

## Limitaciones

- La superficie usa una capa overlay de estudio y todavía debe definir una
  política de entrada no intrusiva antes de convertirse en shell.
- Los favoritos son provisionales porque importar directamente el módulo de
  Preferences desde esta configuración aislada activó dependencias internas
  del entorno principal.
- No había un reproductor MPRIS activo durante las capturas; el prototipo
  muestra explícitamente ese estado y no simula controles.
- La aceptación física de teclado/puntero corresponde al propietario.
- No se generó una grabación de movimiento.
- No se modificó la shell activa ni se resolvió la incompatibilidad Qt.

## Reversión

Detener el proceso de la configuración `next.qml` y cerrar únicamente las
ventanas temporales de demostración devuelve la sesión al estado anterior. La
shell original se restaura ejecutando el comando de inicio ya documentado en
el proyecto. La rama experimental puede eliminarse después de confirmar el
estado del worktree; el branch principal no fue modificado.
