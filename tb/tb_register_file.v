`timescale 1ns/1ps

module tb_register_file;
    reg clk, reset;
    reg [4:0] rs1, rs2, rd;
    reg [63:0] write_data;
    reg RegWrite;
    wire [63:0] read_data1, read_data2;

    RegisterFile dut (
        .clk(clk), .reset(reset),
        .rs1(rs1), .rs2(rs2), .rd(rd),
        .write_data(write_data), .RegWrite(RegWrite),
        .read_data1(read_data1), .read_data2(read_data2)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("tb_register_file.vcd");
        $dumpvars(0, tb_register_file);

        clk = 1'b0;
        reset = 1'b1;
        rs1 = 5'd0;
        rs2 = 5'd0;
        rd = 5'd0;
        write_data = 64'd0;
        RegWrite = 1'b0;

        @(posedge clk);
        #1;
        if (read_data1 !== 64'd0 || read_data2 !== 64'd0)
            $fatal(1, "Register file reset/x0 check failed");

        reset = 1'b0;
        rs1 = 5'd7;
        rs2 = 5'd7;
        rd = 5'd7;
        write_data = 64'h1234_5678_9ABC_DEF0;
        RegWrite = 1'b1;
        #1;
        if (read_data1 !== write_data || read_data2 !== write_data)
            $fatal(1, "Same-cycle write-through check failed");

        @(posedge clk);
        #1;
        RegWrite = 1'b0;
        rd = 5'd0;
        #1;
        if (read_data1 !== 64'h1234_5678_9ABC_DEF0 ||
            read_data2 !== 64'h1234_5678_9ABC_DEF0)
            $fatal(1, "Asynchronous register read after write failed");

        // Writes to x0 must be ignored and both read ports must remain zero.
        rs1 = 5'd0;
        rs2 = 5'd0;
        rd = 5'd0;
        write_data = 64'hFFFF_FFFF_FFFF_FFFF;
        RegWrite = 1'b1;
        @(posedge clk);
        #1;
        RegWrite = 1'b0;
        if (read_data1 !== 64'd0 || read_data2 !== 64'd0)
            $fatal(1, "x0 write protection check failed");

        // A later synchronous reset must clear a previously written register.
        reset = 1'b1;
        @(posedge clk);
        #1;
        reset = 1'b0;
        rs1 = 5'd7;
        rs2 = 5'd7;
        #1;
        if (read_data1 !== 64'd0 || read_data2 !== 64'd0)
            $fatal(1, "Register file re-reset check failed");

        $display("PASS tb_register_file");
        $finish;
    end
endmodule
