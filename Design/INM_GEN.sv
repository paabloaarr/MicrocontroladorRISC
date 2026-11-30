module INM_GEN (
    input  logic [31:0] INM_GEN_Ins,
    output logic [31:0] INM_GEN_out
);

always_comb begin
    case (INM_GEN_Ins[6:0])
        7'b0000011: INM_GEN_out = {{20{INM_GEN_Ins[31]}}, INM_GEN_Ins[31:20]}; // LW (Formato I)
        7'b0010011: INM_GEN_out = {{20{INM_GEN_Ins[31]}}, INM_GEN_Ins[31:20]}; // ADDI, SLTI, etc. (Formato I)
        7'b0010111: INM_GEN_out = {INM_GEN_Ins[31:12], 12'b0};                  // AUIPC (Formato U)
        7'b0110111: INM_GEN_out = {INM_GEN_Ins[31:12], 12'b0};                  // LUI (Formato U)
        7'b0100011: INM_GEN_out = {{20{INM_GEN_Ins[31]}}, INM_GEN_Ins[31:25], INM_GEN_Ins[11:7]}; // SW (Formato S)
        7'b1100011: INM_GEN_out = {{20{INM_GEN_Ins[31]}}, INM_GEN_Ins[7], INM_GEN_Ins[30:25], INM_GEN_Ins[11:8], 1'b0}; // BEQ, BNE, etc. (Formato B)
        7'b1100111: INM_GEN_out = {{20{INM_GEN_Ins[31]}}, INM_GEN_Ins[31:20]}; // JALR (Formato I)
        7'b1101111: INM_GEN_out = {{12{INM_GEN_Ins[31]}}, INM_GEN_Ins[19:12], INM_GEN_Ins[20], INM_GEN_Ins[30:21], 1'b0}; // JAL (Formato J)
        default:    INM_GEN_out = 32'b0; // Formato R y otros
    endcase
end

endmodule
