# `openlane_sky130/` — Punto extra: layout del chip con OpenLane 2 y SKY130

## ¿Qué es esto?

En el curso, el Verilog de SmartPark se cargó en una **FPGA** (un chip ya fabricado que se reconfigura). Un **layout** es el dibujo físico de un **chip propio**: transistores, compuertas y pistas de metal capa por capa, como se mandaría a una fundidora. El archivo de ese dibujo es el **GDSII** (`.gds`).

- **OpenLane 2** es un flujo de código abierto que convierte Verilog en GDSII automáticamente (Yosys, OpenROAD, Magic, KLayout, Netgen).
- **SKY130** es el kit de diseño abierto del proceso de 130 nm de SkyWater (biblioteca `sky130_fd_sc_hd`).

La rúbrica da hasta **0.2 puntos extra** por presentar el layout con este flujo y su evidencia.

## Qué hicimos

1. **Diseño:** el sistema completo (`estacionamiento_top.v` + `asignador_rr.v`), **sin cambiar una línea**, concatenado en `smartpark.v`.
2. **Entorno:** Google Colab con el gestor de paquetes Nix.
3. **Problema:** la celda *Get OpenLane* del cuaderno oficial falló porque Colab ya usa Python 3.13 e incompatibiliza las dependencias de PIP. **Solución:** ejecutar OpenLane directamente con `nix run`, que trae todas las herramientas en versiones compatibles y descarga el PDK.
4. **Ejecución:** el flujo se lanzó como proceso independiente (para que no lo detuvieran las interrupciones de Colab) y completó **74 pasos** en unos 2 minutos.
5. **Resultados:** se generaron las imágenes con KLayout y se empaquetaron GDSII, netlist, métricas y reportes.

Todo está en el cuaderno [`SmartPark_OpenLane_Colab.ipynb`](SmartPark_OpenLane_Colab.ipynb).

## Flujo

<p align="center"><img src="img/flujo_openlane.png" width="90%"></p>

| Etapa | Herramienta | Qué hace |
|---|---|---|
| Lint | Verilator | Revisa el Verilog: sin errores ni advertencias |
| Síntesis | Yosys | HDL → 551 celdas SKY130, 121 flip-flops |
| Floorplan y alimentación | OpenROAD | Área del chip, filas de celdas, malla VPWR/VGND |
| Colocación | OpenROAD | Coloca y legaliza las celdas |
| Árbol de reloj (CTS) | OpenROAD | Distribuye `CLOCK_50` con sesgo mínimo |
| Ruteo | OpenROAD (TritonRoute) | Traza el metal: 342 → 0 violaciones en 4 iteraciones |
| RCX y STA | OpenROAD | Extrae parásitos y analiza tiempos en 9 esquinas |
| GDSII | Magic y KLayout | Escribe el archivo de fabricación y los compara (XOR) |
| DRC | Magic y KLayout | Reglas de diseño de la fundidora |
| LVS | Netgen | Compara el layout contra la netlist |

## Configuración (`config.json`)

```json
{
 "DESIGN_NAME": "estacionamiento_top",
 "VERILOG_FILES": "dir::smartpark.v",
 "CLOCK_PORT": "CLOCK_50",
 "CLOCK_PERIOD": 20,
 "FP_CORE_UTIL": 40,
 "FP_PDN_VPITCH": 25, "FP_PDN_HPITCH": 25,
 "FP_PDN_VOFFSET": 5, "FP_PDN_HOFFSET": 5,
 "PRIMARY_GDSII_STREAMOUT_TOOL": "klayout"
}
```

- `CLOCK_PERIOD = 20` ns → **50 MHz**, igual que la DE10-Lite, para comparar con la FPGA.
- `FP_CORE_UTIL = 40` % → espacio para el ruteo.
- Malla de alimentación cada 25 µm porque el diseño es pequeño.

Comando: `nix run --accept-flake-config github:efabless/openlane2/version-2.1 -- config.json`

## Resultado

