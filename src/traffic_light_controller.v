// ============================================================================
// File        : traffic_light_controller.v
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
//   Integrates the control unit and the processing circuits for yellow
//   and red timing, guard timing, display, and pending request memory.
//   Clock generation, reset synchronization, button debouncing, and
//   configuration storage are implemented outside this module.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module traffic_light_controller (
    // Clock signals
    input  wire       mclk,          // Control unit clock
    input  wire       osc_1hz,       // 1 Hz clock for the counters

    // System reset
    input  wire       rst,           // Asynchronous active-high reset

    // Request input
    input  wire       button,        // Debounced button signal

    // Timing parameters (in seconds)
    input  wire [2:0] time_guard,
    input  wire [3:0] time_red_on,

    // Traffic light outputs (active high)
    output wire       red,
    output wire       yellow,
    output wire       green,

    // Seven-segment display outputs (active high)
    output wire       seg_a,
    output wire       seg_b,
    output wire       seg_c,
    output wire       seg_d,
    output wire       seg_e,
    output wire       seg_f,
    output wire       seg_g,

    // Status and diagnostic outputs
    output wire       button_mem,    // Pending request
    output wire       match_guard,   // Guard count matches time_guard
    output wire [2:0] state,         // Current control unit state

    // Configuration control
    output wire       load_config
);
    // Fixed timing parameter (in seconds)
    localparam [3:0] time_yellow_on = 4'd4;

    // Internal data signals
    wire [3:0] ld_r_y_value;        // Initial countdown value
    wire [3:0] r_y_count;           // Current countdown value
    wire [2:0] guard_count;         // Current guard count

    // Control signals - yellow and red timing
    wire sel_r_y;                   // Countdown value selection
    wire pl_r_y;                    // Asynchronous parallel load

    // Control signals - guard timing
    wire rst_guard;                 // Asynchronous counter reset
    wire en_guard;                  // Counter enable

    // Control signal - request memory
    wire rst_button;                // Asynchronous request reset

    // Control signal - display
    wire en_seg7;                   // Display enable

    // Internal status signal
    wire end_r_y;                   // Countdown has reached zero

    // ========================================================================
    // Control unit
    // ========================================================================

    // Generate the operating sequence and all processing commands.
    control_unit u_control_unit (
        .mclk        (mclk),
        .rst         (rst),
        .end_r_y     (end_r_y),
        .match_guard (match_guard),
        .button_mem  (button_mem),
        .red         (red),
        .yellow      (yellow),
        .green       (green),
        .sel_r_y     (sel_r_y),
        .pl_r_y      (pl_r_y),
        .rst_guard   (rst_guard),
        .en_guard    (en_guard),
        .rst_button  (rst_button),
        .en_seg7     (en_seg7),
        .load_config (load_config),
        .state       (state)
    );

    // ========================================================================
    // Yellow and red light timing and display
    // ========================================================================

    // Select the configured red duration (0) or fixed yellow duration (1).
    mux2 #(
        .width(4)
    ) u_time_mux (
        .d0  (time_red_on),
        .d1  (time_yellow_on),
        .sel (sel_r_y),
        .y   (ld_r_y_value)
    );

    // The two light periods share a modulo-16 down counter.
    // The control unit schedules asynchronous loading and uses the zero flag
    // to detect completion. The counter does not stop at zero.
    down_counter #(
        .width(4)
    ) u_down_counter (
        .clk (osc_1hz),
        .pl  (pl_r_y),
        .d   (ld_r_y_value),
        .q   (r_y_count),
        .tc  (end_r_y)
    );

    // Display the hexadecimal countdown only when enabled.
    hex_to_7seg_decoder u_hex_to_7seg_decoder (
        .num   (r_y_count),
        .en    (en_seg7),
        .seg_a (seg_a),
        .seg_b (seg_b),
        .seg_c (seg_c),
        .seg_d (seg_d),
        .seg_e (seg_e),
        .seg_f (seg_f),
        .seg_g (seg_g)
    );

    // ========================================================================
    // Guard time measurement
    // ========================================================================

    // The control unit resets and enables the counter, then stops counting
    // when the configured guard duration is reached.
    up_counter #(
        .width(3)
    ) u_up_counter (
        .clk (osc_1hz),
        .rst (rst_guard),
        .en  (en_guard),
        .q   (guard_count)
    );

    // Report equality; the comparator does not directly disable counting.
    comparator #(
        .width(3)
    ) u_guard_comparator (
        .a  (guard_count),
        .b  (time_guard),
        .eq (match_guard)
    );

    // ========================================================================
    // Pending request memory
    // ========================================================================

    // A rising edge stores logic 1. Repeated presses do not queue requests.
    // Clearing is asynchronous; a new rising edge is required afterward.
    // A request coinciding with an active reset can be discarded.
    dff u_request_register (
        .clk (button),
        .rst (rst_button),
        .d   (1'b1),
        .q   (button_mem)
    );
endmodule

`default_nettype wire
