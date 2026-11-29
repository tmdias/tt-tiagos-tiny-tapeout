// ============================================================================
// File        : dff.v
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
//   Positive-edge-triggered D flip-flop with asynchronous active-high
//   reset. The controller uses an instance as a one-bit request memory.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module dff (
    input  wire clk,
    input  wire rst,
    input  wire d,
    output reg  q
);
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 1'b0;
        else
            q <= d;
    end
endmodule

`default_nettype wire
