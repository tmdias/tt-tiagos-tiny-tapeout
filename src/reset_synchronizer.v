// ============================================================================
// File        : reset_synchronizer.v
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
//   Converts an active-low external reset into an active-high internal
//   reset with asynchronous assertion and synchronous release.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module reset_synchronizer (
    input  wire clk,    // Main system clock
    input  wire rst_n,  // Asynchronous active-low reset
    output wire rst     // Active-high synchronized reset
);
    (* async_reg = "true" *) reg [1:0] sync;

    // Both stages assert immediately; two rising edges release the reset.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            sync <= 2'b11;
        else
            sync <= {sync[0], 1'b0};
    end
    assign rst = sync[1];
endmodule

`default_nettype wire
