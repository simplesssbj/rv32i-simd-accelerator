module inst_rom #(
    parameter int DEPTH = 256,
    parameter string INIT_FILE = ""
)(
    input logic [31:0] addr,
    output logic [31:0] instr
);
    
    logic [31:0] mem [0:DEPTH - 1];

    initial begin
        // Fill ROM with NOP (ADDI x0, x0, 0) so unused slots aren't X
        for (int i = 0; i < DEPTH; i++) begin
            mem[i] = 32'h0000_0013;
        end
        // Optionally load a hex program file
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, mem);
        end
    end
    assign instr = mem[addr[9:2]];

endmodule