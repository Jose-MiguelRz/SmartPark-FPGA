`timescale 1us/1ns
// Genera un VCD corto para la figura de formas de onda (reloj escalado 1 MHz).
module tb_ondas;
    reg CLOCK_50 = 0; always #0.5 CLOCK_50 = ~CLOCK_50;
    reg RESET_N = 0, SW0 = 0, KEY1_N = 1; reg [1:0] ECHO = 0;
    wire [1:0] TRIG, LED_ROJO, LED_VERDE; wire [9:0] LEDR; wire [6:0] HEX0,HEX1,HEX2,HEX3;
    reg [1:0] conectado = 2'b11; integer ancho_us [0:1];
    estacionamiento_top #(.CLK_HZ(1000000),.UMBRAL_CM(15),.TIMEOUT_US(4000),.PAUSA_US(1500),.DEBOUNCE_CYCLES(3000))
      dut(.CLOCK_50(CLOCK_50),.RESET_N(RESET_N),.SW0(SW0),.KEY1_N(KEY1_N),.ECHO(ECHO),.TRIG(TRIG),
          .LED_ROJO(LED_ROJO),.LED_VERDE(LED_VERDE),.LEDR(LEDR),.HEX0(HEX0),.HEX1(HEX1),.HEX2(HEX2),.HEX3(HEX3));
    genvar i;
    generate for (i=0;i<2;i=i+1) begin: S
      always @(posedge TRIG[i]) if (conectado[i]) begin #200 ECHO[i]=1; #(ancho_us[i]) ECHO[i]=0; end
    end endgenerate
    initial begin
      $dumpfile("ondas.vcd");
      $dumpvars(0, TRIG, ECHO, dut.estado, dut.canal, dut.valido, dut.ocupado, dut.candidato_valido, dut.destino);
      ancho_us[0]=25*58; ancho_us[1]=25*58;
      #5 RESET_N=1;
      #9000 ancho_us[0]=8*58;
      #13000 conectado[1]=0;
      #14000 $finish;
    end
endmodule
