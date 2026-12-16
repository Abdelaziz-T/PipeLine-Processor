module ControlUnit (
    input  wire [31:0] instruction,
    output reg         RegWrite,
    output reg         MemRead,
    output reg         MemWrite,
    output reg         MemToReg,
    output reg         ALUSrc,
    output reg         BranchEQ,
    output reg         BranchLT,
    output reg         uses_rs1,
    output reg         uses_rs2,
    output reg  [3:0]  ALUControl
);

    localparam [6:0] OPCODE_R      = 7'b0110011;
    localparam [6:0] OPCODE_I      = 7'b0010011;
    localparam [6:0] OPCODE_LOAD   = 7'b0000011;
    localparam [6:0] OPCODE_STORE  = 7'b0100011;
    localparam [6:0] OPCODE_BRANCH = 7'b1100011;

    localparam [3:0] ALU_AND = 4'b0000;
    localparam [3:0] ALU_OR  = 4'b0001;
    localparam [3:0] ALU_ADD = 4'b0010;
    localparam [3:0] ALU_XOR = 4'b0011;
    localparam [3:0] ALU_SLL = 4'b0100;
    localparam [3:0] ALU_SRL = 4'b0101;
    localparam [3:0] ALU_SUB = 4'b0110;

    always @(*) begin
        // Zero defaults make bubbles and unsupported encodings side-effect free.
        RegWrite   = 1'b0;
        MemRead    = 1'b0;
        MemWrite   = 1'b0;
        MemToReg   = 1'b0;
        ALUSrc     = 1'b0;
        BranchEQ   = 1'b0;
        BranchLT   = 1'b0;
        uses_rs1   = 1'b0;
        uses_rs2   = 1'b0;
        ALUControl = 4'b0000;

        case (instruction[6:0])
            OPCODE_R: begin
                // Only the seven explicitly supported R-type encodings are valid.
                case ({instruction[31:25], instruction[14:12]})
                    {7'b0000000, 3'b000}: begin
                        RegWrite = 1'b1; ALUControl = ALU_ADD;
                        uses_rs1 = 1'b1; uses_rs2 = 1'b1;
                    end
                    {7'b0100000, 3'b000}: begin
                        RegWrite = 1'b1; ALUControl = ALU_SUB;
                        uses_rs1 = 1'b1; uses_rs2 = 1'b1;
                    end
                    {7'b0000000, 3'b111}: begin
                        RegWrite = 1'b1; ALUControl = ALU_AND;
                        uses_rs1 = 1'b1; uses_rs2 = 1'b1;
                    end
                    {7'b0000000, 3'b110}: begin
                        RegWrite = 1'b1; ALUControl = ALU_OR;
                        uses_rs1 = 1'b1; uses_rs2 = 1'b1;
                    end
                    {7'b0000000, 3'b100}: begin
                        RegWrite = 1'b1; ALUControl = ALU_XOR;
                        uses_rs1 = 1'b1; uses_rs2 = 1'b1;
                    end
                    {7'b0000000, 3'b001}: begin
                        RegWrite = 1'b1; ALUControl = ALU_SLL;
                        uses_rs1 = 1'b1; uses_rs2 = 1'b1;
                    end
                    {7'b0000000, 3'b101}: begin
                        RegWrite = 1'b1; ALUControl = ALU_SRL;
                        uses_rs1 = 1'b1; uses_rs2 = 1'b1;
                    end
                    default: begin end
                endcase
            end

            OPCODE_I: begin
                // Arithmetic immediates accept every value in the 12-bit immediate.
                case (instruction[14:12])
                    3'b000: begin
                        RegWrite = 1'b1; ALUSrc = 1'b1; ALUControl = ALU_ADD;
                        uses_rs1 = 1'b1;
                    end
                    3'b111: begin
                        RegWrite = 1'b1; ALUSrc = 1'b1; ALUControl = ALU_AND;
                        uses_rs1 = 1'b1;
                    end
                    3'b110: begin
                        RegWrite = 1'b1; ALUSrc = 1'b1; ALUControl = ALU_OR;
                        uses_rs1 = 1'b1;
                    end
                    3'b100: begin
                        RegWrite = 1'b1; ALUSrc = 1'b1; ALUControl = ALU_XOR;
                        uses_rs1 = 1'b1;
                    end
                    3'b001: begin
                        if (instruction[31:26] == 6'b000000) begin
                            RegWrite = 1'b1; ALUSrc = 1'b1; ALUControl = ALU_SLL;
                            uses_rs1 = 1'b1;
                        end
                    end
                    3'b101: begin
                        if (instruction[31:26] == 6'b000000) begin
                            RegWrite = 1'b1; ALUSrc = 1'b1; ALUControl = ALU_SRL;
                            uses_rs1 = 1'b1;
                        end
                    end
                    default: begin end
                endcase
            end

            OPCODE_LOAD: begin
                if (instruction[14:12] == 3'b011) begin
                    RegWrite = 1'b1;
                    MemRead = 1'b1;
                    MemToReg = 1'b1;
                    ALUSrc = 1'b1;
                    ALUControl = ALU_ADD;
                    uses_rs1 = 1'b1;
                end
            end

            OPCODE_STORE: begin
                if (instruction[14:12] == 3'b011) begin
                    MemWrite = 1'b1;
                    ALUSrc = 1'b1;
                    ALUControl = ALU_ADD;
                    uses_rs1 = 1'b1;
                    uses_rs2 = 1'b1;
                end
            end

            OPCODE_BRANCH: begin
                case (instruction[14:12])
                    3'b000: begin
                        BranchEQ = 1'b1;
                        ALUControl = ALU_SUB;
                        uses_rs1 = 1'b1;
                        uses_rs2 = 1'b1;
                    end
                    3'b100: begin
                        BranchLT = 1'b1;
                        ALUControl = ALU_SUB;
                        uses_rs1 = 1'b1;
                        uses_rs2 = 1'b1;
                    end
                    default: begin end
                endcase
            end

            default: begin end
        endcase
    end

endmodule
