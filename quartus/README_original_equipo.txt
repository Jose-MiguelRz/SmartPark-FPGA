ESTACIONAMIENTO INTELIGENTE FPGA DE10-LITE - 2 CAJONES + ROUND ROBIN
==================================================================

ENTRADAS DE CONTROL (YA EN LA TARJETA)
SW0 = 0: buscar primero cajon 1
SW0 = 1: buscar primero cajon 2
KEY1: presionar y soltar para alternar prioridad Round Robin.
Si ambos cajones estan libres, el destino cambia entre 1 y 2 al pulsar KEY1.
Si el cajon preferido no esta confirmado libre (ocupado o lectura invalida),
se selecciona el otro SI ESTA CONFIRMADO LIBRE.
Nunca se envia a un cajon cuyo sensor no responde.

DISPLAY Y LEDS
LOS CUATRO DISPLAYS (de izquierda a derecha en la placa):
HEX3 = estado cajon 1: F=libre, 0=ocupado, -=sensor sin lectura.
HEX2 = estado cajon 2: F=libre, 0=ocupado, -=sensor sin lectura.
HEX1 = cantidad de cajones libres confirmados: 0, 1, 2.
HEX0 = destino recomendado: 1, 2, -=ninguno disponible.
Ejemplo: 0 F 1 2 -> cajon 1 ocupado, cajon 2 libre, un libre, ir a 2.
Ejemplo: F F 2 1 -> ambos libres, recomendar cajon 1.
Los displays HEX4/HEX5 no se usan y pueden quedar en su estado electrico
por defecto; NO forman parte de la interfaz del proyecto.
LEDs rojos externos: ocupado. Verdes externos: libre confirmado.
LEDR6 = hay al menos un sensor sin lectura valida.
LEDR7 = no existe lugar confirmado libre.

CONEXIONES (IGUALES QUE EN EL PROYECTO QUE YA FUNCIONO)
FPGA JP1 pin 1 -> TRIG sensor 1
FPGA JP1 pin 2 <- ECHO sensor 1 a traves de divisor 1k serie, 2k a GND
FPGA JP1 pin 3 -> TRIG sensor 2
FPGA JP1 pin 4 <- ECHO sensor 2 a traves de divisor 1k serie, 2k a GND
FPGA JP1 pin 9  -> 330 ohm -> anodo LED rojo 1; catodo a GND
FPGA JP1 pin 10 -> 330 ohm -> anodo LED rojo 2; catodo a GND
FPGA JP1 pin 15 -> 330 ohm -> anodo LED verde 1; catodo a GND
FPGA JP1 pin 16 -> 330 ohm -> anodo LED verde 2; catodo a GND
FPGA JP1 pin 11 -> +5V a VCC de ambos HC-SR04 (verificar capacidad de corriente)
FPGA JP1 pin 12 -> GND comun de sensores, divisores y LEDS

SEGURIDAD ELECTRICA
No conectar ECHO 5V directo a FPGA. Verificar con multimetro voltajes
compatibles con entradas de 3.3V de la DE10-Lite.
Si alimentas con fuente externa, NO unir las dos salidas de +5V.
Usar GND comun entre fuente, FPGA y sensores.

ARCHIVOS
estacionamiento_top.v: deteccion de dos HC-SR04 y cuatro HEX (HEX0-HEX3)
asignador_rr.v: arbitraje circular con SW0 y KEY1 (antirrebote)
estacionamiento.qsf: pines, mismo JP1 y agregados SW0, KEY1
estacionamiento.sdc: reloj 50MHz
estacionamiento.qpf: Quartus
 tb_estacionamiento.v: prueba de integracion
 tb_asignador_rr.v: prueba del algoritmo RR

SIMULACION SI ESTA INSTALADO IVERILOG
iverilog -g2012 -s tb_asignador_rr -o rr.vvp asignador_rr.v tb_asignador_rr.v
vvp rr.vvp
iverilog -g2012 -s tb_estacionamiento -o full.vvp estacionamiento_top.v asignador_rr.v tb_estacionamiento.v
vvp full.vvp

QUARTUS
Abrir estacionamiento.qpf, compilar, cargar output_files/estacionamiento.sof.
La programacion .sof es volatil, se pierde al retirar energia.

LIMITACION
Round Robin alterna la prioridad de recomendacion, no detecta un fallo fisico
por si mismo. Si un sensor falla se marca invalido tras timeout y se excluye.
Con solo 2 cajones, si ambos ocupados/invalidos no hay redireccion posible.
Un lugar libre puede ocuparse despues de la medicion; no constituye reserva.

Se agregaron pines de HEX2 y HEX3 segun tabla oficial de DE10-Lite.
Sin cambios en el cableado JP1, sensores o LEDs.

CORRECCION FITTER 169026 (17 nov 2026): se quitaron las cuatro asignaciones
IO_STANDARD 3.3-V LVTTL de HEX0..HEX3. Los displays integrados
comparten banco VCCIO 2.5 V con LEDR. No se modifica cableado.
Esta correccion aun debe compilarse en la DE10-Lite del laboratorio.
