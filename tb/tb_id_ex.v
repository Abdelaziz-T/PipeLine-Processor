`timescale 1ns/1ps

module tb_id_ex;
    reg clk, reset, flush, valid_in;
    reg [63:0] pc_in, rs1_data_in, rs2_data_in, immediate_in;
    reg [4:0] rs1_in, rs2_in, rd_in;
    reg RegWrite_in, MemRead_in, MemWrite_in, MemToReg_in, ALUSrc_in;
    reg BranchEQ_in, BranchLT_in;
    reg [3:0] ALUControl_in;

    wire valid_out;
    wire [63:0] pc_out, rs1_data_out, rs2_data_out, immediate_out;
    wire [4:0] rs1_out, rs2_out, rd_out;
    wire RegWrite_out, MemRead_out, MemWrite_out, MemToReg_out, ALUSrc_out;
    wire BranchEQ_out, BranchLT_out;
    wire [3:0] ALUControl_out;

    ID_EX dut (
        .clk(clk), .reset(reset), .flush(flush), .valid_in(valid_in),
        .pc_in(pc_in), .rs1_data_in(rs1_data_in), .rs2_data_in(rs2_data_in),
        .immediate_in(immediate_in), .rs1_in(rs1_in), .rs2_in(rs2_in), .rd_in(rd_in),
        .RegWrite_in(RegWrite_in), .MemRead_in(MemRead_in),
        .MemWrite_in(MemWrite_in), .MemToReg_in(MemToReg_in), .ALUSrc_in(ALUSrc_in),
        .BranchEQ_in(BranchEQ_in), .BranchLT_in(BranchLT_in),
        .ALUControl_in(ALUControl_in),
        .valid_out(valid_out), .pc_out(pc_out),
        .rs1_data_out(rs1_data_out), .rs2_data_out(rs2_data_out),
        .immediate_out(immediate_out), .rs1_out(rs1_out), .rs2_out(rs2_out),
        .rd_out(rd_out), .RegWrite_out(RegWrite_out), .MemRead_out(MemRead_out),
        .MemWrite_out(MemWrite_out), .MemToReg_out(MemToReg_out),
        .ALUSrc_out(ALUSrc_out), .BranchEQ_out(BranchEQ_out),
        .BranchLT_out(BranchLT_out), .ALUControl_out(ALUControl_out)
    );

    always #5 clk = ~clk;

    task check_cleared;
        begin
            if (valid_out !== 1'b0 ||
                pc_out !== 64'd0 || rs1_data_out !== 64'd0 ||
                rs2_data_out !== 64'd0 || immediate_out !== 64'd0 ||
                rs1_out !== 5'd0 || rs2_out !== 5'd0 || rd_out !== 5'd0 ||
                {RegWrite_out, MemRead_out, MemWrite_out, MemToReg_out,
                 ALUSrc_out, BranchEQ_out, BranchLT_out, ALUControl_out} !== 11'd0)
                $fatal(1, "ID/EX reset/flush clear check failed");
        end
    endtask

    initial begin
        $dumpfile("tb_id_ex.vcd");
        $dumpvars(0, tb_id_ex);

        clk = 1'b0;
        reset = 1'b1;
        flush = 1'b0;
        valid_in = 1'b0;
        pc_in = 64'h1000;
        rs1_data_in = 64'h1111;
        rs2_data_in = 64'h2222;
        immediate_in = 64'hFFFF_FFFF_FFFF_FFF0;
        rs1_in = 5'd1;
        rs2_in = 5'd2;
        rd_in = 5'd3;
        RegWrite_in = 1'b1;
        MemRead_in = 1'b1;
        MemWrite_in = 1'b1;
        MemToReg_in = 1'b1;
        ALUSrc_in = 1'b1;
        BranchEQ_in = 1'b1;
        BranchLT_in = 1'b1;
        ALUControl_in = 4'b0110;

        @(posedge clk);
        #1;
        check_cleared();

        reset = 1'b0;
        valid_in = 1'b1;
        @(posedge clk);
        #1;
        if (valid_out !== 1'b1 || pc_out !== 64'h1000 ||
            rs1_data_out !== 64'h1111 || rs2_data_out !== 64'h2222 ||
            immediate_out !== 64'hFFFF_FFFF_FFFF_FFF0 ||
            rs1_out !== 5'd1 || rs2_out !== 5'd2 || rd_out !== 5'd3 ||
            {RegWrite_out, MemRead_out, MemWrite_out, MemToReg_out,
             ALUSrc_out, BranchEQ_out, BranchLT_out, ALUControl_out} !==
             {1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 4'b0110})
            $fatal(1, "ID/EX capture check failed");

        flush = 1'b1;
        @(posedge clk);
        #1;
        check_cleared();

        // Even if upstream controls are accidentally asserted, an invalid
        // entry must not carry side-effect controls into the EX stage.
        flush = 1'b0;
        valid_in = 1'b0;
        @(posedge clk);
        #1;
        if (valid_out !== 1'b0 ||
            {RegWrite_out, MemRead_out, MemWrite_out, MemToReg_out,
             ALUSrc_out, BranchEQ_out, BranchLT_out, ALUControl_out} !== 11'd0)
            $fatal(1, "ID/EX invalid-bubble control gating check failed");

        $display("PASS tb_id_ex");
        $finish;
    end
endmodule
