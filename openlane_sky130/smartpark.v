// Estacionamiento de 2 cajones con HC-SR04 y DE10-Lite (50 MHz).
// HEX3: estado cajon 1 (F libre, 0 ocupado, - sin lectura).
// HEX2: estado cajon 2 (F libre, 0 ocupado, - sin lectura).
// HEX1: total de libres confirmados (0,1,2).
// HEX0: destino sugerido (1,2 o - sin alternativa).
module estacionamiento_top #(
    parameter integer CLK_HZ = 50000000,
    parameter integer UMBRAL_CM = 15,
    parameter integer TIMEOUT_US = 30000,
    parameter integer PAUSA_US = 65000,
    parameter integer DEBOUNCE_CYCLES = 500000
)(
    input wire CLOCK_50,
    input wire RESET_N,
    input wire SW0,
    input wire KEY1_N,
    input wire [1:0] ECHO,
    output reg [1:0] TRIG,
    output wire [1:0] LED_ROJO,
    output wire [1:0] LED_VERDE,
    output wire [9:0] LEDR,
    output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3
);
    localparam integer CICLOS_US = CLK_HZ / 1000000;
    localparam integer TRIG_CICLOS = 12 * CICLOS_US;
    localparam integer TIMEOUT_CICLOS = TIMEOUT_US * CICLOS_US;
    localparam integer PAUSA_CICLOS = PAUSA_US * CICLOS_US;
    // En HC-SR04, distancia(cm) ~ duracion_echo(us)/58.
    localparam integer UMBRAL_CICLOS = UMBRAL_CM * 58 * CICLOS_US;

    reg [1:0] echo_meta, echo_sync;
    always @(posedge CLOCK_50 or negedge RESET_N) begin
        if (!RESET_N) begin
            echo_meta <= 2'b00;
            echo_sync <= 2'b00;
        end else begin
            echo_meta <= ECHO;
            echo_sync <= echo_meta;
        end
    end

    localparam [2:0] INICIO = 3'd0, DISPARO = 3'd1,
                     ESPERA_SUBIDA = 3'd2, MIDE_ECHO = 3'd3,
                     PAUSA = 3'd4;
    reg [2:0] estado;
    reg canal; // 0: cajon 1, 1: cajon 2.
    reg [31:0] contador;
    reg [31:0] ancho_echo;
    reg [1:0] ocupado;
    reg [1:0] valido;
    reg [1:0] candidato;
    reg [1:0] candidato_valido;
    wire echo_actual = echo_sync[canal];
    wire cerca = (ancho_echo <= UMBRAL_CICLOS);

    always @(posedge CLOCK_50 or negedge RESET_N) begin
        if (!RESET_N) begin
            TRIG <= 2'b00;
            estado <= INICIO;
            canal <= 1'b0;
            contador <= 32'd0;
            ancho_echo <= 32'd0;
            ocupado <= 2'b00;
            valido <= 2'b00;
            candidato <= 2'b00;
            candidato_valido <= 2'b00;
        end else begin
            case (estado)
                INICIO: begin
                    TRIG <= 2'b00;
                    contador <= 32'd0;
                    ancho_echo <= 32'd0;
                    estado <= DISPARO;
                end
                DISPARO: begin
                    TRIG <= canal ? 2'b10 : 2'b01;
                    if (contador >= TRIG_CICLOS - 1) begin
                        TRIG <= 2'b00;
                        contador <= 32'd0;
                        estado <= ESPERA_SUBIDA;
                    end else contador <= contador + 1'b1;
                end
                ESPERA_SUBIDA: begin
                    if (echo_actual) begin
                        ancho_echo <= 32'd0;
                        contador <= 32'd0;
                        estado <= MIDE_ECHO;
                    end else if (contador >= TIMEOUT_CICLOS - 1) begin
                        valido[canal] <= 1'b0;
                        candidato_valido[canal] <= 1'b0;
                        contador <= 32'd0;
                        estado <= PAUSA;
                    end else contador <= contador + 1'b1;
                end
                MIDE_ECHO: begin
                    if (!echo_actual) begin
                        if (!valido[canal]) begin
                            ocupado[canal] <= cerca;
                            valido[canal] <= 1'b1;
                            candidato_valido[canal] <= 1'b0;
                        end else if (ocupado[canal] == cerca) begin
                            candidato_valido[canal] <= 1'b0;
                        end else if (candidato_valido[canal] && candidato[canal] == cerca) begin
                            ocupado[canal] <= cerca;
                            candidato_valido[canal] <= 1'b0;
                        end else begin
                            candidato[canal] <= cerca;
                            candidato_valido[canal] <= 1'b1;
                        end
                        contador <= 32'd0;
                        estado <= PAUSA;
                    end else if (ancho_echo >= TIMEOUT_CICLOS - 1) begin
                        valido[canal] <= 1'b0;
                        candidato_valido[canal] <= 1'b0;
                        contador <= 32'd0;
                        estado <= PAUSA;
                    end else ancho_echo <= ancho_echo + 1'b1;
                end
                PAUSA: begin
                    TRIG <= 2'b00;
                    if (contador >= PAUSA_CICLOS - 1) begin
                        contador <= 32'd0;
                        canal <= ~canal;
                        estado <= INICIO;
                    end else contador <= contador + 1'b1;
                end
                default: estado <= INICIO;
            endcase
        end
    end

    wire [1:0] libres = valido & ~ocupado;
    wire [1:0] desconocidos = ~valido;
    wire [1:0] total_libres = {1'b0, libres[0]} + {1'b0, libres[1]};
    wire [1:0] destino;

    asignador_rr #(.DEBOUNCE_CYCLES(DEBOUNCE_CYCLES)) rr (
        .clk(CLOCK_50), .reset_n(RESET_N),
        .origen_sw(SW0), .siguiente_n(KEY1_N),
        .libres(libres), .destino(destino)
    );

    assign LED_ROJO = valido & ocupado;
    assign LED_VERDE = libres;
    // LEDR[0] y LEDR[1]: ocupado, LEDR[2/3]: validos;
    // LEDR[6]: al menos un sensor invalido, LEDR[7]: sin lugar confirmado.
    assign LEDR = {2'b00, (destino == 2'd0), (|desconocidos),
                   2'b00, valido, LED_ROJO};

    // Indicadores: HEX0 es el numero de cajon recomendado, HEX1 la disponibilidad.
    // Cuando no hay lugar libre confirmado, HEX0 muestra un guion (-).
    assign HEX0 = (destino == 2'd0) ? 7'b0111111 :
                  (destino == 2'd1) ? 7'b1111001 : 7'b0100100;
    digito_7seg d1 (.numero({1'b0, total_libres}), .segmentos(HEX1));
    // Estado de cada cajon: F (libre), 0 (ocupado), - (sin lectura).
    assign HEX2 = !valido[1] ? 7'b0111111 :
                  ocupado[1] ? 7'b1000000 : 7'b0001110;
    assign HEX3 = !valido[0] ? 7'b0111111 :
                  ocupado[0] ? 7'b1000000 : 7'b0001110;
endmodule

module digito_7seg(input wire [2:0] numero, output reg [6:0] segmentos);
    // Orden gfedcba, activos en bajo.
    always @(*) begin
        case (numero)
            3'd0: segmentos = 7'b1000000;
            3'd1: segmentos = 7'b1111001;
            3'd2: segmentos = 7'b0100100;
            default: segmentos = 7'b1111111;
        endcase
    end
endmodule
// Round Robin de 2 cajones. Solo recomienda cajones con lectura VALIDA y LIBRE.
// SW0: 0 = empieza por cajon 1; 1 = empieza por cajon 2.
// KEY1: cada pulsacion alterna la prioridad (cuando ambos libres).
module asignador_rr #(
    parameter integer DEBOUNCE_CYCLES = 500000  // 10ms @ 50 MHz
)(
    input wire clk,
    input wire reset_n,
    input wire origen_sw,
    input wire siguiente_n,
    input wire [1:0] libres,
    output reg [1:0] destino  // 0: sin lugar; 1: cajon 1; 2: cajon 2
);
    // Sincronizacion de entradas de la placa.
    reg [1:0] sw_sync;
    reg [1:0] key_sync;
    reg origen_anterior;
    reg rr_offset;
    reg key_estable;
    reg [31:0] debounce_cnt;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            sw_sync <= 2'b00;
            key_sync <= 2'b11;
            origen_anterior <= 1'b0;
            rr_offset <= 1'b0;
            key_estable <= 1'b1;
            debounce_cnt <= 32'd0;
        end else begin
            sw_sync <= {sw_sync[0], origen_sw};
            key_sync <= {key_sync[0], siguiente_n};
            if (sw_sync[1] != origen_anterior) begin
                origen_anterior <= sw_sync[1];
                rr_offset <= 1'b0;
            end else if (key_sync[1] == key_estable) begin
                debounce_cnt <= 32'd0;
            end else if (debounce_cnt >= DEBOUNCE_CYCLES-1) begin
                debounce_cnt <= 32'd0;
                key_estable <= key_sync[1];
                if (!key_sync[1])
                    rr_offset <= ~rr_offset;
            end else begin
                debounce_cnt <= debounce_cnt + 1'b1;
            end
        end
    end

    wire preferir_dos = sw_sync[1] ^ rr_offset;
    always @(*) begin
        // Busca circularmente: primero prioridad, despues alternativa.
        if (!preferir_dos) begin
            if (libres[0]) destino = 2'd1;
            else if (libres[1]) destino = 2'd2;
            else destino = 2'd0;
        end else begin
            if (libres[1]) destino = 2'd2;
            else if (libres[0]) destino = 2'd1;
            else destino = 2'd0;
        end
    end
endmodule
