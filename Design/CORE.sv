// Hábito seguido (para no liarnos con los nombres de los nodos...) un nodo se llama igual que la señal origen
// Ejemplo : ALU_CONTROL_out (ALU_CONTROL) -> ALU_CONTROL_out (NODO) <- ALU_CONTROL_in (ALU)



module CORE (
	input logic CLK,
	input logic RSTn,
	input logic [31:0] ROM_Ins,
	input logic [31:0] RAM_R_Data,

	output logic [31:0] PC_out,
	output logic CONTROL_MemRead,		// Control de la lectura de la RAM
	output logic CONTROL_MemWrite,		// Control de la escritura de la RAM
	output logic [31:0] RAM_W_Data,
	output logic [31:0] RAM_Addr
);

// CONTROL
logic CONTROL_Branch;
logic [2:0] CONTROL_ALUOp;	// Tipo de operación para ALU CONTROL
logic CONTROL_ALUSrc;
logic CONTROL_RegWrite;
logic [1:0] CONTROL_AuipcLui;
logic CONTROL_J;
logic [1:0] CONTROL_MemtoReg;
//BR
logic [31:0] BR_R_Data1, BR_R_Data2;
//InmGen
logic [31:0] INM_GEN_out;
//ALU
logic ALU_zero;
logic [31:0] ALU_result;
//ALU_CONTROL
logic [3:0] ALU_CONTROL_out;	// !!!!!! MIRAR ANCHO EN ALU_CONTROL.sv !!!!!!
// MUXes
logic [31:0] MUX_2, MUX_3,MUX_4; // MUX_2 -> AuipcLui ; MUX_3 -> ALU_Src ; MUX_4 -> MemtoReg
// PC
logic [31:0] PC_in; // PC está "al final" del CORE -> PC_in es un nodo que entra a PC ; PC_out es salida hacia sumadores
// Sumadores
logic [31:0] MUX_1_A; // Entrada A del MUX_1
assign MUX_1_A = PC_out + 32'd4;
logic [31:0] MUX_1_B; // Entrada B del MUX_1
assign MUX_1_B =	(CONTROL_J==0)
						? PC_out + INM_GEN_out
						: ((BR_R_Data1 + INM_GEN_out) & 32'hFFFF_FFFE); // JALR: pone a 0 el bit 0

CONTROL	CORE_CONTROL	(
	// Inputs
	.CONTROL_Ins(ROM_Ins[6:0]),
	// Outputs
	.CONTROL_Branch (CONTROL_Branch),
	.CONTROL_MemRead (CONTROL_MemRead),
	.CONTROL_MemtoReg (CONTROL_MemtoReg),
	.CONTROL_ALUOp (CONTROL_ALUOp),
	.CONTROL_MemWrite (CONTROL_MemWrite),
	.CONTROL_ALUSrc (CONTROL_ALUSrc),
	.CONTROL_RegWrite (CONTROL_RegWrite),
	.CONTROL_AuipcLui (CONTROL_AuipcLui),
	.CONTROL_J(CONTROL_J)
	);

BR	CORE_BR (
	// Inputs
	.CLK (CLK) , .RSTn (RSTn),
	.BR_R_reg1 (ROM_Ins[19:15]),
	.BR_R_reg2 (ROM_Ins[24:20]),
	.BR_W_reg (ROM_Ins[11:7]),
	.BR_W_Data (MUX_4),		// MUX_4 a su entrada (RAM_R_Data es una entrada del core)
	.BR_RegWrite (CONTROL_RegWrite),
	// Outputs
	.BR_R_Data1 (BR_R_Data1),
	.BR_R_Data2 (BR_R_Data2)
	);
assign RAM_W_Data = BR_R_Data2;
assign MUX_4 = (CONTROL_MemtoReg == 2'b00)? ALU_result : (CONTROL_MemtoReg == 2'b01)? RAM_R_Data : MUX_1_A ;

INM_GEN CORE_INM_GEN (
	// Inputs
	.INM_GEN_Ins (ROM_Ins),
	// Outputs
	.INM_GEN_out (INM_GEN_out)
	);

ALU	CORE_ALU (
	// Inputs
	.ALU_Data1 (MUX_2),
	.ALU_Data2 (MUX_3),
	.ALU_CONTROL_in (ALU_CONTROL_out),
	// Outputs
	.ALU_zero (ALU_zero),
	.ALU_result (ALU_result)
	);
assign MUX_2 = (CONTROL_AuipcLui == 2'b10)? BR_R_Data1 : (CONTROL_AuipcLui == 2'b01)? 32'd0 : PC_out ;
assign MUX_3 = (CONTROL_ALUSrc == 1'b0)? BR_R_Data2 : INM_GEN_out ;
assign RAM_Addr = ALU_result;

ALU_CONTROL CORE_ALU_CONTROL (
	// Inputs
	.ALU_CONTROL_Ins ( {ROM_Ins[30],ROM_Ins[14:12]} ),
	.ALU_CONTROL_ALUOp (CONTROL_ALUOp),
	// Outputs
	.ALU_CONTROL_out (ALU_CONTROL_out)
	);

PC CORE_PC(
	// Inputs
	.CLK(CLK), .RSTn(RSTn),
	.PC_in(PC_in),
	// Outputs
	.PC_out(PC_out)
        );
assign PC_in = ( (CONTROL_Branch && ALU_zero) == 0)? MUX_1_A : MUX_1_B;

endmodule
