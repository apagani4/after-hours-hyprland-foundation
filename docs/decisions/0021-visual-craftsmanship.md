# ADR 0021 — Visual craftsmanship and composition studies

## Contexto

El estado posterior a `b661efb` es funcional, pero la revisión visual muestra
una relación débil entre el fondo, la barra y el dock. La barra se lee como una
franja técnica continua, mientras que el dock conserva la forma de una cápsula
genérica. La misión actual prioriza acabado visual sin perder las rutas reales
de foco, lanzamiento, contexto y recuperación.

## Referencias observadas

- Impasto documenta una superficie central que cambia de tamaño según la
  función, en vez de abrir un panel independiente para cada acción:
  <https://github.com/andreumassanet/impasto>.
- Caelestia separa configuración global y por monitor, y trata la barra como
  un conjunto de módulos configurables:
  <https://github.com/caelestia-dots/shell>.
- Noctalia documenta auto-ocultación, reserva opcional y tooltips orientados
  hacia el interior de la pantalla:
  <https://docs.noctalia.dev/noctalia/v5.3.0/bar/>.
- Las guías de KDE y GNOME se utilizan como referencia de legibilidad y
  comportamiento, no como identidad visual:
  <https://develop.kde.org/hig/> y <https://developer.gnome.org/hig/>.

## Alternativas

1. **Barra continua**: conservar el panel de anchura completa y aumentar el
   detalle. Se descarta como dirección principal porque mantiene el problema
   de jerarquía observado.
2. **Isla única dinámica**: agrupar todas las acciones alrededor de una única
   superficie variable. Es expresiva, pero concentra demasiada responsabilidad
   en una metáfora y se aproxima a referencias existentes.
3. **Night Press / composición editorial modular**: tres zonas con distinta
   función —orientación, contexto y utilidad—, superficies con diferentes
   pesos y un dock adaptado a su contenido. Se selecciona como estudio
   funcional porque mejora lectura y distribución sin introducir un daemon o
   cambiar la arquitectura.

## Decisión

Se implementa Night Press de forma reversible en `FieldBar.qml` y
`ApplicationDeck.qml`. Los servicios, modelos de ventanas, resolución de
iconos, preferencias y acciones de Hyprland se conservan. Se añaden tres
estudios QML aislados (`print`, `atelier`, `signal`) para comparar estructuras
sin convertirlas en la shell activa.

La composición activa no se considera aprobada definitivamente. Se clasifica
como **Functional / Polished en revisión del propietario**: tiene rutas reales
y se revisa a resolución completa, pero todavía requiere aceptación humana.

## Consecuencias

- El panel superior sigue reservando la altura configurada, pero ya no pinta
  una superficie continua de borde a borde.
- El dock sigue siendo una `PanelWindow` por monitor, no roba input fuera de
  su shelf y conserva los modos persistente, flotante, auto-ocultable, smart y
  desactivado.
- No se añaden recursos de terceros, fuentes, paquetes ni renderizadores
  permanentes.
- Las capturas de los estudios son maquetas/prototipos y deben identificarse
  como tales; no prueban comportamiento real.
