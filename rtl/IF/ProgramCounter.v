
module ProgramCounter (
    input  wire        clk,
    input  wire        reset,
    input  wire        pc_enable,
    input  wire        redirect_valid,
    input  wire [63:0] redirect_pc,
    output reg  [63:0] pc
);

    always @(posedge clk) begin
        if (reset) begin
            pc <= 64'd0;
        end
        else if (redirect_valid) begin
            pc <= redirect_pc;
        end
        else if (pc_enable) begin
            pc <= pc + 64'd4;
        end
    end

endmodule
