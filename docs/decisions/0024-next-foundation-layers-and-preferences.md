# ADR 0024 — Night Assembly: capas, entrada y preferencias compartidas

Estado: provisional / experimental
Fecha: 2026-12-09

## Contexto

Night Assembly cargaba inicialmente una única `PanelWindow` fullscreen en
`Overlay`. Esa forma era útil para comparar capturas, pero no era una base
honesta para una shell: podía ocupar visualmente el escritorio completo,
interceptar entrada fuera de sus controles y no distinguía el ciclo de vida
de la barra, el dock, el fondo y las superficies temporales.

Además, los favoritos del dock estaban codificados en el prototipo y no
reflejaban el sistema de preferencias persistente de After Hours.

## Alternativas

1. Mantener el overlay fullscreen y limitarse a documentar el riesgo.
2. Separar cada componente en ventanas layer-shell, con zonas exclusivas y
   máscaras de entrada limitadas.
3. Volver a importar `Preferences.qml` directamente desde la configuración
   experimental, arrastrando sus dependencias `Core.*` y su ciclo de escritura.
4. Crear otra base de preferencias con un segundo archivo persistente.

## Decisión

Se adopta la alternativa 2 combinada con un adaptador de solo lectura para la
alternativa 3, pero con una simplificación posterior basada en mediciones.
El experimento inicial de cuatro superficies pesadas por monitor (fondo,
barra, dock y overlay) se descartó: repetía modelos y bindings QML, elevaba
el PSS hasta aproximadamente 364 MiB y no aportaba una separación que todavía
fuera necesaria para esta fase.

La implementación actual crea una `PanelWindow` fullscreen por monitor, en
`WlrLayer.Top`, bajo el namespace `after-hours-next`. Dentro de esa superficie
se separan lógicamente escritorio, rail, dock y superficies temporales. En el
estado vacío, una máscara `Region` contiene únicamente las zonas pintadas de
la rail y del dock, por lo que el resto del escritorio deja pasar la entrada
a las ventanas. Al abrir INDEX, MIX, media u overview, la máscara se retira,
la superficie obtiene foco `OnDemand` y Escape o el clic exterior cierran la
superficie modal. No se usa zona exclusiva por defecto.

El fondo fotográfico o pictórico sigue siendo responsabilidad de Hyprpaper,
iniciado por el helper existente. La pintura de fondo QML está desactivada
por defecto y solo puede habilitarse explícitamente con
`AFTER_HOURS_NEXT_PAINT_WALLPAPER=1` para estudios aislados. Así se evita
duplicar una imagen fullscreen en cada monitor.

`NextPreferences.qml` lee el archivo que ya utiliza `Preferences.qml`, valida
el subconjunto consumido por la reconstrucción y usa valores seguros si falta
o es inválido. No escribe, migra ni crea otro archivo. La futura promoción
deberá reutilizar el flujo Apply/Cancel/rollback del modelo existente.

## Consecuencias

La reconstrucción ya no depende de favoritos provisionales para su ejecución
normal y las preferencias de dock, fondo, visibilidad y movimiento reducido
son respetadas en la representación experimental. Se evita duplicar un
daemon: los servicios nativos de Quickshell siguen siendo los modelos de
Hyprland, DesktopEntries, MPRIS y PipeWire. La carga se mantiene bajo demanda
en el sentido de que solo las superficies modales toman el foco y muestran
contenido interactivo adicional.

La reducción a una superficie por monitor bajó la medición del prototipo a
aproximadamente 239 MiB PSS, frente a unos 364 MiB del diseño de cuatro
superficies. No es todavía una mejora global de rendimiento: la instancia
actual registró alrededor de 2,7 % de un hilo lógico en reposo, frente a
aproximadamente 0,2 % de la shell anterior en la misma máquina. Esa diferencia
queda abierta para optimización y no se presenta como resuelta.

La reserva de espacio, auto-hide y smart-hide no se presentan todavía como
política de producción; el prototipo prioriza entrada predecible y reversión.

## Reversión

La shell anterior no se modifica. Para retirar esta base basta con detener la
instancia lanzada con `scripts/reconstruction-next.sh`; el fallback existente
se restaura con `scripts/shell-mode.sh quickshell` desde la instalación local.
