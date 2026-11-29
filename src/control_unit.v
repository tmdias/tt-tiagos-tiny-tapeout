// ============================================================================
// File        : control_unit.v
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
//   Implements an eight-state Moore finite state machine controlling the
//   traffic lights, timing, request memory, display, and configuration.
//   The state encoding is selected to reduce unwanted transitions in
//   asynchronous commands and is exposed for external monitoring.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module control_unit (
    // Clock and reset
    input  wire       mclk,
    input  wire       rst,          // Asynchronous active-high reset

    // Status signals from the processing circuits
    input  wire       end_r_y,      // Countdown has reached zero
    input  wire       match_guard,  // Guard count matches configured time
    input  wire       button_mem,   // Pending request

    // Traffic light outputs (active high)
    output wire       red,
    output wire       yellow,
    output wire       green,

    // Control signals - yellow and red timing
    output wire       sel_r_y,      // Countdown value selection
    output wire       pl_r_y,       // Asynchronous parallel load

    // Control signals - guard timing
    output wire       rst_guard,    // Asynchronous counter reset
    output wire       en_guard,     // Counter enable

    // Control signal - request memory
    output wire       rst_button,   // Asynchronous request reset

    // Control signal - display
    output wire       en_seg7,      // Display enable

    // Configuration and diagnostic outputs
    output wire       load_config,
    output wire [2:0] state
);
    // Explicit encoding; review timing hazards if any code is changed.
    localparam [2:0] st_init_config = 3'b000;
    localparam [2:0] st_green_guard = 3'b011;
    localparam [2:0] st_green       = 3'b001;
    localparam [2:0] st_load_yellow = 3'b111;
    localparam [2:0] st_yellow      = 3'b101;
    localparam [2:0] st_setup_red   = 3'b100;
    localparam [2:0] st_load_red    = 3'b110;
    localparam [2:0] st_red         = 3'b010;

    // Prevent automatic state recoding by the synthesis tool (Yosys).
    (* fsm_encoding = "none" *) reg [2:0] state_reg;
    reg [2:0] next_state;

    // ========================================================================
    // State register
    // ========================================================================

    always @(posedge mclk or posedge rst) begin
        if (rst)
            state_reg <= st_init_config;
        else
            state_reg <= next_state;
    end

    // ========================================================================
    // Next-state logic
    // ========================================================================

    always @(*) begin
        // Remain in the current state unless a transition is required.
        next_state = state_reg;
        case (state_reg)
            // Initialize the processing circuits and capture configuration.
            st_init_config:
                next_state = st_green_guard;

            // Pending requests cannot be serviced during the guard period.
            st_green_guard:
                if (match_guard)
                    next_state = st_green;

            // Keep the green light on until a request is pending.
            st_green:
                if (button_mem)
                    next_state = st_load_yellow;

            // Load the yellow duration and clear the serviced request.
            st_load_yellow:
                next_state = st_yellow;

            st_yellow:
                if (end_r_y)
                    next_state = st_setup_red;

            // Select the red duration before asserting parallel load.
            st_setup_red:
                next_state = st_load_red;

            st_load_red:
                next_state = st_red;

            // A new guard period follows the red countdown.
            st_red:
                if (end_r_y)
                    next_state = st_green_guard;

            default:
                next_state = st_init_config;
        endcase
    end

    // ========================================================================
    // Output logic
    // ========================================================================

    // Moore outputs use symbolic state names, not individual state bits.
    // All three lights are active during initialization.
    assign red = (state_reg == st_init_config) |
                 (state_reg == st_setup_red)   |
                 (state_reg == st_load_red)    |
                 (state_reg == st_red);

    assign yellow = (state_reg == st_init_config) |
                    (state_reg == st_load_yellow) |
                    (state_reg == st_yellow);

    assign green = (state_reg == st_init_config) |
                   (state_reg == st_green_guard) |
                   (state_reg == st_green);

    // Select the yellow duration before parallel load is asserted.
    assign sel_r_y = (state_reg == st_green_guard) |
                     (state_reg == st_green)       |
                     (state_reg == st_load_yellow) |
                     (state_reg == st_yellow);

    assign pl_r_y = (state_reg == st_load_yellow) |
                    (state_reg == st_load_red);

    // Reset the guard counter before starting a new guard period.
    assign rst_guard = (state_reg == st_init_config) |
                       (state_reg == st_red);
    assign en_guard = (state_reg == st_green_guard);

    // Clear the request on initialization or when it is serviced.
    assign rst_button = (state_reg == st_init_config) |
                        (state_reg == st_load_yellow);

    assign en_seg7 = (state_reg == st_red);
    assign load_config = (state_reg == st_init_config);
    assign state = state_reg;
endmodule

`default_nettype wire
