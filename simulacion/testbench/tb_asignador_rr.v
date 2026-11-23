`timescale 1ns/1ps
module tb_asignador_rr;
    reg clk=0;
    always #5 clk=~clk;
    reg reset_n=0;
    reg origen_sw=0;
    reg siguiente_n=1;
    reg [1:0] libres=0;
    wire [1:0] destino;
    asignador_rr #(.DEBOUNCE_CYCLES(3)) dut(
        .clk(clk),.reset_n(reset_n),.origen_sw(origen_sw),
        .siguiente_n(siguiente_n),.libres(libres),.destino(destino));

    task comprobar;
        input [1:0] esperado;
        begin
            #20;
            if (destino !== esperado) begin
                $display("ERROR: destino=%d, esperado=%d libres=%b",destino,esperado,libres);
                $fatal(1,"Error de Round Robin");
            end
        end
    endtask
    initial begin
        #20 reset_n=1;
        libres=2'b11; #100; comprobar(1); // Ambos libres, origen 1
        libres=2'b10; comprobar(2);       // Cajon 1 ocupado, redirige 2
        libres=2'b01; comprobar(1);       // Cajon 2 ocupado, redirige 1
        libres=2'b00; comprobar(0);       // Ambos ocupados o invalidos
        libres=2'b11; comprobar(1);
        siguiente_n=0; #100; siguiente_n=1; #100; comprobar(2); // RR rota
        libres=2'b01; comprobar(1);       // Falla/ocupa 2, fallback 1
        origen_sw=1; #100; libres=2'b11; comprobar(2); // Elegir origen 2
        $display("OK: todas las pruebas de asignacion RR pasaron");
        $finish;
    end
endmodule
