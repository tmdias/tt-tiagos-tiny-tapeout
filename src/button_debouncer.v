// ============================================================================
// File        : button_debouncer.v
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
//   Synchronizes a mechanical button input and changes the output only
//   after three consecutive synchronized samples agree. The output is
//   registered and is used as the request memory clock.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module button_debouncer (
    input  wire clk,         // 64 Hz sampling clock
    input  wire rst,         // Asynchronous active-high reset
    input  wire button_in,   // Raw button input
    output reg  button_out   // Debounced button level
);
    (* async_reg = "true" *) reg button_meta;
    (* async_reg = "true" *) reg button_sync;
    reg [1:0] samples;

    // The first two stages reduce the probability of metastability.
    // The remaining stages retain the previous two synchronized samples.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            button_meta <= 1'b0;
            button_sync <= 1'b0;
            samples     <= 2'b00;
            button_out  <= 1'b0;
        end else begin
            button_meta <= button_in;
            button_sync <= button_meta;
            samples     <= {samples[0], button_sync};

            // Change the output only when all three samples agree.
            if ({samples, button_sync} == 3'b111)
                button_out <= 1'b1;
            else if ({samples, button_sync} == 3'b000)
                button_out <= 1'b0;
        end
    end
endmodule

`default_nettype wire
