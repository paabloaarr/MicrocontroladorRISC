//REVISA LA LINEA DONDE SE INSTANCIA CONTROL, EL RESTO DEBERIA ESTAR BIEN

module CORE_PIPELINED (
input logic CLK,
input logic RSTn,
input logic [31:0] ROM_Ins,
input logic [31:0] RAM_R_Data,

output logic [31:0] PC_out,
output logic CONTROL_MemRead,
output logic CONTROL_MemWrite, 
output logic [31:0] RAM_W_Data,
output logic [31:0] RAM_Addr
);

// Señales primera etapa 
logic [31:0] PC_add4; 
logic [31:0] PC_in;
logic [31:0] IF_PC_out;
logic PCSrc; 
logic [31:0] ID_PC_out;
logic [31:0] ID_Ins;

//Señales segunda etapa
logic [31:0] ID_BR_R_Data1;
logic [31:0] ID_BR_R_Data2;
logic [31:0] ID_INM_GEN_out;

logic ID_RegWrite;
logic [1:0] ID_MemtoReg;
logic ID_Branch;
logic ID_MemRead;
logic ID_MemWrite;
logic ID_ALUSrc;
logic [2:0] ID_ALUOp;

logic EX_RegWrite;
logic [1:0] EX_MemtoReg;
logic EX_Branch;
logic EX_MemRead;
logic EX_MemWrite;
logic EX_ALUSrc;
logic [2:0] EX_ALUOp;

logic [31:0] EX_PC_out;
logic [31:0] EX_BR_R_Data1;
logic [31:0] EX_BR_R_Data2;
logic [31:0] EX_INM_GEN_out;
logic [3:0] EX_ALU_CONTROL_in; //4 bits - {Ins[30], Ins[14:12]}
logic [4:0] EX_Ins; //5 bits - Ins[11:7]

//Señales tercera etapa
logic [31:0] EX_PC_SUM;
logic [31:0] ALU_Data2;
logic [3:0] ALU_CONTROL_out;
logic EX_ALU_zero;
logic [31:0] EX_ALU_result;

logic MEM_RegWrite;
logic [1:0] MEM_MemtoReg;
logic MEM_Branch;
logic MEM_MemRead;
logic MEM_MemWrite;
logic [31:0] MEM_PC_SUM;
logic MEM_ALU_zero;
logic [31:0] MEM_ALU_result;
logic [31:0] MEM_BR_R_Data2;
logic [4:0] MEM_Ins; 

//Señales cuarta etapa
logic WB_RegWrite;
logic [1:0] WB_MemtoReg;
logic [31:0] WB_MUX;
logic [31:0] WB_RAM_R_Data;
logic [31:0] WB_ALU_result;
logic [4:0] WB_Ins; 

//Primera etapa 

