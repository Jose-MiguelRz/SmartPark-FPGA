# ACTIVE-HDL - Simulacion funcional de 50 cajones / Round Robin
# Ejecutar desde la carpeta que contiene los archivos: do simular_activehdl.do
# Si Active-HDL GUI solicita un design/workspace, crear uno vacio primero.
alib work
set worklib work
alog asignador_rr_50.v display_7seg.v estacionamiento_50_top.v tb_estacionamiento_50.v
asim +access +r tb_estacionamiento_50
# Visualizacion de las entradas/salidas mas importantes
wave sim:/tb_estacionamiento_50/clk
wave sim:/tb_estacionamiento_50/reset_n
wave sim:/tb_estacionamiento_50/solicitar
wave sim:/tb_estacionamiento_50/valido
wave sim:/tb_estacionamiento_50/ocupado
wave sim:/tb_estacionamiento_50/libres
wave sim:/tb_estacionamiento_50/sin_lectura
wave sim:/tb_estacionamiento_50/destino
wave sim:/tb_estacionamiento_50/turno
wave sim:/tb_estacionamiento_50/HEX3
wave sim:/tb_estacionamiento_50/HEX2
wave sim:/tb_estacionamiento_50/HEX1
wave sim:/tb_estacionamiento_50/HEX0
run -all
