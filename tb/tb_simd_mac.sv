`timescale 1ns/1ps

module tb_simd_mac;
    logic               clk;
    logic               rst_n;
    logic               clr;
    logic               en;
    logic signed [15:0] a;
    logic signed [15:0] b0, b1, b2, b3;
    logic signed [31:0] acc0, acc1, acc2, acc3;

    simd_mac dut (
        .clk  (clk),
        .rst_n(rst_n),
        .clr  (clr),
        .en   (en),
        .a    (a),
        .b0   (b0),
        .b1   (b1),
        .b2   (b2),
        .b3   (b3),
        .acc0 (acc0),
        .acc1 (acc1),
        .acc2 (acc2),
        .acc3 (acc3)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("tb_simd_mac.vcd");
        $dumpvars(0, tb_simd_mac);

        // Reset
        rst_n = 1'b0; clr = 1'b0; en = 1'b0;
        a = 16'sd0; b0 = 16'sd0; b1 = 16'sd0; b2 = 16'sd0; b3 = 16'sd0;
        @(posedge clk); #1;
        rst_n = 1'b1;

        // 4-step MAC dot product: A[0][0..3] = {1, -2, 3, -4}
        en = 1'b1;

        // k = 0: a = 1
        a = 16'sd1;  b0 = 16'sd2;  b1 = -16'sd3; b2 = 16'sd0;  b3 = 16'sd10;
        @(posedge clk); #1;

        // k = 1: a = -2
        a = -16'sd2; b0 = 16'sd4;  b1 = -16'sd5; b2 = 16'sd7;  b3 = 16'sd10;
        @(posedge clk); #1;

        // k = 2: a = 3
        a = 16'sd3;  b0 = 16'sd6;  b1 = 16'sd1;  b2 = 16'sd2;  b3 = -16'sd10;
        @(posedge clk); #1;

        // k = 3: a = -4
        a = -16'sd4; b0 = 16'sd8;  b1 = 16'sd2;  b2 = -16'sd1; b3 = 16'sd10;
        @(posedge clk); #1;

        // Disable en and verify accumulators hold their value
        en = 1'b0;
        a = 16'sd100; b0 = 16'sd100;
        @(posedge clk); #1;

        // Expected:
        // lane 0: (1*2)  + (-2*4)  + (3*6) + (-4*8)  =  2 - 8 + 18 - 32 = -20
        // lane 1: (1*-3) + (-2*-5) + (3*1) + (-4*2)  = -3 + 10 + 3 - 8  =   2
        // lane 2: (1*0)  + (-2*7)  + (3*2) + (-4*-1) =  0 - 14 + 6 + 4  =  -4
        // lane 3: (1*10) + (-2*10) + (3*-10) + (-4*10) = 10 - 20 - 30 - 40 = -80
        $display("acc0 = %0d (expected -20)", acc0);
        $display("acc1 = %0d (expected 2)",   acc1);
        $display("acc2 = %0d (expected -4)",  acc2);
        $display("acc3 = %0d (expected -80)", acc3);

        if (acc0 === -32'sd20 && acc1 === 32'sd2 && acc2 === -32'sd4 && acc3 === -32'sd80) begin
            $display("PASS: 4-lane SIMD MAC test passed!");
        end else begin
            $display("FAIL: Check waveform tb_simd_mac.vcd in GTKWave.");
        end

        // Verify clr zeroes all accumulators
        clr = 1'b1;
        @(posedge clk); #1;
        if (acc0 === 32'sd0 && acc1 === 32'sd0 && acc2 === 32'sd0 && acc3 === 32'sd0) begin
            $display("PASS: Clear check passed!");
        end else begin
            $display("FAIL: Clear check failed.");
        end

        $finish;
    end
endmodule