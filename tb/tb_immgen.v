`timescale 1ns/1ps

module tb_immgen;
    reg [31:0] instruction;
    wire [63:0] immediate;
    reg [11:0] s_imm;
    reg [12:0] b_imm;

    ImmediateGenerator dut (
        .instruction(instruction),
        .immediate(immediate)
    );

    task check;
        input [31:0] test_instruction;
        input [63:0] expected;
        begin
            instruction = test_instruction;
            #1;
            if (immediate !== expected) begin
                $display("FAIL immgen: instruction=%h got=%h expected=%h",
                         instruction, immediate, expected);
                $fatal(1);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_immgen.vcd");
        $dumpvars(0, tb_immgen);

        instruction = 32'd0;
        s_imm = 12'hFF8; // -8
        b_imm = 13'h1FFC; // -4

        // Sign-extended I-type arithmetic and LD immediates.
        check({12'hFFF, 5'd2, 3'b000, 5'd1, 7'b0010011},
              64'hFFFF_FFFF_FFFF_FFFF); // ADDI -1
        check({12'h7FF, 5'd2, 3'b111, 5'd1, 7'b0010011},
              64'd2047); // ANDI +2047
        check({12'hFF0, 5'd2, 3'b011, 5'd1, 7'b0000011},
              64'hFFFF_FFFF_FFFF_FFF0); // LD -16

        // RV64 shift immediates are zero-extended six-bit amounts.
        check({6'b000000, 6'd63, 5'd2, 3'b001, 5'd1, 7'b0010011},
              64'd63); // SLLI 63
        check({6'b000000, 6'd17, 5'd2, 3'b101, 5'd1, 7'b0010011},
              64'd17); // SRLI 17

        // S-type immediate is reconstructed from bits [31:25] and [11:7].
        check({s_imm[11:5], 5'd2, 5'd1, 3'b011, s_imm[4:0], 7'b0100011},
              64'hFFFF_FFFF_FFFF_FFF8); // SD -8

        // B-type immediates retain the encoded low zero bit; no extra shift.
        check({b_imm[12], b_imm[10:5], 5'd2, 5'd1, 3'b000,
               b_imm[4:1], b_imm[11], 7'b1100011},
              64'hFFFF_FFFF_FFFF_FFFC); // BEQ -4
        b_imm = 13'd10;
        check({b_imm[12], b_imm[10:5], 5'd2, 5'd1, 3'b100,
               b_imm[4:1], b_imm[11], 7'b1100011},
              64'd10); // BLT +10

        // Unsupported formats / encodings must safely produce zero.
        check({12'h123, 5'd2, 3'b010, 5'd1, 7'b0010011}, 64'd0);
        check({7'b0000000, 5'd2, 5'd1, 3'b010, 5'd0, 7'b0100011}, 64'd0);
        check(32'h0000_0000, 64'd0);

        $display("PASS tb_immgen");
        $finish;
    end
endmodule