// PC
PC CORE_PC(
// Inputs
.CLK(CLK), .RSTn(RSTn),
.PC_in(PC_in),
// Outputs
.PC_out(IF_PC_out)
);
assign PC_out = IF_PC_out;
assign PC_add4 = IF_PC_out + 32'd4; //adder
assign PC_in = (PCSrc == 1'b0) ? PC_add4 : MEM_PC_SUM; //MUX

//REGISTRO PRIMERA ETAPA

always_ff @(posedge CLK or negedge RSTn) begin
if (!RSTn) begin
ID_PC_out <= 32'd0;
ID_Ins <= 32'h00000013; //NOP
end else begin
ID_PC_out <= IF_PC_out;
ID_Ins <= ROM_Ins;
end
end

//Segunda etapa

BR CORE_BR (
// Inputs
.CLK (CLK) , .RSTn (RSTn),
.BR_R_reg1 (ID_Ins[19:15]),
.BR_R_reg2 (ID_Ins[24:20]),
.BR_W_reg (WB_Ins),
.BR_W_Data (WB_MUX), 
.BR_RegWrite (WB_RegWrite),
// Outputs
.BR_R_Data1 (ID_BR_R_Data1),
.BR_R_Data2 (ID_BR_R_Data2)
);
// WB_MUX se define en la ultima etapa


INM_GEN CORE_INM_GEN (
// Inputs
.INM_GEN_Ins (ID_Ins),
// Outputs
.INM_GEN_out (ID_INM_GEN_out)
);

CONTROL CORE_CONTROL (
// Inputs
.CONTROL_Ins(ID_Ins[6:0]),
// Outputs
.CONTROL_Branch (ID_Branch),
.CONTROL_MemRead (ID_MemRead),
.CONTROL_MemtoReg (ID_MemtoReg),
.CONTROL_ALUOp (ID_ALUOp),
.CONTROL_MemWrite (ID_MemWrite),
.CONTROL_ALUSrc (ID_ALUSrc),
.CONTROL_RegWrite (ID_RegWrite)
);
//No he instanciado ni J ni AuipcLui ya que no salen en el esquema, no se si son necesarias
//Creo que AuipcLui desaparece con este diseño, pero J habria que implementarlo de alguna manera 


//REGISTRO SEGUNDA ETAPA

always_ff @(posedge CLK or negedge RSTn) begin
if (!RSTn) begin
// Control
EX_RegWrite <= 1'b0;
EX_MemtoReg <= 2'b00;
EX_Branch <= 1'b0;
EX_MemRead <= 1'b0;
EX_MemWrite <= 1'b0;
EX_ALUSrc <= 1'b0;
EX_ALUOp <= 3'b000;
// Datos
EX_PC_out <= 32'd0;
EX_BR_R_Data1 <= 32'd0;
EX_BR_R_Data2 <= 32'd0;
EX_INM_GEN_out <= 32'd0;
EX_ALU_CONTROL_in <= 4'd0;
EX_Ins <= 5'd0;
end else begin
// Control
EX_RegWrite <= ID_RegWrite;
EX_MemtoReg <= ID_MemtoReg;
EX_Branch <= ID_Branch;
EX_MemRead <= ID_MemRead;
EX_MemWrite <= ID_MemWrite;
EX_ALUSrc <= ID_ALUSrc;
EX_ALUOp <= ID_ALUOp;
// Datos
EX_PC_out <= ID_PC_out;
EX_BR_R_Data1 <= ID_BR_R_Data1;
EX_BR_R_Data2 <= ID_BR_R_Data2;
EX_INM_GEN_out<= ID_INM_GEN_out;
EX_ALU_CONTROL_in <= {ID_Ins[30], ID_Ins[14:12]};
EX_Ins <= ID_Ins[11:7];
end
end

//Tercera etapa

assign EX_PC_SUM = EX_PC_out + EX_INM_GEN_out; //adder
assign ALU_Data2 = (EX_ALUSrc == 1'b0) ? EX_BR_R_Data2 : EX_INM_GEN_out; //MUX

ALU CORE_ALU (
// Inputs
.ALU_Data1 (EX_BR_R_Data1),
.ALU_Data2 (ALU_Data2),
.ALU_CONTROL_in (ALU_CONTROL_out),
// Outputs
.ALU_zero (EX_ALU_zero),
.ALU_result (EX_ALU_result)
);

ALU_CONTROL CORE_ALU_CONTROL (
// Inputs
.ALU_CONTROL_Ins (EX_ALU_CONTROL_in),
.ALU_CONTROL_ALUOp (EX_ALUOp),
// Outputs
.ALU_CONTROL_out (ALU_CONTROL_out)
);


//REGISTRO TERCERA ETAPA

always_ff @(posedge CLK or negedge RSTn) begin
if (!RSTn) begin
MEM_RegWrite <= 1'b0;
MEM_MemtoReg <= 2'b00;
MEM_Branch <= 1'b0;
MEM_MemRead <= 1'b0;
MEM_MemWrite <= 1'b0;
MEM_PC_SUM <= 32'd0;
MEM_ALU_zero <= 1'b0;
MEM_ALU_result <= 32'd0;
MEM_BR_R_Data2 <= 32'd0;
MEM_Ins <= 5'd0;
end else begin
MEM_RegWrite <= EX_RegWrite;
MEM_MemtoReg <= EX_MemtoReg;
MEM_Branch <= EX_Branch;
MEM_MemRead <= EX_MemRead;
MEM_MemWrite <= EX_MemWrite;
MEM_PC_SUM <= EX_PC_SUM;
MEM_ALU_zero <= EX_ALU_zero;
MEM_ALU_result <= EX_ALU_result;
MEM_BR_R_Data2 <= EX_BR_R_Data2;
MEM_Ins <= EX_Ins;
end
end

//Cuarta etapa
assign CONTROL_MemRead = MEM_MemRead;
assign CONTROL_MemWrite = MEM_MemWrite;
assign RAM_W_Data = MEM_BR_R_Data2;
assign RAM_Addr = MEM_ALU_result;

assign PCSrc = MEM_Branch && MEM_ALU_zero; //AND
assign WB_MUX = (WB_MemtoReg == 2'b00) ? WB_ALU_result : WB_RAM_R_Data; //MUX

always_ff @(posedge CLK or negedge RSTn) begin
if (!RSTn) begin
WB_RegWrite <= 1'b0;
WB_MemtoReg <= 2'b00;
WB_RAM_R_Data <= 32'd0;
WB_ALU_result <= 32'd0;
WB_Ins <= 5'd0;
end else begin
WB_RegWrite <= MEM_RegWrite;
WB_MemtoReg <= MEM_MemtoReg;
WB_RAM_R_Data <= RAM_R_Data;
WB_ALU_result <= MEM_ALU_result;
WB_Ins <= MEM_Ins;
end
end

endmodule 