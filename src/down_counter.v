// ============================================================================
// File        : down_counter.v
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
//   Parameterized modulo down counter with asynchronous parallel load
//   and zero detection. Parallel loading uses per-bit asynchronous
//   set and reset. The data must remain stable while pl is asserted.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module down_counter #(
    parameter width = 4
)(
    input  wire             clk,
    input  wire             pl,   // Asynchronous parallel load
    input  wire [width-1:0] d,
    output wire [width-1:0] q,
    output wire             tc    // Active when the count is zero
);
    wire [width-1:0] next_count;
    wire [width-1:0] preset;
    wire [width-1:0] clear;

    // The counter wraps from zero to its maximum value.
    assign next_count = q - 1'b1;
    assign tc = ~|q;

    // Each bit has mutually exclusive asynchronous set and reset inputs
    // for stable d. Keep d stable before, during, and after parallel load.
    assign preset = {width{pl}} & d;
    assign clear  = {width{pl}} & ~d;

    genvar i;
    generate
        for (i = 0; i < width; i = i + 1) begin : gen_counter_bit
            reg q_bit;
            always @(posedge clk or posedge preset[i] or posedge clear[i]) begin
                if (clear[i])
                    q_bit <= 1'b0;
                else if (preset[i])
                    q_bit <= 1'b1;
                else
                    q_bit <= next_count[i];
            end
            assign q[i] = q_bit;
        end
    endgenerate
endmodule

`default_nettype wire
