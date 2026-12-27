`timescale 1ns/1ps

module tb_simd_engine;
    logic        clk;
    logic        rst_n;
    logic        start;
    logic [31:0] SRC_A_addr, SRC_B_addr, DST_addr;
    logic [31:0] MEM_rdata;
    logic [31:0] MEM_addr, MEM_wdata;
    logic        MEM_we, MEM_re;
    logic        BUSY, DONE;

    // Fake Scratchpad RAM (64 words = 256 bytes)
    logic [31:0] spad [0:63];

    simd_engine dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .start     (start),
        .SRC_A_addr(SRC_A_addr),
        .SRC_B_addr(SRC_B_addr),
        .DST_addr  (DST_addr),
        .MEM_rdata (MEM_rdata),
        .MEM_addr  (MEM_addr),
        .MEM_wdata (MEM_wdata),
        .MEM_we    (MEM_we),
        .MEM_re    (MEM_re),
        .BUSY      (BUSY),
        .DONE      (DONE)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Combinational read, synchronous write (word-addressed using [7:2])
    assign MEM_rdata = MEM_re ? spad[MEM_addr[7:2]] : 32'd0;

    always_ff @(posedge clk) begin
        if (MEM_we) begin
            spad[MEM_addr[7:2]] <= MEM_wdata;
        end
    end

    // Reference matrices
    logic signed [15:0] A [0:3][0:3];
    logic signed [15:0] B [0:3][0:3];
    logic signed [31:0] expected_C [0:3][0:3];
    int errors;

    initial begin
        $dumpfile("tb_simd_engine.vcd");
        $dumpvars(0, tb_simd_engine);

        for (int idx = 0; idx < 64; idx++) spad[idx] = 32'd0;

        // Base addresses inside Scratchpad
        SRC_A_addr = 32'h0001_0000; // word index 0..7
        SRC_B_addr = 32'h0001_0020; // word index 8..15
        DST_addr   = 32'h0001_0040; // word index 16..31

        // Matrix A (signed int16)
        A[0][0] =  16'sd1;  A[0][1] = -16'sd2;  A[0][2] =  16'sd3;  A[0][3] = -16'sd4;
        A[1][0] =  16'sd5;  A[1][1] =  16'sd0;  A[1][2] = -16'sd1;  A[1][3] =  16'sd2;
        A[2][0] = -16'sd3;  A[2][1] =  16'sd4;  A[2][2] = -16'sd2;  A[2][3] =  16'sd1;
        A[3][0] =  16'sd2;  A[3][1] =  16'sd3;  A[3][2] =  16'sd4;  A[3][3] =  16'sd5;

        // Matrix B (signed int16)
        B[0][0] =  16'sd2;  B[0][1] = -16'sd3;  B[0][2] =  16'sd0;  B[0][3] =  16'sd1;
        B[1][0] =  16'sd4;  B[1][1] = -16'sd5;  B[1][2] =  16'sd7;  B[1][3] = -16'sd2;
        B[2][0] =  16'sd6;  B[2][1] =  16'sd1;  B[2][2] =  16'sd2;  B[2][3] =  16'sd3;
        B[3][0] =  16'sd8;  B[3][1] =  16'sd2;  B[3][2] = -16'sd1;  B[3][3] = -16'sd4;

        // Pack A and B into Scratchpad (little-endian: even col in [15:0], odd col in [31:16])
        for (int r = 0; r < 4; r++) begin
            spad[0 + r*2 + 0] = {A[r][1], A[r][0]};
            spad[0 + r*2 + 1] = {A[r][3], A[r][2]};
            spad[8 + r*2 + 0] = {B[r][1], B[r][0]};
            spad[8 + r*2 + 1] = {B[r][3], B[r][2]};
        end

        // Compute golden expected_C in software
        for (int r = 0; r < 4; r++) begin
            for (int c = 0; c < 4; c++) begin
                expected_C[r][c] = 32'sd0;
                for (int m = 0; m < 4; m++) begin
                    expected_C[r][c] = expected_C[r][c] + ($signed(A[r][m]) * $signed(B[m][c]));                end
            end
        end

        // Reset
        rst_n = 1'b0;
        start = 1'b0;
        @(posedge clk); @(posedge clk);
        #1 rst_n = 1'b1;

        // Pulse START for 1 cycle
        @(posedge clk);
        #1 start = 1'b1;
        @(posedge clk);
        #1 start = 1'b0;

        // Wait for DONE
        wait (DONE == 1'b1);
        @(posedge clk); #1;

        // Verify all 16 elements of C
        errors = 0;
        for (int r = 0; r < 4; r++) begin
            for (int c = 0; c < 4; c++) begin
                logic signed [31:0] got;
                got = $signed(spad[16 + r*4 + c]);
                if (got !== expected_C[r][c]) begin
                    $display("MISMATCH C[%0d][%0d]: got %0d, expected %0d", r, c, got, expected_C[r][c]);
                    errors++;
                end
            end
        end

        if (errors == 0) begin
            $display("PASS: All 16 elements of 4x4 Matrix C match golden reference!");
        end else begin
            $display("FAIL: %0d mismatches found.", errors);
        end

        $finish;
    end
endmodule