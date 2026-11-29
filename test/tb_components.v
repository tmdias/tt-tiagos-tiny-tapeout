// ============================================================================
// File        : tb_components.v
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
// Description : Self-checking Icarus Verilog test for elementary circuits.
// ============================================================================
`timescale 1ns/1ps
`default_nettype none
module tb_components;
    reg clk, rst, pl, en, req_clk, req_rst, req_d;
    reg [3:0] d, num;
    reg [2:0] cmp_b;
    wire [3:0] down_q;
    wire [2:0] up_q;
    wire tc, eq, req_q;
    wire [6:0] seg;
    wire [3:0] mux_y;
    reg sel, display_en;
    integer i;

    down_counter #(.width(4)) u_down (
        .clk(clk), .pl(pl), .d(d), .q(down_q), .tc(tc)
    );
    up_counter #(.width(3)) u_up (
        .clk(clk), .rst(rst), .en(en), .q(up_q)
    );
    dff u_req (.clk(req_clk), .rst(req_rst), .d(req_d), .q(req_q));
    comparator #(.width(3)) u_cmp (.a(up_q), .b(cmp_b), .eq(eq));
    mux2 #(.width(4)) u_mux (.d0(d), .d1(num), .sel(sel), .y(mux_y));
    hex_to_7seg_decoder u_display (
        .num(num), .en(display_en),
        .seg_a(seg[0]), .seg_b(seg[1]), .seg_c(seg[2]), .seg_d(seg[3]),
        .seg_e(seg[4]), .seg_f(seg[5]), .seg_g(seg[6])
    );

    // Icarus-specific exit status makes failures visible to CI.
    task verify;
        input condition;
        input [8*100-1:0] message;
        begin
            if (condition !== 1'b1) begin
                $display("FAIL: %0s", message);
                $finish_and_return(1);
            end
        end
    endtask

    task tick;
        begin
            #10 clk = 1'b1;
            #10 clk = 1'b0;
            #10;
        end
    endtask

    function [6:0] expected_segments;
        input [3:0] digit;
        begin
            case (digit)
                0: expected_segments = 7'h3f;
                1: expected_segments = 7'h06;
                2: expected_segments = 7'h5b;
                3: expected_segments = 7'h4f;
                4: expected_segments = 7'h66;
                5: expected_segments = 7'h6d;
                6: expected_segments = 7'h7d;
                7: expected_segments = 7'h07;
                8: expected_segments = 7'h7f;
                9: expected_segments = 7'h6f;
                10: expected_segments = 7'h77;
                11: expected_segments = 7'h7c;
                12: expected_segments = 7'h39;
                13: expected_segments = 7'h5e;
                14: expected_segments = 7'h79;
                15: expected_segments = 7'h71;
                default: expected_segments = 0;
            endcase
        end
    endfunction

    initial begin
        clk = 0; rst = 0; pl = 0; en = 0;
        req_clk = 0; req_rst = 0; req_d = 1;
        d = 0; num = 0; cmp_b = 0; sel = 0; display_en = 0;
        #10 rst = 1; req_rst = 1;
        #10;
        verify(up_q == 0 && req_q == 0, "asynchronous reset");
        rst = 0; req_rst = 0;

        // Exercise every load value without a clock edge, then check decrement.
        for (i = 0; i < 16; i = i + 1) begin
            d = i[3:0];
            #10 pl = 1;
            #10;
            verify(down_q == d && tc == (d == 0), "asynchronous load and zero detection");
            tick;
            verify(down_q == d, "parallel load priority");
            pl = 0;
            #10;
            tick;
            verify(down_q == ((i + 15) % 16), "decrement and modulo wrap");
        end

        // Check the up counter's enable, equality, and modulo wrap.
        en = 1;
        for (i = 1; i <= 8; i = i + 1) begin
            tick;
            cmp_b = i[2:0];
            #10;
            verify(up_q == i[2:0] && eq == 1, "up count and equality");
            cmp_b = i[2:0] ^ 3'b001;
            #10;
            verify(eq == 0, "comparator inequality");
        end
        en = 0;
        tick;
        verify(up_q == 0, "up counter hold");

        // Check all sixteen display codes, blanking, and both mux choices.
        for (i = 0; i < 16; i = i + 1) begin
            num = i[3:0]; d = ~num;
            sel = 0; display_en = 1;
            #10;
            verify(seg == expected_segments(num) && mux_y == d, "display and mux d0");
            sel = 1; display_en = 0;
            #10;
            verify(seg == 0 && mux_y == num, "blanking and mux d1");
        end

        req_clk = 1;
        #10;
        verify(req_q == 1, "request rising edge");
        req_rst = 1;
        #10;
        verify(req_q == 0, "request asynchronous clear");
        req_rst = 0;
        #10;
        verify(req_q == 0, "held request input does not retrigger");
        req_clk = 0;
        #10 req_clk = 1;
        #10;
        verify(req_q == 1, "new rising edge records a new request");
        $display("PASS: elementary component tests");
        $finish;
    end
endmodule
`default_nettype wire
