// =====================================================================================
// HAZARD_UNIT: unidad de detección de riesgos (Fase 3.2)
//   Stall -> un lw seguido de una instrucción que usa su dato: detener 1 ciclo
//   Flush -> un salto tomado: eliminar las 3 instrucciones que entraron detrás
// Esta unidad solo DECIDE: la parada y el vaciado los hacen los registros del core.
// =====================================================================================
module HAZARD_UNIT (
	input  logic [31:0] ID_Ins,      // instrucción que está en ID (la que podría necesitar el dato)
	input  logic        EX_MemRead,  // 1 si la instrucción que está en EX es un lw (la única con MemRead = 1)
	input  logic [4:0]  EX_rd,       // registro que va a cargar ese lw
	input  logic        MEM_PCSrc,   // 1 si el salto que está en MEM se toma (Branch & Zero)

	output logic        Stall,       // 1 = detener: PC e IF/ID quietos y burbuja en ID/EX
	output logic        Flush        // 1 = vaciar: NOP en IF/ID y burbujas en ID/EX y EX/MEM
);

logic [6:0] opcode;                  // opcode de la instrucción en ID (dice qué tipo de instrucción es)
logic [4:0] rs1, rs2;                // registros fuente de la instrucción en ID
logic       usa_rs1, usa_rs2;        // 1 si esa instrucción lee de verdad rs1 / rs2

assign opcode = ID_Ins[6:0];         // el opcode siempre ocupa los bits 6:0
assign rs1    = ID_Ins[19:15];       // rs1 siempre ocupa los bits 19:15 (aunque en algunas instrucciones son inmediato)
assign rs2    = ID_Ins[24:20];       // rs2 siempre ocupa los bits 24:20 (aunque en algunas instrucciones son inmediato)

// Según el tipo de instrucción, decide si los bits de rs1 y rs2 son registros de verdad.
// Así se evita detener el pipeline por una coincidencia con bits que en realidad son inmediato.
always_comb begin                    // lógica combinacional: se recalcula en cuanto cambia el opcode
	case (opcode)                    // mira qué tipo de instrucción hay en ID
		7'b0110011: begin usa_rs1 = 1'b1; usa_rs2 = 1'b1; end   // tipo R (add, sub...): lee rs1 y rs2
		7'b0100011: begin usa_rs1 = 1'b1; usa_rs2 = 1'b1; end   // sw: rs1 = base de la dirección, rs2 = dato a guardar
		7'b1100011: begin usa_rs1 = 1'b1; usa_rs2 = 1'b1; end   // branch (beq, blt...): compara rs1 con rs2
		7'b0010011: begin usa_rs1 = 1'b1; usa_rs2 = 1'b0; end   // tipo I aritmético (addi...): solo rs1, los bits de rs2 son inmediato
		7'b0000011: begin usa_rs1 = 1'b1; usa_rs2 = 1'b0; end   // lw: solo rs1 (base de la dirección)
		7'b1100111: begin usa_rs1 = 1'b1; usa_rs2 = 1'b0; end   // jalr: solo rs1 (dirección de destino)
		default:    begin usa_rs1 = 1'b0; usa_rs2 = 1'b0; end   // lui, auipc, jal: no leen ningún registro
	endcase                          // el default da siempre un valor a usa_rs1/usa_rs2: no se crea ningún latch
end

// Detener si se cumplen las tres condiciones a la vez:
//   1) en EX hay un lw                          -> EX_MemRead
//   2) ese lw escribe un registro de verdad     -> EX_rd != 0 (x0 siempre vale 0, no hay nada que esperar)
//   3) la instrucción en ID lee ese registro    -> como rs1 (si lo usa) o como rs2 (si lo usa)
// En el ciclo siguiente la burbuja ocupa EX con MemRead = 0, así que Stall vuelve a 0 solo:
// la parada dura exactamente 1 ciclo.
assign Stall = EX_MemRead && (EX_rd != 5'd0) && ((usa_rs1 && EX_rd == rs1) || (usa_rs2 && EX_rd == rs2));

// Vaciar si el salto que está en MEM se toma: las 3 instrucciones que entraron detrás
// (en IF, ID y EX) son del camino equivocado. Si el salto no se toma, eran las correctas.
assign Flush = MEM_PCSrc;

endmodule                            