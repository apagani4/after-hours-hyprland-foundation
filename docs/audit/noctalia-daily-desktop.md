# Auditoría — Noctalia daily desktop

## Alcance

Esta intervención continúa sobre la base aislada de Noctalia 5.6 y no cambia
el shell histórico ni el inicio de sesión. El objetivo fue reducir la fricción
de prueba, añadir una interacción de apariencia pequeña y profundizar el
widget MPRIS sin abrir un segundo sistema de preferencias.

## Cambios evaluables

- `scripts/noctalia-session.sh` puede registrar una vez un runtime aprobado
  (`runtime PATH`) en estado XDG privado. El runtime no se copia, descarga ni
  instala. `start` y `restore` siguen siendo explícitos y en primer plano.
- El overlay aislado activa el plugin local y le entrega la raíz de la
  biblioteca artística fuera del repositorio runtime. No se incluyen rutas de
  la máquina en archivos distribuibles.
- `ambient-instrument` ofrece `compact_mode` además de su composición
  expandida, mantiene artwork local y usa únicamente el modelo MPRIS real de
  Noctalia.
- El plugin añade un control de barra y un panel `theme_picker`. El panel
  aplica solo paleta, modo claro/oscuro y wallpaper por salida; Settings,
  widgets, favoritos y disposición permanecen intactos.
- Los cuatro perfiles incorporan el control de apariencia, y el preview
  aislado carga el plugin local solo para los creative sets.

## Decisiones

Se eligió un panel/plugin pequeño frente a otro configurador y frente a
modificar el runtime. Noctalia 5.6 documenta paneles declarativos, controles
interactivos, `mediaPlayer()`, `outputs()`, `setWallpaper()` y ejecución de
argumentos directos. El plugin usa la API nativa para wallpaper. Como el API
de plugin no ofrece escritura genérica de configuración, la aplicación de
paleta y modo usa el comando explícito `noctalia msg config-set` con valores
de un catálogo fijo, sin entrada shell del usuario.

El selector es una herramienta de apariencia, no un editor de layouts. La
separación evita que dos autores escriban simultáneamente sobre Settings y
conserva las preferencias del usuario.

## Validación realizada

- `bash -n` sobre los launchers modificados.
- `luac -p` sobre los tres scripts Luau del plugin.
- Parseo TOML de todos los perfiles y del manifiesto del plugin con
  `tomllib`.
- Parseo JSON de traducciones.
- `tests/validate.sh` pasó.
- `git diff --check` pasó.
- `status` del launcher muestra estado privado, runtime registrado y procesos
  sin iniciar Noctalia.
- Se comprobó que Hyprland 0.57.2 está activo, que no hay una instancia
  Noctalia instalada/encontrada y que `playerctl -l` no ofrece un reproductor
  disponible para esta intervención.

## Pruebas no declaradas como realizadas

El runtime CachyOS 5.6.0-2.1 utilizado en la misión anterior ya no está en el
host y `noctalia` no está instalado. Por tanto no se han declarado como
realizadas en esta misión las siguientes pruebas: arranque real, carga del
plugin 0.2.0, interacción por puntero del selector, edición de widgets,
reproductor local cotidiano, fullscreen, segundo monitor o captura visual.
Las capturas de la misión anterior siguen siendo evidencia de la versión
anterior y no del selector nuevo.

No se instalaron dependencias ni se tocaron configuraciones administrativas,
Hyprland persistente, GTK, Qt, GNOME, KDE, Firefox, seguridad, PAM o login.

## Clasificación

- Registro y recuperación del runtime: **Functional / Experimental**.
- `ambient-instrument` compacto: **Functional / Experimental**; su estado
  real con MPRIS fue probado en la misión anterior con una fuente sintética
  local, no con un reproductor diario instalado.
- Selector visual: **Experimental**; falta carga en Noctalia 5.6 y aceptación
  física.
- Temas y composición: **Experimental / Functional**, no `Polished` ni
  `Accepted`.

## Pendiente prioritario

Con un runtime aprobado disponible, ejecutar:

```sh
./scripts/noctalia-session.sh runtime /path/to/noctalia
./scripts/noctalia-session.sh start --theme observatory
noctalia msg panel-toggle after-hours/ambient-instrument:theme_picker
```

Comprobar el selector con puntero, aplicar una apariencia y verificar que
widgets/favoritos quedan intactos; probar `compact_mode` con MPRIS real;
capturar escritorio vacío, aplicaciones abiertas, selector y fullscreen por
monitor; después pulsar Ctrl-C y confirmar la restauración.

## Reversión

Detener el proceso foreground con Ctrl-C o ejecutar:

```sh
./scripts/noctalia-session.sh restore
```

El estado nativo aislado puede respaldarse con `backup` y el plugin se puede
desactivar retirando su entrada de la configuración aislada. No se habilitó
ninguna unidad de login y no se hizo push.
