`timescale 1ns/1ps

module tb_control;
    reg [31:0] instruction;
    wire RegWrite, MemRead, MemWrite, MemToReg, ALUSrc;
    wire BranchEQ, BranchLT, uses_rs1, uses_rs2;
    wire [3:0] ALUControl;
    integer checks;

    ControlUnit dut (
        .instruction(instruction),
        .RegWrite(RegWrite), .MemRead(MemRead), .MemWrite(MemWrite),
        .MemToReg(MemToReg), .ALUSrc(ALUSrc),
        .BranchEQ(BranchEQ), .BranchLT(BranchLT),
        .uses_rs1(uses_rs1), .uses_rs2(uses_rs2),
        .ALUControl(ALUControl)
    );

    function [31:0] encode;
        input [6:0] opcode;
        input [2:0] funct3;
        input [6:0] funct7;
        begin
            encode = {funct7, 5'd2, 5'd1, funct3, 5'd3, opcode};
        end
    endfunction

    task check;
        input [31:0] test_instruction;
        input [12:0] expected;
        begin
            instruction = test_instruction;
            #1;
            checks = checks + 1;
            if ({RegWrite, MemRead, MemWrite, MemToReg, ALUSrc,
                 BranchEQ, BranchLT, uses_rs1, uses_rs2, ALUControl} !== expected) begin
                $display("FAIL control check %0d: instruction=%h got=%b expected=%b",
                         checks, instruction,
                         {RegWrite, MemRead, MemWrite, MemToReg, ALUSrc,
                          BranchEQ, BranchLT, uses_rs1, uses_rs2, ALUControl}, expected);
                $fatal(1);
            end
        end
    endtask

    initial begin
        checks = 0;
        $dumpfile("waveforms/tb_control.vcd");
        $dumpvars(0, tb_control);
        check(encode(7'b0110011, 3'b000, 7'b0000000), 13'b1000000110010); // add
        check(encode(7'b0110011, 3'b000, 7'b0100000), 13'b1000000110110); // sub
        check(encode(7'b0110011, 3'b111, 7'b0000000), 13'b1000000110000); // and
        check(encode(7'b0110011, 3'b110, 7'b0000000), 13'b1000000110001); // or
        check(encode(7'b0110011, 3'b100, 7'b0000000), 13'b1000000110011); // xor
        check(encode(7'b0110011, 3'b001, 7'b0000000), 13'b1000000110100); // sll
        check(encode(7'b0110011, 3'b101, 7'b0000000), 13'b1000000110101); // srl

        check(encode(7'b0010011, 3'b000, 7'b1111111), 13'b1000100100010); // addi
        check(encode(7'b0010011, 3'b111, 7'b1111111), 13'b1000100100000); // andi
        check(encode(7'b0010011, 3'b110, 7'b1111111), 13'b1000100100001); // ori
        check(encode(7'b0010011, 3'b100, 7'b1111111), 13'b1000100100011); // xori
        check(encode(7'b0010011, 3'b001, 7'b0000000), 13'b1000100100100); // slli
        check(encode(7'b0010011, 3'b101, 7'b0000000), 13'b1000100100101); // srli
        check(encode(7'b0000011, 3'b011, 7'b0000000), 13'b1101100100010); // ld
        check(encode(7'b0100011, 3'b011, 7'b0000000), 13'b0010100110010); // sd
        check(encode(7'b1100011, 3'b000, 7'b0000000), 13'b0000010110110); // beq
        check(encode(7'b1100011, 3'b100, 7'b0000000), 13'b0000001110110); // blt

        check(encode(7'b0110011, 3'b000, 7'b0000001), 13'b0000000000000); // invalid R funct7
        check(encode(7'b0010011, 3'b001, 7'b0100000), 13'b0000000000000); // slli constraint
        check(encode(7'b0010011, 3'b101, 7'b0100000), 13'b0000000000000); // srai unsupported
        check(encode(7'b0000011, 3'b010, 7'b0000000), 13'b0000000000000); // unsupported load size
        check(encode(7'b0100011, 3'b010, 7'b0000000), 13'b0000000000000); // unsupported store size
        check(encode(7'b1100011, 3'b001, 7'b0000000), 13'b0000000000000); // bne unsupported
        check(32'b0, 13'b0000000000000); // bubble / empty instruction

        $display("PASS tb_control: %0d decode cases", checks);
        $finish;
    end
endmodule
