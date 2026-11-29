## How it works

### System overview

This project implements a dedicated digital controller for a vehicular traffic light. A pushbutton allows a user to request a temporary stop in vehicle traffic. Three active-high outputs control the green, yellow, and red lights. A seven-segment display indicates the remaining red time, and its decimal point indicates whether a request is pending.

The design is based on the first assessed assignment of the Fundamentals of Digital Systems (FSD) course at Instituto Superior de Engenharia de Lisboa (ISEL) for the 2026/2027 academic year. Originally intended for a CPLD implementation, it has been adapted and extended for ASIC implementation through Tiny Tapeout.

### Operating sequence

The original assignment specifies a six-second green guard period, a four-second yellow period, and a nine-second red period. The ASIC retains this operating sequence but allows the guard and red times to be configured.

1. **Green and guard period.** After initialization, the green light turns on and a guard period begins. This interval prevents a request from immediately interrupting the green phase. Requests received during the guard period are stored but are not serviced until the guard count is complete. If no request is pending, the light remains green indefinitely.
2. **Yellow period.** When the guard period has ended and a request is pending, the controller turns off the green light and turns on the yellow light. The request being serviced is cleared, and a four-tick countdown begins.
3. **Red period.** When the yellow countdown reaches zero, the controller turns off the yellow light and turns on the red light. The display shows the remaining red countdown. With the original settings, it counts down from 9 to 1, indicating how much time remains before vehicle traffic is allowed to proceed again.
4. **Return to green.** When the red countdown ends, the controller returns to green and starts a new guard period. Requests received during yellow or red are retained and cannot be serviced until this new guard period has ended.

The green phase therefore does not have a fixed total duration. It consists of a guard period followed, if necessary, by an indefinite wait for a request. Button presses do not restart or shorten the current yellow or red countdown.

### Request memory and display

The button input is active high and must be low when released. A rising edge of the debounced button signal records a request, regardless of the current light color. The request memory stores a single pending request; repeated presses before that request is serviced do not accumulate additional requests. Holding the button down does not generate repeated requests. The button must be released and pressed again to generate another rising edge.

The memory is cleared during initialization and when a request is serviced at the transition from green to yellow. As the request flip-flop has an asynchronous reset, a new debounced rising edge occurring while that reset is active can be lost.

The seven digit segments are enabled only in the red countdown state. They are blank during green, yellow, and initialization. The ASIC uses hexadecimal digits (0–9, A, b, C, d, E, F) to represent red countdown values up to 15 on a single digit. Zero may appear briefly at the end of the red period before the controller returns to green. The decimal point is independent of the digit segments and lights whenever a request is pending, even when the digit is blank.

### Timing configuration

| Parameter | Original assignment | ASIC configuration | Inputs |
| --- | --- | --- | --- |
| Green guard | 6 s | 0–7 ticks | `ui[3:1]` |
| Yellow | 4 s | 4 ticks (fixed) | None |
| Red | 9 s | 1–15 ticks; 0 selects 9 | `ui[7:4]` |

The configuration inputs are unsigned binary values, with the least significant bits at `ui[1]` and `ui[4]`, respectively. A zero guard setting permits servicing requests without waiting for a 1 Hz counting interval. A zero red setting selects the default value of nine ticks, not a zero-length red period.

During reset and initialization, all three lights are active as an initialization indication, the digit is blank, and the request memory is cleared. The two timing values are captured on the first rising edge of the main clock after internal reset is released. Normal operation then begins with green. Keep the configuration inputs stable before and during reset release. Later changes have no effect until another reset.

The nominal external clock (`clk`) is 1024 Hz. A free-running ten-bit divider generates a 1 Hz time base for both counters and a 64 Hz clock for button synchronization and debouncing. Timing settings specify the number of rising edges of the 1 Hz time base, not exact elapsed seconds. At the nominal clock frequency, a four-tick yellow countdown may last approximately three to four seconds, depending on its starting phase, plus small state-transition delays. The first nonzero guard period begins near the initial zero phase of the divider; its first tick occurs about half a second later. The same clock continues running across light transitions. Other external clock frequencies scale both the countdown and button-filter timing.

The debouncer uses a two-flip-flop synchronizer and requires three consecutive equal synchronized samples before changing its registered output. At 1024 Hz, the nominal response to a stable input transition is approximately 62.5–78.1 ms, depending on sampling phase.

### Internal architecture

