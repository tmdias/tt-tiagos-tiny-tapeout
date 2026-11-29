// ============================================================================
// File        : tt_um_tmdias_traffic_light_controller.v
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
//   Top-level module for the Tiny Tapeout traffic light controller.
//   Integrates clock generation, reset synchronization, button debouncing,
//   timing configuration, and the dedicated controller. Maps the system
//   signals to the Tiny Tapeout I/O interface.
//   The nominal external clock frequency is 1024 Hz.
//
// ============================================================================

`timescale 1ns/1ps
`default_nettype none

module tt_um_tmdias_traffic_light_controller (
    // Tiny Tapeout dedicated inputs and outputs
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,

    // Tiny Tapeout bidirectional I/O
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,

    // Tiny Tapeout system signals
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    // Clock signals
    wire mclk;                       // 1024 Hz external clock
    wire osc_1hz;                    // 1 Hz timing reference
    wire osc_64hz;                   // 64 Hz button sampling clock

    // Internal system reset
    wire rst;                        // Active-high synchronized reset

    // Request signals
    wire button_in;                  // Raw button input
    wire button;                     // Debounced button signal

    // Configuration inputs and control
    wire [2:0] time_guard_in;
    wire [3:0] time_red_on_in;
    wire load_config;

    // Configured timing parameters
    wire [2:0] time_guard;
    wire [3:0] time_red_on_reg;
    wire [3:0] time_red_on;

    // Default red light duration (in seconds)
    localparam [3:0] time_red_on_default = 4'd9;

    // Traffic light signals
    wire red;
    wire yellow;
    wire green;

    // Seven-segment display signals
    wire seg_a;
    wire seg_b;
    wire seg_c;
    wire seg_d;
    wire seg_e;
    wire seg_f;
    wire seg_g;

    // Status and diagnostic signals
    wire       button_mem;
    wire       match_guard;
    wire [2:0] state;

    // ========================================================================
    // Input mapping
    // ========================================================================

    assign mclk           = clk;
    assign button_in      = ui_in[0];
    assign time_guard_in  = ui_in[3:1];
    assign time_red_on_in = ui_in[7:4];

    // ========================================================================
    // Reset synchronization
    // ========================================================================

    // Assert reset asynchronously and release it synchronously with mclk.
    reset_synchronizer u_reset_synchronizer (
        .clk   (mclk),
        .rst_n (rst_n),
        .rst   (rst)
    );

    // ========================================================================
    // Clock generation
    // ========================================================================

    // Derive the counter and button sampling clocks from mclk.
    clock_divider u_clock_divider (
        .clk      (mclk),
        .rst      (rst),
        .osc_1hz  (osc_1hz),
        .osc_64hz (osc_64hz)
    );

    // ========================================================================
    // Button conditioning
    // ========================================================================

    // Synchronize and filter the button before it clocks the request memory.
    button_debouncer u_button_debouncer (
        .clk        (osc_64hz),
        .rst        (rst),
        .button_in  (button_in),
        .button_out (button)
    );

    // ========================================================================
    // Timing configuration
    // ========================================================================

    // Capture both durations on the first active mclk edge after reset.
    // The control unit holds the configuration load command inactive during
    // normal operation, so changes to the switches have no effect until reset.
    register #(
        .width(3)
    ) u_time_guard_register (
        .clk (mclk),
        .rst (rst),
        .pl  (load_config),
        .d   (time_guard_in),
        .q   (time_guard)
    );

    register #(
        .width(4)
    ) u_time_red_on_register (
        .clk (mclk),
        .rst (rst),
        .pl  (load_config),
        .d   (time_red_on_in),
        .q   (time_red_on_reg)
    );

    // A zero configuration selects the default red duration of nine seconds.
    assign time_red_on = (time_red_on_reg == 4'd0) ?
                         time_red_on_default : time_red_on_reg;

    // ========================================================================
    // Traffic light controller
    // ========================================================================

    traffic_light_controller u_traffic_light_controller (
        .mclk        (mclk),
        .osc_1hz     (osc_1hz),
        .rst         (rst),
        .button      (button),
        .time_guard  (time_guard),
        .time_red_on (time_red_on),
        .red         (red),
        .yellow      (yellow),
        .green       (green),
        .seg_a       (seg_a),
        .seg_b       (seg_b),
        .seg_c       (seg_c),
        .seg_d       (seg_d),
        .seg_e       (seg_e),
        .seg_f       (seg_f),
        .seg_g       (seg_g),
        .button_mem  (button_mem),
        .match_guard (match_guard),
        .state       (state),
        .load_config (load_config)
    );

    // ========================================================================
    // Output mapping
    // ========================================================================

    // Dedicated outputs: segments a through g and pending-request point.
    assign uo_out = {button_mem, seg_g, seg_f, seg_e, seg_d,
                     seg_c, seg_b, seg_a};

    // Bidirectional outputs: lights, state, time base, guard comparison.
    assign uio_out = {match_guard, osc_1hz, state, green, yellow, red};
    assign uio_oe  = 8'b11111111;

    // The controller does not use ena or the bidirectional inputs.
    wire unused = &{1'b0, ena, uio_in};
endmodule

`default_nettype wire
