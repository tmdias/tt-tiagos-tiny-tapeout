// ============================================================================
// File        : comparator.v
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
//   Parameterized combinational equality comparator.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module comparator #(
    parameter width = 3
)(
    input  wire [width-1:0] a,
    input  wire [width-1:0] b,
    output wire             eq
);
    // Assert eq when both operands have the same value.
    assign eq = (a == b);
endmodule

`default_nettype wire
