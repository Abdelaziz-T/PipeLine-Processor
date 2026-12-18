// ID/EX pipeline register: captures decoded ID-stage values for the EX stage.
// Reset and flush are active-high and synchronous, as specified by the team.
module ID_EX (
    input wire clk, input wire reset, input wire flush,
    input wire valid_in,
    input wire [63:0] pc_in,
    input wire [63:0] rs1_data_in, input wire [63:0] rs2_data_in,
    input wire [63:0] immediate_in,
    input wire [4:0] rs1_in, input wire [4:0] rs2_in, input wire [4:0] rd_in,
    input wire RegWrite_in, input wire MemRead_in, input wire MemWrite_in,
    input wire MemToReg_in, input wire ALUSrc_in,
    input wire BranchEQ_in, input wire BranchLT_in,
    input wire [3:0] ALUControl_in,
    output reg valid_out,
    output reg [63:0] pc_out,
    output reg [63:0] rs1_data_out, output reg [63:0] rs2_data_out,
    output reg [63:0] immediate_out,
    output reg [4:0] rs1_out, output reg [4:0] rs2_out, output reg [4:0] rd_out,
    output reg RegWrite_out, output reg MemRead_out, output reg MemWrite_out,
    output reg MemToReg_out, output reg ALUSrc_out,
    output reg BranchEQ_out, output reg BranchLT_out,
    output reg [3:0] ALUControl_out
);

    always @(posedge clk) begin
        if (reset || flush) begin
            valid_out       <= 1'b0;
            pc_out          <= 64'd0;
            rs1_data_out    <= 64'd0;
            rs2_data_out    <= 64'd0;
            immediate_out   <= 64'd0;
            rs1_out         <= 5'd0;
            rs2_out         <= 5'd0;
            rd_out          <= 5'd0;
            RegWrite_out    <= 1'b0;
            MemRead_out     <= 1'b0;
            MemWrite_out    <= 1'b0;
            MemToReg_out    <= 1'b0;
            ALUSrc_out      <= 1'b0;
            BranchEQ_out    <= 1'b0;
            BranchLT_out    <= 1'b0;
            ALUControl_out  <= 4'b0000;
        end
        else begin
            valid_out       <= valid_in;
            pc_out          <= pc_in;
            rs1_data_out    <= rs1_data_in;
            rs2_data_out    <= rs2_data_in;
            immediate_out   <= immediate_in;
            rs1_out         <= rs1_in;
            rs2_out         <= rs2_in;
            rd_out          <= rd_in;

            // A bubble must never carry active side-effect controls into EX.
            RegWrite_out    <= valid_in ? RegWrite_in   : 1'b0;
            MemRead_out     <= valid_in ? MemRead_in    : 1'b0;
            MemWrite_out    <= valid_in ? MemWrite_in   : 1'b0;
            MemToReg_out    <= valid_in ? MemToReg_in   : 1'b0;
            ALUSrc_out      <= valid_in ? ALUSrc_in     : 1'b0;
            BranchEQ_out    <= valid_in ? BranchEQ_in   : 1'b0;
            BranchLT_out    <= valid_in ? BranchLT_in   : 1'b0;
            ALUControl_out  <= valid_in ? ALUControl_in : 4'b0000;
        end
    end

endmodule
