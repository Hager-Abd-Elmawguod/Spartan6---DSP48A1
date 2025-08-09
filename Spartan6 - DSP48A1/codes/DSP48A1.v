module DSP48A1 (A,B,D,C,CARRYIN,OPMODE,CLK,CEB,CEA,CEC,CECARRYIN,CED,CEM,CEP,CEOPMODE,RSTA,RSTB,RSTC,RSTCARRYIN,RSTD
,RSTM,RSTOPMODE,RSTP,BCIN,PCIN,BCOUT,PCOUT,M,P,CARRYOUT,CARRYOUTF);
    // Parameters with defaults as specified in documentation
    parameter A0REG = 0;      // No register for first A pipeline stage
    parameter A1REG = 1;      // Register for second A pipeline stage
    parameter B0REG = 0;      // No register for first B pipeline stage
    parameter B1REG = 1;      // Register for second B pipeline stage
    parameter CREG = 1;       // Registered C input
    parameter DREG = 1;       // Registered D input
    parameter MREG = 1;       // Registered multiplier output
    parameter PREG = 1;       // Registered P output
    parameter CARRYINREG = 1; // Registered carry-in
    parameter CARRYOUTREG = 1;// Registered carry-out
    parameter OPMODEREG = 1;  // Registered OPMODE
    parameter CARRYINSEL = "OPMODE5"; // Default carry-in selection
    parameter B_INPUT = "DIRECT";     // Default B input selection
    parameter RSTTYPE = "SYNC";       // Default synchronous reset
    // Data Input Ports
    input [17:0] A,B,D;
    input [47:0] C;
    input CARRYIN;
    // Control Input Ports
    input CLK;
    input [7:0] OPMODE;
    // Clock Enable Input Ports
    input CEA,CEB,CEC,CECARRYIN,CED,CEM,CEOPMODE,CEP;
    // Reset Input Ports
    input RSTA,RSTB,RSTC,RSTCARRYIN,RSTD,RSTM,RSTOPMODE,RSTP;
    // Cascade Input
    input [17:0] BCIN;
    input [47:0] PCIN;
    // Output Ports
    output [35:0] M;
    output [47:0] P;
    output [17:0] BCOUT;
    output [47:0] PCOUT;
    output CARRYOUT;
    output CARRYOUTF;
    // Internal registers
    reg [17:0] A0_reg, A1_reg;
    reg [17:0] B0_reg,B1_reg;
    reg [17:0] D_reg;
    reg [47:0] C_reg;
    reg CYI,CYO;
    reg [35:0] M_reg;
    reg [7:0] OPMODE_reg;
    reg [47:0] P_reg;
    wire  [7:0] current_opmode;
    wire  [17:0] B_mux;
    wire [47:0] C_mux;
    wire carryin_mux_pre_reg;
    // Internal registers adder
    wire  [17:0] B_in_pre_adder;
    wire  [17:0] D_in_pre_adder;
    reg [17:0] pre_adder_result;
    reg [17:0] pre_adder_output;
    // Internal registers multiplier
    wire  [17:0] A_in_mult;
    wire  [17:0] B1_in_mult;
    wire  [35:0] multiplier_product;
    // Internal registers X_mux
    wire  [47:0] x_mux_in_0;
    wire  [47:0] x_mux_in_MP;
    wire  [47:0] x_mux_in_p_acc;
    wire  [47:0] x_mux_in_dab;
    reg  [47:0] x_mux_out;
    // Internal registers Z_mux
    wire  [47:0] z_mux_input_0;
    wire  [47:0] z_mux_input_pcin;
    wire  [47:0] z_mux_input_p_acc;
    wire  [47:0] z_mux_input_c;
    reg  [47:0] z_mux_out;
    // Internal registers post ADD || SUB
    wire adder_cin;   
    reg [48:0] post_adder_out;

    assign current_opmode = (OPMODEREG) ? OPMODE_reg : OPMODE;
    assign B_mux=(B_INPUT) ? B : BCIN;
    assign B_in_pre_adder=(B0REG)?B0_reg:B_mux;
    assign D_in_pre_adder = (DREG) ? D_reg : D;
    assign A_in_mult = (A1REG) ? A1_reg: ((A0REG) ? A0_reg : A);
    assign B1_in_mult = (B1REG)? B1_reg : pre_adder_output;
    assign C_mux = (CREG) ? C_reg : C;
    assign carryin_mux_pre_reg = (CARRYINSEL) ? current_opmode[5] : CARRYIN;
    assign adder_cin = (CARRYINREG) ? CYI : carryin_mux_pre_reg;
    // Input pipeline stages
    // OPMODE
    always @(posedge CLK) begin
        if (RSTOPMODE) begin
            OPMODE_reg <= 8'h00;
        end else if (CEOPMODE) begin
            OPMODE_reg <= OPMODE;
        end
    end
    // A 
    always @(posedge CLK ) begin
        if (RSTA) begin
            A0_reg<=18'b0;
            A1_reg<=18'b0;
        end else if (CEA) begin
            if(A0REG) A0_reg<=A;
            if(A1REG) begin
                if(A0REG)                
                    A1_reg<=A0_reg;
                else
                    A1_reg<=A;
            end
        end   
    end
    // B
    always @(posedge CLK ) begin
        if (RSTB) begin
            B0_reg<=18'b0;
            B1_reg<=18'b0;
        end else if (CEB) begin
            if(B0REG) B0_reg<=B_mux;
            if(B1REG) B1_reg<=pre_adder_output;
        end
    end
    // D
    always @(posedge CLK) begin
        if(RSTD)
            D_reg<=18'b0; 
        else if(CED)begin
            if(DREG)
                D_reg<=D; 
        end
    end 
    always @(posedge CLK) begin
        if(RSTC)
            C_reg<=48'b0; 
        else if(CEC)begin
            if(CREG)
                C_reg<=C; 
        end
    end
    // M
    always @(posedge CLK) begin
        if (RSTM) begin
            M_reg <= 36'h00;
        end else if (CEM) begin
            if (MREG) M_reg <= multiplier_product;
        end
    end
    // CARRYIN
    always @(posedge CLK) begin
        if (RSTCARRYIN) begin
            CYI <= 1'b0;
        end else if (CECARRYIN) begin
            if (CARRYINREG) CYI <= carryin_mux_pre_reg;
        end
    end
    // CARRYOUT
    always @(posedge CLK) begin
        if (RSTCARRYIN) begin
            CYO <= 1'b0;
        end else if (CECARRYIN) begin
            if (CARRYOUTREG) CYO <= post_adder_out[48];
        end
    end
    // P
    always @(posedge CLK) begin
        if (RSTP) begin
            P_reg <= 48'h00;
        end else if (CEP) begin
            if (PREG) P_reg <= post_adder_out[47:0];
        end
    end

    // ADD | SUB
    always @(*) begin
        if (current_opmode[6])
            pre_adder_result = D_in_pre_adder - B_in_pre_adder;
        else
            pre_adder_result = D_in_pre_adder + B_in_pre_adder;

        if (current_opmode[4])
            pre_adder_output = pre_adder_result;
        else
            pre_adder_output = B_in_pre_adder;
    end
    // multiplier
    assign multiplier_product = A_in_mult * B1_in_mult;
    // X
    assign x_mux_in_0 = 48'h00;
    assign x_mux_in_MP = {12'b0,M};
    assign x_mux_in_p_acc = P;
    assign x_mux_in_dab = {D[11:0], A, B};
    always @(*) begin
        case (current_opmode[1:0])
            2'b00: x_mux_out = x_mux_in_0;
            2'b01: x_mux_out = x_mux_in_MP;
            2'b10: x_mux_out = x_mux_in_p_acc;
            2'b11: x_mux_out = x_mux_in_dab;
        endcase
    end
    // Z
    assign z_mux_input_0 = 48'h00;
    assign z_mux_input_pcin = PCIN;
    assign z_mux_input_p_acc = P;
    assign z_mux_input_c = C_mux;
    always @(*) begin
        case (current_opmode[3:2])
            2'b00: z_mux_out = z_mux_input_0;
            2'b01: z_mux_out = z_mux_input_pcin;
            2'b10: z_mux_out = z_mux_input_p_acc;
            2'b11: z_mux_out = z_mux_input_c;
        endcase
    end
    // post ADD || SUB
    always @(*) begin
        if (current_opmode[7])
            post_adder_out = z_mux_out - (x_mux_out + {47'b0,adder_cin});
        else
            post_adder_out = z_mux_out + (x_mux_out + {47'b0,adder_cin});
    end
    // BCOUT
    assign BCOUT = (B1REG) ? B1_reg : pre_adder_output;
    // M
    assign M = (MREG) ? M_reg : multiplier_product;
    // CARRYOUT & CARRYOUTF
    assign CARRYOUT = (CARRYOUTREG) ? CYO : post_adder_out[48];
    assign CARRYOUTF = CARRYOUT;
    // P
    assign P = (PREG) ? P_reg : post_adder_out[47:0];
    // PCOUT
    assign PCOUT = P;
endmodule