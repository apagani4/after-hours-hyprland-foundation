# Índice de parches

Noctalia v5.6.0 se fija en `a5444b9a2c2bc7c1aed5c59298a268e45de14055`.
Los 23 archivos de los dos subdirectorios corresponden a **21 diffs**
y dos auxiliares: [aviso MIT upstream](noctalia-v5.6/LICENSE.upstream)
y [guía del adaptador Hyprbars](hyprbars/README.md).
La guía fija Hyprbars en `2e03a09a92ba8b0adcd2840a69d84ffc2174b886`.

Mantén el orden numérico al reaplicar el conjunto Noctalia. «Upstream»
indica un candidato. Las dependencias entre parches, las razones de
retención y la deuda se explican en el
[inventario técnico](../docs/audit/runtime-patch-inventory.md).

| Parche | Función | Clasificación |
| --- | --- | --- |
| [0001](noctalia-v5.6/0001-per-group-capsule-thickness.patch) | Grosor de cápsulas por grupo | Upstream |
| [0002](noctalia-v5.6/0002-bar-group-contextual-panel.patch) | Panel contextual por grupo | After Hours |
| [0003](noctalia-v5.6/0003-dock-window-picker.patch) | Selector del dock por ventanas agrupadas | Upstream |
| [0004](noctalia-v5.6/0004-desktop-widget-output-visibility.patch) | Visibilidad de widgets por salida | Upstream |
| [0005](noctalia-v5.6/0005-dock-window-index-layout.patch) | Índice y layout de ventanas del dock | Upstream |
| [0006](noctalia-v5.6/0006-dock-window-gallery.patch) | Galería de ventanas del dock | After Hours |
| [0007](noctalia-v5.6/0007-dock-gallery-tooltip-ownership.patch) | Propietario del tooltip durante la galería | Upstream con galería |
| [0008](noctalia-v5.6/0008-toml35-golden-test.patch) | Prueba golden para toml++ 3.5 | Upstream, solo tests |
| [0009](noctalia-v5.6/0009-mpris-transport-capabilities.patch) | Capacidades de transporte MPRIS en Luau | Upstream |
| [0010](noctalia-v5.6/0010-dock-gallery-focus-treatment.patch) | Foco, selección y hover de la galería | Upstream con galería |
| [0011](noctalia-v5.6/0011-reveal-dock-with-launcher.patch) | Revelado temporal del dock con Launcher | Upstream |
| [0012](noctalia-v5.6/0012-settings-progressive-bar-options.patch) | Controles progresivos de barra y etiquetas ES | After Hours |
| [0013](noctalia-v5.6/0013-settings-adapt-to-narrow-windows.patch) | Ajustes en ventanas estrechas | Upstream |
| [0014](noctalia-v5.6/0014-settings-basic-sidebar-disclosure.patch) | Divulgación progresiva en la barra lateral | After Hours |
| [0015](noctalia-v5.6/0015-desktop-widget-picker-labels.patch) | Nombres traducidos en el selector de widgets | Upstream |
| [0016](noctalia-v5.6/0016-fullscreen-launcher-layer-promotion.patch) | Promoción por salida en fullscreen | Upstream |
| [0017](noctalia-v5.6/0017-fullscreen-click-through-input.patch) | Entrada click-through al cerrar en fullscreen | Upstream |
| [0018](noctalia-v5.6/0018-active-workspace-shell-input.patch) | Contexto de entrada y OSD de LockKeys | Mixto, enrutamiento upstream y política After Hours |
| [0019](noctalia-v5.6/0019-dock-input-region-commit.patch) | Commit de región de entrada y cierre del Launcher | Upstream |
| [0020](noctalia-v5.6/0020-restore-caller-xdg-for-launched-apps.patch) | XDG del llamante en lanzamientos DesktopEntry | Upstream |
| [Hyprbars 0001](hyprbars/0001-owner-bound-window-actions.patch) | Identidad del dueño de la decoración para acciones de ventana | After Hours, opcional |
