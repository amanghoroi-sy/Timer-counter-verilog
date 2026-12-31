
`timescale 1ns/1ps

module prescaler_tb;

reg clk, rst;
reg [31:0] prescalar_value;
reg prescalar_load;

wire [3:0] Q;
wire timeout;

reg s, enable, load, auto_reload, start, stop;
reg [3:0] terminal_count;
reg [3:0] load_counter;

wire [31:0] prescalar_counter = dut.prescalar_counter;
wire [31:0] active_prescalar_value = dut.active_prescalar_value;
wire timer_tick = dut.timer_tick;

integer tick_count;
integer test_count;
integer pass_count;

// DUT
up_down_counter #(.WIDTH(4)) dut (
    .clk(clk),
    .rst(rst),
    .Q(Q),
    .s(s),
    .enable(enable),
    .terminal_count(terminal_count),
    .load(load),
    .load_counter(load_counter),
    .timeout(timeout),
    .auto_reload(auto_reload),
    .start(start),
    .stop(stop),
    .prescalar_value(prescalar_value),
    .prescalar_load(prescalar_load)
);

// Clock: 10 ns period
initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

// Count timer_tick pulses
always @(posedge clk) begin
    if (rst && timer_tick)
        tick_count = tick_count + 1;
end

// Check task
task check;
    input condition;
    input [255:0] message;
    begin
        test_count = test_count + 1;

        if (condition === 1'b1) begin
            pass_count = pass_count + 1;
            $display("PASS: %0s", message);
        end
        else begin
            $display("FAIL: %0s", message);
            $fatal(1, "TEST FAILED");
        end
    end
endtask

// Load prescaler configuration
task configure_prescaler;
    input [31:0] value;
    begin
        @(negedge clk);
        prescalar_value = value;
        prescalar_load = 1;

        @(negedge clk);
        prescalar_load = 0;
    end
endtask

initial begin

    tick_count = 0;
    test_count = 0;
    pass_count = 0;

    rst = 0;
    prescalar_value = 5;
    prescalar_load = 0;

    s = 1;
    enable = 0;
    load = 0;
    auto_reload = 0;
    start = 0;
    stop = 0;

    terminal_count = 5;
    load_counter = 0;

    $dumpfile("prescaler.vcd");
    $dumpvars(0, prescaler_tb);

    // TEST 1: Asynchronous reset
    #2;

    check(
        prescalar_counter == 0 &&
        timer_tick == 0 &&
        active_prescalar_value == 0,
        "Asynchronous prescaler reset"
    );

    // Release reset
    @(negedge clk);
    rst = 1;

    // TEST 2: Configure prescaler = 5
    configure_prescaler(5);

    check(
        active_prescalar_value == 5 &&
        prescalar_counter == 0,
        "Prescaler value 5 loaded"
    );

    // TEST 3: First tick after five clocks
    repeat (5) @(posedge clk);
    #1;

    check(
        timer_tick == 1 &&
        prescalar_counter == 0,
        "First tick after five clocks"
    );

    // TEST 4: One-cycle pulse
    @(posedge clk);
    #1;

    check(timer_tick == 0,
          "Timer tick is one clock cycle wide");

    // TEST 5: Repeated ticks
    repeat (9) @(posedge clk);
    #1;

    check(tick_count == 2,
          "Repeated prescaler tick generation");

    // TEST 6: Disable prescaler
    configure_prescaler(0);

    repeat (10) @(posedge clk);
    #1;

    check(
        timer_tick == 0 &&
        prescalar_counter == 0,
        "Zero prescaler disables ticks"
    );

    // TEST 7: Change prescaler to 3
    configure_prescaler(3);

    repeat (3) @(posedge clk);
    #1;

    check(
        timer_tick == 1 &&
        prescalar_counter == 0,
        "Prescaler value 3 generates tick"
    );

    // TEST 8: Asynchronous reset during operation
    #2 rst = 0;
    #1;

    check(
        prescalar_counter == 0 &&
        timer_tick == 0 &&
        active_prescalar_value == 0,
        "Asynchronous reset during operation"
    );

    // Summary
    $display("");
    $display("==============================");
    $display(" PRESCALER TEST SUMMARY");
    $display("==============================");

    $display("Tests passed: %0d/%0d",
             pass_count, test_count);

    if (pass_count == test_count)
        $display("ALL TESTS PASSED");
    else
        $fatal(1, "PRESCALER REGRESSION FAILED");

    $display("==============================");

    $finish;

end

// Watchdog
initial begin
    #2000;
    $fatal(1, "Simulation watchdog timeout");
end

endmodule
