# File: timing_pnr.sdc
# Project: Tiny Tapeout - Traffic Light Controller
# Author: Tiago M Dias
# Copyright (c) 2026 Tiago M Dias
# SPDX-License-Identifier: Apache-2.0
#
# Physical implementation timing constraints.
# Use the primary clock during CTS to avoid the clock-tree
# synthesis failure on internally generated clocks.
# Enable all clock domains during timing repair.

if {[info exists ::env(STEP_ID)] &&
    $::env(STEP_ID) in {
        OpenROAD.ResizerTimingPostCTS
        OpenROAD.ResizerTimingPostGRT
    }} {

    puts "Timing constraints: all clock domains"
    source [file join [file dirname [info script]] timing.sdc]

} else {

    puts "Timing constraints: primary clock only"
    source $::env(SCRIPTS_DIR)/base.sdc
}
