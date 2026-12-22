# After Hours Hyprland

Un escritorio modular para Hyprland, con barra, dock y controles propios
sobre Noctalia.

**Beta privada · CachyOS / Hyprland 0.57.2 / Noctalia v5.6.0**

El flujo actual se ha probado en CachyOS. La validación en otras
distribuciones sigue pendiente.

## Galería

La misma sesión de prueba con las apariencias Dusk, Paper y Viaduct.
Las capturas usan ventanas y archivos sintéticos en un compositor anidado.

![Dusk con el conmutador de ventanas abierto](docs/media/dusk-switcher.webp)

| Paper | Viaduct |
| --- | --- |
| ![Conmutador en Paper](docs/media/paper-switcher.webp) | ![Conmutador en Viaduct](docs/media/viaduct-switcher.webp) |

## Qué funciona hoy

- Barra, dock y lanzador de aplicaciones, con apariencias configurables
  desde Studio.
- Vista de espacios y ventanas, con acciones de gestión y recuperación de
  ventanas minimizadas.
- Conmutador compacto con búsqueda y navegación por teclado. La cápsula
  de la galería es experimental.
- Ajustes de pantallas y un flujo privado de sesión con restauración y
  rollback.

## Instalación

El instalador portable de esta beta está pendiente. Para probarla, sigue
la [guía de preparación y rollback de la beta privada](docs/development/beta-stage.md).
Requiere una compilación local auditada de Noctalia. Para revisar el escritorio
sin usar tu sesión habitual, consulta la
[guía de pruebas anidadas](docs/development/nested-review.md).

## El repositorio

- [config/](config/) · Configuración portable y ejemplos de hardware.
- [components/](components/) · Componentes de escritorio.
- [integrations/](integrations/) y [patches/](patches/) · Integraciones y
  adaptaciones de Noctalia.
- [scripts/](scripts/) y [tests/](tests/) · Preparación de sesiones y validación.
- [docs/INDEX.md](docs/INDEX.md) · Guías, decisiones de arquitectura,
  auditorías y archivo histórico.

## Antes de publicar

La licencia raíz y la auditoría de procedencia de los recursos históricos
siguen pendientes antes de pasar de privado a público. Las atribuciones
existentes están en el [registro de recursos](assets/README.md).
