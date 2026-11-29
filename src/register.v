// ============================================================================
// File        : register.v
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
//   Parameterized register with synchronous parallel load and
//   asynchronous active-high reset.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module register #(
    parameter width = 4
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             pl,   // Synchronous load enable
    input  wire [width-1:0] d,
    output reg  [width-1:0] q
);
    // Reset takes priority over loading; otherwise retain the value.
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= {width{1'b0}};
        else if (pl)
            q <= d;
    end
endmodule

`default_nettype wire
