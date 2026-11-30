# File: timing.sdc
# Project: Tiny Tapeout - Traffic Light Controller
# Author: Tiago M Dias
# Copyright (c) 2026 Tiago M Dias
# SPDX-License-Identifier: Apache-2.0
#
# Timing constraints for the generated clocks.

# Preserve LibreLane's default timing and electrical constraints.
source $::env(SCRIPTS_DIR)/base.sdc

# Locate the driver of an internal clock net.
# Avoid dependencies on synthesis-generated instance names.
proc clock_driver {net_name} {
    set nets [get_nets $net_name]

    if {[llength $nets] != 1} {
        error "Expected one clock net: $net_name"
    }

    set pins [get_pins -of_objects $nets \
        -filter "direction==output"]

    if {[llength $pins] != 1} {
        error "Expected one clock driver: $net_name"
    }

    return [lindex $pins 0]
}

# Clock sources.
set mclk_pin [get_ports clk]
set osc_1hz_pin [clock_driver osc_1hz]
set osc_64hz_pin [clock_driver osc_64hz]
set button_pin [clock_driver button]

# Generated clocks.
# Explicit edges preserve the relative phase of the divider outputs.
create_generated_clock -name osc_1hz \
    -source $mclk_pin \
    -edges {1023 2047 3071} \
    $osc_1hz_pin

create_generated_clock -name osc_64hz \
    -source $mclk_pin \
    -edges {15 31 47} \
    $osc_64hz_pin

# Conservative timing model for the nonperiodic request event.
create_generated_clock -name button_event \
    -source $osc_64hz_pin \
    -divide_by 1 \
    $button_pin

# Apply clock uncertainty to all clock domains.
set_clock_uncertainty \
    $::env(CLOCK_UNCERTAINTY_CONSTRAINT) [all_clocks]

# Preserve LibreLane's clock propagation policy.
if {[info exists ::env(OPENLANE_SDC_IDEAL_CLOCKS)] &&
    $::env(OPENLANE_SDC_IDEAL_CLOCKS)} {
    unset_propagated_clock [all_clocks]
} else {
    set_propagated_clock [all_clocks]
}
