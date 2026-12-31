
`timescale 1ns/1ps

module up_down_counter_tb;

parameter WIDTH = 4;

reg clk, rst;
reg s, enable, load, auto_reload;
reg start, stop;
reg [WIDTH-1:0] terminal_count;
reg [WIDTH-1:0] load_counter;
reg [31:0] prescalar_value;
reg prescalar_load;

wire [WIDTH-1:0] Q;
wire timeout;
wire running = dut.running;

integer pass_count;
integer test_count;

// DUT
up_down_counter #(.WIDTH(WIDTH)) dut (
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

// Clock generation
initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

// Self-checking task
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
            $display("FAIL: %0s | Q=%0d timeout=%b running=%b",
                     message, Q, timeout, running);
            $fatal(1, "TEST FAILED");
        end
    end
endtask

// Wait for a counter value
task wait_for_Q;
    input [WIDTH-1:0] expected;
    integer cycles;
    begin
        cycles = 0;

        while ((Q !== expected) && (cycles < 100)) begin
            @(posedge clk);
            #1;
            cycles = cycles + 1;
        end

        if (Q !== expected)
            $fatal(1, "Timeout waiting for Q=%0d, actual Q=%0d",
                   expected, Q);
    end
endtask

// Main test sequence
initial begin

    pass_count = 0;
    test_count = 0;

    rst = 0;
    enable = 0;
    load = 0;
    start = 0;
    stop = 0;
    s = 1;
    auto_reload = 0;

    terminal_count = 5;
    load_counter = 0;

    prescalar_value = 1;
    prescalar_load = 0;

    $dumpfile("up_down_counter.vcd");
    $dumpvars(0, up_down_counter_tb);

    // TEST 1: RESET
    repeat (2) @(negedge clk);

    check(Q == 0 && timeout == 0 && running == 0,
          "Asynchronous reset");

    // Release reset and load prescaler
    rst = 1;
    prescalar_load = 1;

    @(negedge clk);
    prescalar_load = 0;

    check(dut.active_prescalar_value == 1,
          "Prescaler configuration loaded");

    // TEST 2: LOAD
    load_counter = 2;
    load = 1;

    @(posedge clk);
    #1;

    check(Q == 2 && running == 0,
          "Counter load");

    @(negedge clk);
    load = 0;

    // TEST 3: START
    start = 1;

    @(posedge clk);
    #1;

    check(running == 1 && Q == 2,
          "Timer start");

    @(negedge clk);
    start = 0;
    enable = 1;

    // TEST 4: UP COUNTING
    wait_for_Q(3);

    check(Q == 3, "Up counting");

    // TEST 5: PAUSE
    @(negedge clk);
    enable = 0;

    repeat (3) @(posedge clk);
    #1;

    check(Q == 3 && running == 1,
          "Pause using enable");

    // TEST 6: RESUME
    @(negedge clk);
    enable = 1;

    wait_for_Q(4);

    check(Q == 4, "Resume counting");

    // TEST 7: MANUAL STOP
    @(negedge clk);
    stop = 1;

    @(posedge clk);
    #1;

    check(running == 0 && Q == 4,
          "Manual stop");

    @(negedge clk);
    stop = 0;

    repeat (3) @(posedge clk);
    #1;

    check(Q == 4 && running == 0,
          "Counter holds after stop");

    // TEST 8: RESTART
    @(negedge clk);
    start = 1;

    @(posedge clk);
    #1;

    check(running == 1, "Restart after manual stop");

    @(negedge clk);
    start = 0;

    wait_for_Q(5);

    check(Q == 5, "Counting after restart");

    // TEST 9: TIMEOUT WITHOUT AUTO RELOAD
    wait (timeout == 1);
    #1;

    check(Q == 5 && running == 0,
          "Timeout stops timer");

    @(negedge clk);
    #1;

    check(timeout == 0, "Timeout is a one-cycle pulse");

    // TEST 10: START AFTER EXPIRATION
    @(negedge clk);
    start = 1;

    @(posedge clk);
    #1;

    check(running == 1, "Start after expiration");

    @(negedge clk);
    start = 0;

    repeat (3) @(posedge clk);
    #1;

    check(Q == 5 && timeout == 0,
          "Expired timer does not count again");

    // TEST 11: FRESH LOAD
    @(negedge clk);
    enable = 0;
    load = 1;
    load_counter = 2;

    @(posedge clk);
    #1;

    check(Q == 2 && running == 0 && dut.expired == 0,
          "Fresh load clears expired state");

    @(negedge clk);
    load = 0;

    // TEST 12: UP AUTO RELOAD
    terminal_count = 4;
    load_counter = 3;
    auto_reload = 1;
    s = 1;
    enable = 1;

    @(negedge clk);
    load = 1;

    @(posedge clk);
    #1;

    @(negedge clk);
    load = 0;
    start = 1;

    @(posedge clk);
    #1;

    @(negedge clk);
    start = 0;

    wait_for_Q(4);

    wait (timeout == 1);
    #1;

    check(Q == 0 && running == 1,
          "Up counter auto reloads to zero");

    // TEST 13: DOWN AUTO RELOAD
    enable = 0;

    @(negedge clk);
    load = 1;
    load_counter = 1;
    terminal_count = 3;
    s = 0;

    @(posedge clk);
    #1;

    @(negedge clk);
    load = 0;
    start = 1;
    enable = 1;

    @(posedge clk);
    #1;

    @(negedge clk);
    start = 0;

    wait_for_Q(0);

    wait (timeout == 1);
    #1;

    check(Q == 3 && running == 1,
          "Down counter auto reloads to terminal count");

    // TEST 14: ASYNCHRONOUS RESET
    #2 rst = 0;
    #1;

    check(Q == 0 && timeout == 0 && running == 0,
          "Asynchronous reset during operation");

    // FINAL SUMMARY
    $display("");
    $display("================================");
    $display(" TIMER/COUNTER TEST SUMMARY");
    $display("================================");
    $display("Tests passed: %0d/%0d",
             pass_count, test_count);

    if (pass_count == test_count)
        $display("ALL TESTS PASSED");
    else
        $display("SOME TESTS FAILED");

    $display("================================");

    $finish;

end

// Simulation watchdog
initial begin
    #10000;
    $fatal(1, "Simulation watchdog: timeout");
end

endmodule
