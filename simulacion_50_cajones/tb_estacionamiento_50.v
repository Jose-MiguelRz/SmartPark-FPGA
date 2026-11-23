`timescale 1ns/1ps
module tb_estacionamiento_50;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset_n = 0;
    reg solicitar = 0;
    reg [49:0] valido = {50{1'b1}};
    reg [49:0] ocupado = {50{1'b0}};
    wire [5:0] libres, sin_lectura, destino, turno;
    wire [6:0] HEX3, HEX2, HEX1, HEX0;
    integer pruebas = 0;
    integer j;

    estacionamiento_50_top dut (
        .clk(clk), .reset_n(reset_n), .solicitar(solicitar),
        .valido(valido), .ocupado(ocupado),
        .libres(libres), .sin_lectura(sin_lectura),
        .destino(destino), .turno(turno),
        .HEX3(HEX3), .HEX2(HEX2), .HEX1(HEX1), .HEX0(HEX0)
    );

    task verificar;
        input [5:0] esperado_libres;
        input [5:0] esperado_fallas;
        input [5:0] esperado_destino;
        input [5:0] esperado_turno;
        begin
            #1;
            if (libres !== esperado_libres ||
                sin_lectura !== esperado_fallas ||
                destino !== esperado_destino || turno !== esperado_turno) begin
                $display("ERROR t=%0t: libres=%0d fallas=%0d destino=%0d turno=%0d; esperados=%0d,%0d,%0d,%0d",
                    $time,libres,sin_lectura,destino,turno,
                    esperado_libres,esperado_fallas,esperado_destino,esperado_turno);
                $fatal(1,"Prueba fallida");
            end
            pruebas = pruebas + 1;
            $display("OK %0d | libres=%0d fallas=%0d destino=%0d turno=%0d",
                pruebas,libres,sin_lectura,destino,turno);
        end
    endtask

    task siguiente;
        begin
            @(negedge clk); solicitar = 1;
            @(negedge clk); solicitar = 0;
            #1;
        end
    endtask

    initial begin
        $dumpfile("ondas_50.vcd");
        $dumpvars(0,tb_estacionamiento_50);
        #12; reset_n=1;
        verificar(50,0,1,1);       // todos libres, inicia por 1
        siguiente();
        verificar(50,0,2,2);       // peticion 1: siguiente destino 2
        siguiente();
        verificar(50,0,3,3);

        // Cajones 3,4,5 ocupados => recomienda 6.
        ocupado[2]=1; ocupado[3]=1; ocupado[4]=1;
        verificar(47,0,6,3);
        siguiente();
        verificar(47,0,7,7);

        // Cajon 7 falla; cae al 8. La falla no se cuenta como libre.
        valido[6]=0;
        verificar(46,1,8,7);
        siguiente();
        verificar(46,1,9,9);

        // Solo el 50 libre; debe recorrer hacia el final.
        ocupado={50{1'b1}};
        valido={50{1'b1}};
        ocupado[49]=0;
        verificar(1,0,50,9);
        siguiente();
        verificar(1,0,50,1);      // el turno dio vuelta de 50 a 1

        // Cajon 50 falla: ya no hay lugares confirmados.
        valido[49]=0;
        verificar(0,1,0,1);
        siguiente();
        verificar(0,1,0,1);       // no cambia turno sin asignacion

        // Cajon 1 libre, prioridad 1: destino 1.
        ocupado[0]=0;
        verificar(1,1,1,1);
        siguiente();
        verificar(1,1,1,2);       // regreso circular a 1

        // Todos con sensor fallando => destino ninguno.
        valido={50{1'b0}};
        verificar(0,50,0,2);

        // Algunos sensores validos pero todos ocupados.
        valido={50{1'b1}};
        ocupado={50{1'b1}};
        verificar(0,0,0,2);

        // Validacion de 25 libres alternos (pares 2,4,..50).
        for(j=0;j<50;j=j+1)
            ocupado[j] = (j%2 == 0);
        verificar(25,0,2,2);
        siguiente();
        verificar(25,0,4,3);

        $display("\nEXITO: %0d pruebas automatizadas pasaron.", pruebas);
        $finish;
    end
    initial begin
        #100000;
        $fatal(1,"TIMEOUT en testbench");
    end
endmodule
