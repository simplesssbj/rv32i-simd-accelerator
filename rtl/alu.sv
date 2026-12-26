module alu (
    input logic [31:0] a,
    input logic [31:0] b,
    input logic [3:0] alu_op,
    output logic [31:0] result,
    output logic zero,
    output logic lt
);
    
    logic [4:0] shamt;
    assign shamt = b[4:0];

    always_comb begin
        case (alu_op)
            //Add
            4'd0: result = a + b;

            //SUB
            4'd1: result = a - b;

            //AND
            4'd2: result = a & b;

            //OR
            4'd3: result = a | b;

            //XOR
            4'd4: result = a ^ b;

            //SLL
            4'd5: result = a << shamt;

            //SRL
            4'd6: result = a >> shamt;

            //SLT
            4'd7: result = ($signed(a)<$signed(b))? (32'd1):(32'd0);

            //PASS_B
            4'd8: result = b;

            default: result = 32'd0;
        endcase

        zero = (a==b);
        lt = ($signed(a)<$signed(b));
    end
endmodule