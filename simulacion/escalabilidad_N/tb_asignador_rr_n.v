`timescale 1ns/1ps
// Banco de pruebas de escalabilidad del asignador Round Robin con N = 50 cajones.
// Compara el DUT contra un modelo de referencia escrito de forma independiente.
module tb_asignador_rr_n;
    localparam integer N = 50;
    localparam integer W = 6;
    reg clk = 0; always #10 clk = ~clk;          // 50 MHz
    reg reset_n = 0, solicitar = 0;
    reg  [N-1:0] libres = 0;
    wire [W-1:0] destino, total_libres, puntero;
    integer pasadas = 0, fallas = 0, t, p, r, n, cuenta;
    integer concedidos [1:N];
    reg [N-1:0] valido, ocupado;

    asignador_rr_n #(.N(N), .W(W)) dut (.clk(clk), .reset_n(reset_n), .solicitar(solicitar),
        .libres(libres), .destino(destino), .total_libres(total_libres), .puntero(puntero));

    // Modelo de referencia: recorre N posiciones a partir del puntero.
    function integer ref_destino(input [N-1:0] lib, input integer ptr);
        integer j, pos;
        begin
            ref_destino = 0;
            for (j = N-1; j >= 0; j = j - 1) begin
                pos = (ptr + j) % N;
                if (lib[pos]) ref_destino = pos + 1;
            end
        end
    endfunction
    function integer ref_cuenta(input [N-1:0] lib);
        integer j; begin ref_cuenta = 0; for (j = 0; j < N; j = j + 1) ref_cuenta = ref_cuenta + lib[j]; end
    endfunction

    task comprobar(input [8*24-1:0] nombre);
        integer e, c;
        begin
            #1; e = ref_destino(libres, puntero); c = ref_cuenta(libres);
            if (destino === e && total_libres === c) pasadas = pasadas + 1;
            else begin
                fallas = fallas + 1;
                $display("FALLA %0s: libres=%h ptr=%0d destino=%0d (esp %0d) total=%0d (esp %0d)",
                         nombre, libres, puntero, destino, e, total_libres, c);
            end
        end
    endtask

    task pedir; begin @(negedge clk) solicitar = 1; @(negedge clk) solicitar = 0; @(negedge clk); end endtask

    initial begin
        #35 reset_n = 1; @(negedge clk);
        // T1: los 50 libres; 100 solicitudes deben conceder 1..50 dos veces (equidad).
        libres = {N{1'b1}};
        for (r = 1; r <= N; r = r + 1) concedidos[r] = 0;
        for (n = 0; n < 2*N; n = n + 1) begin
            comprobar("T1 equidad");
            if (destino !== (n % N) + 1) begin fallas = fallas + 1; $display("FALLA orden %0d", n); end
            concedidos[destino] = concedidos[destino] + 1; pedir;
        end
        cuenta = 0; for (r = 1; r <= N; r = r + 1) if (concedidos[r] == 2) cuenta = cuenta + 1;
        $display("EQUIDAD,cajones_con_2_concesiones=%0d_de_%0d", cuenta, N);
        // T2: todos ocupados o invalidos -> sin destino.
        libres = 0; comprobar("T2 lleno");
        // T3: un solo libre en cada posicion, con el puntero en distintas posiciones.
        for (p = 0; p < N; p = p + 1) begin libres = 0; libres[p] = 1'b1; comprobar("T3 unico"); pedir; end
        // T4: escenario de la captura de Active-HDL: ocupados 3,4,5 e invalido 7.
        reset_n = 0; #30 reset_n = 1; @(negedge clk);
        valido = {N{1'b1}}; ocupado = 0; libres = valido & ~ocupado;
        comprobar("T4 inicio"); pedir; comprobar("T4 d2"); pedir; comprobar("T4 d3"); pedir;
        ocupado[2] = 1; ocupado[3] = 1; ocupado[4] = 1; libres = valido & ~ocupado;   // cajones 3, 4 y 5 (0x1C)
        comprobar("T4 ocupa 3-5");
        $display("ESCENARIO,destino_tras_ocupar_3_5=%0d,libres=%0d", destino, total_libres); pedir;
        valido[6] = 0; libres = valido & ~ocupado;                              // cajon 7 sin lectura
        comprobar("T4 salta 7");
        $display("ESCENARIO,destino_con_7_invalido=%0d,libres=%0d", destino, total_libres);
        // T5: patron alterno (25 libres) como al final de la captura.
        libres = {25{2'b01}} ^ {N{1'b1}}; comprobar("T5 alterno");
        $display("ESCENARIO,patron_alterno_libres=%0d", total_libres);
        // T6: 10 000 vectores aleatorios con solicitudes aleatorias.
        for (t = 0; t < 10000; t = t + 1) begin
            libres = {$urandom, $urandom} & {$urandom, $urandom} | {$urandom, $urandom} & {N{t[0]}};
            comprobar("T6 aleatorio");
            if ($urandom % 2) pedir;
        end
        $display("RESUMEN_N50,pasadas=%0d,fallas=%0d", pasadas, fallas);
        $finish;
    end
endmodule
