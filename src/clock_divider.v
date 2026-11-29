// ============================================================================
// File        : clock_divider.v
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
//   Generates two square-wave clocks from a nominal 1024 Hz input
//   using a free-running ten-bit binary counter.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module clock_divider (
    input  wire clk,       // Nominal 1024 Hz clock
    input  wire rst,       // Asynchronous active-high reset
    output wire osc_1hz,   // Divide by 1024
    output wire osc_64hz   // Divide by 16
);
    reg [9:0] count;

    // Reset establishes the initial phase of both derived clocks.
    always @(posedge clk or posedge rst) begin
        if (rst)
            count <= 10'd0;
        else
            count <= count + 1'b1;
    end

    assign osc_1hz  = count[9];
    assign osc_64hz = count[3];
endmodule

`default_nettype wire
