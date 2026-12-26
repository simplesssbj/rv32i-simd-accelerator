module simd_mac (
    input logic clk,
    input logic rst_n,
    input logic clr,
    input logic en,
    input logic signed [15:0] a,
    input logic signed [15:0] b0,
    input logic signed [15:0] b1,
    input logic signed [15:0] b2,
    input logic signed [15:0] b3,
    output logic signed [31:0] acc0,
    output logic signed [31:0] acc1,
    output logic signed [31:0] acc2,
    output logic signed [31:0] acc3
);

    mac_lane mac_lane0(
        .clk(clk),
        .rst_n(rst_n),
        .en(en),
        .clr(clr),
        .a(a),
        .b(b0),
        .acc(acc0)
    );
    mac_lane mac_lane1(
        .clk(clk),
        .rst_n(rst_n),
        .en(en),
        .clr(clr),
        .a(a),
        .b(b1),
        .acc(acc1)
    );
    mac_lane mac_lane2(
        .clk(clk),
        .rst_n(rst_n),
        .en(en),
        .clr(clr),
        .a(a),
        .b(b2),
        .acc(acc2)
    );
    mac_lane mac_lane3(
        .clk(clk),
        .rst_n(rst_n),
        .en(en),
        .clr(clr),
        .a(a),
        .b(b3),
        .acc(acc3)
    );
endmodule