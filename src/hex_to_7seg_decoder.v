// ============================================================================
// File        : hex_to_7seg_decoder.v
// Project     : Tiny Tapeout - Traffic Light Controller
// Author      : Tiago M Dias
// Affiliation : Instituto Superior de Engenharia de Lisboa (ISEL)
// Email       : tiago.dias@isel.pt
// Date        : 2026-11-29
// Revision    : 1.0
//
// Copyright (c) 2026 Tiago M Dias
// SPDX-License-Identifier: Apache-2.0
//
// Description :
//   Decodes a four-bit hexadecimal number into seven active-high
//   segments. An inactive enable blanks all seven segments.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module hex_to_7seg_decoder (
    input  wire [3:0] num,
    input  wire       en,
    output wire       seg_a,
    output wire       seg_b,
    output wire       seg_c,
    output wire       seg_d,
    output wire       seg_e,
    output wire       seg_f,
    output wire       seg_g
);
    reg [6:0] decoded;

    // Segment order: {g, f, e, d, c, b, a}.
    // Use lowercase b and d to distinguish them from 8 and 0.
    always @(*) begin
        case (num)
            4'h0: decoded = 7'b0111111;
            4'h1: decoded = 7'b0000110;
            4'h2: decoded = 7'b1011011;
            4'h3: decoded = 7'b1001111;
            4'h4: decoded = 7'b1100110;
            4'h5: decoded = 7'b1101101;
            4'h6: decoded = 7'b1111101;
            4'h7: decoded = 7'b0000111;
            4'h8: decoded = 7'b1111111;
            4'h9: decoded = 7'b1101111;
            4'hA: decoded = 7'b1110111;
            4'hB: decoded = 7'b1111100;
            4'hC: decoded = 7'b0111001;
            4'hD: decoded = 7'b1011110;
            4'hE: decoded = 7'b1111001;
            4'hF: decoded = 7'b1110001;
            default: decoded = 7'b0000000;
        endcase
    end

    // Gate each segment independently with the display enable.
    assign seg_a = en & decoded[0];
    assign seg_b = en & decoded[1];
    assign seg_c = en & decoded[2];
    assign seg_d = en & decoded[3];
    assign seg_e = en & decoded[4];
    assign seg_f = en & decoded[5];
    assign seg_g = en & decoded[6];
endmodule

`default_nettype wire
