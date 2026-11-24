# `simulacion/` — Verificación con Icarus Verilog

Bancos de prueba que verifican el HDL de [`../quartus/`](../quartus/) **sin modificarlo**.

## Cómo ejecutar

Requisito: [Icarus Verilog](https://steveicarus.github.io/iverilog/) 11 o superior (Windows: <https://bleyer.org/icarus/>, marcar "Add to PATH").

```bash
cd simulacion
./run_all.sh            # Linux / macOS / Git Bash
run_all.bat             # Windows (cmd)
python3 analisis/generar_figuras.py   # gráficas (requiere matplotlib)
```

`run_all.sh` corre 7 etapas, escribe las bitácoras en `resultados/` y termina en ≈1–2 minutos.

## Bancos de prueba

| Archivo | Qué verifica | Resultado |
|---|---|---|
| `testbench/tb_asignador_rr.v` | Tabla de verdad del Round Robin, rotación con KEY1 y cambio de SW0 | 8/8 |
| `testbench/tb_estacionamiento.v` | Integración: ocupado/libre, RR, falla de sensor, sin destino | 5/5 |
| `testbench/tb_casos.v` | Casos C0–C8, recuperación, rebotes de botón, lectura espuria, barrido del umbral | 15/15 |
| `testbench/tb_ondas.v` | Genera `resultados/ondas.vcd` (se puede abrir con GTKWave) | — |
| `testbench/tb_latencia.v` | 120 eventos en instantes aleatorios con los tiempos reales del diseño | Dentro del modelo |
| `testbench/tb_lat50.v` | Verificación cruzada con el reloj real de 50 MHz (lento, opcional) | Igual al reloj escalado |

### Modelo del sensor
Cada banco modela el HC-SR04 así: tras el flanco de `TRIG`, `ECHO` sube 200 µs después y dura `58 × distancia_cm` µs. Si el sensor está "desconectado", no hay eco.

### ¿Por qué reloj de 1 MHz?
Todos los parámetros del HDL están en microsegundos, así que con `CLK_HZ = 1 MHz` la lógica temporal es idéntica a la de 50 MHz y la simulación es 50 veces más rápida. `tb_lat50.v` lo comprueba: los periodos coinciden con diferencias menores a 10 µs.

## Casos de estudio (`tb_casos.v`)

| Caso | Condición | Displays esperados (HEX3‑HEX0) |
|---|---|---|
| C0 | Recién encendido | `--0-` |
| C1 | Ambos libres, SW0 = 0 / 1 | `FF21` / `FF22` |
| C2 | Cajón 1 ocupado | `0F12` |
| C3 | Cajón 2 ocupado | `F011` |
| C4 | Ambos ocupados | `000-` |
| C5 / C6 | Sensor 1 / sensor 2 sin eco | `-F12` / `F-11` |
| C7 | Ambos sin eco y reconexión | `--0-` → `FF21` |
| C8 | KEY1 dos veces | `FF22` → `FF21` |
| R1 | Una sola lectura espuria | Sin cambio (`FF21`) |
| R2 | 5 rebotes + pulsación real / pulso de 1 ms | Una sola alternancia / ninguna |

## Resultados

<p align="center"><img src="../docs/img/resultados/formas_onda.png" width="90%" alt="Formas de onda"></p>

<p align="center"><img src="../docs/img/resultados/latencia.png" width="80%" alt="Latencia"></p>

| Evento | Modelo teórico | Simulación (mín – mediana – máx) |
|---|---|---|
| Libre → ocupado (40) | 133–267 ms | 136.9 – 211.9 – 264.7 ms |
| Ocupado → libre (40) | 133–267 ms | 137.2 – 221.0 – 264.0 ms |
| Desconexión → excluido (20) | 30–163 ms | 33.6 – 104.8 – 157.8 ms |

**Umbral:** con ECHO de 870 µs (15.0 cm) el cajón es *ocupado*; con 875 µs (15.09 cm) es *libre*.

## Otras carpetas

| Carpeta | Contenido |
|---|---|
| `escalabilidad_N/` | `asignador_rr_n.v`: Round Robin para **N cajones**. Su banco con N = 50 pasó **10 157 comprobaciones** contra un modelo de referencia. `recursos_n.txt` tiene el costo en celdas para N = 2…128 |
| `variante_contadores/` | Mismo diseño con contadores de 22/21/19 bits en vez de 32: **87 registros (−28 %)** y las mismas pruebas aprobadas |
| `resultados/synth_max10.log` | Estimación independiente con Yosys para MAX 10: 121 registros, 228 celdas lógicas (Quartus reporta 220 LE y 123 registros) |
| `analisis/generar_figuras.py` | Genera `formas_onda.png` y `latencia.png` a partir de las bitácoras |
