#!/usr/bin/env bash
# Ejecuta todas las simulaciones de SmartPark con Icarus Verilog.
# Uso (desde la carpeta simulacion/):  ./run_all.sh
# Requisito: Icarus Verilog >= 11 (iverilog y vvp en el PATH).
set -e
cd "$(dirname "$0")"
HDL=../quartus
SRC="$HDL/estacionamiento_top.v $HDL/asignador_rr.v"
TB=testbench
OUT=resultados
mkdir -p "$OUT" build

echo "== 1/7 tb_asignador_rr: algoritmo Round Robin (8 verificaciones) =="
iverilog -g2012 -s tb_asignador_rr -o build/rr.vvp $HDL/asignador_rr.v $TB/tb_asignador_rr.v
vvp build/rr.vvp | tee $OUT/tb_asignador_rr.log

echo "== 2/7 tb_estacionamiento: integracion (5 verificaciones) =="
iverilog -g2012 -s tb_estacionamiento -o build/full.vvp $SRC $TB/tb_estacionamiento.v
vvp build/full.vvp | tee $OUT/tb_estacionamiento.log

echo "== 3/7 tb_casos: casos C0-C8, robustez y barrido de umbral (15 verificaciones) =="
iverilog -g2012 -s tb_casos -o build/casos.vvp $SRC $TB/tb_casos.v
vvp build/casos.vvp | tee $OUT/casos.log | grep -E "RESULT|RESUMEN"

echo "== 4/7 tb_ondas: genera resultados/ondas.vcd =="
iverilog -g2012 -s tb_ondas -o build/ondas.vvp $SRC $TB/tb_ondas.v
(cd $OUT && vvp ../build/ondas.vvp > /dev/null)

echo "== 5/7 tb_latencia: 120 eventos con tiempos reales (~1 min) =="
iverilog -g2012 -s tb_latencia -o build/lat.vvp $SRC $TB/tb_latencia.v
vvp build/lat.vvp > $OUT/lat.log
echo "eventos registrados: $(grep -c '^LAT' $OUT/lat.log)"

echo "== 6/7 escalabilidad_N: asignador de N = 50 cajones (10 157 comprobaciones) =="
iverilog -g2012 -s tb_asignador_rr_n -o build/rrn.vvp escalabilidad_N/asignador_rr_n.v escalabilidad_N/tb_asignador_rr_n.v
vvp build/rrn.vvp | tee escalabilidad_N/rrn.log | grep -E "EQUIDAD|RESUMEN"

echo "== 7/7 simulacion_50_cajones: proyecto Active-HDL (17 pruebas) =="
A=../simulacion_50_cajones
iverilog -g2012 -s tb_estacionamiento_50 -o build/s50.vvp $A/asignador_rr_50.v $A/display_7seg.v $A/estacionamiento_50_top.v $A/tb_estacionamiento_50.v
(cd build && vvp s50.vvp) | grep -E "EXITO|ERROR"

echo
echo "Listo. Figuras:  python3 analisis/generar_figuras.py"
