// ============================================================================
// File        : mux2.v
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
//   Parameterized two-input multiplexer.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module mux2 #(
    parameter width = 4
)(
    input  wire [width-1:0] d0,
    input  wire [width-1:0] d1,
    input  wire             sel,
    output wire [width-1:0] y
);
    // Select d0 when sel is low and d1 when sel is high.
    assign y = sel ? d1 : d0;
endmodule

`default_nettype wire
