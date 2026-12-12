# 0040. Selector de ventanas desde el dock

Estado funcional en Private Alpha. La aceptación visual y física corresponde al propietario.

Un clic conserva el recorrido habitual para una aplicación sin ventanas o con una sola. Con varias ventanas, abre una superficie anclada al icono. El título identifica la ventana, el número a la derecha indica el workspace cuando se conoce y el indicador de color señala el foco. La acción sangrada cierra una ventana mediante el compositor. Las acciones de aplicación y favoritos quedan en la parte inferior.

El popup reutiliza la superficie Wayland, el material, el modelo de aplicaciones y la persistencia nativa. El dock conserva su magnificación, indicadores, zonas y política por monitor. Si falla la creación del popup, vuelve al comportamiento anterior de ciclo. El selector usa las identidades del modelo nativo y omite la ubicación si la asignación es ambigua.

KDE Plasma ofrece una referencia para agrupar por aplicación y ubicar ventanas por escritorio. Caelestia explora previsualizaciones mediante Wayland. Impasto e Illogical Impulse aportan referencias sobre superficies anexas y estados de revelado. Crom Fosc aporta una referencia de integración material con distintos fondos. Se aplicaron patrones de interacción mediante código propio sobre el popup existente.

Hyprland anuncia `ext_foreign_toplevel_image_capture_source_manager_v1` y `ext_image_copy_capture_manager_v1`. Noctalia ya incluye `ToplevelThumbnailCapture`. Integrarla con el dock exigiría comprobar identidad, cancelación de capturas, costes y políticas de privacidad. Esta versión utiliza el selector de metadatos y mantiene esas comprobaciones como condición para una futura previsualización bajo demanda.

El parche se mantiene separado de 0001 y 0002. Para volver al comportamiento anterior, recompilar con esos dos parches y registrar esa variante mediante `runtime-experimental`.
