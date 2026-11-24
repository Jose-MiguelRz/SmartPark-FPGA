# `docs/` — Documentación

| Archivo / carpeta | Contenido |
|---|---|
| [`reporte_final_smartpark.pdf`](reporte_final_smartpark.pdf) | **Reporte final** (51 páginas): problemática, estado del arte, metodología, cálculos, diagramas de estados, casos de estudio, resultados, escalabilidad, análisis comparativo, patentes, punto extra y conclusiones |
| [`ABET_propuesta_original.pdf`](ABET_propuesta_original.pdf) | Propuesta CACEI–ABET del equipo (octubre 2026), hecha antes del proyecto final |
| `latex/` | Fuente LaTeX del reporte (`reporte_final_smartpark.tex`, `diagramas.tex` y `figuras/`). Se compila en Overleaf con pdfLaTeX dos veces |
| `img/diagramas/` | Diagramas de arquitectura, esquemático, máquinas de estados (FSM 1–4), red propuesta y flujo OpenLane |
| `img/prototipo/` | Fotografías del montaje y de los casos C2, C3 y C4 |
| `img/resultados/` | Formas de onda, latencia y escalamiento de recursos |
| `img/simulacion_50/` | Capturas de la simulación de 50 cajones en Active-HDL |
| `img/openlane/` | Layout del chip y capturas de Colab |
| `img/quartus/` | Resumen de compilación de Quartus y diagrama RTL (RTL Viewer) en PDF vectorial y PNG |

## Diagramas

| | |
|---|---|
| <img src="img/diagramas/arquitectura_rtl.png" width="100%"><br>Arquitectura RTL | <img src="img/diagramas/esquematico_canal.png" width="100%"><br>Esquemático de un canal |
| <img src="img/diagramas/fsm1_adquisicion.png" width="100%"><br>FSM 1: adquisición | <img src="img/diagramas/fsm2_clasificacion.png" width="100%"><br>FSM 2: clasificación y validez |
| <img src="img/diagramas/fsm3a_antirrebote.png" width="100%"><br>FSM 3a: antirrebote | <img src="img/diagramas/fsm3b_round_robin.png" width="100%"><br>FSM 3b: Round Robin |
| <img src="img/diagramas/fsm4_enlace_futuro.png" width="100%"><br>FSM 4: enlace (trabajo futuro) | <img src="img/diagramas/red_nodos_propuesta.png" width="100%"><br>Red de nodos propuesta |

## Nota sobre la foto del caso C2
`img/prototipo/caso_C2_foto_previa.jpg` muestra `0F02`, pero el código final produce `0F12` (HEX1 debe valer 1). La foto se tomó con una versión anterior del programa; el reporte lo explica en la sección 6.6.
