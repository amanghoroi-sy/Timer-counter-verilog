
`timescale 1ns/1ps

module prescalar_reconfiguration_tb;

reg clk, rst;
reg s, enable, load, auto_reload, start, stop;
reg [31:0] terminal_count;
reg [31:0] load_counter;
reg [31:0] prescalar_value;
reg prescalar_load;

wire [31:0] Q;
wire timeout;

integer test_count;
integer pass_count;

up_down_counter #(.WIDTH(32)) dut (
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

always #5 clk = ~clk;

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
        end
    end
endtask

// Load a new prescaler configuration
task load_prescaler;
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

    clk = 0;
    rst = 0;

    s = 1;
    enable = 1;
    load = 0;
    auto_reload = 1;
    start = 0;
    stop = 0;

    terminal_count = 100;
    load_counter = 0;

    prescalar_value = 0;
    prescalar_load = 0;

    test_count = 0;
    pass_count = 0;

    $dumpfile("prescalar_reconfiguration.vcd");
    $dumpvars(0, prescalar_reconfiguration_tb);

    // TEST 1: Reset
    repeat(2) @(negedge clk);
    rst = 1;

    @(negedge clk);
    check(dut.active_prescalar_value == 0,
          "Reset disables prescaler");

    // TEST 2: Load prescaler = 5
    load_prescaler(5);

    $display("DEBUG: active=%0d counter=%0d tick=%0d",
        dut.active_prescalar_value,
        dut.prescalar_counter,
        dut.timer_tick);

    check(
        (dut.active_prescalar_value == 32'd5) &&
        (dut.prescalar_counter == 32'd0) &&
        (dut.timer_tick == 1'b0),
        "Prescaler 5 loaded and counter reset"
    );

    // TEST 3: Start timer
    @(negedge clk);
    start = 1;

    @(negedge clk);
    start = 0;

    // First tick
    wait(dut.timer_tick == 1);
    @(posedge clk);
    @(negedge clk);

    check(Q == 1, "Timer counts with prescaler 5");

    // TEST 4: Change prescaler from 5 to 3
    load_prescaler(3);

    check(
        (dut.active_prescalar_value == 32'd3) &&
        (dut.prescalar_counter == 32'd0) &&
        (dut.timer_tick == 1'b0),
        "Prescaler changed from 5 to 3"
    );

    // First tick with new prescaler
    wait(dut.timer_tick == 1);
    @(posedge clk);
    @(negedge clk);

    check(Q == 2, "Timer counts with new prescaler 3");

    // TEST 5: Disable prescaler
    load_prescaler(0);

    repeat(10) @(negedge clk);

    check(
        (dut.active_prescalar_value == 0) &&
        (dut.timer_tick == 0),
        "Prescaler zero disables tick generation"
    );

    check(Q == 2, "Timer holds when prescaler disabled");

    // TEST 6: Re-enable prescaler with value 4
    load_prescaler(4);

    check(dut.active_prescalar_value == 4,
          "Prescaler re-enabled with value 4");

    wait(dut.timer_tick == 1);
    @(posedge clk);
    @(negedge clk);

    check(Q == 3, "Timer counts after reconfiguration");

    // TEST 7: Timer remains running
    check(dut.running == 1, "Timer remains running");

    // SUMMARY
    $display("--------------------------------");
    $display("Tests passed: %0d/%0d",
             pass_count, test_count);
    $display("--------------------------------");

    if (pass_count == test_count)
        $display("ALL TESTS PASSED");
    else
        $display("SOME TESTS FAILED");

    #20;
    $finish;

end

endmodule