<p align="center">
  <img src="img/layout_completo.jpg" width="56%" alt="Layout completo">
  <img src="img/layout_zoom.jpg" width="40%" alt="Acercamiento">
</p>
<p align="center"><em>Izquierda: chip completo (140.92 × 151.64 µm) con los 52 pines en los bordes. Derecha: acercamiento a las filas de celdas, rieles de alimentación y pistas de metal.</em></p>

| Métrica | Resultado |
|---|---|
| Celdas tras síntesis / flip-flops | 551 / **121** (118 `dfrtp` + 3 `dfstp`) |
| Instancias finales | 936 (incluye 61 búferes de *hold*) |
| Área del chip / núcleo | 21 369 µm² (**0.021 mm²**) / 16 584 µm² |
| Utilización | 47.1 % |
| Cableado total | 14 321 µm |
| Holgura de *setup* (peor caso ss, 100 °C, 1.60 V) | **+11.54 ns** → f<sub>máx</sub> ≈ 118 MHz |
| Holgura de *hold* (peor caso) | +0.11 ns |
| Violaciones de *setup* / *hold* (9 esquinas) | **0 / 0** |
| DRC Magic / KLayout | **0 / 0** |
| LVS Netgen | **0 errores — "Circuits match uniquely"** |
| Antenas / XOR | 0 / 0 |
| Caída IR máxima | 52.7 µV |
| Potencia estimada (ff, −40 °C, 1.95 V) | ≈ 0.60 mW |
| Advertencias | 7 pines con *slew* excesivo, solo en la esquina lenta |

## Evidencia de la ejecución en Colab

<p align="center"><img src="img/colab_flujo_completo.jpg" width="49%"> <img src="img/colab_metricas.jpg" width="49%"></p>

## FPGA vs. ASIC con el mismo Verilog

| Aspecto | FPGA MAX 10 | ASIC SKY130 |
|---|---|---|
| Flip-flops | 123 (Quartus; 121 en Yosys) | 121 |
| Lógica | 220 elementos lógicos (Quartus) | 551 celdas estándar |
| Frecuencia | 50 MHz | 50 MHz con margen hasta ≈118 MHz |
| Área | ≈0.5 % de la FPGA | 0.021 mm² de silicio |
| Verificación | 28/28 pruebas + prototipo | DRC, LVS, antenas y STA limpios |

## Archivos

| Ruta | Contenido |
|---|---|
| `SmartPark_OpenLane_Colab.ipynb` | Cuaderno de Colab con todas las celdas |
| `config.json`, `smartpark.v` | Entrada del flujo |
| `scripts/render_y_empaquetado.py` | Imágenes con KLayout, métricas y ZIP |
| `resultados/estacionamiento_top.gds` | **Layout final (GDSII)** — se abre con KLayout |
| `resultados/final_estacionamiento_top.*` | Netlist final (`.nl.v`, `.pnl.v`), `.def` y `.sdc` |
| `resultados/metrics.json`, `metricas_resumen.json` | Todas las métricas / resumen |
| `resultados/flow.log` | Bitácora de los 74 pasos (termina en *Flow complete.*) |
| `resultados/reportes/` | 113 reportes: síntesis, STA, CTS, antenas, DRC, LVS, fabricabilidad |

## Cómo reproducir

1. Abre [`SmartPark_OpenLane_Colab.ipynb`](SmartPark_OpenLane_Colab.ipynb) en Google Colab (*Archivo → Subir cuaderno*).
2. Instala Nix: la forma probada es ejecutar la celda *Setup Nix* del [cuaderno oficial de OpenLane 2](https://colab.research.google.com/github/efabless/openlane2/blob/main/notebook.ipynb) y continuar ahí con nuestras celdas.
3. Ejecuta las celdas en orden. Para ver el GDSII en tu computadora, instala [KLayout](https://www.klayout.de/) y abre `resultados/estacionamiento_top.gds`.

## Limitaciones
No incluye anillo de pads ni protección electrostática y no se mandó a fabricar: demuestra que el diseño completa el flujo RTL→GDSII con una tecnología real. La potencia es una estimación con la actividad por defecto.
