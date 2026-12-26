module control_unit (
    input logic [6:0] opcode,
    input logic [2:0] funct3,
    input logic [6:0] funct7,
    input logic zero,
    input logic lt,

    output logic reg_we,
    output logic alu_src,
    output logic [3:0] alu_op,
    output logic dm_we,
    output logic dm_re,
    output logic [1:0] wb_sel,
    output logic [1:0] pc_sel    
);
    always_comb begin
        reg_we = 1'b0;
        alu_src = 1'b0;
        alu_op = 4'b0;
        dm_re = 1'b0;
        dm_we = 1'b0;
        wb_sel = 2'b0;
        pc_sel = 2'b0;

        case (opcode)
            //R-Type
            7'b0110011: begin
                reg_we = 1;
                alu_src = 1'b0;
                wb_sel = 2'b0;
                case (funct3)
                    //Add or Sub
                    3'b000: alu_op = (funct7 == 7'b0100000)? 4'd1 : 4'd0;
                    //AND
                    3'b111: alu_op = 4'd2;
                    //OR
                    3'b110: alu_op = 4'd3;
                    //XOR
                    3'b100: alu_op = 4'd4;
                    //SLL
                    3'b001: alu_op = 4'd5;
                    //SRL
                    3'b101: alu_op = 4'd6;
                    //SLT
                    3'b010: alu_op = 4'd7;
                    default: alu_op = 4'd0;
                endcase
            end 
            //I-type
            //ALU Immediate
            7'b0010011: begin
                    reg_we = 1;
                    alu_src = 1'b1;
                    wb_sel = 2'b0;
                case (funct3)
                    //Add or Sub
                    3'b000: alu_op = 4'd0;
                    //AND
                    3'b111: alu_op = 4'd2;
                    //OR
                    3'b110: alu_op = 4'd3;
                    //XOR
                    3'b100: alu_op = 4'd4;
                    //SLL
                    3'b001: alu_op = 4'd5;
                    //SRL
                    3'b101: alu_op = 4'd6;
                    //SLT
                    3'b010: alu_op = 4'd7;
                    default: alu_op = 4'd0;
                endcase
            end
            //Load Word
            7'b0000011:begin
                alu_src = 1'b1;
                wb_sel = 2'b01;
                dm_re = 1'b1;
                reg_we = 1'b1;
            end
            //Jump and Link register
            7'b1100111: begin
                alu_src = 1'b1;
                wb_sel = 2'b10;
                pc_sel = 2'b10;
                reg_we = 1'b1;
            end
            //S-Type, Store Word
            7'b0100011: begin
                reg_we = 1'b0;
                alu_src = 1'b1;
                wb_sel = 2'b0;
                alu_op = 4'b0;
                dm_we = 1'b1;
            end
            //B-Type Branches
            7'b1100011: begin
                case (funct3)
                    3'b000: if (zero == 1) begin
                        pc_sel = 2'd1;
                    end 
                    3'b001: if (zero == 0) begin
                        pc_sel = 2'd1;
                    end 
                    3'b100: if (lt == 1) begin
                        pc_sel = 2'd1;
                    end 
                    default: pc_sel = 0;
                endcase
            end
            //U-type 
            7'b0110111: begin
                alu_op = 4'd8;
                alu_src = 1'b1;
                reg_we = 1'b1;
            end
            7'b1101111: begin
                alu_src = 1'b1;
                wb_sel = 2'b10;
                pc_sel = 2'b01;
                reg_we = 1'b1;
            end

            default:;
        endcase
    end

endmodule