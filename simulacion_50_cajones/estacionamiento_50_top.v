`timescale 1ns/1ps
// TOP SOLO PARA SIMULACION: no usar el QSF de 2 sensores con este modulo.
// HEX3 HEX2 => decenas/unidades LIBRES (0..50)
// HEX1 HEX0 => decenas/unidades DESTINO (01..50, '--' sin destino)
module estacionamiento_50_top (
    input wire clk,
    input wire reset_n,
    input wire solicitar,
    input wire [49:0] valido,
    input wire [49:0] ocupado,
    output wire [5:0] libres,
    output wire [5:0] sin_lectura,
    output wire [5:0] destino,
    output wire [5:0] turno,
    output wire [6:0] HEX3,
    output wire [6:0] HEX2,
    output wire [6:0] HEX1,
    output wire [6:0] HEX0
);
    asignador_rr_50 rr (
        .clk(clk), .reset_n(reset_n), .solicitar(solicitar),
        .valido(valido), .ocupado(ocupado),
        .destino(destino), .libres(libres),
        .sin_lectura(sin_lectura), .turno(turno)
    );
    wire [5:0] d_libres = libres / 6'd10;
    wire [5:0] u_libres = libres % 6'd10;
    wire [5:0] d_destino = destino / 6'd10;
    wire [5:0] u_destino = destino % 6'd10;
    wire no_hay = (destino == 6'd0);
    display_7seg h3 (.digito(d_libres[3:0]), .guion(1'b0), .seg(HEX3));
    display_7seg h2 (.digito(u_libres[3:0]), .guion(1'b0), .seg(HEX2));
    display_7seg h1 (.digito(d_destino[3:0]), .guion(no_hay), .seg(HEX1));
    display_7seg h0 (.digito(u_destino[3:0]), .guion(no_hay), .seg(HEX0));
endmodule
