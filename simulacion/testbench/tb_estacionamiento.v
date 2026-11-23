`timescale 1us/1ns
module tb_estacionamiento;
    reg CLOCK_50=0;
    always #0.5 CLOCK_50=~CLOCK_50; // 1 MHz para simulacion rapida.
    reg RESET_N=0;
    reg SW0=0;
    reg KEY1_N=1;
    reg [1:0] ECHO=0;
    wire [1:0] TRIG,LED_ROJO,LED_VERDE;
    wire [9:0] LEDR;
    wire [6:0] HEX0,HEX1,HEX2,HEX3;
    reg [1:0] conectado=2'b11;
    integer distancia_cm[0:1];

    estacionamiento_top #(
        .CLK_HZ(1000000),.UMBRAL_CM(15),.TIMEOUT_US(4000),
        .PAUSA_US(500),.DEBOUNCE_CYCLES(3)
    ) dut (
        .CLOCK_50(CLOCK_50),.RESET_N(RESET_N),.SW0(SW0),.KEY1_N(KEY1_N),
        .ECHO(ECHO),.TRIG(TRIG),.LED_ROJO(LED_ROJO),.LED_VERDE(LED_VERDE),
        .LEDR(LEDR),.HEX0(HEX0),.HEX1(HEX1),.HEX2(HEX2),.HEX3(HEX3)
    );

    genvar i;
    generate for(i=0;i<2;i=i+1) begin: SENSOR
        always @(posedge TRIG[i]) begin
            if(conectado[i]) begin
                #200 ECHO[i]=1;
                #(distancia_cm[i]*58) ECHO[i]=0;
            end
        end
    end endgenerate

    task verificar;
        input [1:0] rojo,verde;
        input [6:0] destino,libres,estado2,estado1;
        begin
            #2;
            if(LED_ROJO !== rojo || LED_VERDE !== verde ||
               HEX0 !== destino || HEX1 !== libres ||
               HEX2 !== estado2 || HEX3 !== estado1) begin
                $display("FAIL rojo=%b verde=%b HEX3=%b HEX2=%b HEX1=%b HEX0=%b",LED_ROJO,LED_VERDE,HEX3,HEX2,HEX1,HEX0);
                $fatal(1,"Fallo de integracion");
            end
            $display("PASS rojo=%b verde=%b HEX3=%b HEX2=%b HEX1=%b HEX0=%b",rojo,verde,HEX3,HEX2,HEX1,HEX0);
        end
    endtask

    initial begin
        distancia_cm[0]=8; // ocupado
        distancia_cm[1]=25; // libre
        #5 RESET_N=1;
        #12000; verificar(2'b01,2'b10,7'b0100100,7'b1111001,7'b0001110,7'b1000000); // Cajon1 ocupado, cajon2 libre
        distancia_cm[0]=30; // cambia de ocupado a libre
        #16000; verificar(2'b00,2'b11,7'b1111001,7'b0100100,7'b0001110,7'b0001110); // Ambos libres
        KEY1_N=0; #20 KEY1_N=1; #40;
        verificar(2'b00,2'b11,7'b0100100,7'b0100100,7'b0001110,7'b0001110); // RR a 2
        conectado[1]=0;
        #16000; verificar(2'b00,2'b01,7'b1111001,7'b1111001,7'b0111111,7'b0001110); // Sensor2 falla, cajon1 libre
        distancia_cm[0]=8;
        #16000; verificar(2'b01,2'b00,7'b0111111,7'b1000000,7'b0111111,7'b1000000); // Sin destino seguro
        $display("TODAS LAS PRUEBAS COMPLETADAS");
        $finish;
    end
    initial begin #120000; $fatal(1,"Timeout testbench"); end
endmodule
