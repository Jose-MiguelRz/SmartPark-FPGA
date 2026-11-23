`timescale 1ns/1ps
// 50 cajones virtuales, indexados [0..49].
// valido[i]=1 significa lectura disponible; ocupado[i]=1 indica automovil.
// Se recomienda solo si valido[i] && !ocupado[i].
// Cada pulso solicitar reserva/asigna el destino actual y mueve el turno
// al cajon inmediatamente siguiente (busqueda circular, round robin).
module asignador_rr_50 (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        solicitar,
    input  wire [49:0] valido,
    input  wire [49:0] ocupado,
    output reg  [5:0]  destino,      // 1..50; 0 = ninguno
    output reg  [5:0]  libres,       // 0..50
    output reg  [5:0]  sin_lectura,  // 0..50
    output reg  [5:0]  turno         // 1..50: primera posicion a revisar
);
    wire [49:0] disponible = valido & ~ocupado;
    integer i;
    integer idx;

    always @(*) begin
        libres = 6'd0;
        sin_lectura = 6'd0;
        destino = 6'd0;
        // Conteo de estados; - sin lectura NO se considera libre.
        for (i=0; i<50; i=i+1) begin
            if (disponible[i]) libres = libres + 6'd1;
            if (!valido[i]) sin_lectura = sin_lectura + 6'd1;
        end
        // Buscar desde la prioridad actual, recorrer hasta 50 e ir al 1.
        // idx <= 49 garantizado: turno de 1 a 50.
        for (i=0; i<50; i=i+1) begin
            idx = turno - 1 + i;
            if (idx >= 50) idx = idx - 50;
            if (destino == 0 && disponible[idx])
                destino = idx + 1;
        end
    end

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            turno <= 6'd1;
        else if (solicitar && destino != 0) begin
            if (destino == 6'd50)
                turno <= 6'd1;
            else
                turno <= destino + 6'd1;
        end
    end
endmodule
