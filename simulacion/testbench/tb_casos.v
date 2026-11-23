`timescale 1us/1ns
// Banco de pruebas extendido de SmartPark (2 cajones).
// Cubre los casos de estudio C0-C8, el barrido del umbral de 15 cm,
// el rechazo de una lectura espuria aislada y el antirrebote de KEY1.
// Reloj escalado a 1 MHz: todos los parametros del HDL estan en us,
// por lo que la logica es identica a la de 50 MHz con menor costo de simulacion.
module tb_casos;
    reg CLOCK_50 = 0;
    always #0.5 CLOCK_50 = ~CLOCK_50;
    reg RESET_N = 0, SW0 = 0, KEY1_N = 1;
    reg [1:0] ECHO = 0;
    wire [1:0] TRIG, LED_ROJO, LED_VERDE;
    wire [9:0] LEDR;
    wire [6:0] HEX0, HEX1, HEX2, HEX3;

    reg [1:0] conectado = 2'b11;
    integer ancho_us [0:1];       // ancho del pulso ECHO modelado (us)
    integer pasadas = 0, fallas = 0;

    estacionamiento_top #(
        .CLK_HZ(1000000), .UMBRAL_CM(15), .TIMEOUT_US(4000),
        .PAUSA_US(500), .DEBOUNCE_CYCLES(3000)   // 3 ms de antirrebote
    ) dut (
        .CLOCK_50(CLOCK_50), .RESET_N(RESET_N), .SW0(SW0), .KEY1_N(KEY1_N),
        .ECHO(ECHO), .TRIG(TRIG), .LED_ROJO(LED_ROJO), .LED_VERDE(LED_VERDE),
        .LEDR(LEDR), .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3)
    );

    // Modelo de HC-SR04: 200 us despues del TRIG sube ECHO durante ancho_us.
    genvar i;
    generate for (i = 0; i < 2; i = i + 1) begin : SENSOR
        always @(posedge TRIG[i]) if (conectado[i]) begin
            #200 ECHO[i] = 1'b1;
            #(ancho_us[i]) ECHO[i] = 1'b0;
        end
    end endgenerate

    function [7:0] hexchar(input [6:0] s);
        case (s)
            7'b0001110: hexchar = "F";
            7'b1000000: hexchar = "0";
            7'b0111111: hexchar = "-";
            7'b1111001: hexchar = "1";
            7'b0100100: hexchar = "2";
            default:    hexchar = "?";
        endcase
    endfunction

    // Compara la cadena HEX3 HEX2 HEX1 HEX0 con la esperada.
    task check(input [8*8-1:0] caso, input [8*4-1:0] esperado);
        reg [8*4-1:0] obs;
        begin
            obs = {hexchar(HEX3), hexchar(HEX2), hexchar(HEX1), hexchar(HEX0)};
            if (obs === esperado) begin
                pasadas = pasadas + 1;
                $display("RESULT,%0s,%0s,%0s,PASS,LEDR=%b,rojo=%b,verde=%b", caso, esperado, obs, LEDR, LED_ROJO, LED_VERDE);
            end else begin
                fallas = fallas + 1;
                $display("RESULT,%0s,%0s,%0s,FAIL,LEDR=%b,rojo=%b,verde=%b", caso, esperado, obs, LEDR, LED_ROJO, LED_VERDE);
            end
        end
    endtask

    task asentar; begin #12000; end endtask   // >= 4 adquisiciones por canal

    task pulsa_key; begin KEY1_N = 0; #5000; KEY1_N = 1; #5000; end endtask

    integer d, w, k;
    initial begin
        ancho_us[0] = 25*58; ancho_us[1] = 25*58;    // ambos libres (25 cm)

        // C0: tras reset, ningun cajon tiene lectura valida.
        #5 RESET_N = 1; #10;
        check("C0", "--0-");

        asentar;               check("C1a", "FF21");   // ambos libres, SW0=0
        SW0 = 1; #100;         check("C1b", "FF22");   // ambos libres, SW0=1
        SW0 = 0; #100;
        ancho_us[0] = 8*58;  asentar; check("C2", "0F12"); // cajon 1 ocupado
        ancho_us[0] = 25*58; ancho_us[1] = 8*58; asentar; check("C3", "F011");
        ancho_us[0] = 8*58;  asentar; check("C4", "000-");
        ancho_us[0] = 25*58; ancho_us[1] = 25*58; asentar;
        conectado[0] = 0;    asentar; check("C5", "-F12");
        conectado[0] = 1; conectado[1] = 0; asentar; check("C6", "F-11");
        conectado[0] = 0;    asentar; check("C7", "--0-");
        conectado = 2'b11;   asentar; check("C7rec", "FF21"); // recuperacion

        // C8: KEY1 alterna la prioridad con ambos libres.
        pulsa_key;           check("C8a", "FF22");
        pulsa_key;           check("C8b", "FF21");

        // Antirrebote: rafaga de 5 rebotes de 0.5 ms (< 3 ms) seguidos de
        // una pulsacion sostenida: debe contarse UNA sola alternancia.
        for (k = 0; k < 5; k = k + 1) begin KEY1_N = 0; #500; KEY1_N = 1; #500; end
        KEY1_N = 0; #5000; KEY1_N = 1; #5000;
        check("REBOTE", "FF22");
        // Pulso corto aislado (1 ms < 3 ms): no debe alternar.
        KEY1_N = 0; #1000; KEY1_N = 1; #5000;
        check("GLITCHK", "FF22");
        pulsa_key;          // regresar a prioridad 1

        // Lectura espuria aislada: un solo eco "cercano" no cambia el estado.
        @(posedge TRIG[0]); ancho_us[0] = 8*58;
        @(negedge ECHO[0]); ancho_us[0] = 25*58;
        asentar; check("ESPURIA", "FF21");

        // Barrido del umbral: ancho de ECHO en us -> estado del cajon 1.
        for (w = 850; w <= 890; w = w + 5) begin
            ancho_us[0] = w; asentar;
            $display("UMBRAL,%0d,%0.2f,%0s", w, w/58.0, dut.ocupado[0] ? "OCUPADO" : "LIBRE");
        end
        for (d = 2; d <= 30; d = d + 2) begin
            ancho_us[0] = d*58; asentar;
            $display("DIST,%0d,%0s,%0s", d, dut.ocupado[0] ? "OCUPADO" : "LIBRE",
                     dut.valido[0] ? "VALIDO" : "INVALIDO");
        end
        $display("RESUMEN,pasadas=%0d,fallas=%0d", pasadas, fallas);
        $finish;
    end
endmodule
