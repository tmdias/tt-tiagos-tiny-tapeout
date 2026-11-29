// ============================================================================
// File        : up_counter.v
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
//   Parameterized modulo up counter with synchronous count enable and
//   asynchronous active-high reset. The caller controls when counting stops.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module up_counter #(
    parameter width = 3
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             en,
    output reg  [width-1:0] q
);
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= {width{1'b0}};
        else if (en)
            q <= q + 1'b1;
    end
endmodule

`default_nettype wire
