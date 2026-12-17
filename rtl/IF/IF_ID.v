
module IF_ID (
    input  wire        clk,
    input  wire        reset,
    input  wire        enable,
    input  wire        flush,
    input  wire        valid_in,
    input  wire [63:0] pc_in,
    input  wire [31:0] instruction_in,
    output reg         valid_out,
    output reg  [63:0] pc_out,
    output reg  [31:0] instruction_out
);

    always @(posedge clk) begin
        if (reset) begin
            valid_out       <= 1'b0;
            pc_out          <= 64'd0;
            instruction_out <= 32'd0;
        end
        else if (flush) begin
            valid_out       <= 1'b0;
            pc_out          <= 64'd0;
            instruction_out <= 32'd0;
        end
        else if (enable) begin
            valid_out       <= valid_in;
            pc_out          <= pc_in;
            instruction_out <= instruction_in;
        end
    end

endmodule
