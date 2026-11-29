// File        : tb.v
// Project     : Tiny Tapeout - Traffic Light Controller
// Author      : Tiago M Dias
// Affiliation : Instituto Superior de Engenharia de Lisboa (ISEL)
// Email       : tiago.dias@isel.pt
// Date        : 2026-11-29
// Revision    : 1.0
// Copyright (c) 2026 Tiago M Dias
// SPDX-License-Identifier: Apache-2.0
// Description : Simulation wrapper for the RTL and gate-level netlist.
`default_nettype none
`timescale 1ns/1ps
module tb;
    reg clk, rst_n, ena;
    reg [7:0] ui_in, uio_in;
    wire [7:0] uo_out, uio_out, uio_oe;
`ifdef GL_TEST
    wire VPWR = 1'b1;
    wire VGND = 1'b0;
`endif
    tt_um_tmdias_traffic_light_controller user_project (
`ifdef GL_TEST
        .VPWR(VPWR),
        .VGND(VGND),
`endif
        .clk(clk), .rst_n(rst_n), .ena(ena),
        .ui_in(ui_in), .uo_out(uo_out),
        .uio_in(uio_in), .uio_out(uio_out), .uio_oe(uio_oe)
    );
    initial begin
        $dumpfile("tb.fst");
        $dumpvars(0, tb);
    end
endmodule
`default_nettype wire
