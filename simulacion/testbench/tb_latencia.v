`timescale 1us/1ns
// Medicion por simulacion de la latencia extremo a extremo de SmartPark
// con los parametros temporales REALES del diseno (TRIG 12 us, timeout 30 ms,
// pausa 65 ms). El reloj se escala a 1 MHz: todos los tiempos del HDL se
// expresan en us, de modo que las latencias en ms son equivalentes a 50 MHz
// (error de cuantizacion <= 1 us).
module tb_latencia;
    reg CLOCK_50 = 0;
    always #0.5 CLOCK_50 = ~CLOCK_50;
    reg RESET_N = 0, SW0 = 0, KEY1_N = 1;
    reg [1:0] ECHO = 0;
    wire [1:0] TRIG, LED_ROJO, LED_VERDE;
    wire [9:0] LEDR;
    wire [6:0] HEX0, HEX1, HEX2, HEX3;
    reg [1:0] conectado = 2'b11;
    integer ancho_us [0:1];

    estacionamiento_top #(
        .CLK_HZ(1000000), .UMBRAL_CM(15), .TIMEOUT_US(30000),
        .PAUSA_US(65000), .DEBOUNCE_CYCLES(10000)
    ) dut (
        .CLOCK_50(CLOCK_50), .RESET_N(RESET_N), .SW0(SW0), .KEY1_N(KEY1_N),
        .ECHO(ECHO), .TRIG(TRIG), .LED_ROJO(LED_ROJO), .LED_VERDE(LED_VERDE),
        .LEDR(LEDR), .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3)
    );

    genvar i;
    generate for (i = 0; i < 2; i = i + 1) begin : SENSOR
        always @(posedge TRIG[i]) if (conectado[i]) begin
            #200 ECHO[i] = 1'b1;
            #(ancho_us[i]) ECHO[i] = 1'b0;
        end
    end endgenerate

    // Periodo de revisita del canal 1 (entre flancos de TRIG[0]).
    realtime t_trig_prev = 0;
    always @(posedge TRIG[0]) begin
        if (t_trig_prev > 0) $display("PERIODO,%0.3f", ($realtime - t_trig_prev)/1000.0);
        t_trig_prev = $realtime;
    end

    realtime t0;
    integer n, espera, seed;
    initial begin
        seed = 20261119;
        ancho_us[0] = 25*58; ancho_us[1] = 25*58;
        #5 RESET_N = 1;
        wait (dut.valido == 2'b11); #400000;

        for (n = 0; n < 40; n = n + 1) begin
            // Libre -> ocupado en un instante aleatorio respecto al ciclo.
            espera = $urandom(seed) % 140000; #(espera);
            t0 = $realtime; ancho_us[0] = 8*58;
            wait (dut.ocupado[0] == 1'b1);
            $display("LAT,LIBRE_A_OCUPADO,%0d,%0.3f", n, ($realtime - t0)/1000.0);
            // Ocupado -> libre.
            espera = $urandom(seed) % 140000; #(espera);
            t0 = $realtime; ancho_us[0] = 25*58;
            wait (dut.ocupado[0] == 1'b0);
            $display("LAT,OCUPADO_A_LIBRE,%0d,%0.3f", n, ($realtime - t0)/1000.0);
        end
        for (n = 0; n < 20; n = n + 1) begin
            // Desconexion de ECHO: tiempo hasta excluir el cajon (valido=0).
            espera = $urandom(seed) % 140000; #(espera);
            t0 = $realtime; conectado[0] = 1'b0;
            wait (dut.valido[0] == 1'b0);
            $display("LAT,DESCONEXION,%0d,%0.3f", n, ($realtime - t0)/1000.0);
            conectado[0] = 1'b1;
            t0 = $realtime;
            wait (dut.valido[0] == 1'b1);
            $display("LAT,RECONEXION,%0d,%0.3f", n, ($realtime - t0)/1000.0);
        end
        $finish;
    end
endmodule
