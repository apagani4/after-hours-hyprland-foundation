# ADR 0033 — Noctalia visual deepening

## Estado

Experimental. La decisión no promociona Noctalia a la sesión de login ni
aprueba una identidad visual definitiva.

## Contexto

La captura de la composición anterior mostraba una barra uniforme, cápsulas
repetidas, un dock con espacio desaprovechado, un reproductor compuesto por
rectángulos anidados y un selector que parecía una superficie de ajustes. La
infraestructura de Noctalia 5.6 ya estaba validada en una sesión XDG aislada,
por lo que el objetivo de esta intervención era profundizar visualmente sin
reconstruir el runtime.

## Decisión

- Mantener Noctalia 5.6 como base experimental y usar únicamente su UI
  declarativa documentada para las nuevas superficies.
- Quitar las cápsulas repetidas de Observatory y Paper. La barra usa una
  composición continua con márgenes, material y jerarquía más legibles.
- Usar un dock de contenido real, con iconos mayores y `layer = "top"` en
  Observatory y Tidal. La validación demuestra que un cliente fullscreen
  cubre el dock de su monitor, mientras el otro monitor conserva su interfaz.
- Evolucionar `ambient-instrument` a 0.3.0 con dos composiciones distintas:
  una compacta horizontal y otra expandida de lectura musical, ambas con
  MPRIS real, portada local opcional y estado idle ocultable.
- Convertir STUDIO en una galería de apariencia más visual, con previews
  originales del repositorio marcados explícitamente como `composition
  preview`. Aplicar la apariencia no cambia favoritos, widgets ni layout.
- Añadir un intervalo de actualización adaptativo: 5 s sin reproductor y 1 s
  cuando hay un reproductor activo. No se usa un tick por frame.
- Mantener el tratamiento de bordes de Hyprland fuera de la configuración
  persistente. Se probó un borde sólido temporal, se capturó y se restauraron
  exactamente los valores anteriores.

## Alternativas consideradas

1. Mantener las cápsulas por módulo: se descartó porque repetían la misma
   forma y restaban ritmo a la barra.
2. `smart_auto_hide` como política predeterminada del dock: se descartó para
   el perfil actual porque también ocultaría el dock con ventanas tiled
   normales; queda como alternativa configurable.
3. Mantener `layer = "overlay"`: se descartó para estos perfiles porque una
   capa overlay permanece encima del fullscreen; `top` conserva la
   interacción normal y permite la cobertura nativa del cliente fullscreen.
4. Modificar o derivar el runtime de Noctalia: no se justificó. Las
   capacidades declarativas de la versión validada bastan para este paso y
   evitan coste de sincronización upstream.

## Evidencia

Se ejecutó una sesión real con el runtime autorizado y ventanas sintéticas,
sin datos privados. Las capturas principales se guardaron bajo
`/tmp/after-hours-previews/noctalia-visual-deepening/` y documentan escritorio
vacío, ventanas tiled, ambient instrument, STUDIO y fullscreen por monitor.
La validación de puntero y teclado físicos permanece pendiente.

Las mediciones repetidas de 10 s usaron `CLK_TCK=100` y 16 CPUs lógicas. Con
el fixture MPRIS activo, el conjunto Noctalia + fixture dio 1,90–2,30 % de un
núcleo lógico, 0,12–0,14 % de capacidad total, RSS 329–333 MiB y PSS
190–193 MiB. Sin fixture dio 1,90–2,00 % de un núcleo, 0,12 % total, RSS
295 MiB y PSS 168 MiB. Son muestras de esta sesión, no resultados de gaming
ni una prueba de fuga.

## Limitaciones y reversión

Los cambios son `Functional / Experimental`, no `Polished` ni `Accepted`.
La composición artística, la aceptación física, el uso con un reproductor
diario y la compatibilidad Qt/Quickshell siguen abiertos. El fixture MPRIS es
solo de demostración y no sustituye una prueba cotidiana.

Para recuperar la sesión histórica se usa:

```sh
./scripts/noctalia-session.sh restore
```

Para deshacer el cambio de código, conservar el commit local y revertirlo con
Git; la configuración aislada puede restaurarse desde el backup que crea el
launcher antes de cambiar de tema. No se modificó el autostart, el compositor
persistente ni la sesión habitual.

## Referencias técnicas

- Noctalia UI declarativa 5.6: <https://docs.noctalia.dev/noctalia/v5.6.0/plugins/development/declarative-ui/>
- Noctalia runtime API 5.6: <https://docs.noctalia.dev/noctalia/v5.6.0/plugins/development/runtime-api/>
- Noctalia bar: <https://docs.noctalia.dev/noctalia/v5.6.0/bar/>
- Noctalia dock: <https://docs.noctalia.dev/noctalia/v5.6.0/dock/>
- Hyprland dispatchers 0.57: <https://wiki.hypr.land/0.57.0/configuring/core/dispatchers/>
