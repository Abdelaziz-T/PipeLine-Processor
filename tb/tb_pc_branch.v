
`timescale 1ns/1ps

module tb_pc_branch;

    reg clk;
    reg reset;
    reg pc_enable;
    reg redirect_valid;
    reg [63:0] redirect_pc;

    wire [63:0] pc;
    reg BranchEQ;
reg BranchLT;
reg [63:0] operand_a;
reg [63:0] operand_b;
reg [63:0] instruction_pc;
reg [63:0] immediate;

wire branch_taken;
wire [63:0] branch_target;

BranchUnit branch_unit (
    .BranchEQ(BranchEQ),
    .BranchLT(BranchLT),
    .operand_a(operand_a),
    .operand_b(operand_b),
    .instruction_pc(instruction_pc),
    .immediate(immediate),
    .branch_taken(branch_taken),
    .branch_target(branch_target)
);

    ProgramCounter uut (
        .clk(clk),
        .reset(reset),
        .pc_enable(pc_enable),
        .redirect_valid(redirect_valid),
        .redirect_pc(redirect_pc),
        .pc(pc)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        // BranchUnit initial values
BranchEQ = 0;
BranchLT = 0;
operand_a = 0;
operand_b = 0;
instruction_pc = 0;
immediate = 0;
        // Initial values
        reset = 1;
        pc_enable = 0;
        redirect_valid = 0;
        redirect_pc = 0;

        // Test 1: Reset
        @(posedge clk);
        #1;
        if (pc !== 64'd0)
            $display("FAIL: Reset");
        else
            $display("PASS: Reset");

        // Test 2: Normal increment
        reset = 0;
        pc_enable = 1;

        @(posedge clk);
        #1;
        if (pc !== 64'd4)
            $display("FAIL: PC Increment to 4");
        else
            $display("PASS: PC Increment to 4");

        @(posedge clk);
        #1;
        if (pc !== 64'd8)
            $display("FAIL: PC Increment to 8");
        else
            $display("PASS: PC Increment to 8");

        // Test 3: Stall
        pc_enable = 0;

        @(posedge clk);
        #1;
        if (pc !== 64'd8)
            $display("FAIL: PC Hold");
        else
            $display("PASS: PC Hold");

        // Test 4: Branch Redirect
        redirect_valid = 1;
        redirect_pc = 64'd100;

        @(posedge clk);
        #1;
        if (pc !== 64'd100)
            $display("FAIL: Branch Redirect");
        else
            $display("PASS: Branch Redirect");
        // BranchUnit Tests

// Test 1: BEQ - Equal operands
BranchEQ = 1;
BranchLT = 0;
operand_a = 64'd10;
operand_b = 64'd10;
#1;

if (branch_taken !== 1'b1)
    $display("FAIL: BEQ Equal");
else
    $display("PASS: BEQ Equal");

// Test 2: BEQ - Not equal operands
operand_b = 64'd20;
#1;

if (branch_taken !== 1'b0)
    $display("FAIL: BEQ Not Equal");
else
    $display("PASS: BEQ Not Equal");

// Test 3: BLT - Negative less than positive
BranchEQ = 0;
BranchLT = 1;
operand_a = -64'sd5;
operand_b = 64'd3;
#1;

if (branch_taken !== 1'b1)
    $display("FAIL: BLT Negative < Positive");
else
    $display("PASS: BLT Negative < Positive");
    // Test 4: BLT - Positive not less than negative
operand_a = 64'd5;
operand_b = -64'sd3;
#1;

if (branch_taken !== 1'b0)
    $display("FAIL: BLT Positive < Negative");
else
    $display("PASS: BLT Positive < Negative");

// Test 5: Branch Target Calculation
BranchEQ = 0;
BranchLT = 0;
instruction_pc = 64'd100;
immediate = 64'd20;
#1;

if (branch_target !== 64'd120)
    $display("FAIL: Branch Target");
else
    $display("PASS: Branch Target");
        $display("All PC tests completed.");
        $finish;

    end

endmodule
