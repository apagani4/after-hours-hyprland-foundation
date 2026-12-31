# Verificación local pre-pública

La base de esta revisión y los inventarios reutilizados figuran en
[la ficha de partida](pre-public-baseline.md). La
[lista de recursos y avisos](../../THIRD_PARTY_NOTICES.md) identifica
los activos cuya publicación sigue pendiente.

## Privacidad e historial

El cribado de solo lectura recorrió el árbol y los objetos alcanzables
desde los refs y tags locales. En la pasada de privacidad se examinaron
265 commits, 3 objetos tag anotados y 1773 blobs distintos. Se revisó
también el intervalo `0d10edd..4890454`. Los patrones de texto para
tokens y cabeceras de claves, asignaciones con apariencia de credencial,
URLs con autenticación, rutas de hogar e IPv4 RFC 1918 no dieron
coincidencias. Es un cribado heurístico de texto. Las pruebas de derechos
de imagen, el contenido alojado solo en GitHub y archivos binarios
requieren revisión aparte.

Los 265 commits y 3 objetos tag tienen metadatos de correo fuera de
`noreply`. El propietario debe decidir sobre esa exposición o preparar una
exportación limpia. Los conectores físicos aparecen en antecedentes y
ejemplos de hardware. El diagnóstico local usa un patrón de detección.

No se encontraron prompts, informes, logs, temporales de editor ni sockets
con los nombres cribados en la historia. Las 14 rutas de imagen raster
históricas corresponden a fondos y las tres vistas de README. Los tres
blobs mayores son Dusk (2 335 969 bytes), Nocturne Litho izquierdo
(2 177 921 bytes) y Nocturne Litho derecho (2 126 160 bytes).

## Checks

- `tests/validate.sh`, lint de los tres plugins con Noctalia 5.6.0,
  `compileall`, `bash -n` y `git diff --check` pasaron.
- Doctor se probó con PATH simulado, perfil ausente y captura de stdout,
  sin IPC al compositor ni consultas al bus físico.
- Los enlaces relativos del Markdown modificado resuelven localmente.
  Las tres vistas WebP decodifican como un único frame de 1366×768 y
  usan enlaces Markdown de la misma forma en README. La página remota
  se revisará al publicar su rama.
- Se comprobó que `informe.txt`, `prompt.txt`, `.env.production`,
  los sockets y los ejemplos de logs y temporales están ignorados.

El alcance técnico local quedó verificado. La
[preparación de publicación](../github.md) mantiene abiertos los pasos
que corresponden al propietario.
