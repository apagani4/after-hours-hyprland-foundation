# ADR 0022 — Estudios de reconstrucción visual

## Estado

Experimental. Ninguna de las tres propuestas sustituye la shell activa ni se
considera una identidad aprobada.

## Contexto

El estado anterior, `d2a7b37`, acumulaba infraestructura funcional, pero la
composición visual seguía percibiéndose como una barra y varias superficies
rectangulares. La misión solicitó comprobar si el problema era principalmente
visual antes de seguir ampliando funcionalidades.

Se conservaron la shell activa, sus servicios, Waybar y la configuración del
compositor. La exploración se realizó en un worktree separado:
`experiment/reconstruction-source`.

## Alternativas consideradas

### A. Reconstruir la representación usando nuestros servicios

Es la opción seleccionada para la exploración. Permite conservar modelos,
preferencias, integración con Hyprland, recuperación y distribución, mientras
se cuestiona por completo la composición. El coste es que exige diseñar y
refinar más componentes propios.

### B. Reutilizar componentes maduros de otras shells

Impasto ofrece una isla única con estados que agrupan barra, paneles, OSD y
notificaciones; Caelestia ofrece un sistema explícito de tokens y overrides
por monitor; Noctalia ofrece una shell más amplia con arquitectura nativa y
superficies maduras. Son referencias técnicas valiosas, pero incorporar código
o assets ahora introduciría obligaciones de licencia, dependencia, identidad y
migración que todavía no han sido aprobadas. Se revisó código público, sin
ejecutar instaladores ni copiar componentes.

### C. Adoptar una shell existente como base

Es la vía con mayor cobertura inmediata, especialmente Noctalia, pero implica
aceptar otra arquitectura, otro ciclo de actualización y una migración real de
preferencias y servicios. Puede volver a evaluarse si los estudios propios no
alcanzan el nivel esperado; no se justifica una migración irreversible en esta
misión.

## Decisión

Mantener la infraestructura actual como candidata y reconstruir primero la
representación en un prototipo aislado. La decisión visual se pospone hasta la
revisión del propietario.

Las tres gramáticas comparadas son:

- **Lumen**: estudio nocturno cálido, índice superior compacto y shelf de
  trabajo pequeño. Es el equilibrio entre reconocimiento y atmósfera.
- **Orrery**: instrumento espacial con workspaces a la izquierda, campo de
  ventanas central y rail vertical. Es la lectura más fuerte para trabajo
  simultáneo y varios monitores.
- **Margin**: superficie editorial clara, tipografía serif y rail lateral. Es
  la propuesta con mayor diferencia respecto a Night Press y la identidad más
  reconocible, aunque requiere más trabajo de contraste, tematización y
  adaptación a fondos oscuros.

La recomendación de investigación es llevar **Margin** y **Orrery** a una
segunda ronda de diseño, sin convertir ninguna en la predeterminada.

## Prototipo

`prototypes/reconstruction/` contiene una entrada Quickshell independiente,
una composición QML y un resolver de iconos de estudio. Expone tres modos y
cuatro escenarios: vacío, aplicaciones, launcher y controles. Genera una
superficie por monitor, utiliza fondos propios ya presentes en el repositorio y
resuelve iconos reales de Kitty, Dolphin y Firefox cuando están disponibles.

Las ventanas, estados y valores de control son sintéticos. El prototipo no
usa Hyprland IPC ni pretende demostrar gestión real de ventanas.

## Licencias y distribución

Las referencias inspeccionadas declaran GPL-3.0 en Impasto, Caelestia e
Illogical impulse; Noctalia declara MIT. La página pública revisada de Crom
Fosc no expone una licencia reutilizable de forma clara. Por tanto no se
incorporó código, fuente, iconografía ni asset de esos proyectos.

## Consecuencias

Se obtiene una comparación visual reproducible sin poner en riesgo la sesión
activa. La deuda es que todavía no existe una propuesta funcional integrada ni
se ha validado interacción física de teclado y puntero. La siguiente decisión
debe basarse en aprobación visual y después en un recorrido real, no en el
número de componentes del prototipo.

## Referencias

- [Impasto](https://github.com/andreumassanet/impasto)
- [Caelestia shell](https://github.com/caelestia-dots/shell)
- [Noctalia](https://github.com/noctalia-dev/noctalia)
- [Noctalia architecture](https://github.com/noctalia-dev/noctalia/blob/main/ARCHITECTURE.md)
- [Illogical impulse](https://github.com/end-4/dots-hyprland)
- [Crom Fosc](https://github.com/iuer0/dotfiles)
