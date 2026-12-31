
`timescale 1ns/1ps

module timer_regression_tb;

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

// --------------------------------
// Test checking task
// --------------------------------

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

// --------------------------------
// Reset task
// --------------------------------

task reset_dut;
    begin
        @(negedge clk);
        rst = 0;

        repeat(2) @(negedge clk);

        rst = 1;

        @(negedge clk);
    end
endtask

// --------------------------------
// Prescaler configuration task
// --------------------------------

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

// --------------------------------
// Timer tick task
// --------------------------------

task timer_step;
    begin
        wait(dut.timer_tick == 1);

        @(posedge clk);
        @(negedge clk);
    end
endtask

// --------------------------------
// Main test sequence
// --------------------------------

initial begin

    clk = 0;
    rst = 0;

    s = 1;
    enable = 1;
    load = 0;
    auto_reload = 1;
    start = 0;
    stop = 0;

    terminal_count = 10;
    load_counter = 0;

    prescalar_value = 0;
    prescalar_load = 0;

    test_count = 0;
    pass_count = 0;

    $dumpfile("timer_regression.vcd");
    $dumpvars(0, timer_regression_tb);

    // ==================================
    // TEST 1: RESET
    // ==================================

    repeat(2) @(negedge clk);
    rst = 1;

    @(negedge clk);

    check(Q == 0, "Reset clears timer count");
    check(timeout == 0, "Reset clears timeout");
    check(dut.running == 0, "Reset stops timer");
    check(dut.expired == 0, "Reset clears expired flag");

    // ==================================
    // TEST 2: LOAD
    // ==================================

    load_counter = 5;
    load = 1;

    @(negedge clk);
    load = 0;

    check(Q == 5, "Load operation loads counter");
    check(dut.running == 0, "Load stops timer");

    // ==================================
    // TEST 3: PRESCALER
    // ==================================

    configure_prescaler(2);

    check(dut.active_prescalar_value == 2,
          "Prescaler configuration loaded");

    check(dut.prescalar_counter == 0,
          "Prescaler counter reset after load");

    // ==================================
    // TEST 4: START AND UP COUNTING
    // ==================================

    s = 1;
    terminal_count = 10;
    auto_reload = 1;

    @(negedge clk);
    start = 1;

    @(negedge clk);
    start = 0;

    check(dut.running == 1, "Start enables timer");

    timer_step;
    check(Q == 6, "Up counter increments");

    timer_step;
    check(Q == 7, "Up counter increments again");

    // ==================================
    // TEST 5: ENABLE PAUSE AND RESUME
    // ==================================

    enable = 0;

    repeat(8) @(negedge clk);

    check(Q == 7, "Enable low pauses timer");

    enable = 1;

    timer_step;

    check(Q == 8, "Timer resumes after enable");

    // ==================================
    // TEST 6: MANUAL STOP AND RESTART
    // ==================================

    @(negedge clk);
    stop = 1;

    @(negedge clk);
    stop = 0;

    check(dut.running == 0, "Stop disables timer");

    repeat(6) @(negedge clk);

    check(Q == 8, "Stopped timer holds count");

    @(negedge clk);
    start = 1;

    @(negedge clk);
    start = 0;

    check(dut.running == 1, "Timer restarts");

    timer_step;

    check(Q == 9, "Timer counts after restart");

    // ==================================
    // TEST 7: UP AUTO RELOAD
    // ==================================

    load_counter = 9;
    load = 1;

    @(negedge clk);
    load = 0;

    terminal_count = 10;
    auto_reload = 1;

    @(negedge clk);
    start = 1;

    @(negedge clk);
    start = 0;

    timer_step;

    check(Q == 10, "Up counter reaches terminal count");

    timer_step;

    check(Q == 0, "Up counter auto reloads to zero");
    check(timeout == 1, "Up timeout pulse asserted");

    @(negedge clk);

    check(timeout == 0, "Up timeout pulse clears");

    // ==================================
    // TEST 8: DOWN AUTO RELOAD
    // ==================================

    load_counter = 2;
    load = 1;

    @(negedge clk);
    load = 0;

    s = 0;
    auto_reload = 1;
    terminal_count = 3;

    @(negedge clk);
    start = 1;

    @(negedge clk);
    start = 0;

    timer_step;

    check(Q == 1, "Down counter decrements");

    timer_step;

    check(Q == 0, "Down counter reaches zero");

    timer_step;

    check(Q == 3, "Down counter auto reloads");

    check(timeout == 1, "Down timeout pulse asserted");

    // ==================================
    // TEST 9: NO AUTO RELOAD
    // ==================================

    load_counter = 0;
    load = 1;

    @(negedge clk);
    load = 0;

    s = 1;
    terminal_count = 2;
    auto_reload = 0;

    @(negedge clk);
    start = 1;

    @(negedge clk);
    start = 0;

    timer_step;
    check(Q == 1, "Non-reload up counting");

    timer_step;
    check(Q == 2, "Non-reload reaches terminal");

    timer_step;

    check(Q == 2, "Non-reload holds terminal count");
    check(timeout == 1, "Non-reload timeout asserted");
    check(dut.running == 0, "Timer stops after expiration");
    check(dut.expired == 1, "Expired flag asserted");

    // ==================================
    // TEST 10: NO REPEATED TIMEOUT
    // ==================================

    repeat(8) @(negedge clk);

    check(timeout == 0, "Timeout does not repeat");
    check(Q == 2, "Expired timer holds count");

    // ==================================
    // TEST 11: RUNTIME PRESCALER CHANGE
    // ==================================

    // Load a fresh timer count
    load_counter = 0;
    load = 1;

    @(negedge clk);
    load = 0;

    s = 1;
    auto_reload = 1;
    terminal_count = 100;

    configure_prescaler(5);

    @(negedge clk);
    start = 1;

    @(negedge clk);
    start = 0;

    timer_step;

    check(Q == 1, "Timer counts with prescaler 5");

    // Change prescaler while running
    configure_prescaler(3);

    check(dut.active_prescalar_value == 3,
          "Runtime prescaler changed to 3");

    check(dut.prescalar_counter == 0,
          "Prescaler counter reset on reconfiguration");

    timer_step;

    check(Q == 2, "Timer counts with new prescaler");

    // Disable prescaler
    configure_prescaler(0);

    repeat(8) @(negedge clk);

    check(Q == 2, "Timer holds when prescaler disabled");

    // Re-enable prescaler
    configure_prescaler(4);

    timer_step;

    check(Q == 3, "Timer resumes after prescaler re-enable");

    check(dut.running == 1,
          "Timer remains running after reconfiguration");

    // ==================================
    // FINAL SUMMARY
    // ==================================

    $display("");
    $display("==================================");
    $display(" TIMER REGRESSION SUMMARY");
    $display("==================================");

    $display("Tests passed: %0d/%0d",
             pass_count, test_count);

    if (pass_count == test_count)
        $display("ALL TESTS PASSED");
    else
        $display("SOME TESTS FAILED");

    $display("==================================");

    #20;
    $finish;

end

endmodule
