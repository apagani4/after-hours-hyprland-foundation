# Auditoría — Noctalia art and extensions

## Alcance

Esta auditoría parte de `136a870` en la rama experimental de Noctalia. Se
mantiene la sesión aislada, el runtime oficial CachyOS 5.6.0-2.1 extraído y la
shell histórica como recuperación. La incompatibilidad Quickshell Qt
6.12.0/runtime Qt 6.12.1 sigue pendiente; no se hizo downgrade ni
actualización parcial.

## Diagnóstico visual reproducido

Las capturas históricas de Atelier, Tidal y Paper muestran una sola barra
visible en el estado final revisado; no se reprodujo una segunda barra con el
estado consolidado. La hipótesis más probable para las capturas antiguas es
un ciclo de vida/ownership duplicado o una configuración previa, no una
decisión permanente del perfil. Debe seguirse comprobando al iniciar y
restaurar.

Sí se confirmó que los perfiles anteriores dejaban visible el módulo de
media sin reproducción y que los tres fondos eran variaciones de la misma
familia de ondas vectoriales. La revisión también confirmó que los widgets
ambientales necesitaban una jerarquía más conjunta.

## Cambios

- Nuevo perfil `after-hours-observatory.toml`, con material oscuro suave,
  barra de 42 px lógicos, dock adaptado al contenido y widgets de reloj y
  calendario de menor ruido.
- Nueva paleta `Observatory` con azul noche, índigo, oro y azul frío.
- Nuevo fondo fotográfico público NASA/Black Marble con crop único y crops
  izquierdo/derecho; la procedencia está en el manifiesto lateral.
- Los perfiles existentes ocultan el media widget cuando no hay reproductor o
  cuando está inactivo, sin eliminar los controles cuando sí existe estado
  real.
- `ambient-instrument` añade estado honesto sin reproductor, ocultación
  opcional, portada local, artista, álbum, progreso, duración, estado y
  transporte MPRIS real.
- `noctalia-preview.sh` y `noctalia-session.sh` reconocen Observatory;
  `--creative-set observatory` aplica el crop único en un monitor y los crops
  izquierdo/derecho en varios monitores.

## Clasificación de calidad

- Observatory: **Experimental / Functional**. Hay una composición real y
  reproducible, pero no aprobación del propietario ni aceptación de uso
  diario.
- Ambient Instrument: **Functional / Experimental**. La representación
  depende de MPRIS y la aceptación física de controles sigue pendiente.
- Atelier, Tidal y Paper: **Functional / Experimental**, no Polished ni
  Accepted.

## Pruebas y estado

Se validaron sintaxis de scripts, TOML generado, arranque aislado, ownership,
capturas a resolución completa, ausencia de “Nothing Playing” en la barra y
restauración. Un publicador MPRIS temporal y local, con contenido sintético
silenciado y una portada local, expuso metadatos reales en el bus; `playerctl`
confirmó Playing/Pause/Playing y la captura mostró portada, progreso, duración
y transporte. Se identifica como demostración MPRIS, no como reproductor
cotidiano instalado.

No se presentan como realizadas las pruebas de teclado/puntero, fullscreen,
hotplug o gaming que requieren intervención no ejecutada.

## Limitaciones

- La API 5.6 permite el widget y los controles usados, pero no convierte el
  plugin en un motor de análisis espectral.
- El plugin no descarga arte remoto; los reproductores que solo ofrecen URL
  remota quedan con fallback visual.
- No se ejecutan plugins comunitarios ni se hace fork del runtime.
- La relación pública futura entre Settings nativo y STUDIO sigue pendiente.
