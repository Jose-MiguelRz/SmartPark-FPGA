`timescale 1ns/1ps
// Display activo-bajo (0 ilumina), codificacion {g,f,e,d,c,b,a}.
// Para destino=0 se muestra '--' en vez de '00'.
module display_7seg (
    input wire [3:0] digito,
    input wire guion,
    output reg [6:0] seg
);
    always @(*) begin
        if (guion)
            seg = 7'b0111111; // guion (g encendido)
        else case (digito)
            4'd0: seg = 7'b1000000;
            4'd1: seg = 7'b1111001;
            4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;
            4'd4: seg = 7'b0011001;
            4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;
            4'd7: seg = 7'b1111000;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end
endmodule
