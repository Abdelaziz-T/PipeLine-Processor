// 32 x 64-bit integer register file for the RV64 pipeline.
// Reads are asynchronous; writes and reset are synchronous to the rising edge.
module RegisterFile (
    input  wire        clk,
    input  wire        reset,
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    input  wire [4:0]  rd,
    input  wire [63:0] write_data,
    input  wire        RegWrite,
    output wire [63:0] read_data1,
    output wire [63:0] read_data2
);

    reg [63:0] registers [0:31];
    integer i;

    // Reset clears the register bank. x0 is hard-wired to zero by the read muxes
    // and is never written, so it remains zero even if a write targets rd=0.
    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 64'd0;
        end
        else if (RegWrite && (rd != 5'd0)) begin
            registers[rd] <= write_data;
        end
    end

    // Write-through handles a WB write and an ID read of the same register
    // during one cycle, without waiting for the next clock edge.
    assign read_data1 = (rs1 == 5'd0) ? 64'd0 :
                        ((!reset && RegWrite && (rd != 5'd0) && (rd == rs1))
                            ? write_data : registers[rs1]);

    assign read_data2 = (rs2 == 5'd0) ? 64'd0 :
                        ((!reset && RegWrite && (rd != 5'd0) && (rd == rs2))
                            ? write_data : registers[rs2]);

endmodule
