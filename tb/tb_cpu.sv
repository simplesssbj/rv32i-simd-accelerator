`timescale 1ns/1ps

module tb_cpu;
    logic        clk;
    logic        rst_n;
    logic [31:0] dm_addr;
    logic [31:0] dm_wdata;
    logic        dm_we;
    logic        dm_re;
    logic [31:0] dm_rdata;

    // Tiny fake data memory (16 words = 64 bytes)
    logic [31:0] dmem [0:15];

    // Instantiate your CPU
    cpu_top dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .dm_rdata(dm_rdata),
        .dm_addr (dm_addr),
        .dm_wdata(dm_wdata),
        .dm_we   (dm_we),
        .dm_re   (dm_re)
    );

    // 10ns clock period (100 MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Combinational read, synchronous write for fake data memory
    assign dm_rdata = dm_re ? dmem[dm_addr[5:2]] : 32'd0;

    always_ff @(posedge clk) begin
        if (dm_we) begin
            dmem[dm_addr[5:2]] <= dm_wdata;
        end
    end

    initial begin
        $dumpfile("tb_cpu.vcd");
        $dumpvars(0, tb_cpu);

        // Clear fake data memory
        for (int i = 0; i < 16; i++) dmem[i] = 32'd0;

        // Load test program into Instruction ROM
        dut.ROM.mem[0]  = 32'h00A0_0093; // ADDI x1, x0, 10        (x1 = 10)
        dut.ROM.mem[1]  = 32'h0140_0113; // ADDI x2, x0, 20        (x2 = 20)
        dut.ROM.mem[2]  = 32'h0020_81B3; // ADD  x3, x1, x2        (x3 = 30)
        dut.ROM.mem[3]  = 32'h4011_0233; // SUB  x4, x2, x1        (x4 = 10)
        dut.ROM.mem[4]  = 32'h0030_2023; // SW   x3, 0(x0)         (dmem[0] = 30)
        dut.ROM.mem[5]  = 32'h0000_2283; // LW   x5, 0(x0)         (x5 = 30)
        dut.ROM.mem[6]  = 32'h0040_8463; // BEQ  x1, x4, +8        (taken -> skip mem[7])
        dut.ROM.mem[7]  = 32'h0630_0293; // ADDI x5, x0, 99        (should be skipped!)
        dut.ROM.mem[8]  = 32'h0050_2223; // SW   x5, 4(x0)         (dmem[1] = 30)
        dut.ROM.mem[9]  = 32'h0001_0337; // LUI  x6, 0x00010       (x6 = 0x0001_0000)
        dut.ROM.mem[10] = 32'h0060_2423; // SW   x6, 8(x0)         (dmem[2] = 0x0001_0000)
        dut.ROM.mem[11] = 32'h0000_006F; // JAL  x0, 0             (halt loop)

        // Hold reset across 2 rising clock edges (synchronous reset)
        rst_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        #1 rst_n = 1'b1;

        // Run for 15 clock cycles
        repeat (15) @(posedge clk);

        // Self-check
        $display("dmem[0] = %0d (expected 30)", dmem[0]);
        $display("dmem[1] = %0d (expected 30)", dmem[1]);
        $display("dmem[2] = 0x%08h (expected 0x00010000)", dmem[2]);

        if (dmem[0] === 32'd30 && dmem[1] === 32'd30 && dmem[2] === 32'h0001_0000) begin
            $display("PASS: RV32I CPU basic test passed!");
        end else begin
            $display("FAIL: Check waveform tb_cpu.vcd in GTKWave.");
        end

        $finish;
    end
endmodule