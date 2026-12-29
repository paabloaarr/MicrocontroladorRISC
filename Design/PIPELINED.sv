module PIPELINED
    (
    );
    )

// IF/ID
    // ENTRADAS
logic [31:0] IF_PC_in, IF_ROM_Ins;
    // SALIDAS
logic [31:0] ID_PC_in, ID_ROM_Ins;
// ID/EX
    // ENTRADAS
logic ID_Branch, ID_Mem_Read, ID_ALUOp, ID_MemWrite, ID_ALUSrc, ID_RegWrite;
logic [1:0] ID_MemtoReg, ID_AuipcLui;
logic [31:0] ID_PC_in, ID_BR_R_reg1, ID_BR_R_reg2, ID_INM_GEN_out;
logic [30,14:12] ID_ROM_Ins, [11:7] ID_ROM_Ins;

    // SALIDAS
logic EX_Branch, EX_Mem_Read, EX_ALUOp, EX_MemWrite, EX_ALUSrc, EX_RegWrite;
logic [1:0] EX_MemtoReg, EX_AuipcLui;
logic [31:0] EX_PC_in, EX_BR_R_reg1, EX_BR_R_reg2, EX_INM_GEN_out;
logic [30,14:12] EX_ROM_Ins, [11:7] EX_ROM_Ins;

// EX/MEM
    // ENTRADAS
logic EX_Branch, EX_Mem_Read, EX_MemWrite, EX_RegWrite;
logic [1:0] EX_MemtoReg, EX_AuipcLui;
logic [31:0]

    // SALIDAS

// MEM/WB
    // ENTRADAS

    // SALIDAS



endmodule
