# ADR 0023 — Reconstrucción funcional Night Assembly

## Estado

Experimental. La propuesta no sustituye la shell activa y no es una identidad
visual aprobada.

## Contexto

La shell anterior y los estudios Lumen, Orrery y Margin demostraron que el
problema no era únicamente la falta de funciones: la representación seguía
pareciendo una colección de superficies. Esta ronda necesitaba conservar la
infraestructura útil, pero conectar una composición nueva con datos reales de
Quickshell, Hyprland, DesktopEntries, MPRIS y PipeWire.

## Alternativas consideradas

### Reconstrucción propia sobre los servicios actuales

Es la opción seleccionada para esta ronda. Mantiene el modelo de preferencias,
la recuperación, la portabilidad y la integración con Hyprland, a la vez que
permite cambiar la composición sin una migración global. El coste es que el
prototipo todavía necesita una segunda fase de interacción y acabado.

### Reutilización de componentes maduros

Impasto e Illogical impulse muestran soluciones interesantes para superficies
continuas y estados de navegación; Caelestia muestra una separación clara de
tokens y overrides; Noctalia ofrece la cobertura más amplia y una arquitectura
nativa con barras, dock, widgets, ajustes y configuración. Se inspeccionaron
fuentes y arquitectura, pero no se copiaron componentes ni recursos. Las
licencias y el coste de acoplar otra arquitectura hacen que su reutilización
sea una decisión futura, no una dependencia de este prototipo.

### Adopción de una shell existente

Noctalia es la candidata técnica más completa, pero adoptarla exigiría migrar
preferencias, servicios, distribución, ciclo de actualizaciones y lenguaje
visual. No se justifica una sustitución irreversible antes de una comparación
de uso real y licencia/dependencias completa.

## Decisión

Construir una dirección aislada llamada **Night Assembly**. Su lenguaje combina
un rail superior compacto, una composición ambiental pictórica, una shelf
inferior dimensionada por contenido y superficies con escalas distintas:

- vacío: fondo y tipografía temporal con una nota editorial funcional;
- aplicaciones: registro compacto de ventanas reales por aplicación y
  workspace;
- launcher: hoja clara, buscable y con iconos de DesktopEntry reales;
- controles: hoja lateral con volumen PipeWire y estado MPRIS honesto;
- overview: lectura ampliada de ventanas reales, todavía experimental.

La propuesta evita repetir la estructura de la shell activa, pero no inventa
estados de reproductor, aplicaciones o ventanas. La integración se mantiene
en una superficie de estudio y se activa con un único comando.

## Consecuencias

Se obtiene una comparación visual y funcional reproducible sin modificar la
configuración live. Se conserva una ruta clara para reutilizar los modelos y
servicios existentes. Quedan pendientes la política definitiva de entrada,
la aceptación física de teclado/puntero, favoritos desde Preferences, una
gestión de ventanas más profunda y la decisión del propietario.

## Licencias y procedencia

Se consultaron Impasto, Caelestia, Illogical impulse y Noctalia como
referencias. Las páginas revisadas indican GPL-3.0 para Impasto, Caelestia e
Illogical impulse y MIT para Noctalia. Crom Fosc no presenta una licencia de
reutilización clara en la referencia revisada. No se incorporó código, fuente,
iconografía ni assets de terceros. Los fondos utilizados son recursos ya
presentes en el proyecto; la nueva dirección no añade recursos externos.

## Referencias

- https://github.com/noctalia-dev/noctalia/blob/main/ARCHITECTURE.md
- https://github.com/noctalia-dev/noctalia/blob/main/README.md
- https://github.com/noctalia-dev/noctalia/blob/main/docs/user/index.mdx
- https://github.com/andreumassanet/impasto/releases
- https://github.com/caelestia-dots/shell/blob/main/modules/session/Content.qml
- https://github.com/end-4/dots-hyprland/pulls
- https://github.com/iuer0/dotfiles
