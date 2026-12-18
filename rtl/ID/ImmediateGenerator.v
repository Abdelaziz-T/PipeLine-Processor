// Generates the 64-bit immediate for the supported RV64I instruction subset.
// Branch immediates include their low zero bit; EX must not shift them again.
module ImmediateGenerator (
    input  wire [31:0] instruction,
    output reg  [63:0] immediate
);

    always @(*) begin
        immediate = 64'd0;

        case (instruction[6:0])
            // I-type arithmetic and logical instructions.
            7'b0010011: begin
                case (instruction[14:12])
                    3'b000, // ADDI
                    3'b111, // ANDI
                    3'b110, // ORI
                    3'b100: // XORI
                        immediate = {{52{instruction[31]}}, instruction[31:20]};

                    3'b001: begin // SLLI: RV64 shift amount is six bits.
                        if (instruction[31:26] == 6'b000000)
                            immediate = {58'd0, instruction[25:20]};
                    end

                    3'b101: begin // SRLI; SRAI is not in the supported subset.
                        if (instruction[31:26] == 6'b000000)
                            immediate = {58'd0, instruction[25:20]};
                    end

                    default: immediate = 64'd0;
                endcase
            end

            // LD is the only supported load width.
            7'b0000011: begin
                if (instruction[14:12] == 3'b011)
                    immediate = {{52{instruction[31]}}, instruction[31:20]};
            end

            // SD uses the split S-type immediate.
            7'b0100011: begin
                if (instruction[14:12] == 3'b011)
                    immediate = {{52{instruction[31]}},
                                 instruction[31:25], instruction[11:7]};
            end

            // BEQ and BLT use the B-type immediate, already multiplied by 2
            // through the encoded trailing zero bit.
            7'b1100011: begin
                if ((instruction[14:12] == 3'b000) ||
                    (instruction[14:12] == 3'b100)) begin
                    immediate = {{51{instruction[31]}}, instruction[31],
                                 instruction[7], instruction[30:25],
                                 instruction[11:8], 1'b0};
                end
            end

            default: immediate = 64'd0;
        endcase
    end

endmodule
