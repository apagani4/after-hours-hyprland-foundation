# Auditoría — Reconstrucción visual

## Alcance

Esta auditoría parte de `d2a7b37` y se ejecutó en la rama experimental
`experiment/reconstruction-source`. La shell activa de la sesión no fue
sustituida y no se instalaron dependencias.

## Diagnóstico

La revisión del escritorio anterior confirmó una composición reconocible como
prototipo: repetición de superficies, jerarquía débil en la navegación, poca
variedad de escalas y una experiencia vacía que dependía demasiado del
tratamiento del fondo. La revisión también detectó que un estudio visual no
puede validarse con iniciales si existe un icono de aplicación resoluble.

La captura de referencia completa de la sesión real no se incluye en el
repositorio ni en el informe compartible porque contenía contenido privado. Se
usó únicamente para inspección local.

## Estudios

### Lumen

Un índice superior compacto mantiene la orientación, mientras una shelf
inferior reúne acciones y aplicaciones. En vacío deja respirar el fondo; con
aplicaciones introduce un campo de trabajo cálido. El launcher crece desde la
misma gramática y los controles se presentan como una hoja lateral.

### Orrery

Relaciona espacios y ventanas en un campo único: una columna de espacios, un
plano central y un rail de aplicaciones. La estructura hace más evidente la
relación entre aplicaciones y espacio de trabajo, y admite una lectura por
monitor distinta, pero todavía necesita reducir la sensación de panel técnico.

### Margin

Usa una superficie editorial clara y una tipografía serif de display. Un rail
lateral concentra aplicaciones y el campo central queda disponible para
trabajo, launcher o controles. Es el estudio más alejado de la composición
anterior y el que mejor prueba que After Hours no necesita depender de una
paleta oscura.

## Implementación experimental

- `prototypes/reconstruction/reconstruction.qml`: entrada Quickshell aislada,
  selección por entorno y una instancia por monitor.
- `prototypes/reconstruction/ReconstructionStudy.qml`: tres composiciones,
  cuatro escenarios y transiciones de estado de estudio.
- `prototypes/reconstruction/AppIcon.qml`: resolución de iconos mediante tema,
  DesktopEntry y fallback explícito.
- `prototypes/reconstruction/README.md`: ejecución y límites.

El resolver ahora muestra iconos reales en los escenarios de aplicaciones,
launcher y controles de las capturas revisadas. Los datos de ventanas,
workspace y controles siguen siendo sintéticos.

## Evidencia

Las capturas completas están fuera de Git en:
`/tmp/after-hours-previews/reconstruction/`.

Cada estudio tiene `empty-final.png`, `apps-final.png`,
`launcher-final.png` y `controls-final.png`. Las cuatro capturas sugeridas
para revisión humana son:

1. `lumen/empty-final.png` — equilibrio y espacio negativo.
2. `orrery/apps-final.png` — relación espacial entre ventanas y aplicaciones.
3. `margin/launcher-final.png` — launcher con iconos reconocibles y una
   composición editorial distinta.
4. `margin/controls-final.png` — superficie de control con jerarquía clara.

## Estado de calidad

- Estudios: **Experimental**.
- Shell activa: no modificada; conserva el estado anterior.
- Componentes de producción: no promovidos.
- Propuesta artística: pendiente de aprobación del propietario.

## Limitaciones

- No hay IPC de Hyprland en estos estudios.
- Las ventanas, workspaces y estados de audio no son datos reales.
- No se ha validado la interacción física de puntero y teclado como aceptación
  del producto.
- No se ha realizado una medición de rendimiento comparable de la shell
  propuesta; el estudio no añade un proceso permanente.
- La advertencia de Quickshell compilado con Qt 6.12.0 frente a runtime
  6.12.1 permanece pendiente.
- No hay grabación de movimiento: las herramientas de captura de vídeo no
  están disponibles en el entorno inspeccionado.
