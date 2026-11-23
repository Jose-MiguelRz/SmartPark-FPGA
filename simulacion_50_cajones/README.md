# `simulacion_50_cajones/` — Escalabilidad a 50 cajones (Aldec Active-HDL)

El prototipo físico tiene **dos sensores**. Para demostrar que la lógica no está limitada a ese número, el profesor pidió probar el sistema con **50 cajones**. Esto es **solo simulación**: no hay 50 sensores montados.

## Qué cambia respecto al diseño de 2 cajones

| Señal | 2 cajones | 50 cajones |
|---|---|---|
| `valido`, `ocupado` | 2 bits | 50 bits |
| `libres` | 2 bits | contador de 6 bits (0–50) |
| `sin_lectura` | — | contador de sensores inválidos (0–50) |
| `destino` | 0, 1, 2 | 0–50 |
| `turno` (puntero circular) | 1 bit | 1–50 |
| Displays | HEX3/HEX2 = estado de cada cajón | **HEX3‑HEX2 = libres** (2 dígitos), **HEX1‑HEX0 = destino** (2 dígitos, `--` si no hay) |

La regla es la misma: **solo se recomienda un cajón con `valido && !ocupado`**, buscando en orden circular a partir de `turno`. Cada `solicitar` concede el destino y mueve el turno al cajón siguiente.

## Archivos

| Archivo | Contenido |
|---|---|
| `asignador_rr_50.v` | Round Robin de 50 cajones; cuenta libres y sensores sin lectura |
| `display_7seg.v` | Decodificador de 7 segmentos activo en bajo, con guion |
| `estacionamiento_50_top.v` | Top de simulación (decenas/unidades en los displays) |
| `tb_estacionamiento_50.v` | Banco con **17 verificaciones automáticas** |
| `simular_activehdl.do` | Script de Active-HDL con formas de onda |
| `simular_solo_consola.do` | Script de Active-HDL solo con consola |
| `captura_activehdl_50.jpg` | Captura original de Active-HDL 12 (18/11/2026) |
| `resultado_icarus.log` | Misma prueba ejecutada con Icarus Verilog |

## Las 17 pruebas

| Pruebas | Escenario | Libres | Destino | Displays |
|---|---|---|---|---|
| 1–3 | Arranque, todos libres, dos solicitudes | 50 | 1, 2, 3 | `5001` |
| 4–5 | Se ocupan los cajones 3, 4 y 5 | 47 | 6, 7 | `4706` |
| 6–7 | El cajón 7 pierde lectura | 46 | 8, 9 | `4608` |
| 8–9 | Solo el cajón 50 libre; el turno da la vuelta | 1 | 50 | `0150` |
| 10–11 | El cajón 50 pierde lectura | 0 | — | `00--` |
| 12–13 | Se libera el cajón 1 | 1 | 1 | `0101` |
| 14 | Los 50 sensores fallan | 0 | — | `00--` |
| 15 | Todo ocupado con lectura válida | 0 | — | `00--` |
| 16–17 | Cajones impares ocupados | 25 | 2, 4 | `2502` |

## Resultado

<p align="center"><img src="../docs/img/simulacion_50/sim50_ondas_a.png" width="49%"> <img src="../docs/img/simulacion_50/sim50_ondas_b.png" width="49%"></p>
<p align="center"><img src="../docs/img/simulacion_50/sim50_consola.png" width="85%"></p>

- **Active-HDL 12:** `EXITO: 17 pruebas automatizadas pasaron.`, fin a 172 ns.
- **Icarus Verilog 12.0** (mismos archivos, sin cambios): las mismas 17 líneas `OK` y fin a 172 ns.

## Cómo ejecutar

**Active-HDL:** crea un workspace vacío, entra a esta carpeta en la consola (`cd C:/ruta/simulacion_50_cajones`) y ejecuta `do simular_activehdl.do`.

**Icarus Verilog:**
```bash
iverilog -g2012 -s tb_estacionamiento_50 -o s50.vvp asignador_rr_50.v display_7seg.v estacionamiento_50_top.v tb_estacionamiento_50.v
vvp s50.vvp
```

## Límite del escalamiento físico
Con un solo temporizador, revisar 50 sensores por turnos tomaría ≈3.3 s por ciclo. En hardware real se usarían disparos por grupos (la FPGA permite un contador por canal) y varios nodos de hasta 32 cajones conectados en red. Ver el reporte, sección 6.7.
