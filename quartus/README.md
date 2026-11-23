# `quartus/` — Proyecto FPGA para la DE10-Lite

Proyecto de Intel Quartus Prime Lite 21.1 del **prototipo físico de dos cajones**. Es exactamente el código que se cargó en la tarjeta y el mismo que se simuló y se llevó a layout con OpenLane.

## Archivos

| Archivo | Qué contiene |
|---|---|
| `estacionamiento_top.v` | Módulo principal: sincronización de ECHO, **FSM 1** (disparo y medición), **FSM 2** (clasificación con filtro de 2 lecturas y estado de validez), conteo de libres, LEDs y displays HEX3–HEX0 |
| `asignador_rr.v` | **FSM 3a** (antirrebote de KEY1, 10 ms) y **FSM 3b** (prioridad Round Robin con SW0) |
| `estacionamiento.qpf` | Proyecto de Quartus |
| `estacionamiento.qsf` | Dispositivo `10M50DAF484C7G` y asignación de pines |
| `estacionamiento.sdc` | Restricción del reloj de 50 MHz |
| `README_original_equipo.txt` | Notas originales del equipo (conexiones y seguridad eléctrica) |

## Parámetros del diseño (`estacionamiento_top.v`)

| Parámetro | Valor | Por qué |
|---|---|---|
| `CLK_HZ` | 50 000 000 | Reloj de la DE10-Lite |
| `UMBRAL_CM` | 15 | Distancia límite libre/ocupado → 43 500 ciclos |
| `TIMEOUT_US` | 30 000 | Sin eco en 30 ms ⇒ sensor inválido (cubre > 400 cm) |
| `PAUSA_US` | 65 000 | > 60 ms entre mediciones (recomendación del fabricante) |
| `DEBOUNCE_CYCLES` | 500 000 | 10 ms de antirrebote para KEY1 |

## Pines

| Señal | Pin FPGA | Ubicación física |
|---|---|---|
| `CLOCK_50` | P11 | Oscilador de 50 MHz |
| `RESET_N` | B8 | KEY0 |
| `KEY1_N` | A7 | KEY1 (alternar prioridad) |
| `SW0` | C10 | SW0 (prioridad base) |
| `TRIG[0]` / `ECHO[0]` | V10 / W10 | JP1-1 / JP1-2 |
| `TRIG[1]` / `ECHO[1]` | V9 / W9 | JP1-3 / JP1-4 |
| `LED_ROJO[0]` / `LED_ROJO[1]` | W6 / V5 | JP1-9 / JP1-10 |
| `LED_VERDE[0]` / `LED_VERDE[1]` | AA14 / W13 | JP1-15 / JP1-16 |
| `HEX0`–`HEX3`, `LEDR[9:0]` | Integrados | Displays y LEDs rojos de la tarjeta |

`LEDR[1:0]` = ocupado, `LEDR[3:2]` = lectura válida, `LEDR6` = algún sensor sin lectura, `LEDR7` = sin destino.

## Compilar y programar

1. Abrir `estacionamiento.qpf` en Quartus Prime Lite.
2. *Processing → Start Compilation*.
3. *Tools → Programmer* → *Hardware Setup*: USB-Blaster → cargar `output_files/estacionamiento.sof` → *Start*.

La configuración es volátil: al apagar la tarjeta hay que volver a programarla.

## Problemas que encontramos (y cómo se resolvieron)

| Síntoma | Causa | Solución |
|---|---|---|
| El fitter no colocaba el diseño | GPIO del LED rojo asignado a un pin incorrecto | Corregido en el `.qsf` |
| Error 169026 del fitter | `3.3-V LVTTL` asignado a HEX0–HEX3, que comparten banco de 2.5 V con LEDR | Quitar ese estándar de los displays (ya corregido aquí) |
| Algunos LEDs "no funcionaban" | Polaridad invertida en la protoboard | Ánodo a la resistencia, cátodo a GND |
