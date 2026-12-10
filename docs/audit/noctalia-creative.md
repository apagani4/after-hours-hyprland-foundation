# Auditoría — Noctalia Creative Development

## Alcance

La intervención se realizó en `experiment/foundation-noctalia` con la shell
histórica y el worktree principal conservados. Se utilizó el paquete oficial
de CachyOS Noctalia 5.6.0-2.1 desde una extracción temporal ya inspeccionada;
no se instaló ningún paquete, no se habilitó ningún servicio y no se cambió la
configuración de inicio de sesión.

Antes de cada ejecución gráfica se detuvieron explícitamente la instancia de
Quickshell de After Hours y Hyprpaper. SwayNC permaneció residente para no
alterar innecesariamente la sesión; el perfil de Noctalia mantuvo desactivado
su daemon de notificaciones. Al finalizar se restauró Quickshell y Hyprpaper
mediante el procedimiento existente.

## Resultado implementado

Se incorporaron tres composiciones nativas de Noctalia, aisladas mediante
XDG temporal:

- `after-hours-atelier.toml`: composición cálida oscura, barra superior de
  46 px, dock inferior dimensionado por contenido y widgets de reloj,
  calendario y multimedia.
- `after-hours-tidal.toml`: composición fría teal/ocre, barra inferior,
  dock vertical izquierdo y reloj analógico; la visualización de audio queda
  disponible de forma opcional.
- `after-hours-paper.toml`: composición clara de papel y tinta, barra superior
  compacta, dock inferior dimensionado por contenido y widgets de reloj y
  calendario.

Los tres usan servicios reales de Noctalia. No son maquetas: se ejecutaron con
dos salidas Wayland, el launcher nativo, Settings, el editor de widgets, el
centro de control de audio y una ventana Kitty sintética. Las imágenes de
fondo son SVG procedurales originales del repositorio y las paletas son
archivos JSON propios. No se distribuyeron imágenes externas.

El perfil Paper es la dirección provisional más prometedora por su jerarquía,
legibilidad y equilibrio entre superficie ambiental y controles cotidianos.
No está aprobado como identidad final.

## Preferencias y plugins

En `--creative-set` se omite deliberadamente el adaptador JSON→TOML. La
configuración nativa de Noctalia y sus Settings son la única autoridad dentro
del árbol temporal; esto evita que dos escritores se sobrescriban. El
adaptador queda como vía de importación y para el estudio anterior.

Se fijó `plugins.auto_update = "none"`, se dejó `enabled = []` y se declararon
las fuentes oficial y comunitaria como desactivadas. No se ejecutó ningún
plugin comunitario ni se encontró un clon de sus repositorios en el árbol de
la prueba. Noctalia 5.6 inicializó aun así su catálogo local de paletas
comunitarias; es comportamiento del runtime y queda pendiente de evaluar antes
de una distribución.

## Pruebas reales

- Validación de los tres overlays con `noctalia config validate`.
- Comprobación sintáctica de los scripts de preparación.
- Ejecución real de Atelier, Tidal y Paper en la sesión Wayland.
- Aplicación real de un par de fondos por monitor mediante `noctalia msg`.
- Inspección de capas Wayland y de la creación independiente de barra, dock y
  widgets en DP-1 y DP-3.
- Apertura y cierre real del launcher.
- Apertura y cierre real del centro de control de audio, con volumen de salida
  y entrada visibles y sin inventar streams de aplicaciones.
- Apertura de Settings y del editor nativo de widgets.
- Ventana Kitty sintética con título y texto de demostración, cierre normal y
  comprobación de que no quedó proceso `after-hours-demo`.
- Restauración de Quickshell e Hyprpaper después de la prueba.
- `tests/validate.sh` y `git diff --check`.

La comprobación física completa de teclado y puntero sigue pendiente: no se
instaló un inyector de entrada y no se debe presentar una apertura mediante
IPC como aceptación humana. El propietario debe recorrer launcher, Settings,
editor de widgets, dock y cierre exterior con teclado y puntero.

## Evidencia visual

