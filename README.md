# SmartPark — Estacionamiento inteligente basado en FPGA

**Detección ultrasónica, estado de validez y redirección Round Robin implementados en hardware digital (Verilog) sobre una Terasic DE10-Lite (Intel MAX 10).**

Proyecto final de **LRT3032-3 Sistemas Embebidos** — Universidad de las Américas Puebla (UDLAP), otoño 2026.

| Integrantes | Profesor |
|---|---|
| Miguel Ángel García Arrieta (181266) · José Miguel Ruiz Márquez (180200) | Dr. Gerardo Ulises Díaz Arango |

📄 **Reporte final completo:** [`docs/reporte_final_smartpark.pdf`](docs/reporte_final_smartpark.pdf)

<p align="center">
  <img src="docs/img/prototipo/montaje_general.jpg" width="62%" alt="Prototipo SmartPark: DE10-Lite, dos HC-SR04 y LEDs">
</p>

---

## Contenido

1. [¿Qué problema resuelve?](#1-qué-problema-resuelve)
2. [¿Qué hace el sistema?](#2-qué-hace-el-sistema)
3. [Resultados en una tabla](#3-resultados-en-una-tabla)
4. [Estructura del repositorio](#4-estructura-del-repositorio)
5. [Hardware y conexiones](#5-hardware-y-conexiones)
6. [Arquitectura en la FPGA](#6-arquitectura-en-la-fpga)
7. [Máquinas de estados](#7-máquinas-de-estados)
8. [Cómo usarlo en la tarjeta](#8-cómo-usarlo-en-la-tarjeta)
9. [Simulación y verificación](#9-simulación-y-verificación)
10. [Escalabilidad a 50 cajones](#10-escalabilidad-a-50-cajones)
11. [Punto extra: layout del chip con OpenLane y SKY130](#11-punto-extra-layout-del-chip-con-openlane-y-sky130)
12. [Limitaciones y trabajo futuro](#12-limitaciones-y-trabajo-futuro)

---

## 1. ¿Qué problema resuelve?

En estacionamientos de universidades, hospitales y plazas, el conductor no sabe qué zona tiene lugares y recorre la instalación a ciegas: pierde tiempo, gasta combustible y congestiona los accesos. Los estudios de Shoup reportan en promedio **8.1 minutos** de búsqueda y que cerca del **30 %** del tráfico en zonas congestionadas busca dónde estacionarse.

Hay un segundo problema menos visible: **anunciar como libre un lugar cuyo sensor falló es peor que no anunciar nada**. SmartPark separa explícitamente tres condiciones por cajón —**libre**, **ocupado** y **desconocido**— y **nunca recomienda un cajón sin una lectura válida**.

## 2. ¿Qué hace el sistema?

Un nodo de dos cajones, controlado **100 % por la FPGA** (sin microcontrolador):

- Dispara los sensores ultrasónicos HC-SR04 por turnos y mide el eco con resolución de **20 ns**.
- Clasifica cada cajón con un umbral de **15 cm** y un **filtro de dos lecturas** que ignora lecturas espurias.
- Si un sensor no responde en 30 ms, marca el cajón como **desconocido** y lo excluye (*fallo seguro*).
- Recomienda un destino con **prioridad circular (Round Robin)**: si el cajón preferido no está confirmado como libre, redirige al otro; si no hay ninguno, muestra "sin destino".
- Muestra el estado en **LEDs rojo/verde** y en **cuatro displays de 7 segmentos**.

| Display | Significado | Valores |
|---|---|---|
| HEX3 | Cajón 1 | `F` libre · `0` ocupado · `-` sin lectura |
| HEX2 | Cajón 2 | `F` libre · `0` ocupado · `-` sin lectura |
| HEX1 | Lugares libres confirmados | `0`, `1`, `2` |
| HEX0 | Destino recomendado | `1`, `2` · `-` ninguno |

Ejemplo: **`0F12`** = cajón 1 ocupado, cajón 2 libre, 1 lugar disponible → ir al cajón **2**.

<p align="center">
  <img src="docs/img/prototipo/caso_C3_F011.jpg" width="32%" alt="Caso C3: F011">
  <img src="docs/img/prototipo/caso_C4_sin_destino.jpg" width="32%" alt="Caso C4: 000-">
</p>
<p align="center"><em>Prototipo funcionando. Izquierda: <code>F011</code> (cajón 2 ocupado → ir al 1). Derecha: <code>000-</code> (ambos ocupados, sin destino).</em></p>

## 3. Resultados en una tabla

| Qué se verificó | Resultado |
|---|---|
| Verificaciones funcionales automatizadas (casos C0–C8, fallas, rebotes, lectura espuria) | **28 / 28 aprobadas** |
| Umbral de ocupación | Conmuta exactamente en **870 µs = 15.0 cm** |
| Latencia de cambio libre ↔ ocupado (120 eventos, tiempos reales) | **137–265 ms** (mediana 212 ms), igual al modelo teórico |
| Tiempo para excluir un sensor desconectado | **34–158 ms** |
| Recursos en la MAX 10 (Quartus) | **220 elementos lógicos (0.44 %), 123 registros, 50 pines, 0 bits de memoria** |
| Simulación de 50 cajones (Active-HDL, reproducida en Icarus) | **17 / 17 pruebas** |
| Asignador paramétrico con N = 50 | **10 157 / 10 157 comprobaciones**, equidad perfecta |
| Layout ASIC en SKY130 (OpenLane 2) | **0.021 mm², DRC 0, LVS 0, sin violaciones de tiempo a 50 MHz** |

## 4. Estructura del repositorio

```
SmartPark-FPGA/
├── quartus/                    Proyecto de Quartus listo para compilar y cargar en la DE10-Lite
│   ├── estacionamiento_top.v       Módulo principal: FSM de sensores, validez, LEDs y displays
│   ├── asignador_rr.v              Round Robin con antirrebote de KEY1
│   ├── estacionamiento.qpf/.qsf    Proyecto y asignación de pines (MAX 10 10M50DAF484C7G)
│   └── estacionamiento.sdc         Restricción del reloj de 50 MHz
├── simulacion/                 Verificación con Icarus Verilog
│   ├── testbench/                  6 bancos de prueba
│   ├── resultados/                 Bitácoras (.log) de cada prueba
│   ├── escalabilidad_N/            Asignador de N cajones y su prueba con N = 50
│   ├── variante_contadores/        Experimento: contadores de ancho mínimo (−28 % registros)
│   ├── analisis/                   Script que genera las gráficas
│   └── run_all.sh / run_all.bat    Corre todas las pruebas (Linux/macOS y Windows)
├── simulacion_50_cajones/      Proyecto de 50 cajones en Aldec Active-HDL (solo simulación)
├── openlane_sky130/            Punto extra: layout del chip con OpenLane 2 + SKY130
│   ├── SmartPark_OpenLane_Colab.ipynb   Cuaderno de Google Colab que se ejecutó
│   ├── config.json, smartpark.v         Entrada del flujo
│   └── resultados/                      GDSII, netlist final, métricas y 113 reportes
└── docs/
    ├── reporte_final_smartpark.pdf      Reporte final (49 páginas)
    ├── ABET_propuesta_original.pdf      Propuesta CACEI–ABET previa
    ├── img/                             Diagramas, fotos y gráficas usadas en los README
    └── latex/                           Fuente LaTeX del reporte (Overleaf)
```

Cada carpeta tiene su propio `README.md` con la explicación detallada.

## 5. Hardware y conexiones

| Componente | Cantidad | Función |
|---|---|---|
| Terasic DE10-Lite (Intel MAX 10, 10M50DAF484C7G) | 1 | Control, procesamiento y visualización |
| Sensor ultrasónico HC-SR04 | 2 | Detección de presencia por distancia |
| LED rojo / LED verde | 2 / 2 | Ocupado / libre |
| Resistencias de 330 Ω | 4 | Limitar corriente de los LEDs (≈3–4 mA) |
| Resistencias de 1 kΩ y 2 kΩ | 2 + 2 | Divisor de ECHO: 5 V → 3.33 V |

| Señal | Pin JP1 | Nota |
|---|---|---|
| TRIG 1 / ECHO 1 | 1 / 2 | ECHO por divisor 1 kΩ (serie) – 2 kΩ (a GND) |
| TRIG 2 / ECHO 2 | 3 / 4 | Divisor independiente |
| LED rojo 1 / rojo 2 | 9 / 10 | 330 Ω al ánodo, cátodo a GND |
| LED verde 1 / verde 2 | 15 / 16 | 330 Ω al ánodo, cátodo a GND |
| +5 V / GND | 11 / 12 | Alimentación de sensores y tierra común |

<p align="center"><img src="docs/img/diagramas/esquematico_canal.png" width="85%" alt="Esquemático de un canal"></p>

> ⚠️ **Nunca conectes ECHO (5 V) directo a la FPGA**: los GPIO de la DE10-Lite son de 3.3 V. Usa siempre el divisor y una tierra común.

## 6. Arquitectura en la FPGA

<p align="center"><img src="docs/img/diagramas/arquitectura_rtl.png" width="95%" alt="Arquitectura RTL"></p>

Toda la lógica de procesamiento corre dentro de la FPGA. Los sensores solo emiten y reciben ultrasonido; los LEDs y resistencias son pasivos.

| Función | Dónde se ejecuta |
|---|---|
| Pulso TRIG de 12 µs (600 ciclos de 50 MHz) | FPGA — FSM 1 |
| Medición del ancho de ECHO (20 ns por cuenta) | FPGA — FSM 1 |
| Sincronización de entradas asíncronas (2 flip-flops) | FPGA |
| Clasificación libre/ocupado con filtro de 2 lecturas | FPGA — FSM 2 |
| Detección de falla por timeout y estado de validez | FPGA — FSM 1 y 2 |
| Arbitraje Round Robin y redirección | FPGA — FSM 3b |
| Antirrebote de KEY1 (10 ms) | FPGA — FSM 3a |
| Conteo de libres y decodificación de displays | FPGA — lógica combinacional |

**Cálculos clave:**
- Umbral: 15 cm × 58 µs/cm × 50 ciclos/µs = **43 500 ciclos**. La FPGA solo compara enteros; no divide.
- Pausa entre disparos de **65 ms** (> 60 ms que recomienda el fabricante), así cada sensor se revisa cada **133.3 ms**.
- Un cambio necesita dos lecturas iguales, por lo que la latencia queda entre 133 y 267 ms (≈200 ms en promedio).

## 7. Máquinas de estados

**FSM 1 — Adquisición ultrasónica.** Dispara un sensor por turno, mide el eco y detecta la falta de eco (timeout de 30 ms).

<p align="center"><img src="docs/img/diagramas/fsm1_adquisicion.png" width="90%" alt="FSM 1"></p>

**FSM 2 — Clasificación y validez por cajón.** Un cambio de estado requiere dos lecturas concordantes (estados `_PEND`). Un timeout desde cualquier estado válido lleva a `DESCONOCIDO`, que nunca se recomienda.

<p align="center"><img src="docs/img/diagramas/fsm2_clasificacion.png" width="85%" alt="FSM 2"></p>

**FSM 3a — Antirrebote de KEY1** y **FSM 3b — Prioridad Round Robin.** Cada pulsación validada (estable 10 ms) invierte la prioridad; `SW0` fija la prioridad base.

<p align="center">
  <img src="docs/img/diagramas/fsm3a_antirrebote.png" width="55%" alt="FSM 3a">
</p>
<p align="center">
  <img src="docs/img/diagramas/fsm3b_round_robin.png" width="70%" alt="FSM 3b">
</p>

| `libres[1:0]` | Prioridad cajón 1 | Prioridad cajón 2 | Significado |
|---|---|---|---|
| 11 | 1 | 2 | Ambos libres: decide la prioridad |
| 01 | 1 | 1 | Solo el 1 confirmado: redirige al 1 |
| 10 | 2 | 2 | Solo el 2 confirmado: redirige al 2 |
| 00 | – | – | Ninguno confirmado: sin destino |

## 8. Cómo usarlo en la tarjeta

1. Instala **Intel Quartus Prime Lite 21.1** (o compatible) con soporte para MAX 10.
2. Abre `quartus/estacionamiento.qpf` y verifica el dispositivo **10M50DAF484C7G**.
3. *Processing → Start Compilation*.
4. Arma el circuito según la [tabla de conexiones](#5-hardware-y-conexiones).
5. *Tools → Programmer* → carga `output_files/estacionamiento.sof` por USB-Blaster.
6. Opera:
   - **SW0** = 0: empieza por el cajón 1; **SW0** = 1: empieza por el cajón 2.
   - **KEY1**: alterna la prioridad cuando ambos cajones están libres.
   - **KEY0**: reinicio.
   - **LEDR6** se enciende si algún sensor no responde; **LEDR7** si no hay destino.

> Los displays HEX0–HEX3 **no** deben tener el estándar `3.3-V LVTTL` en el `.qsf` (comparten banco de 2.5 V con LEDR; asignarlo provoca el error 169026 del fitter). El `.qsf` incluido ya está corregido.

## 9. Simulación y verificación

Requisito: [Icarus Verilog](https://steveicarus.github.io/iverilog/) (en Windows: <https://bleyer.org/icarus/>).

```bash
cd simulacion
./run_all.sh                      # Linux / macOS  (en Windows: run_all.bat)
python3 analisis/generar_figuras.py   # opcional, requiere matplotlib
```

| Banco de prueba | Qué verifica | Resultado |
|---|---|---|
| `tb_asignador_rr.v` | Tabla de verdad del Round Robin, KEY1 y SW0 | 8/8 |
| `tb_estacionamiento.v` | Integración completa | 5/5 |
| `tb_casos.v` | Casos C0–C8, lectura espuria, rebotes y barrido del umbral | 15/15 |
| `tb_latencia.v` | 120 eventos con los tiempos reales (65 ms, 30 ms) | Dentro del modelo |
| `tb_ondas.v` | Genera `ondas.vcd` para ver las señales internas | — |
| `tb_lat50.v` | Verificación cruzada con reloj real de 50 MHz | Igual al reloj escalado |

<p align="center"><img src="docs/img/resultados/formas_onda.png" width="90%" alt="Formas de onda"></p>
<p align="center"><em>El objeto llega al cajón 1: la primera lectura cercana activa <code>candidato_valido</code>, la segunda confirma <code>ocupado</code> y el destino cambia de 1 a 2. Al desconectar ECHO 2, <code>valido[1]</code> cae y el destino pasa a "—".</em></p>

<p align="center"><img src="docs/img/resultados/latencia.png" width="80%" alt="Latencia"></p>
<p align="center"><em>Latencia simulada con los tiempos reales del diseño. Todos los eventos quedan dentro de los límites teóricos [T<sub>ch</sub>, 2T<sub>ch</sub>].</em></p>

## 10. Escalabilidad a 50 cajones

El montaje físico tiene dos sensores. A petición del profesor se demostró en **simulación** que la lógica escala a **50 cajones**:

- **Proyecto en Aldec Active-HDL** ([`simulacion_50_cajones/`](simulacion_50_cajones/)): vectores de 50 bits, conteo de libres y de sensores sin lectura, destino de dos dígitos en HEX1–HEX0. **17/17 pruebas** (rotación, cajones ocupados, sensor fallando, extremos 1 y 50, estacionamiento lleno). Reproducido idéntico con Icarus Verilog.
- **Asignador paramétrico de N cajones** ([`simulacion/escalabilidad_N/`](simulacion/escalabilidad_N/)): verificado con N = 50 contra un modelo de referencia en **10 157 comprobaciones**; en 100 solicitudes cada cajón recibió exactamente 2 turnos.

<p align="center"><img src="docs/img/simulacion_50/sim50_ondas_a.png" width="49%" alt="50 cajones, parte 1"> <img src="docs/img/simulacion_50/sim50_ondas_b.png" width="49%" alt="50 cajones, parte 2"></p>

<p align="center"><img src="docs/img/resultados/escala_recursos.png" width="65%" alt="Recursos vs N"></p>
<p align="center"><em>El costo crece casi linealmente (≈11 celdas por cajón): 50 cajones ocupan ≈1 % de la FPGA.</em></p>

## 11. Punto extra: layout del chip con OpenLane y SKY130

El **mismo Verilog**, sin cambios, se convirtió en un **layout de circuito integrado** (GDSII) con **OpenLane 2** y el PDK abierto **SkyWater SKY130**, ejecutado en Google Colab. Detalle completo en [`openlane_sky130/`](openlane_sky130/).

<p align="center"><img src="docs/img/diagramas/flujo_openlane.png" width="85%" alt="Flujo OpenLane"></p>

<p align="center">
  <img src="docs/img/openlane/layout_completo.jpg" width="55%" alt="Layout completo">
  <img src="docs/img/openlane/layout_zoom.jpg" width="40%" alt="Acercamiento del layout">
</p>

| Métrica | Resultado |
|---|---|
| Tamaño del chip | 140.92 × 151.64 µm = **0.021 mm²** |
| Celdas / flip-flops | 936 instancias / **121 flip-flops** (los mismos del código; Quartus reporta 123 por codificar la FSM en one-hot) |
| Tiempos a 50 MHz | Holgura de +11.54 ns en el peor caso (≈118 MHz máx.), **0 violaciones en 9 esquinas** |
| DRC (Magic y KLayout) | **0 / 0** |
| LVS (Netgen) | **0 errores — "Circuits match uniquely"** |
| Antenas / XOR | 0 / 0 |

## 12. Limitaciones y trabajo futuro

- Las latencias y los casos de falla están verificados en **simulación**; falta una campaña de mediciones instrumentadas en el prototipo (multímetro, analizador lógico, video).
- La foto del caso C2 se tomó con una versión anterior del programa (muestra `0F02`; el código actual produce `0F12`).
- La escalabilidad a 50 cajones es **lógica**: 50 sensores reales requieren disparos por grupos y varios nodos.
- Trabajo futuro: enlace UART entre dos FPGA, caducidad de datos (TTL), autenticación AES-CMAC, reservas sin conflicto y un piloto real.

---

**Herramientas:** Intel Quartus Prime Lite 21.1 · Icarus Verilog 12.0 · Yosys 0.33 · Aldec Active-HDL 12 · OpenLane 2 + SKY130 · Python 3 (matplotlib) · LaTeX.
