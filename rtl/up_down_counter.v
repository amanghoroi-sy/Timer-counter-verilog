module up_down_counter 
#(parameter WIDTH = 32)
(clk, rst, Q, s,enable, terminal_count, load, load_counter,
timeout, auto_reload, start, stop, prescalar_value, prescalar_load);

input clk, rst, s, enable, load, auto_reload, start, stop;
input [WIDTH -1 :0] terminal_count;
input [WIDTH -1 :0] load_counter;
input [31:0] prescalar_value;
input prescalar_load;

output reg [WIDTH -1:0] Q;
output reg timeout;

reg [31:0] active_prescalar_value;
reg [31:0] prescalar_counter;
reg timer_tick;
reg expired;
reg running;

always @(posedge clk or negedge rst) begin
    if (!rst) begin
        prescalar_counter <= 0;
        timer_tick <= 0;
        active_prescalar_value <= 0;
    end

    else if (prescalar_load) begin
        active_prescalar_value <= prescalar_value;
        prescalar_counter <= 0;
        timer_tick <= 0;
    end

    else begin
        timer_tick <= 0;

        if (active_prescalar_value == 0) begin
            prescalar_counter <= 0;
        end

        else if (prescalar_counter == active_prescalar_value - 1'b1) begin
            prescalar_counter <=0;
            timer_tick <= 1;
        end
        else begin
            prescalar_counter <= prescalar_counter + 1'b1;
        end

    end
end

always @(posedge clk or negedge rst) begin
    if (rst == 0) begin
        Q <=0;
        timeout <= 0;
        expired <= 0;
        running <= 0;
    end

    else begin
        timeout <= 0;

        if (load) begin
            Q<= load_counter;
            expired <= 0;
            running <=0;
        end
        else if (stop) begin
            running <= 0;
        end

        else if (start) begin
            running <= 1;
        end

    else if (enable && running && timer_tick && !prescalar_load) begin
        if(s) begin
        if (Q == terminal_count) begin
            if (!expired) begin
                
            if (auto_reload) begin
                Q <= {WIDTH{1'b0}};
            end
            else begin
                Q <= terminal_count;
                expired <= 1;
                running <= 0;
            end
                timeout <= 1;
            end
        end else begin
            Q <= Q + 1'b1;
        end
    end
    else begin
        if (Q == {WIDTH{1'b0}}) begin
            if (!expired) begin
            if (auto_reload) begin
                Q <= terminal_count;
            end
            else begin
                Q <= {WIDTH{1'b0}};
                expired <=1;
                running <= 0;
            end
                timeout <= 1;
            end
        end else begin
            Q <= Q - 1'b1;
        end
    end
    end
    end
end


endmodule