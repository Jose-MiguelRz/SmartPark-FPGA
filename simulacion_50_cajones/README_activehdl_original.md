# Estacionamiento de 50 cajones - Active-HDL

Proyecto de simulacion RTL. NO necesita FPGA fisica, ni QSF ni archivos de pines.

## Como abrir y ejecutar

1. Descomprime el ZIP en una carpeta de Windows (por ejemplo, `C:\Simulacion50`).
2. Abre **Aldec Active-HDL**.
3. Si la GUI pide un workspace/design, crea uno vacio: **File > New > Workspace**, luego **New Design** (Verilog, nombre `Estacionamiento50`).
4. En la consola de Active-HDL, entra a la carpeta descomprimida. Ejemplo: `cd C:/Simulacion50`.
5. Ejecuta **`do simular_activehdl.do`**.
6. Abre **Waveform** si no aparecio. Revisa la consola para las verificaciones `OK` y el resumen final `EXITO`.

Si el comando `wave` no funciona en tu version o no abre el visor, usa **`do simular_solo_consola.do`** despues de reiniciar la sesion, y agrega las señales manualmente desde el arbol **Structure** al **Waveform**. El script de consola verifica exactamente los mismos casos.

**Importante:** No abras el archivo `.vwf` de Quartus en Active-HDL. Este programa utiliza el testbench Verilog `tb_estacionamiento_50.v`.

## Senales

Entradas (generadas por el testbench): `clk`, `reset_n`, `solicitar`, `valido[49:0]`, `ocupado[49:0]`.
Salidas: `destino[5:0]` (1..50, 0 = sin lugar), `turno[5:0]`, `libres[5:0]`, `sin_lectura[5:0]`, `HEX3..HEX0`.

- Un bit `ocupado[i] = 1` marca como ocupado al cajon `i+1`.
- Un bit `valido[i] = 0` simula el fallo o ausencia de lectura del sensor de ese cajon.
- El algoritmo solo recomienda cajones con `valido[i] && !ocupado[i]`.
- Al recibir una solicitud, la prioridad Round Robin avanza al cajon posterior al asignado.
- Los displays HEX3, HEX2 representan los dos digitos del total de libres y HEX1, HEX0 el destino recomendado.

## Casos cubiertos

50 libres, primeras solicitudes sucesivas, cajones 3-5 ocupados, fallo del cajon 7, solo 50 libre, vuelta circular a 1, sin disponibilidad, todos los sensores invalidos, 25 cajones alternados.

**Limitacion:** Los estados son virtuales; no se simula el tiempo de vuelo real de los sensores HC-SR04. Esto prueba la logica del asignador, no 50 sensores fisicos.

**Validacion:** El paquete se ha preparado para el lenguaje de comandos de Active-HDL (`alib`, `set worklib`, `alog`, `asim`, `wave`, `run -all`) pero aun no se ha ejecutado en una instalacion real de Active-HDL.
