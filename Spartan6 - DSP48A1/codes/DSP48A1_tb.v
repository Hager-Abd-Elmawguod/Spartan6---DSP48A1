`timescale 1ns / 1ps

module DSP48A1_tb;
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
    // Inputs
    reg [17:0] A,B,D;
    reg [47:0] C;
    reg CARRYIN;
    reg CLK;
    reg [7:0] OPMODE;
    reg CEA,CEB,CEC,CECARRYIN,CED,CEM,CEOPMODE,CEP;
    reg RSTA,RSTB,RSTC,RSTCARRYIN,RSTD,RSTM,RSTOPMODE,RSTP;
    reg [17:0] BCIN;
    reg [47:0] PCIN;
    // Outputs
    wire [35:0] M;
    wire [47:0] P;
    wire [17:0] BCOUT;
    wire [47:0] PCOUT;
    wire CARRYOUT;
    wire CARRYOUTF;
    // Instantiate the Unit Under Test (UUT)
    DSP48A1 uut (.A(A),.B(B),.D(D),.C(C),.CARRYIN(CARRYIN),.OPMODE(OPMODE),.CLK(CLK),.CEA(CEA),.CEB(CEB),.CEC(CEC),
    .CECARRYIN(CECARRYIN),.CED(CED),.CEM(CEM),.CEP(CEP),.CEOPMODE(CEOPMODE),.RSTA(RSTA),.RSTB(RSTB),.RSTC(RSTC),
    .RSTCARRYIN(RSTCARRYIN),.RSTD(RSTD),.RSTM(RSTM),.RSTOPMODE(RSTOPMODE),.RSTP(RSTP),.BCIN(BCIN),.PCIN(PCIN),
    .BCOUT(BCOUT),.PCOUT(PCOUT),.M(M),.P(P),.CARRYOUT(CARRYOUT),.CARRYOUTF(CARRYOUTF));
    // Clock generation
    initial begin
        CLK = 0;
        forever #1 CLK = ~CLK;
    end
    // Test sequence
    initial begin  
        CEA = 1;CEB = 1;CEC = 1;CECARRYIN = 1;CED = 1;CEM = 1;CEOPMODE = 1;CEP = 1;  

        // Test 1: Verify Reset Operation    
        $display("Test 1: Verify Reset Operation");
        RSTA = 1; RSTB = 1; RSTC = 1; RSTD = 1; RSTM = 1; RSTP = 1; RSTOPMODE = 1; RSTCARRYIN = 1;
        OPMODE = $random;
        A = $random;
        B = $random;
        C = $random;
        D = $random;
        BCIN = $random;
        PCIN = $random;
        CARRYIN = $random; 
        @(negedge CLK);
        // Check outputs
        if (M !== 0 || P !== 0 || BCOUT !== 0 || PCOUT !== 0 || CARRYOUT !== 0 || CARRYOUTF !== 0) begin
            $display("Error: Reset test failed. Outputs not zero.");
            $stop;
        end
        //repeat(3) @(negedge CLK);       
        $display("Reset test passed.");

        //Test 2: Verify DSP Path 1
        $display("\nTest 2: Verify DSP Path 1");
        RSTA = 0; RSTB = 0; RSTC = 0; RSTD = 0; RSTM = 0; RSTP = 0; RSTOPMODE = 0; RSTCARRYIN = 0;
        OPMODE = 8'b11011101;
        A = 20;
        B = 10;
        C = 350;
        D = 25;
        BCIN = $random;
        PCIN = $random;
        CARRYIN = $random;    
        // Wait for 4 clock edges (through DREG, BIREG, MREG, PREG)
        repeat(4) @(negedge CLK);
        // Check outputs
        if (BCOUT !== 'hf || M !== 'h12c || P !== 'h32 || PCOUT !== 'h32 || CARRYOUT !== 0 || CARRYOUTF !== 0) begin
            $display("Error: Path 1 test failed.");
            $display("Expected: BCOUT=%h, M=%h, P=PCOUT=%h, CARRYOUT=CARRYOUTF=0", 'hf, 'h12c, 'h32);
            $display("Got:      BCOUT=%h, M=%h, P=%h, PCOUT=%h, CARRYOUT=%b, CARRYOUTF=%b", 
                    BCOUT, M, P, PCOUT, CARRYOUT, CARRYOUTF);
            $stop;
        end
        $display("Path 1 test passed.");
        
        // Test 3: Verify DSP Path 2 (Pre-addition and post-addition)
        $display("\nTest 3: Verify DSP Path 2");
        OPMODE = 8'b00010000;
        A = 20;
        B = 10;
        C = 350;
        D = 25;
        BCIN = $random;
        PCIN = $random;
        CARRYIN = $random; 
        // Wait for 3 clock edges (through DREG, BIREG, MREG)
        repeat(3) @(negedge CLK);
        // Check outputs
        if (BCOUT !== 'h23 || M !== 'h2bc || P !== 0 || PCOUT !== 0 || CARRYOUT !== 0 || CARRYOUTF !== 0) begin
            $display("Error: Path 2 test failed.");
            $display("Expected: BCOUT=%h, M=%h, P=PCOUT=0, CARRYOUT=CARRYOUTF=0", 'h23, 'h2bc);
            $display("Got:      BCOUT=%h, M=%h, P=%h, PCOUT=%h, CARRYOUT=%b, CARRYOUTF=%b", 
                    BCOUT, M, P, PCOUT, CARRYOUT, CARRYOUTF);
            $stop;
        end
        $display("Path 2 test passed.");
        
        // Test 4: Verify DSP Path 3 (No pre-add/sub, post-addition with P feedback)
        $display("\nTest 4: Verify DSP Path 3");
        OPMODE = 8'b00001010;
        A = 20;
        B = 10;
        C = 350;
        D = 25;
        BCIN = $random;
        PCIN = $random;
        CARRYIN = $random; 
        // Wait for 3 clock edges (through B1REG, MREG, PREG)
        repeat(3) @(negedge CLK);
        // Check outputs 
        if (BCOUT !== 'ha || M !== 'hc8) begin
            $display("Error: Path 3 test failed.");
            $display("Expected: BCOUT=%h, M=%h", 'ha, 'hc8);
            $display("Got:      BCOUT=%h, M=%h", BCOUT, M);
            $stop;
        end
        $display("Path 3 test passed.");
        
        // Test 5: Verify DSP Path 4 (No pre-add/sub, post-subtractor with D:A:B concatenated)
        $display("\nTest 5: Verify DSP Path 4");
        OPMODE = 8'b10100111;
        A = 5;
        B = 6;
        C = 350;
        D = 25;
        PCIN = 3000;
        BCIN = $random;
        CARRYIN = $random;
        // Wait for 3 clock edges (through B1REG, MREG, PREG)
        repeat(3) @(negedge CLK); 
        // Check outputs
        if (BCOUT !== 'h6 || M !== 'h1e || P !== 'hfe6fffec0bb1 || PCOUT !== 'hfe6fffec0bb1 || CARRYOUT !== 1 || CARRYOUTF !== 1) begin
            $display("Error: Path 4 test failed.");
            $display("Expected: BCOUT=%h, M=%h, P=PCOUT=%h, CARRYOUT=CARRYOUTF=1", 'h6, 'h1e, 'hfe6fffec0bb1);
            $display("Got:      BCOUT=%h, M=%h, P=%h, PCOUT=%h, CARRYOUT=%b, CARRYOUTF=%b", 
                    BCOUT, M, P, PCOUT, CARRYOUT, CARRYOUTF);
            $stop;
        end
        $display("Path 4 test passed.");
        
        // All tests passed
        $display("\nAll DSP48A1 tests passed successfully!");
        $stop;
    end
endmodule