Las capturas están fuera de Git en
`/tmp/after-hours-previews/noctalia-creative/`.

Cuatro capturas recomendadas:

1. `paper-final/empty-dp1.png` — composición Paper vacía, barra, dock,
   reloj, calendario y fondo original sin etiqueta técnica de interfaz.
2. `paper-final/apps-dp1.png` — ventana Kitty sintética con dock e iconos
   reales de aplicaciones.
3. `paper-final/control-center-audio-dp1.png` — centro de audio real sobre el
   mismo escritorio, con estado honesto de ausencia de streams de aplicación.
4. `paper-final/settings-dp1.png` — Settings nativo mostrando tema Paper,
   paleta personalizada y controles de apariencia.

También se conservaron capturas de Atelier, Tidal, launcher y editor de
widgets. Las capturas que abarcan la pantalla completa se revisaron y no se
seleccionan para distribución cuando podrían incluir ventanas privadas del
otro monitor. El contenido usado para la ventana de demostración es sintético.

## Rendimiento

Se tomaron muestras de 20 segundos con `CLK_TCK` real y 16 CPUs lógicas. Son
mediciones indicativas, no un benchmark de gaming controlado:

| Escenario | RSS principal | PSS principal | CPU del proceso (un núcleo) | CPU / capacidad total |
| --- | ---: | ---: | ---: | ---: |
| Noctalia Paper, sin panel abierto | 333236 KiB | 215343 KiB | 1.4498 % | 0.0906 % |
| Quickshell restaurado, sin panel abierto | 363492 KiB | 228236 KiB | 1.4998 % | 0.0937 % |

Para el coste de la pila se observaron además SwayNC y el propietario de
wallpaper de cada escenario:

- Noctalia + SwayNC: 387732 KiB RSS y 242364 KiB PSS.
- Quickshell + Hyprpaper + SwayNC: 573848 KiB RSS y 322683 KiB PSS.
- CPU agregada de la segunda pila durante otra muestra de 20 segundos:
  1.5495 % de un núcleo, 0.0968 % de la capacidad total.

Las cifras no prueban una mejora de gaming: no hubo juego real, VRR ni
benchmark equivalente. La diferencia de auxiliares, cachés, momento de la
sesión y renderizado de fondos impide tratarla como conclusión definitiva.

## Limitaciones y calidad

- Los perfiles son `Functional` y `Experimental`; no son `Polished` ni
  `Accepted`.
- La incompatibilidad histórica de Quickshell compilado contra Qt 6.12.0 con
  runtime Qt 6.12.1 sigue pendiente. No se hizo downgrade ni actualización
  parcial.
- Noctalia carga algunos servicios del sistema propios, por lo que una futura
  migración debe decidir de forma explícita quién posee notificaciones,
  bandeja, wallpaper e inhibición de sesión.
- Settings mostró que la autoridad nativa es profunda, pero no se ha resuelto
  todavía su relación pública con STUDIO y los perfiles portables.
- No se validó todavía la aceptación física de interacción ni un flujo real de
  fullscreen por monitor.
- No se añadió un reproductor MPRIS, por lo que no se presenta una captura
  musical simulada.
- No se ejecutaron plugins externos ni se incorporaron recursos con licencia
  dudosa.

## Reversión

Interrumpir `scripts/noctalia-preview.sh`, comprobar que no queda un proceso
Noctalia y ejecutar `scripts/shell-mode.sh quickshell`. El script vuelve a
levantar Hyprpaper; verificar sus capas y conservar Waybar como recuperación.
No copiar los árboles temporales al perfil del usuario y no habilitar Noctalia
al iniciar sesión. Los tres overlays, paletas, SVG y documentación de esta
rama pueden revertirse con Git sin tocar el worktree principal.

## Estado final

La sesión histórica fue restaurada. No se instalaron paquetes, no se hicieron
cambios administrativos, no se modificaron otros entornos ni se hizo push.
El resultado queda en un commit local de la rama experimental, pendiente de
revisión del propietario antes de cualquier promoción.
