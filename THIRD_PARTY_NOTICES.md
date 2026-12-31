# Avisos de terceros y procedencia

La [licencia MIT raíz](LICENSE) cubre el material propio que el titular puede
licenciar. Los componentes externos conservan sus propios avisos. Los
recursos con autorización pendiente requieren confirmación antes de publicar.

## Código y dependencias

| Componente | Referencia y condición |
| --- | --- |
| Noctalia | v5.6.0, `a5444b9a2c2bc7c1aed5c59298a268e45de14055`, MIT. Los diffs incluyen contexto upstream. Se conserva el [aviso exacto de Noctalia](patches/noctalia-v5.6/LICENSE.upstream). El binario y las fuentes completas están fuera de Git. |
| Hyprbars opcional | `2e03a09a92ba8b0adcd2840a69d84ffc2174b886`, BSD-3-Clause según el [registro del adaptador](patches/hyprbars/README.md). Conservar el aviso upstream aplicable al distribuir una compilación o material derivado. |
| nlohmann-json | v3.12.0, `55f93686c01528224f448c19128836e7df245f72`, MIT. Entradas externas `deps/nlohmann-json/include/nlohmann/json.hpp` y `json_fwd.hpp`. |
| stb | `31c1ad37456438565541f4919958214b6e762fb4`, opción MIT o dedicación de dominio público según cabecera. Entradas externas `deps/stb/include/stb/`: `stb_image.h` 2.34, `stb_image_resize2.h` 2.18 y `stb_image_write.h` 1.19. |
| fzy y otras dependencias transitivas | fzy MIT (John Hawthorn), snapshot `third_party/fzy` del Noctalia fijado, sin versión independiente confirmada. El paquete derivado lleva `runtime/notices/` con fzy, Luau/Lua, Wuffs y Material Color Utilities. Conservar esos avisos y revisar las dependencias del artefacto exacto antes de distribuirlo. |

Los hashes de las cabeceras están en el [auditor de build](scripts/noctalia-build.py).
La [guía del runtime](docs/development/noctalia-v5.6-runtime.md) describe sus
prefijos. Las fuentes tipográficas y los iconos de aplicación se resuelven
del sistema o de Noctalia. El árbol auditado carece de archivos de fuentes
o paquetes de iconos separados.

## Recursos de imagen

Los patrones de la tabla son relativos a `assets/backgrounds/` salvo
`docs/media/`. Los textos restantes son [el índice de assets](assets/README.md)
y los tres registros de procedencia enlazados en la tabla.

| Archivos | Origen y condición de distribución |
| --- | --- |
| `nocturne-{left,right}.{svg,png}`, `nocturne-litho-{left,right}.{svg,png}`, `pigment-room-{left,right}.{svg,png}` | Estudios procedurales del proyecto y sus exportaciones; material propio según el índice y el [ADR de Pigment Room](docs/decisions/0008-phase-06-pigment-room.md). MIT de la raíz para material propio. |
| `noctalia-creative/{atelier,paper,tidal}-{left,right}.svg`, `noctalia-creative/ambient-instrument-night-transit.svg` | SVG de geometría vectorial y texto de sistema creados en la historia del proyecto. Introducidos en `4186b3d` y `a1119ec`. MIT de la raíz para material propio. |
| `noctalia-creative/previews/{atelier,observatory,paper,tidal}-composition.svg` | Esquemas vectoriales del proyecto; el esquema de Observatory es una ilustración vectorial y no embebe la fotografía NASA. MIT de la raíz para material propio. |
| `noctalia-creative/observatory-{single,left,right}.jpg` | Tres recortes de NASA Earth Observatory, *Black Marble 2016*. Mantener el crédito y la descripción de los recortes del [registro Observatory](assets/backgrounds/noctalia-creative/observatory.SOURCES.md). Publicación sujeta a confirmación del crédito por archivo, componentes de terceros y condiciones de uso de NASA. **PENDIENTE DE CONFIRMACIÓN / SUSTITUIR**. |
| `noctalia-creative/dusk.png`, `noctalia-creative/viaduct.jpg` | Generados con OpenAI a partir de texto, sin referencias externas suministradas según [Dusk](assets/backgrounds/noctalia-creative/dusk.SOURCES.md) y [Viaduct](assets/backgrounds/noctalia-creative/viaduct.SOURCES.md). Confirmar términos aplicables a la generación y permiso de redistribución del resultado concreto. **PENDIENTE DE CONFIRMACIÓN / SUSTITUIR**. |
| `docs/media/{dusk,paper,viaduct}-switcher.webp` | Capturas sintéticas del compositor anidado incorporadas en `c4685d0`. Revisar fondos, iconos, marcas y demás elementos visibles antes de redistribuirlas. **PENDIENTE DE CONFIRMACIÓN / SUSTITUIR**. |

Referencias para revisar los originales y derivados:
[guía de medios de NASA](https://www.nasa.gov/nasa-brand-center/images-and-media/)
y [términos de OpenAI](https://openai.com/policies/terms-of-use/).
