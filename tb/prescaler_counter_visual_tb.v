
`timescale 1ns/1ps

module prescaler_counter_visual_tb;

reg clk, rst;
reg enable, start, stop, load;
reg s, auto_reload;
reg prescalar_load;

reg [31:0] prescalar_value;
reg [3:0] terminal_count;
reg [3:0] load_counter;

wire [3:0] Q;
wire timeout;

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

// Internal signal monitoring
wire [31:0] prescalar_counter = dut.prescalar_counter;
wire [31:0] active_prescalar_value = dut.active_prescalar_value;
wire timer_tick = dut.timer_tick;
wire running = dut.running;
wire expired = dut.expired;

// 100 MHz clock: 10 ns period
initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

initial begin

    $dumpfile("prescaler_counter_visual.vcd");
    $dumpvars(0, prescaler_counter_visual_tb);

    rst = 0;
    enable = 1;
    start = 0;
    stop = 0;
    load = 0;
    prescalar_load = 0;

    s = 1;
    auto_reload = 1;

    prescalar_value = 5;
    terminal_count = 5;
    load_counter = 0;

    // Release reset
    #12;
    rst = 1;

    // Configure prescaler
    @(negedge clk);
    prescalar_load = 1;

    @(negedge clk);
    prescalar_load = 0;

    // Load starting count
    @(negedge clk);
    load = 1;

    @(negedge clk);
    load = 0;

    // Start timer
    start = 1;

    @(negedge clk);
    start = 0;

    // Observe counting and auto-reload
    repeat (45) @(posedge clk);

    // Pause main timer
    @(negedge clk);
    enable = 0;

    repeat (15) @(posedge clk);

    // Resume main timer
    @(negedge clk);
    enable = 1;

    repeat (25) @(posedge clk);

    // Stop timer
    @(negedge clk);
    stop = 1;

    @(negedge clk);
    stop = 0;

    repeat (10) @(posedge clk);

    $display("Final Q = %0d", Q);
    $display("Final timeout = %b", timeout);
    $display("Final running = %b", running);

    $finish;

end

// Watchdog
initial begin
    #2000;
    $fatal(1, "Simulation watchdog timeout");
end

endmodule
