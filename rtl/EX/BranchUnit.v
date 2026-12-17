
module BranchUnit (
    input  wire        BranchEQ,
    input  wire        BranchLT,
    input  wire [63:0] operand_a,
    input  wire [63:0] operand_b,
    input  wire [63:0] instruction_pc,
    input  wire [63:0] immediate,
    output wire        branch_taken,
    output wire [63:0] branch_target
);

    assign branch_target = instruction_pc + immediate;

    assign branch_taken =
        (BranchEQ && (operand_a == operand_b)) ||
        (BranchLT && ($signed(operand_a) < $signed(operand_b)));

endmodule
