# Auditoría — Noctalia desktop experience

## Alcance

Esta intervención consolida la sesión experimental persistente de Noctalia
sin convertirla en el shell de inicio. El foco fue mejorar el escritorio que
se observa y utiliza: barra, dock, selector de apariencia, composición MPRIS,
integración con ventanas reales y comportamiento fullscreen por monitor.

## Cambios realizados

- `ambient-instrument` requiere API 55 para su marcador de progreso, evita
  ticks por segundo cuando no se muestran segundos y oculta el estado vacío
  por defecto.
- El widget de música tiene una jerarquía más legible: estado, identidad
  limitada a una línea, anillo de progreso, portada, título y controles.
- El selector ahora se presenta como `STUDIO / Appearance`, muestra previews y
  swatches reales, identifica la apariencia activa y ofrece una explicación
  explícita de que conserva disposición, widgets y favoritos.
- La aplicación de apariencia está acotada a wallpaper, modo y paleta. Usa
  argumentos directos, no acepta comandos arbitrarios y restaura el estado
  anterior si falla una operación posterior.
- El perfil Observatory usa una barra flotante de 44 px lógicos, con densidad
  adaptada al contenido y sin sombra. Los cuatro perfiles usan el ID de widget
  cualificado `after-hours/ambient-instrument:theme_picker`.
- Se amplió `tests/validate.sh` para proteger el API del plugin, el anillo,
  los ticks condicionales, el rollback del selector y los IDs de barra.

## Diagnóstico relevante

La captura de dos barras no provenía de una necesidad de diseño: el estado
persistente mantenía una barra adicional mientras el perfil de semilla era
Atelier y se iniciaba Observatory. Se resolvió cambiando el seed mediante el
comando de sesión, preservando `settings.toml`. Un aviso posterior de widget
desconocido sí era real: los perfiles referenciaban `theme_picker` sin el
prefijo de plugin requerido por Noctalia 5.6. La referencia cualificada
eliminó el aviso en el arranque posterior.

El fondo oscuro de Observatory no era una capa negra accidental: el runtime
cargó los dos JPEG de mapa nocturno declarados por el perfil. La imagen tiene
negros extensos por decisión del recurso, mientras la barra y el dock siguen
siendo visibles. Esta composición continúa siendo una hipótesis artística,
no una identidad final.

## Pruebas reales

- Se comprobó el runtime CachyOS Noctalia 5.6.0-2.1 persistente, sus recursos
  auxiliares, el arranque foreground, `status`, la prevención de instancia
  duplicada y `restore`.
- El log posterior al reinicio informa una sola barra por salida y carga del
  plugin local con tres entradas; no aparecen nuevos avisos de widget
  desconocido, duplicado o error de carga.
- El panel real se abrió mediante `noctalia msg panel-toggle` y su acción
  acotada IPC aplicó Paper y después restauró Observatory. Se verificaron modo,
  paleta y wallpaper desde el estado del runtime.
- El fixture MPRIS local publicó portada y metadatos sin red. Se observó el
  estado playing, se capturó la composición, se detuvo el fixture y se
  confirmó la retirada del widget con `hide_when_idle`.
- Dos ventanas Kitty sintéticas, con texto explícitamente no privado,
  ocuparon un workspace de demostración. Se capturó el escritorio con barra,
  dock y ventanas tiled.
- Una ventana sintética por salida alcanzó `fullscreen=2` simultáneamente.
  Las superficies superiores desaparecieron durante fullscreen y ambas
  ventanas volvieron a `fullscreen=0` después de la prueba. El dock siguió
  visible en esta configuración, un comportamiento que queda documentado y
  no se presenta como política final de gaming.
- Una prueba temporal de estilo Hyprland se hizo con `hl.config` y se restauró
  exactamente; no se modificó el archivo persistente del compositor.

No se ejecutaron juegos, se desconectaron monitores, se bloquearon sesiones ni
se utilizaron ventanas privadas.

## Medición

Con `CLK_TCK=100`, 16 CPUs lógicas y muestras de 12 segundos:

| Estado | CPU de un núcleo | CPU de capacidad total | RSS | PSS |
| --- | ---: | ---: | ---: | ---: |
| MPRIS visible | 11.33 % | 0.71 % | 453152 KiB | 333744 KiB |
| Fixture detenido, widget oculto | 1.50 % | 0.09 % | 260408 KiB | 141011 KiB |

La diferencia demuestra actividad adicional durante el fixture y carga/caché
de recursos, pero no demuestra una fuga. No se hicieron afirmaciones sobre
GPU, VRAM, frametimes o gaming.

## Clasificación de calidad

- Runtime aislado y recuperación: **Functional / Experimental**.
- Barra Observatory y dock nativos: **Functional / Experimental**; revisión
  artística del propietario pendiente.
- Selector `STUDIO / Appearance`: **Functional / Experimental**; IPC y
  persistencia real, aceptación física pendiente.
- `ambient-instrument`: **Functional / Experimental**; MPRIS real controlado,
  no aceptación con reproductor cotidiano del propietario.
- Fullscreen de dos monitores: **Functional / Experimental** mediante IPC y
  ventanas sintéticas, no prueba de juego real.
- Dirección visual global: **Experimental**, no `Polished` ni `Accepted`.

## Limitaciones

No hay herramienta segura de entrada física disponible (`wlrctl`, `wtype`,
`ydotool` y `wev` no están instaladas), por lo que no se declara validación de
puntero/teclado. Tampoco se validaron bloqueo, suspensión, cierre de sesión,
VRR, hotplug ni un reproductor cotidiano. El runtime aprobado es
`x86_64_v4`, tiene la cadena de versión `5.6.0-dirty` y no representa por sí
solo un artefacto portable. La incompatibilidad histórica Qt/Quickshell sigue
pendiente y no se oculta.

## Evidencias recomendadas

Todas las capturas son de demostración y están en
`/tmp/after-hours-previews/noctalia-desktop-experience/`:

1. `20-observatory-final-bar-with-studio.png` — escritorio vacío con la barra
   Observatory flotante y el dock por monitor.
2. `21-observatory-applications-final.png` — dos ventanas Kitty de demostración
   en mosaico, barra, dock e iconos reales.
3. `24-studio-observatory-final.png` — selector real con previews, estado
   activo, swatches y acciones de Settings/widgets.
4. `25-ambient-instrument-final.png` — composición MPRIS real controlada con
   portada local, progreso y transporte.

`22-fullscreen-two-monitors.png` conserva la comprobación simultánea, pero no
es una de las cuatro imágenes principales porque muestra el estado técnico de
fullscreen más que la composición visual.

## Recuperación y estado final

El flujo de prueba queda:

```sh
./scripts/noctalia-session.sh start --theme observatory
./scripts/noctalia-session.sh restore
```

La shell histórica se restaura al detener la sesión y SwayNC vuelve a ser el
servicio detectado. Noctalia no se habilita en el inicio. La configuración
aislada, sus backups y el runtime registrado permanecen fuera del repositorio.
El informe raíz de la misión se sobrescribe y se mantiene ignorado por Git.

## Próximos pasos

1. Aceptación presencial breve del selector y del widget con teclado/puntero.
2. Probar `ambient-instrument` con un reproductor cotidiano autorizado.
3. Decidir si el dock persistente durante fullscreen es el comportamiento
   deseado antes de un perfil gaming.
4. Refinar la composición Observatory solo después de revisar esta evidencia;
   no promoverla aún como identidad definitiva.
