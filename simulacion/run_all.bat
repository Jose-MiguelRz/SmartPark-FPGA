@echo off
REM Ejecuta las simulaciones principales de SmartPark en Windows con Icarus Verilog.
REM Uso: doble clic o, en una terminal dentro de la carpeta simulacion\:  run_all.bat
REM Requisito: Icarus Verilog para Windows (https://bleyer.org/icarus/) con iverilog y vvp en el PATH.
cd /d "%~dp0"
if not exist build mkdir build
if not exist resultados mkdir resultados
set HDL=..\quartus
set A=..\simulacion_50_cajones

echo == 1/6 tb_asignador_rr ==
iverilog -g2012 -s tb_asignador_rr -o build\rr.vvp %HDL%\asignador_rr.v testbench\tb_asignador_rr.v && vvp build\rr.vvp > resultados\tb_asignador_rr.log & type resultados\tb_asignador_rr.log

echo == 2/6 tb_estacionamiento ==
iverilog -g2012 -s tb_estacionamiento -o build\full.vvp %HDL%\estacionamiento_top.v %HDL%\asignador_rr.v testbench\tb_estacionamiento.v && vvp build\full.vvp > resultados\tb_estacionamiento.log & type resultados\tb_estacionamiento.log

echo == 3/6 tb_casos ==
iverilog -g2012 -s tb_casos -o build\casos.vvp %HDL%\estacionamiento_top.v %HDL%\asignador_rr.v testbench\tb_casos.v && vvp build\casos.vvp > resultados\casos.log & findstr "RESULT RESUMEN" resultados\casos.log

echo == 4/6 tb_latencia (aprox. 1 min) ==
iverilog -g2012 -s tb_latencia -o build\lat.vvp %HDL%\estacionamiento_top.v %HDL%\asignador_rr.v testbench\tb_latencia.v && vvp build\lat.vvp > resultados\lat.log & echo lat.log generado

echo == 5/6 escalabilidad N = 50 ==
iverilog -g2012 -s tb_asignador_rr_n -o build\rrn.vvp escalabilidad_N\asignador_rr_n.v escalabilidad_N\tb_asignador_rr_n.v && vvp build\rrn.vvp > escalabilidad_N\rrn.log & findstr "EQUIDAD RESUMEN" escalabilidad_N\rrn.log

echo == 6/6 simulacion de 50 cajones (Active-HDL) ==
iverilog -g2012 -s tb_estacionamiento_50 -o build\s50.vvp %A%\asignador_rr_50.v %A%\display_7seg.v %A%\estacionamiento_50_top.v %A%\tb_estacionamiento_50.v && vvp build\s50.vvp | findstr "EXITO ERROR"

echo.
echo Listo.
pause
