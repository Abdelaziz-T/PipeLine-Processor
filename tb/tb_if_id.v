
`timescale 1ns/1ps

module tb_if_id;

    reg clk;
    reg reset;
    reg enable;
    reg flush;
    reg valid_in;
    reg [63:0] pc_in;
    reg [31:0] instruction_in;

    wire valid_out;
    wire [63:0] pc_out;
    wire [31:0] instruction_out;

    IF_ID uut (
        .clk(clk),
        .reset(reset),
        .enable(enable),
        .flush(flush),
        .valid_in(valid_in),
        .pc_in(pc_in),
        .instruction_in(instruction_in),
        .valid_out(valid_out),
        .pc_out(pc_out),
        .instruction_out(instruction_out)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin

        // Initial values
        reset = 1;
        enable = 0;
        flush = 0;
        valid_in = 0;
        pc_in = 0;
        instruction_in = 0;

        // Test 1: Reset
        @(posedge clk);
        #1;

        if (valid_out !== 1'b0 || pc_out !== 64'd0 ||
            instruction_out !== 32'd0)
            $display("FAIL: Reset");
        else
            $display("PASS: Reset");

        // Test 2: Capture
        reset = 0;
        enable = 1;
        valid_in = 1;
        pc_in = 64'd100;
        instruction_in = 32'h00A50533;

        @(posedge clk);
        #1;

        if (valid_out !== 1'b1 || pc_out !== 64'd100 ||
            instruction_out !== 32'h00A50533)
            $display("FAIL: Capture");
        else
            $display("PASS: Capture");

        // Test 3: Hold
        enable = 0;
        valid_in = 0;
        pc_in = 64'd200;
        instruction_in = 32'hFFFFFFFF;

        @(posedge clk);
        #1;

        if (valid_out !== 1'b1 || pc_out !== 64'd100 ||
            instruction_out !== 32'h00A50533)
            $display("FAIL: Hold");
        else
            $display("PASS: Hold");

        // Test 4: Flush
        flush = 1;

        @(posedge clk);
        #1;

        if (valid_out !== 1'b0 || pc_out !== 64'd0 ||
            instruction_out !== 32'd0)
            $display("FAIL: Flush");
        else
            $display("PASS: Flush");

        $display("All IF_ID tests completed.");
        $finish;

    end

endmodule
