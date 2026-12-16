`timescale 1ns/1ps

module tb_hazard;
    reg ifid_valid;
    reg [4:0] ifid_rs1, ifid_rs2;
    reg ifid_uses_rs1, ifid_uses_rs2;
    reg idex_valid, idex_MemRead;
    reg [4:0] idex_rd;
    wire load_use_hazard;
    integer checks;

    HazardDetectionUnit dut (
        .ifid_valid(ifid_valid),
        .ifid_rs1(ifid_rs1), .ifid_rs2(ifid_rs2),
        .ifid_uses_rs1(ifid_uses_rs1), .ifid_uses_rs2(ifid_uses_rs2),
        .idex_valid(idex_valid), .idex_MemRead(idex_MemRead),
        .idex_rd(idex_rd), .load_use_hazard(load_use_hazard)
    );

    task check;
        input expected;
        input [8*40-1:0] label;
        begin
            #1;
            checks = checks + 1;
            if (load_use_hazard !== expected) begin
                $display("FAIL hazard check %0d (%0s): got=%b expected=%b",
                         checks, label, load_use_hazard, expected);
                $fatal(1);
            end
        end
    endtask

    initial begin
        checks = 0;
        $dumpfile("waveforms/tb_hazard.vcd");
        $dumpvars(0, tb_hazard);
        ifid_valid = 1; idex_valid = 1; idex_MemRead = 1; idex_rd = 5'd5;
        ifid_rs1 = 5'd5; ifid_rs2 = 5'd2;
        ifid_uses_rs1 = 1; ifid_uses_rs2 = 0;
        check(1'b1, "rs1 load-use dependency");

        ifid_rs1 = 5'd1; ifid_rs2 = 5'd5;
        ifid_uses_rs1 = 0; ifid_uses_rs2 = 1;
        check(1'b1, "rs2 load-use dependency");

        ifid_uses_rs1 = 0; ifid_uses_rs2 = 0;
        check(1'b0, "neither source used");

        ifid_uses_rs1 = 1; ifid_uses_rs2 = 1;
        ifid_rs1 = 5'd1; ifid_rs2 = 5'd2;
        check(1'b0, "no source matches");

        ifid_rs1 = 5'd5; idex_MemRead = 0;
        check(1'b0, "ID/EX instruction is not a load");

        idex_MemRead = 1; idex_valid = 0;
        check(1'b0, "ID/EX entry invalid");

        idex_valid = 1; ifid_valid = 0;
        check(1'b0, "IF/ID entry invalid");

        ifid_valid = 1; idex_rd = 5'd0; ifid_rs1 = 5'd0;
        check(1'b0, "loads to x0 do not create dependency");

        idex_rd = 5'd5; ifid_rs1 = 5'd5; ifid_uses_rs1 = 0;
        ifid_rs2 = 5'd5; ifid_uses_rs2 = 1;
        check(1'b1, "matching source is checked when used");

        $display("PASS tb_hazard: %0d hazard cases", checks);
        $finish;
    end
endmodule
