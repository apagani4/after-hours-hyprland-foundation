# Auditoría — Noctalia Foundation

## Alcance y estado inicial

La intervención parte de `4186b3d` en `experiment/foundation-noctalia`. La
shell histórica, Waybar y los worktrees anteriores se conservaron. Se usó el
runtime oficial de CachyOS Noctalia `5.6.0-2.1` desde una extracción temporal;
no se instaló ningún paquete, no se habilitó Noctalia al iniciar sesión y no
se modificó la configuración habitual de XDG.

La incompatibilidad histórica de Quickshell compilado contra Qt 6.12.0 con
runtime Qt 6.12.1 sigue pendiente y no se ocultó ni se alteró mediante un
downgrade o una actualización parcial.

## Cambios implementados

- `scripts/noctalia-session.sh`: launcher persistente pero aislado con
  validación de runtime 5.6.x, lock, backups, exportación sin credenciales,
  cambio explícito de tema, coordinación de servicios y recuperación.
- `integrations/noctalia/plugins/ambient-instrument/`: aportación original
  local para escritorio. Se crea bajo demanda, usa `noctalia.mediaPlayer()`
  para MPRIS, muestra hora/fecha y estado honesto sin reproductor, y no inicia
  un daemon multimedia. El arte remoto no se descarga; solo se aceptan rutas
  locales `file://`.
- `integrations/noctalia/README.md`, `THIRD-PARTY.md`,
  `docs/dependencies.md`, `docs/roadmap.md` y ADR 0028 documentan la nueva
  propiedad de servicios, la autoridad nativa de Settings, licencias,
  limitaciones y reversión.

## Decisiones

Noctalia se conserva como base experimental porque ofrece servicios maduros
de barra, dock, widgets, launcher, Settings, notificaciones y control-center
sin obligarnos a reconstruirlos en Quickshell. No se convierte en shell
predeterminada. Se eligió una sesión aislada y explícita frente a instalación
permanente, duplicación de servicios o una nueva reescritura visual.

Durante la prueba Noctalia es propietario de su barra, dock, wallpaper,
widgets y daemon de notificaciones. El launcher registra y detiene los
propietarios After Hours detectados —Quickshell/Waybar, Hyprpaper y SwayNC— y
los restaura al finalizar. La restauración usa un proceso desacoplado sin
heredar el descriptor del lock; esto corrige un fallo encontrado en la primera
iteración donde los procesos restaurados retenían el lock de la sesión.

La configuración nativa de Noctalia es la única autoridad viva dentro del
perfil experimental. El adaptador JSON schema 11 → TOML permanece como
importación explícita y no se ejecuta en paralelo. Cambiar tema crea un backup
y reemplaza solo el perfil semilla.

## Pruebas ejecutadas

- `bash -n scripts/noctalia-session.sh` y `git diff --check`.
- Inicio real con el binario extraído, perfil Paper, dos salidas Wayland y
  fondo Paper aplicado automáticamente.
- Carga real del plugin local y creación de una instancia por salida; el log
  no mostró errores del plugin.
- Log de Noctalia con `listening on org.freedesktop.Notifications`; durante
  la sesión no quedaron activos SwayNC, Hyprpaper ni Quickshell.
- Captura segura del escritorio vacío, usando un fondo original, barra, dock
  y widget After Hours.
- Ventana Kitty sintética, colocada en el workspace de prueba, con título y
  contenido sin datos privados; cierre normal y ausencia posterior del
  proceso.
- Launcher, control-center de audio, Settings y editor de widgets abiertos
  mediante el IPC real de Noctalia y capturados a resolución completa.
- Segundo arranque con Atelier; cambio real de fondo, material oscuro y
  paleta Atelier comprobados visualmente.
- `export --output` con `config export merged --credentials omit`.
- `theme atelier`: backup creado y perfil semilla cambiado sin eliminar el
  overlay del plugin ni el estado de Settings.
