# Auditoría — Noctalia live validation

## Alcance

Esta intervención continúa sobre la base aislada de Noctalia 5.6 y no cambia
el shell histórico ni el inicio de sesión. El objetivo fue recuperar un
runtime oficial persistente, ejecutar la sesión real, validar el selector y
el widget MPRIS y medir el coste visible sin abrir un segundo sistema de
preferencias.

## Cambios evaluables

- `scripts/noctalia-session.sh` registra un runtime aprobado (`runtime PATH`)
  en estado XDG privado y comprueba versión, ejecutable y recursos auxiliares.
  `start` y `restore` siguen siendo explícitos y en primer plano.
- El overlay aislado activa el plugin local y le entrega la raíz de la
  biblioteca artística fuera del runtime. No se incluyen rutas de la máquina
  en archivos distribuibles.
- `ambient-instrument` ofrece `compact_mode` además de su composición
  expandida, artwork local y el modelo MPRIS real de Noctalia. Se añadió un
  publisher MPRIS local de prueba, sin red ni perfil de usuario, para cubrir
  reproducción, pausa, cambio de pista, portada y estado vacío.
- El plugin añade un control de barra y un panel `theme_picker_panel`. El
  panel aplica solo paleta, modo claro/oscuro y wallpaper por salida; Settings,
  widgets, favoritos y disposición permanecen intactos.
- Se corrigió el conflicto real entre el widget `theme_picker` y el panel con
  el mismo ID local. La carga posterior informa tres entradas sin el aviso de
  duplicado.

## Runtime recuperado

El paquete oficial CachyOS `5.6.0-2.1` `x86_64_v4` se descargó sin sudo, se
comparó con el SHA-256 publicado, se verificó con la keyring de CachyOS y se
extrajo conservando `usr/bin` y `usr/share`. El runtime vive en el área de
datos XDG del usuario, no está en Git y no fue instalado mediante pacman.
La referencia reproducible está en
`docs/decisions/0031-noctalia-runtime-live-validation.md`.

## Validación realizada

- Registro persistente, `status`, inicio foreground, detección de instancia
  duplicada y `restore` fueron ejecutados con el runtime extraído.
- La carga real informó `after-hours/ambient-instrument` 0.2.0 con tres
  entradas y hot-reload sin errores de Luau observables en el log.
- Se abrió el selector real mediante IPC. Las previews locales cargaron en
  Observatory y Paper; se comprobó la aplicación de Paper y la restauración
  de Observatory usando los comandos de configuración y wallpaper que el
  panel invoca, con valores fijos y argumentos directos, sin shell.
- El fixture MPRIS local publicó metadata y portada mediante D-Bus. Se
  capturaron reproducción, pausa, cambio de pista, modo compacto, modo
  expandido, ausencia de reproductor y ocultación `hide_when_idle`.
- Una ventana Firefox sintética alcanzó `fullscreen=2` en DP-1 y volvió a
  `fullscreen=0`; la barra/dock no se dibujaron sobre el contenido fullscreen.
- Dos terminales sintéticas alcanzaron simultáneamente `fullscreen=2`, una en
  cada monitor, y después se cerraron mediante la acción normal del
  compositor; ambas capturas muestran que las superficies de Noctalia no se
  superponen.
- Se usaron ventanas y contenido de demostración, sin cuentas, historial ni
  datos privados. No se modificaron paquetes, PAM, Hyprland persistente,
  GTK, Qt, GNOME, KDE, seguridad ni login.

## Medición preliminar

Con `CLK_TCK=100`, 16 CPUs lógicas y una ventana de 10 s, el proceso Noctalia
único quedó aproximadamente en:

- Reposo, widget oculto: 4.3–4.4% de un núcleo lógico, 0.269–0.275% de la
  capacidad total, RSS 277860–278968 KiB, PSS 152941–154050 KiB.
- Reproductor MPRIS y widget visible: 9.4% de un núcleo lógico, 0.588% de la
  capacidad total, RSS 369456 KiB, PSS 244530 KiB.

Son muestras de esta sesión y no una comparación controlada con la shell
histórica. El aumento coincide con la carga de artwork/texturas y debe
investigarse antes de afirmar una mejora de gaming o de memoria.

## Limitaciones

No se validó autenticación, bloqueo, suspensión, cierre de sesión ni apagado.
No se ejecutó ningún juego real, no se desconectó ningún monitor y no se
realizó aceptación física de teclado o puntero. Las pruebas fullscreen y de
multimonitor son IPC/ventanas sintéticas. La aplicación del selector se validó
por su superficie real y por sus comandos subyacentes; el clic físico en
`Use` sigue pendiente del propietario.

La ausencia inicial del reproductor en la barra se resolvió mediante la
preferencia nativa `widget.media.hide_when_no_media = true`; el estado vacío
de `ambient-instrument` sigue siendo visible cuando `hide_when_idle` está
desactivado y puede ocultarse desde la configuración del widget.

## Clasificación

- Registro, recursos y recuperación del runtime: **Functional / Experimental**.
- `ambient-instrument` compacto y expandido: **Functional / Experimental**;
  probado con un publicador MPRIS local controlado, no con un reproductor
  cotidiano del propietario.
- Selector visual: **Functional / Experimental**; superficie, previews y
  persistencia fueron ejecutadas, pero la aceptación física permanece abierta.
- Temas y composición: **Experimental / Functional**, no `Polished` ni
  `Accepted`.

## Evidencias

Las capturas completas y seguras están en:

`/tmp/after-hours-previews/noctalia-live-validation/`

Selección recomendada:

1. `06-desktop-safe-demo-clean.png` — barra, dock y aplicaciones sintéticas.
2. `16-theme-picker-observatory-restored.png` — selector real en contexto.
3. `15-theme-picker-paper-applied.png` — cambio visual Paper con widget MPRIS.
4. `19-ambient-mpris-restored.png` — composición musical expandida con datos
   MPRIS controlados.

`08-fullscreen-synthetic.png` y `09-fullscreen-recovered.png` documentan el
recorrido fullscreen; el primero es deliberadamente una ventana sintética
sin contenido privado. `21-fullscreen-both-dp1.png` y
`22-fullscreen-both-dp3.png` documentan la prueba simultánea por monitor.

## Reversión y siguiente prueba

```sh
./scripts/noctalia-session.sh start --theme observatory
./scripts/noctalia-session.sh restore
```

El primer comando se ejecuta en foreground y el segundo restaura el shell
detectado antes de la sesión. Noctalia no se habilitó al login. La siguiente
aceptación prioritaria es que el propietario pulse `Use` con el puntero,
compruebe que widgets y favoritos permanecen intactos y confirme el uso con
un reproductor diario. La shell histórica y Waybar siguen disponibles.

## Estado

La intervención consiguió recuperar el ciclo real de desarrollo y corrigió
un fallo de carga que la validación estática no podía detectar. El runtime y
las aportaciones son utilizables para una sesión experimental, pero no se
declaran una sustitución diaria aceptada ni una mejora de gaming.
