module simd_engine (
    input logic clk,
    input logic rst_n,
    input logic start,
    input logic [31:0] SRC_A_addr,
    input logic [31:0] SRC_B_addr,
    input logic [31:0] DST_addr,
    input logic [31:0] MEM_rdata,
    output logic [31:0] MEM_addr,
    output logic [31:0] MEM_wdata,
    output logic MEM_we,
    output logic MEM_re,
    output logic BUSY,
    output logic DONE
);
    logic [2:0] Current_state, Next_state;
    logic [1:0] i,j,k;

    localparam logic [2:0] IDLE     = 3'd0;
    localparam logic [2:0] FETCH_A  = 3'd1;
    localparam logic [2:0] FETCH_B0 = 3'd2;
    localparam logic [2:0] FETCH_B1 = 3'd3;
    localparam logic [2:0] MAC      = 3'd4;
    localparam logic [2:0] WRITE_C  = 3'd5;
    localparam logic [2:0] DONE_ST  = 3'd6; 

    logic signed [15:0] a_reg, b0_reg, b1_reg, b2_reg, b3_reg;
    logic signed [31:0] acc0, acc1, acc2, acc3;
    logic               mac_en, mac_clr;

    logic [31:0] addr_a, addr_b0, addr_b1, addr_c;
    assign addr_a  = SRC_A_addr + {27'd0, i, k[1], 2'b00};
    assign addr_b0 = SRC_B_addr + {27'd0, k, 3'b000};
    assign addr_b1 = SRC_B_addr + {27'd0, k, 3'b100};
    assign addr_c  = DST_addr   + {26'd0, i, j, 2'b00};

    always_ff @( posedge clk ) begin
        if(!rst_n) begin
            Current_state <= IDLE;
            i <= 0;
            j <= 0;
            k <= 0;
        end else begin
            Current_state <= Next_state;
        end
    end

    always_ff @( posedge clk ) begin
        if(Current_state == IDLE && start == 1) begin
            i <= 0;
            j <= 0;
            k <= 0;
        end else if (Current_state == FETCH_A)begin
            a_reg <= k[0] ? MEM_rdata[31:16] : MEM_rdata[15:0];
        end else if (Current_state == FETCH_B0)begin
            b0_reg <= MEM_rdata[15:0];
            b1_reg <= MEM_rdata[31:16];
        end else if (Current_state == FETCH_B1)begin
            b2_reg <= MEM_rdata[15:0];
            b3_reg <= MEM_rdata[31:16];
        end else if (Current_state == MAC)begin
            k <= k+1;
        end else if (Current_state == WRITE_C)begin
            if (j<2'd3) begin
                j<=j+1;
            end else if (i<2'd3) begin
                i<=i+1;
                j<=0;
                k<=0;
            end
        end else if (Current_state == DONE_ST && start == 1)begin
            i <= 0;
            j <= 0;
            k <= 0;
        end
    end

    always_comb begin
        Next_state = Current_state;
        MEM_addr   = 32'd0;
        MEM_wdata  = 32'd0;
        MEM_we     = 1'b0;
        MEM_re     = 1'b0;
        BUSY       = 1'b0;
        DONE       = 1'b0;
        mac_en     = 1'b0;
        mac_clr    = 1'b0;

        case (Current_state)
            IDLE: begin
                if (start == 1) begin
                    mac_clr = 1;
                    Next_state = FETCH_A;
                end
            end
            FETCH_A: begin
                Next_state = FETCH_B0;
                BUSY = 1;
                MEM_re = 1;
                MEM_addr = addr_a;
            end
            FETCH_B0: begin
                Next_state = FETCH_B1;
                BUSY = 1;
                MEM_re = 1;
                MEM_addr = addr_b0;
            end
            FETCH_B1: begin
                Next_state = MAC;
                BUSY = 1;
                MEM_re = 1;
                MEM_addr = addr_b1;                
            end
            MAC : begin
                mac_en = 1;
                BUSY = 1;
                if (k < 2'd3) begin
                    Next_state = FETCH_A;
                end else begin
                    Next_state = WRITE_C;
                end
            end 
            WRITE_C : begin
                MEM_we = 1;
                MEM_addr = addr_c;
                BUSY = 1;
                MEM_wdata = (j == 0) ? acc0 :
                            (j == 1) ? acc1 :
                            (j == 2) ? acc2 : acc3;
                mac_clr = (j==3) ? 1:0;
                if (j<2'd3) begin
                    Next_state = WRITE_C;
                end else if (i<2'd3) begin
                    Next_state = FETCH_A;
                end else if (j == 2'd3 && i == 2'd3) begin
                    Next_state = DONE_ST;
                end
            end
            DONE_ST : begin
                DONE = 1;
                if (start == 1) begin
                    mac_clr = 1;
                    Next_state = FETCH_A;
                end else begin
                    Next_state = IDLE;
                end
            end
            default: Next_state = IDLE;
        endcase
    end

    
    // Instantiate 4-lane SIMD MAC
    simd_mac u_simd_mac (
        .clk  (clk),
        .rst_n(rst_n),
        .clr  (mac_clr),
        .en   (mac_en),
        .a    (a_reg),
        .b0   (b0_reg),
        .b1   (b1_reg),
        .b2   (b2_reg),
        .b3   (b3_reg),
        .acc0 (acc0),
        .acc1 (acc1),
        .acc2 (acc2),
        .acc3 (acc3)
    );
endmodule