- Dos ciclos Ctrl-C de la sesión; ambos restauraron Quickshell, Hyprpaper y
  SwayNC. El descriptor de lock quedó sin procesos reteniéndolo tras la
  corrección.
- La shell restaurada fue comprobada mediante procesos, unidades systemd y
  log de Quickshell; el warning Qt 6.12.0/6.12.1 sigue visible.

La aceptación física de teclado/puntero, un reproductor MPRIS real, fullscreen
por monitor y hotplug no se presentan como realizadas: requieren una prueba
presencial o un escenario seguro adicional.

## Rendimiento

Muestras de 20 segundos, con `CLK_TCK=100` y 16 CPUs lógicas. CPU de un núcleo
se calcula como ticks/(CLK_TCK·tiempo); CPU total divide además por CPUs.

| Escenario | RSS inicial→final | PSS inicial→final | CPU / núcleo | CPU / capacidad total |
| --- | ---: | ---: | ---: | ---: |
| Noctalia Paper, widget visible | 329996→335136 KiB | 210215→215354 KiB | 1.7493 % | 0.1093 % |
| Quickshell restaurado, shell caliente | 432708→428400 KiB | 303216→300889 KiB | 0.1499 % | 0.0094 % |

La medición de Quickshell es de una instancia que había atravesado varios
ciclos y no es una comparación controlada equivalente al primer arranque de
Noctalia. No se declara una mejora de gaming, GPU, VRAM, frametime ni VRR.
Noctalia concentra el daemon de notificaciones dentro del proceso principal
en esta prueba; la shell histórica conserva auxiliares SwayNC y Hyprpaper.

## Evidencia visual

Las capturas actuales están en `/tmp/after-hours-previews/noctalia-foundation/`
y se revisaron a resolución completa:

1. `paper-empty-plugin-dp1-final.png` — escritorio vacío Paper con fondo
   original, barra, dock, iconos reconocibles y widget original.
2. `paper-demo-plugin-dp1-final.png` — ventana de demostración sintética con
   dock y gestión real de la superficie.
3. `control-center-audio-final.png` — control de audio real de Noctalia sobre
   el mismo escenario seguro.
4. `settings-appearance-final.png` — Settings nativo mostrando la paleta
   Paper y controles reales de apariencia.

También se conservaron `atelier-empty-final.png`, `launcher-final.png` y
`widget-editor-empty-final.png` para revisión. Dos capturas antiguas que podían
contener ventanas no aptas para compartir fueron movidas a
`/tmp/after-hours-previews/noctalia-foundation-not-for-sharing/` y no se
recomiendan.

## Limitaciones y calidad

- Launcher y plugin: **Functional / Experimental**.
- Atelier, Tidal y Paper: **Functional / Experimental** como configuraciones
  reales, no **Polished** ni **Accepted** como identidad After Hours.
- El plugin muestra controles MPRIS cuando existe reproductor, pero no se
  validó transporte contra un reproductor real en esta intervención.
- La reproducción de arte remoto se evita por privacidad y portabilidad.
- No se resolvió la relación pública definitiva entre STUDIO y Settings.
- No se validó todavía una política definitiva de fullscreen/hotplug ni una
  migración de ownership para login.
- No se instaló ni ejecutó ningún plugin comunitario; Noctalia continúa
  inicializando su catálogo local de paletas aunque las fuentes de plugins
  estén desactivadas.

## Reversión y estado final

Para probar de nuevo, ejecutar `NOCTALIA_BIN=/path/to/noctalia
./scripts/noctalia-session.sh start --theme paper`. Para restaurar, interrumpir
el comando o ejecutar `.../noctalia-session.sh restore`; comprobar después
Quickshell, Hyprpaper, SwayNC y Waybar. No activar Noctalia al login ni copiar
el perfil aislado al perfil normal.

No se ejecutaron acciones disruptivas, no se instalaron paquetes, no se
modificaron otros entornos ni se hizo push. El resultado queda en un commit
local de la rama experimental, pendiente de aceptación del propietario.
