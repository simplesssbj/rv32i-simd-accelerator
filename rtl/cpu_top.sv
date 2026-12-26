module cpu_top (
    input logic clk,
    input logic rst_n,
    input logic [31:0] dm_rdata,

    output logic [31:0] dm_addr,
    output logic [31:0] dm_wdata,
    output logic dm_we,
    output logic dm_re
);
    logic [31:0] PC;
    logic [31:0] PC_next;
    logic [31:0] PC_plus4, PC_plus_imm, PC_jalr;
    logic [31:0] instr;
    logic [31:0] imm;
    logic [31:0] wd, rd1, rd2;
    logic zero, lt, reg_we, alu_src;
    logic [1:0] wb_sel, pc_sel;
    logic [3:0] alu_op;
    logic [31:0] alu_result, a, b;



    always_ff @(posedge clk) begin
        if (rst_n==0) begin
            PC <= 32'd0;
        end else begin
            PC <= PC_next;
        end
    end

    always_comb begin

    PC_plus4 = PC + 32'd4;
    PC_plus_imm = PC + imm;
    PC_jalr = alu_result & ~ 32'd1;

    PC_next = (pc_sel == 0) ? PC_plus4 :
              (pc_sel == 1) ? PC_plus_imm:
              (pc_sel == 2) ? PC_jalr : PC_plus4;

    //===========================================
    a = rd1;
        
    b = (alu_src) ? imm : rd2;
    wd = (wb_sel == 2'b00) ? alu_result:
         (wb_sel == 2'b01) ? dm_rdata:
         (wb_sel == 2'b10) ? PC_plus4:alu_result;

    //===========================================
    dm_addr = alu_result;
    dm_wdata = rd2;
    end

    //ROM instantiate
    inst_rom ROM(
        .addr(PC),
        .instr(instr)
    );

    //immediate generator instantiate
    imm_gen imm_gen(
        .instr(instr),
        .imm(imm)
    );

    //regfile instatiate
    regfile regfile(
        .clk(clk),
        .we(reg_we),
        .rd(instr[11:7]),
        .rs1(instr[19:15]),
        .rs2(instr[24:20]),
        .wd(wd),
        .rd1(rd1),
        .rd2(rd2)
    );

    //control unit instantiate
    control_unit control_unit(
        .opcode(instr[6:0]),
        .funct3(instr[14:12]),
        .funct7(instr[31:25]),
        .zero(zero),
        .lt(lt),
        .reg_we(reg_we),
        .alu_src(alu_src),
        .alu_op(alu_op),
        .dm_re(dm_re),
        .dm_we(dm_we),
        .wb_sel(wb_sel),
        .pc_sel(pc_sel)
    );

    //ALU instantiate
    alu alu(
        .a(a),
        .b(b),
        .alu_op(alu_op),
        .result(alu_result),
        .zero(zero),
        .lt(lt)
    );
endmodule