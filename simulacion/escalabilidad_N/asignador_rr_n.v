// Asignador Round Robin parametrico de N cajones (generalizacion de asignador_rr.v).
// Solo recomienda cajones confirmados como libres (libres = valido & ~ocupado).
// destino: 0 = sin destino; 1..N = cajon recomendado.
// Cada flanco de subida de 'solicitar' (ya sincronizado y validado) concede el
// destino actual y avanza el puntero al cajon siguiente, de modo que la
// prioridad rota de forma circular y ningun cajon libre queda postergado.
module asignador_rr_n #(
    parameter integer N = 50,
    parameter integer W = 6            // bits para representar 0..N (6 bits para N = 50)
)(
    input  wire           clk,
    input  wire           reset_n,
    input  wire           solicitar,     // peticion (pulso) de un conductor
    input  wire [N-1:0]   libres,        // 1 = libre y con lectura valida
    output reg  [W-1:0]   destino,       // 0 = sin destino
    output reg  [W-1:0]   total_libres,  // numero de cajones libres confirmados
    output reg  [W-1:0]   puntero        // primer cajon a revisar (0..N-1)
);
    // ---- busqueda circular: primer libre en posiciones puntero, puntero+1, ...
    reg [2*N-1:0] doble;
    reg [N-1:0]   rotado;
    reg [W-1:0]   k;          // desplazamiento del primer libre respecto al puntero
    reg           hay;
    reg [W:0]     suma;
    integer i;
    always @(*) begin
        doble  = {libres, libres} >> puntero;
        rotado = doble[N-1:0];
        hay = 1'b0;
        k   = {W{1'b0}};
        for (i = N-1; i >= 0; i = i - 1)
            if (rotado[i]) begin hay = 1'b1; k = i[W-1:0]; end
        suma = {1'b0, puntero} + {1'b0, k};
        if (!hay)            destino = {W{1'b0}};
        else if (suma >= N)  destino = suma - N + 1;
        else                 destino = suma + 1;
        total_libres = {W{1'b0}};
        for (i = 0; i < N; i = i + 1)
            total_libres = total_libres + libres[i];
    end

    // ---- avance del puntero en cada solicitud concedida
    reg solicitar_ant;
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            puntero <= {W{1'b0}};
            solicitar_ant <= 1'b0;
        end else begin
            solicitar_ant <= solicitar;
            if (solicitar && !solicitar_ant && hay)
                // el siguiente turno inicia en el cajon posterior al concedido
                puntero <= (destino == N) ? {W{1'b0}} : destino;
        end
    end
endmodule
