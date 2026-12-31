# After Hours Hyprland

**Beta experimental · WIP · [MIT](LICENSE)**

Un escritorio modular para Hyprland sobre Noctalia. Validado en **CachyOS
x86-64, Hyprland 0.57.2 y Noctalia v5.6.0**. El instalador portable y la
validación en otras distribuciones siguen pendientes.

## Qué aporta After Hours

Noctalia proporciona la barra, el dock, el lanzador, el sistema de
widgets y el editor de ajustes. After Hours añade apariencias y perfiles,
Studio, widgets locales, la vista de espacios y ventanas, y un flujo de
sesión con diagnóstico, restauración y rollback. El conmutador nativo de
ventanas es optativo y experimental. Noctalia Settings guarda la geometría
y configuración de los widgets.

## Galería

La misma escena sintética en un compositor anidado.

### Dusk

![Conmutador de ventanas y terminales sintéticos sobre el escritorio oscuro Dusk](docs/media/dusk-switcher.webp)

### Paper

![Conmutador de ventanas sobre el escritorio claro Paper](docs/media/paper-switcher.webp)

### Viaduct

![Conmutador de ventanas sobre el fondo ilustrado de Viaduct](docs/media/viaduct-switcher.webp)

## Requisitos y pruebas

- **Flujo actual** · Hyprland con configuración Lua, un runtime auditado de
  Noctalia 5.6.0 con sus recursos y bibliotecas, Python 3, Bash, Git,
  `flock`, `jq`, `hyprctl`, `gio`, `readelf` y `ldd`.
- **Opcionales** · `cliphist` para el historial de portapapeles histórico,
  `tesseract` para OCR en el helper de captura, `grim`, `slurp` y
  `wl-copy` para la captura de respaldo, y `playerctl` para diagnóstico o
  pruebas externas. Los widgets multimedia actuales usan MPRIS de Noctalia.
  Consulta el [detalle de dependencias](docs/dependencies.md).

La [guía de preparación y rollback](docs/development/beta-stage.md)
describe el flujo de beta privada. Para probar cambios de escritorio usa
la [guía de pruebas anidadas](docs/development/nested-review.md). El
[protocolo manual de gaming](docs/development/gaming-benchmark.md) describe
cómo comparar una sesión base con After Hours.

## Código y documentación

- [config/](config/) · Configuración portable y ejemplos de hardware.
- [integrations/](integrations/) y [patches/](patches/) · Integración Noctalia.
- [scripts/](scripts/) y [tests/](tests/) · Preparación de sesiones y validación.
- [components/](components/) · Archivo de la shell Quickshell.
- [Índice de documentación](docs/INDEX.md) y [cómo contribuir](CONTRIBUTING.md).
- [Licencia](LICENSE) y [avisos de terceros y procedencia](THIRD_PARTY_NOTICES.md).

La distribución pública sigue pendiente de revisión de activos e historial.
