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

## Resultado de la compilación (Quartus Prime 21.1.1 Lite)

| Concepto | Quartus | Disponible en el 10M50DAF484C7G | Uso |
|---|---|---|---|
| Estado del flujo | *Successful* (24/11/2026 13:20:42) | | |
| Entidad superior | `estacionamiento_top` | | |
| Modelos de tiempo | *Final* | | |
| Elementos lógicos | **220** | 49 760 | 0.44 % |
| Registros | **123** | 49 760 | 0.25 % |
| Pines | **50** | 360 | 13.9 % |
| Bits de memoria | 0 | 1 677 312 | 0 % |
| Multiplicadores de 9 bits | 0 | 288 | 0 % |
| PLL / UFM / ADC | 0 / 0 / 0 | 4 / 1 / 2 | 0 % |

- **220 LE:** todo el nodo cabe en menos del 0.5 % de la FPGA.
- **123 registros:** el código declara 121 bits de registro (96 son los tres contadores de 32 bits). Quartus reporta 2 más porque reconoce `estado` como máquina de estados y la codifica en *one-hot* (5 flip-flops en vez de 3).
- **50 pines:** reloj, KEY0, KEY1 y SW0 (4) + TRIG y ECHO (4) + LEDs externos (4) + 4 displays (28) + LEDR (10).
- **0 memoria, multiplicadores, PLL, UFM y ADC:** todo el estado vive en registros.

Captura original: [`../docs/img/quartus/resumen_compilacion.png`](../docs/img/quartus/resumen_compilacion.png)

## Diagrama RTL (Tools → Netlist Viewers → RTL Viewer)

<p align="center"><img src="../docs/img/quartus/rtl_viewer.png" width="100%" alt="RTL Viewer"></p>

PDF vectorial (se puede ampliar): [`../docs/img/quartus/rtl_viewer.pdf`](../docs/img/quartus/rtl_viewer.pdf)

Se lee de izquierda (entradas) a derecha (salidas):

| Zona | Qué se ve | Qué hace |
|---|---|---|
| Columna alta izquierda | 32 multiplexores `Selector2–33`, comparadores `LessThan1–3`, registro `contador[31..0]` | Temporizador de la FSM 1: 12 µs de TRIG, timeout de 30 ms, pausa de 65 ms |
| Registros pequeños al centro-izquierda | `echo_meta`, `echo_sync`, `canal` | Sincronizador de ECHO (2 flip-flops) y sensor activo |
| Bloque amarillo | `estado` con INICIO, DISPARO, ESPERA_SUBIDA, MIDE_ECHO, PAUSA | FSM 1, reconocida automáticamente por Quartus |
| Columna alta derecha | 32 multiplexores `Selector34–72`, `Add1`, registro `ancho_echo[31..0]` | Mide cuánto dura ECHO (20 ns por cuenta) |
| Parte baja central | `LessThan0`, `candidato`, `candidato_valido`, `ocupado`, `valido` | FSM 2: umbral de 15 cm, validez y filtro de dos lecturas |
| Bloque verde | `asignador_rr:rr` | Antirrebote y Round Robin (FSM 3a y 3b) |
| Derecha | `TRIG`, `LED_ROJO/VERDE`, decodificadores HEX, `digito_7seg:d1`, `LEDR` | Salidas |

Las dos columnas altas (64 multiplexores) son el mayor costo del diseño: por eso la variante con contadores más chicos (`../simulacion/variante_contadores/`) ahorra 28 % de registros. El análisis completo del diagrama (símbolos, recorrido de una medición, conteo de elementos y hallazgos) está en la sección 7.1 del reporte.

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
