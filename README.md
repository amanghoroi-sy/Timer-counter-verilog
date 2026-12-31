# Timer-counter-verilog

A configurable verilog timer and up/down counter with a programmable prescaler, automatic reload, timeout detection, and runtime prescaler reconfiguration.

# Features 

1. Parameterized counter width (WIDTH).
2. Up-counting and down-counting modes.
3. Programmable 32-bit prescaler.
4. Runtime prescaler configuration.
5. Start, stop, load, and enable controls.
6. Automatic reload functionality.
7. Timeout pulse generation.
8. Active-low asynchronous reset.
9. Prescaler can be disabled by setting its value to zero.

# Architecture 

The design consists of two main functional blocks:

1. Prescaler

   1. Divides the input clock to generate periodic timer ticks.
   2. A prescaler value of N generates a tick every N clock cycles.
   3. Supports runtime reconfiguration through prescalar_load.
   4. Resets its internal counter when a new prescaler value is loaded.

2. Up/Down Counter

   1. Supports both incrementing and decrementing operations.
   2. Uses the generated timer tick to control counting.
   3. Supports manual loading, starting, stopping, and pausing.
   4. Generates a timeout pulse when the configured terminal condition is reached.
   5. Supports automatic reload or stopping after timeout.

# Counting Behavior

1. Up-counting mode (s = 1)

   1. Counter increments on each enabled timer tick.
   2. At terminal_count, the timeout signal is asserted.
   3. With automatic reload enabled, the counter returns to zero.
   4. Otherwise, the counter stops at the terminal count.
   
2. Down-counting mode (s = 0)

   1. Counter decrements on each enabled timer tick.
   2. At zero, the timeout signal is asserted.
   3. With automatic reload enabled, the counter reloads terminal_count.
   4. Otherwise, the counter stops at zero.

# Tools Used

1. Verilog HDL
2. AMD Xilinx Vivado 2026.2
3. Vivado XSim Simulator
4. ChatGPT (assistance in testbench and debugging)


**Author**

**Aman Ghoroi**

















   

