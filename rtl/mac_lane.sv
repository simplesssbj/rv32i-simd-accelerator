module mac_lane (
    input logic clk,
    input logic rst_n,
    input logic clr,
    input logic en,
    input logic signed [15:0] a,
    input logic signed [15:0] b,
    output logic signed [31:0] acc
);

    always_ff @( posedge clk ) begin 
        if (!rst_n || clr) begin
            acc<=32'sd0;
        end else if (en) begin
            acc<= acc + a*b;
        end
    end
    
endmodule