The controller consists of an eight-state Moore finite state machine and six directly interconnected processing components: a two-input multiplexer, a four-bit down counter shared by the yellow and red periods, a three-bit up counter for the guard period, an equality comparator, a D flip-flop for the request memory, and a hexadecimal-to-seven-segment decoder. The control unit generates the asynchronous load and reset commands, enables the guard counter and display, and uses the counter and request status signals to determine state transitions.

The Tiny Tapeout top-level module adds reset synchronization, clock division, button conditioning, two timing configuration registers, and platform-specific I/O mapping. The down counter is loaded before its value is used; its initial contents need not be defined.

### Pin assignments and diagnostics

| Pins | Function |
| --- | --- |
| `ui[0]` | Request button (active high) |
| `ui[3:1]` | Guard configuration (bit 0 at `ui[1]`) |
| `ui[7:4]` | Red configuration (bit 0 at `ui[4]`) |
| `uo[6:0]` | Digit segments g through a (a at `uo[0]`) |
| `uo[7]` | Pending request / decimal point |
| `uio[0]` | Red light |
| `uio[1]` | Yellow light |
| `uio[2]` | Green light |
| `uio[5:3]` | Control state (bit 0 at `uio[3]`) |
| `uio[6]` | 1 Hz time base |
| `uio[7]` | Guard counter equals configured guard count |

The light, segment, decimal-point, and guard-equality outputs are active high. All eight bidirectional pins are configured as outputs. The user module does not use `ena` or the bidirectional inputs. The guard equality output is a comparator result, not a latched completion flag; for a zero guard setting it can also be high while the counter is reset.

| State code | State | Active lights |
| --- | --- | --- |
| 000 | Initialization and configuration | All three |
| 011 | Green guard | Green |
| 001 | Green, waiting for request | Green |
| 111 | Load yellow countdown | Yellow |
| 101 | Yellow | Yellow |
| 100 | Select red countdown | Red |
| 110 | Load red countdown | Red |
| 010 | Red countdown | Red |

The state code, 1 Hz time base, guard equality output, and decimal point can be monitored to observe the operation of the controller during demonstrations.

## How to test

### Initial setup

1. Select the project on the Tiny Tapeout demo board and configure the external clock to 1024 Hz.
2. Set `ui[0]` low and select the desired timing parameters. To reproduce the original assignment's count settings, set `ui[3:1] = 110` and `ui[7:4] = 0000` (or `1001` for an explicit red setting of nine).
3. Assert the active-low reset (`rst_n = 0`) and release it with the clock running. All three lights should be active during reset; afterward, only green should be active and the digit segments and decimal point should be off, with the button released.
4. When testing the button, hold both the pressed and released levels for at least 100 ms to allow the debouncer to respond.

### Functional checks

| Test | Expected behavior |
| --- | --- |
| No request | Green stays on after the guard count ends. |
| Request during guard | The decimal point turns on; green remains on until the guard count ends. |
| Request after guard | Green changes to yellow after button conditioning and control-state delays. |
| Yellow and red sequence | Yellow lasts four ticks, followed by the configured red countdown; the digit is visible only during the red countdown. |
| Request during yellow or red | The decimal point indicates a pending request; the current countdown continues, and the next request is serviced after the following guard period. Avoid the brief request-clear interval when performing this test. |
| Repeated presses while pending | Only one additional cycle is requested, provided all presses occur before the pending request is serviced. |
| Held button | No further cycle is requested solely because the button remains pressed. |
| Change configuration | Changes have no effect until reset. |
| Zero guard and maximum red | With guard set to 0 and red set to 15, no guard ticks are required and the red countdown starts at F. |
| Reset during operation | Pending requests are cleared and the selected configuration is loaded again; operation restarts with green. |

Use the diagnostic pins to correlate state changes with the 1 Hz rising edges. Allow for the phase-dependent timing described above rather than expecting exact wall-clock intervals from the start of every phase.

## External hardware

A Tiny Tapeout demo board or equivalent setup must provide a 1024 Hz clock, an active-low reset, seven configuration inputs, and an active-high pushbutton input. Use a pull-down or equivalent circuit if the button input would otherwise float when released. Connect the three light outputs to suitable red, yellow, and green indicators and the eight dedicated outputs to a compatible seven-segment display with decimal point. The segment signals are active high, suitable for a common-cathode display with appropriate driving circuitry; an active-low display requires inversion or a suitable driver.

Use appropriate current limiting and observe the board and ASIC electrical ratings. Verify the actual board revision, connector assignments, and display polarity before wiring. Do not drive the bidirectional pins externally while the project is selected. This is an educational demonstration circuit, not a safety-certified controller for use in road traffic.
