# Auditoría — Next Foundation

## Alcance

Esta iteración continúa `18cbfa7` en la rama experimental
`experiment/reconstruction-next`. No promociona Night Assembly, no modifica
`main` y no cambia la configuración activa del sistema.

## Resultado implementado

- Una superficie fullscreen `WlrLayer.Top` por monitor, namespace
  `after-hours-next`; la separación entre escritorio, barra, dock y modal es
  lógica dentro de la superficie y no cuatro procesos/superficies duplicados.
- En estado vacío, una máscara `Region` limita la entrada a la rail y al dock;
  el resto de la pantalla permanece click-through para las ventanas.
- Las superficies temporales toman foco `OnDemand`, cierran con Escape o clic
  exterior y solo se muestran cuando el escenario lo requiere.
- Hyprpaper conserva la propiedad del fondo. La imagen QML fullscreen queda
  desactivada por defecto y solo se habilita mediante la variable de estudio
  `AFTER_HOURS_NEXT_PAINT_WALLPAPER=1`.
- Barra y dock sin reserva por defecto; la reserva no se presenta todavía como
  política de producción.
- Adaptador `NextPreferences.qml` de solo lectura sobre el archivo de
  preferencias schema 11 ya existente.
- Favoritos, modo, visibilidad de ventanas, fondo por lado, reloj, workspaces,
  multimedia y movimiento reducido se resuelven desde preferencias válidas.
- Hover del dock con escala breve e interrumpible; se desactiva con movimiento
  reducido sin mantener una animación en reposo.
- Barra con nombre de la aplicación enfocada cuando existe y controles de
  workspaces/audio/reloj condicionados a preferencias.

## Estado de calidad

- Fondo y composición vacía: `Functional`, visualmente revisada en DP-1.
- Barra: `Functional`, pendiente de aprobación artística.
- Dock: `Functional`, iconos reales y favoritos persistentes leídos; pin,
  unpin, reordenación y menús contextuales siguen pendientes.
- INDEX: `Functional`, búsqueda y lanzamiento reales; navegación completa por
  teclado y acciones de ventanas todavía pendientes de aceptación presencial.
- MIX: `Functional` para salida PipeWire, mute, fuente de micrófono y estado
  MPRIS; no muestra redes/Bluetooth ficticios.
- Overview: `Experimental/Functional`, representa el modelo de ventanas
  disponible pero aún no es una gestión espacial completa.
- Preferencias: `Functional` como lectura segura; Apply/Cancel no se han
  incorporado a esta rama para no crear una segunda escritura persistente.

## Evidencia visual

Capturas nuevas en `/tmp/after-hours-previews/next-foundation/`:

- `empty-v02-clean-full.png`: composición vacía real en ambos monitores;
  DP-1 está en workspace sin ventanas, DP-3 conserva una ventana real y por
  eso no se usa como referencia de escritorio vacío limpio.
- `empty-v02-isolated-dp1.png`: estado vacío de un monitor, con arte,
  barra, reloj, nota y dock.
- `apps-v02-dp1.png`: overlay de ventanas con iconos y workspaces reales,
  sin mostrar títulos privados.
- `launcher-v02-dp1.png`: INDEX con iconos DesktopEntries reales y búsqueda.
- `controls-v02-dp1.png`: MIX con volumen PipeWire, mute, micrófono y estado
  MPRIS honesto.
- `overview-v02-dp1.png`: estudio de overview; permanece experimental.

Las capturas de la sesión completa con navegador o terminal privados no se
recomiendan para distribución.

## Pruebas ejecutadas

- `bash -n scripts/reconstruction-next.sh`: correcto.
- `./tests/validate.sh`: correcto.
- `git diff --check`: correcto.
- Carga del nuevo `next.qml` en la sesión real: correcta, con una instancia
  por monitor y sin errores QML.
- `hyprctl layers -j`: verificó una superficie `after-hours-next` de 1920×1080
  por monitor, además de las capas de Hyprpaper.
- IPC `after-hours-next scenario` para launcher, controls, overview y empty:
  correcto.
- Preferencias reales schema 11: adaptador cargado, favoritos actuales
  resueltos como Kitty, Dolphin y Firefox sin codificarlos en la shell.
- `hyprctl configerrors`: sin errores.
- NVIDIA: comprobación de solo lectura conservada; no se modificó el sistema.
- EAC: no se repitió con sudo; el intento no privilegiado no es una validación
  suficiente. La comprobación manual previa del propietario sigue siendo la
  referencia disponible.

## Compatibilidad y limitaciones

La advertencia de Quickshell compilado contra Qt 6.12.0 con runtime 6.12.1
continúa visible. No se instalaron paquetes, no se recompiló Quickshell, no se
hizo downgrade ni actualización parcial.

La aceptación física de teclado y puntero y el comportamiento sobre fullscreen
requieren una prueba presencial. El uso de `Region` se ha validado por carga y
geometría, pero no se presenta como aceptación humana completa.

El overlay `OnDemand` es apropiado para una herramienta temporal, pero la
aceptación física de teclado/puntero y el comportamiento sobre fullscreen
requieren una prueba presencial. El dock persistente/floating funciona en
esta iteración; auto-hide y smart aún se leen desde preferencias pero no se
han presentado como implementados. Tampoco se han migrado todavía todos los
servicios de la shell anterior (SESSION, STUDIO completo, portapapeles,
capturas, notificaciones, OSD, Atlas avanzado y menús de ventanas).

Medición de 20 s de la shell anterior: RSS 359860 KiB, PSS 226494 KiB y
aproximadamente 0,2 % de un hilo lógico, con CLK_TCK=100.

Medición de 20 s de la superficie actual: RSS 376420 KiB, PSS 238813 KiB y
aproximadamente 2,7 % de un hilo lógico. Después de seis ciclos de INDEX y
estado vacío: RSS 375084 KiB y PSS 238367 KiB. La memoria se estabilizó en
esos ciclos, pero la CPU es superior a la referencia y requiere trabajo.

Las muestras no son un benchmark controlado de gaming: no atribuyen uso de
GPU/VRAM a Quickshell y no demuestran una mejora de rendimiento.

## Recuperación

Detener únicamente la instancia experimental identificada por `qs list --all`
o `qs kill --pid <pid>` y ejecutar la shell anterior con su mecanismo local.
No se modificaron archivos fuera del worktree ni se realizaron acciones
disruptivas sobre la sesión.
