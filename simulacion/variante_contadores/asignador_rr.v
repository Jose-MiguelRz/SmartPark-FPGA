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
    reg [18:0] debounce_cnt;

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
