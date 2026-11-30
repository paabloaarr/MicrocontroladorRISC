module CONTROL (
    input  logic [6:0] ROM_Ins,               // opcode

    output logic       Control_Branch,        // 1 si hay saltos (condicionales, jal y jalr)
    output logic       Control_MemRead,       // 1 si se lee la memoria
    output logic [1:0] Control_MemtoReg,      // Dato que se escribe en rd: 00 = ALU, 01 = memoria, 10 = PC + 4
    output logic [2:0] Control_ALUOp,         // Tipo de operación para ALU control (101 también: sumador usa rs1)
    output logic       Control_MemWrite,      // 1 si se escribe en memoria
    output logic       Control_ALUSrc,        // 1 si le llega un inmediato a la ALU
    output logic       Control_RegWrite,      // 1 si se escribe en un registro
    output logic [1:0] Control_AuipcLui       // Entrada A de la ALU: 00 = PC, 01 = 0, 10 = rs1
);

    // Opcodes (tabla de la green card)
    localparam logic [6:0]
        OP_R      = 7'b0110011,  // add, sub, sll, slt, sltu, xor, srl, sra, or, and
        OP_I      = 7'b0010011,  // addi, slli, slti, sltiu, xori, srli, srai, ori, andi
        OP_LOAD   = 7'b0000011,  // lw
        OP_STORE  = 7'b0100011,  // sw
        OP_BRANCH = 7'b1100011,  // beq, bne, blt, bge, bltu, bgeu
        OP_LUI    = 7'b0110111,
        OP_AUIPC  = 7'b0010111,
        OP_JAL    = 7'b1101111,
        OP_JALR   = 7'b1100111;

    // Salida para la ALU_Control
    localparam logic [2:0]
        ALUOP_ADD    = 3'b000,   // Suma sin tener en cuenta los funct: loads, stores, lui, auipc
        ALUOP_BRANCH = 3'b001,
        ALUOP_R      = 3'b010,
        ALUOP_I      = 3'b011,
        ALUOP_JAL    = 3'b100,   // fuerza AND -> Zero = 1; sumador: PC + imm
        ALUOP_JALR   = 3'b101;   // fuerza AND -> Zero = 1; sumador: rs1 + imm

    // Dato que se escribe en rd (mux 3:1 de la derecha de la memoria)
    localparam logic [1:0]
        WB_ALU = 2'b00,          // resultado de la ALU
        WB_MEM = 2'b01,          // dato leído de memoria
        WB_PC4 = 2'b10;          // PC + 4

    // Entrada A de la ALU
    localparam logic [1:0]
        A_PC   = 2'b00,          // PC
        A_ZERO = 2'b01,          // todo ceros
        A_RS1  = 2'b10;          // rs1

    always_comb begin
        // Valores por defecto: no escribe nada y no salta
        Control_Branch   = 1'b0;
        Control_MemRead  = 1'b0;
        Control_MemtoReg = WB_ALU;
        Control_ALUOp    = ALUOP_ADD;
        Control_MemWrite = 1'b0;
        Control_ALUSrc   = 1'b0;
        Control_RegWrite = 1'b0;
        Control_AuipcLui = A_RS1;

        case (ROM_Ins)           // rd = destino, M[] = memoria de datos, rs = fuente
            OP_R: begin              // rd = rs1 op rs2
                Control_RegWrite = 1'b1;
                Control_ALUOp    = ALUOP_R;
            end
            OP_I: begin              // rd = rs1 op imm
                Control_RegWrite = 1'b1;
                Control_ALUSrc   = 1'b1;
                Control_ALUOp    = ALUOP_I;
            end
            OP_LOAD: begin           // rd = M[rs1 + imm]
                Control_RegWrite = 1'b1;
                Control_ALUSrc   = 1'b1;
                Control_MemRead  = 1'b1;
                Control_MemtoReg = WB_MEM;
            end
            OP_STORE: begin          // M[rs1 + imm] = rs2
                Control_ALUSrc   = 1'b1;
                Control_MemWrite = 1'b1;
            end
            OP_BRANCH: begin         // compara rs1 con rs2
                Control_Branch   = 1'b1;
                Control_ALUOp    = ALUOP_BRANCH;
            end
            OP_LUI: begin            // rd = 0 + imm
                Control_RegWrite = 1'b1;
                Control_ALUSrc   = 1'b1;
                Control_AuipcLui = A_ZERO;
            end
            OP_AUIPC: begin          // rd = PC + imm
                Control_RegWrite = 1'b1;
                Control_ALUSrc   = 1'b1;
                Control_AuipcLui = A_PC;
            end
            OP_JAL: begin            // rd = PC + 4; PC = PC + imm
                Control_RegWrite = 1'b1;     // escribe en rd
                Control_MemtoReg = WB_PC4;   // el dato es PC + 4
                Control_Branch   = 1'b1;     // salta con Branch AND Zero
                Control_AuipcLui = A_ZERO;   // entrada A de la ALU = 0
                Control_ALUOp    = ALUOP_JAL;// AND -> 0 -> Zero = 1; sumador usa PC
            end
            OP_JALR: begin           // rd = PC + 4; PC = (rs1 + imm) & ~1
                Control_RegWrite = 1'b1;     // escribe en rd
                Control_MemtoReg = WB_PC4;   // el dato es PC + 4
                Control_Branch   = 1'b1;     // salta con Branch AND Zero
                Control_AuipcLui = A_ZERO;   // entrada A de la ALU = 0
                Control_ALUOp    = ALUOP_JALR;// AND -> 0 -> Zero = 1; sumador usa rs1
            end
            default: ;               // opcode desconocido: se quedan los valores por defecto
        endcase
    end

endmodule 