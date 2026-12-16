module HazardDetectionUnit (
    input  wire       ifid_valid,
    input  wire [4:0] ifid_rs1,
    input  wire [4:0] ifid_rs2,
    input  wire       ifid_uses_rs1,
    input  wire       ifid_uses_rs2,
    input  wire       idex_valid,
    input  wire       idex_MemRead,
    input  wire [4:0] idex_rd,
    output wire       load_use_hazard
);

    // A load-use stall is needed only when the valid consumer actually reads
    // the nonzero destination of the valid load in ID/EX.
    assign load_use_hazard = ifid_valid &&
                             idex_valid &&
                             idex_MemRead &&
                             (idex_rd != 5'b00000) &&
                             ((ifid_uses_rs1 && (ifid_rs1 == idex_rd)) ||
                              (ifid_uses_rs2 && (ifid_rs2 == idex_rd)));

endmodule
