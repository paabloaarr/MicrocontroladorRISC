// ============================================================================
// Archivo: tb_singlecycle_avanzado.sv
// Banco de pruebas avanzado del microcontrolador TinuC SingleCycle.
// ----------------------------------------------------------------------------
// Generamos instrucciones segun las especificaciones de RISC-V.
// El modelo de referencia debe ser independiente del diseño del CORE
// para evitar reproducir sus posibles errores.
// ============================================================================

`timescale 1ns/10ps


// ============================================================================
// 1. CLASS RCSG
// ============================================================================

class rcsg;

	// ------------------------------------------------------------------------
	// VARIABLES ALEATORIAS
	// ------------------------------------------------------------------------
	rand logic [31:0] inst;

	// ------------------------------------------------------------------------
	// CONSTRAINTS POR OPCODE
	// ------------------------------------------------------------------------
	// Formato R: ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND

	constraint tipo_r {
		inst[31] == 0; // funct7
		if (inst[14:12] != 3'b000 && inst[14:12] != 3'b101) inst[30] == 0; // funct7
		inst[29:25] == 5'b0; // funct7
		inst[6:0] == 7'b0110011; // opcode
	}

	// Formato I: ADDI, SLLI, SLTI, SLTIU, XORI, SRLI, SRAI, ORI, ANDI

	constraint tipo_i_alu {
		if (inst[14:12] == 3'b001 || inst[14:12] == 3'b101) inst[31] == 0; // funct7
		if (inst[14:12] == 3'b001) inst[30] == 0; // funct7
		if (inst[14:12] == 3'b001 || inst[14:12] == 3'b101) inst[29:25] == 5'b0; // funct7
		inst[6:0] == 7'b0010011; // opcode
	}

	// Formato I: LW

	constraint tipo_i_load {
		inst[14:12] == 3'b010; // funct3
		inst[6:0] == 7'b0000011; // opcode
	}

	// Formato I: JALR

	constraint tipo_i_jalr {
		inst[14:12] == 3'b000; // funct3
		inst[6:0] == 7'b1100111; // opcode
	}

	// Formato S: SW

	constraint tipo_s {
		inst[14:12] == 3'b010; // funct3
		inst[6:0] == 7'b0100011; // opcode
	}

	// Formato B: BEQ, BNE, BLT, BGE, BLTU, BGEU

	constraint tipo_b {
		inst[14:12] != 3'b010; // funct3
		inst[14:12] != 3'b011; // funct3
		inst[6:0] == 7'b1100011; // opcode
	}

	// Formato U: LUI

	constraint tipo_u_lui {
		inst[6:0] == 7'b0110111; // opcode
	}

	// Formato U: AUIPC

	constraint tipo_u_auipc {
		inst[6:0] == 7'b0010111; // opcode
	}

	// Formato J: JAL

	constraint tipo_j {
		inst[6:0] == 7'b1101111; // opcode
	}

endclass


// ============================================================================
// 2. CLASS SCOREBOARD
// ============================================================================

class scoreboard;

	// ------------------------------------------------------------------------
	// ESTADO DE REFERENCIA DEL MICROCONTROLADOR
	// ------------------------------------------------------------------------
	logic [31:0][31:0] registros_ref;
	logic [31:0] pc_ref;
	logic [31:0] memoria_ref [0:1023];

	// ------------------------------------------------------------------------
	// GOLDEN MODEL
	// ------------------------------------------------------------------------
	task golden_model(input logic [31:0] inst);

		// Campos de la instruccion
		logic [6:0] opcode;
		logic [2:0] funct3;
		logic [4:0] rd, rs1, rs2;

		// Operandos
		logic [31:0] rs1_val, rs2_val;
		logic [31:0] imm_i, imm_s, imm_b, imm_u, imm_j;
		logic [4:0] shamt;

		// Direccion de memoria y siguiente PC
		logic [31:0] direccion;
		logic [31:0] pc_sig;

		// Extraccion de campos
		opcode = inst[6:0];
		funct3 = inst[14:12];
		rd = inst[11:7];
		rs1 = inst[19:15];
		rs2 = inst[24:20];

		// Lectura de registros
		rs1_val = registros_ref[rs1];
		rs2_val = registros_ref[rs2];

		// Obtencion de inmediatos
		imm_i = {{20{inst[31]}}, inst[31:20]};
		imm_s = {{20{inst[31]}}, inst[31:25], inst[11:7]};
		imm_b = {{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
		imm_u = {inst[31:12], 12'b0};
		imm_j = {{11{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};

		shamt = inst[24:20];

		// Siguiente PC por defecto
		pc_sig = pc_ref + 4;

		case (opcode)

			// Formato R
			7'b0110011: begin
				case (funct3)
					3'b000: registros_ref[rd] = inst[30] ? rs1_val - rs2_val : rs1_val + rs2_val; // SUB / ADD
					3'b001: registros_ref[rd] = rs1_val << rs2_val[4:0]; // SLL
					3'b010: registros_ref[rd] = ($signed(rs1_val) < $signed(rs2_val)); // SLT
					3'b011: registros_ref[rd] = (rs1_val < rs2_val); // SLTU
					3'b100: registros_ref[rd] = rs1_val ^ rs2_val; // XOR
					3'b101: begin
						if (inst[30])
							registros_ref[rd] = $signed(rs1_val) >>> rs2_val[4:0]; // SRA
						else
							registros_ref[rd] = rs1_val >> rs2_val[4:0]; // SRL
					end
					3'b110: registros_ref[rd] = rs1_val | rs2_val; // OR
					3'b111: registros_ref[rd] = rs1_val & rs2_val; // AND
				endcase
			end

			// Formato I: operaciones ALU
			7'b0010011: begin
				case (funct3)
					3'b000: registros_ref[rd] = rs1_val + imm_i; // ADDI
					3'b001: registros_ref[rd] = rs1_val << shamt; // SLLI
					3'b010: registros_ref[rd] = ($signed(rs1_val) < $signed(imm_i)); // SLTI
					3'b011: registros_ref[rd] = (rs1_val < imm_i); // SLTIU
					3'b100: registros_ref[rd] = rs1_val ^ imm_i; // XORI
					3'b101: begin
						if (inst[30])
							registros_ref[rd] = $signed(rs1_val) >>> shamt; // SRAI
						else
							registros_ref[rd] = rs1_val >> shamt; // SRLI
					end
					3'b110: registros_ref[rd] = rs1_val | imm_i; // ORI
					3'b111: registros_ref[rd] = rs1_val & imm_i; // ANDI
				endcase
			end

			// Formato I
			7'b0000011: begin // LW
				direccion = rs1_val + imm_i;
				registros_ref[rd] = memoria_ref[direccion[11:2]];
			end

			// Formato I
			7'b1100111: begin // JALR
				registros_ref[rd] = pc_ref + 4;
				pc_sig = (rs1_val + imm_i) & 32'hFFFF_FFFE;
			end

			// Formato S
			7'b0100011: begin // SW
				direccion = rs1_val + imm_s;
				memoria_ref[direccion[11:2]] = rs2_val;
			end

			// Formato B
			7'b1100011: begin
				case (funct3)
					3'b000: if (rs1_val == rs2_val) pc_sig = pc_ref + imm_b; // BEQ
					3'b001: if (rs1_val != rs2_val) pc_sig = pc_ref + imm_b; // BNE
					3'b100: if ($signed(rs1_val) < $signed(rs2_val)) pc_sig = pc_ref + imm_b; // BLT
					3'b101: if ($signed(rs1_val) >= $signed(rs2_val)) pc_sig = pc_ref + imm_b; // BGE
					3'b110: if (rs1_val < rs2_val) pc_sig = pc_ref + imm_b; // BLTU
					3'b111: if (rs1_val >= rs2_val) pc_sig = pc_ref + imm_b; // BGEU
					default: $fatal(1, "funct3 no valido");
				endcase
			end

			// Formato U
			7'b0110111: registros_ref[rd] = imm_u; // LUI

			// Formato U
			7'b0010111: registros_ref[rd] = pc_ref + imm_u; // AUIPC

			// Formato J
			7'b1101111: begin // JAL
				registros_ref[rd] = pc_ref + 4;
				pc_sig = pc_ref + imm_j;
			end

			default: $fatal(1, "Opcode no valido");

		endcase

		// Actualizacion final del estado
		registros_ref[0] = '0;
		pc_ref = pc_sig;

	endtask

	// ------------------------------------------------------------------------
	// CONTADOR DE OPERACIONES Y REGISTRO DE ERRORES
	// ------------------------------------------------------------------------
	int operaciones = 0;
	string errores[$];

	// ------------------------------------------------------------------------
	// TASK RESET
	// ------------------------------------------------------------------------
	task reset();
		registros_ref = '0;
		pc_ref = '0;
		memoria_ref = '{default: 'x}; // inicializa todos los elementos del array a valores desconocidos
	endtask

	// ------------------------------------------------------------------------
	// TASK COMPROBAR
	// ------------------------------------------------------------------------
	task comprobar(
		input logic [31:0] inst,
		input logic [31:0] PC_out,
		input logic [31:0][31:0] registros,
		input logic [31:0] memoria [0:1023]
	);
		string error_inst;

		// Actualizacion del estado de referencia
		golden_model(inst);
		operaciones++;
		error_inst = "";

		// Comprobacion del PC
		if (PC_out !== pc_ref)
			error_inst = {error_inst, $sformatf(
				"\nPC: obtenido=%h esperado=%h", PC_out, pc_ref)};

		// Comprobacion del banco de registros
		foreach (registros_ref[i]) begin
			if (registros[i] !== registros_ref[i])
				error_inst = {error_inst, $sformatf(
					"\nx%0d: obtenido=%h esperado=%h",
					i, registros[i], registros_ref[i])};
		end

		// Comprobacion de la memoria RAM
		foreach (memoria_ref[i]) begin
			if (memoria[i] !== memoria_ref[i])
				error_inst = {error_inst, $sformatf(
					"\nRAM[%0d]: obtenido=%h esperado=%h",
					i, memoria[i], memoria_ref[i])};
		end

		// Registro de errores
		assert (error_inst == "")
		else begin
			errores.push_back($sformatf(
				"[%0t] Operacion %0d, instruccion=%h%s",
				$time, operaciones, inst, error_inst));
			$error("%s", errores[errores.size()-1]);
		end
	endtask

	// ------------------------------------------------------------------------
	// TASK RESUMEN
	// ------------------------------------------------------------------------
	task resumen();
		$display("\n----- RESUMEN TINUC -----");
		$display("Comprobadas: %0d | Correctas: %0d | Fallidas: %0d",
				 operaciones, operaciones - errores.size(), errores.size());

		if (errores.size() == 0)
			$display("Todas las instrucciones comprobadas son correctas");
		else
			foreach (errores[i])
				$display("Fallo %0d: %s", i+1, errores[i]);

		$display("----- FIN RESUMEN -----\n");
	endtask

endclass


// ============================================================================
// 3. INTERFACE
// ============================================================================

interface tinuc_if (input logic CLK);

	// ------------------------------------------------------------------------
	// DECLARACION DE SEÑALES
	// ------------------------------------------------------------------------
	// Entradas del CORE
	logic RSTn;
	logic [31:0] ROM_Ins;
	logic [31:0] RAM_R_Data;

	// Salidas del CORE
	logic [31:0] PC_out;
	logic CONTROL_MemRead;
	logic CONTROL_MemWrite;
	logic [31:0] RAM_Addr;
	logic [31:0] RAM_W_Data;

	// Señales internas del CORE y la RAM
	logic [31:0][31:0] registros;
	logic [31:0] memoria [0:1023];

	// ------------------------------------------------------------------------
	// CLOCKING BLOCK
	// ------------------------------------------------------------------------
	clocking cb @(negedge CLK);
		default input #1step output #1ns;
		input PC_out, CONTROL_MemRead, CONTROL_MemWrite, RAM_Addr, RAM_R_Data, RAM_W_Data, registros, memoria;
		output ROM_Ins;
	endclocking

	// ------------------------------------------------------------------------
	// MODPORTS
	// ------------------------------------------------------------------------
	modport dut (
		input CLK, RSTn, ROM_Ins,
		output PC_out, CONTROL_MemRead, CONTROL_MemWrite, RAM_Addr, RAM_R_Data, RAM_W_Data, registros, memoria
	);

	modport tb (
		clocking cb,
		output RSTn
	);

endinterface


// ============================================================================
// 4. PROGRAM
// ============================================================================


program test (tinuc_if.tb intf);

	// ------------------------------------------------------------------------
	// DECLARACION E INSTANCIACION DE OBJETOS
	// ------------------------------------------------------------------------
	rcsg req;
	scoreboard scb;

	// ------------------------------------------------------------------------
	// TIPOS DE INSTRUCCIONES
	// ------------------------------------------------------------------------
	typedef enum logic [3:0] {
		R,
		I_ALU,
		I_LOAD,
		I_JALR,
		S,
		B,
		U_LUI,
		U_AUIPC,
		J
	} tipo_inst;

	// ------------------------------------------------------------------------
	// DECLARACION DE COVERGROUPS
	// ------------------------------------------------------------------------
	covergroup inst_cases;

		option.at_least = 100;

		// Formato R  -----------------------------------
		cv_r: coverpoint {req.inst[30], req.inst[14:12]}
			iff (intf.RSTn && req.inst[6:0] == 7'b0110011) {

			bins add    = {4'b0000};
			bins sub    = {4'b1000};
			bins sll    = {4'b0001};
			bins slt    = {4'b0010};
			bins sltu   = {4'b0011};
			bins xor_op = {4'b0100};
			bins srl    = {4'b0101};
			bins sra    = {4'b1101};
			bins or_op  = {4'b0110};
			bins and_op = {4'b0111};
		}

		// Formato I: operaciones ALU
		cv_i_alu: coverpoint req.inst[14:12]
			iff (intf.RSTn &&
				 req.inst[6:0] == 7'b0010011 &&
				 req.inst[14:12] != 3'b001 &&
				 req.inst[14:12] != 3'b101) {

			bins addi  = {3'b000};
			bins slti  = {3'b010};
			bins sltiu = {3'b011};
			bins xori  = {3'b100};
			bins ori   = {3'b110};
			bins andi  = {3'b111};
		}

		// Formato I: desplazamientos
		cv_i_shift: coverpoint {req.inst[30], req.inst[14:12]}
			iff (intf.RSTn &&
				 req.inst[6:0] == 7'b0010011 &&
				 (req.inst[14:12] == 3'b001 ||
				  req.inst[14:12] == 3'b101)) {

			bins slli = {4'b0001};
			bins srli = {4'b0101};
			bins srai = {4'b1101};
		}

		// Formato B  -----------------------------------
		cv_b: coverpoint req.inst[14:12]
			iff (intf.RSTn && req.inst[6:0] == 7'b1100011) {

			bins beq  = {3'b000};
			bins bne  = {3'b001};
			bins blt  = {3'b100};
			bins bge  = {3'b101};
			bins bltu = {3'b110};
			bins bgeu = {3'b111};
		}

		// Instrucciones con opcode exclusivo  ----------
		cv_opcode: coverpoint req.inst[6:0]
			iff (intf.RSTn) {

			bins lw    = {7'b0000011};
			bins sw    = {7'b0100011};
			bins jalr  = {7'b1100111};
			bins lui   = {7'b0110111};
			bins auipc = {7'b0010111};
			bins jal   = {7'b1101111};
		}

	endgroup

	// ------------------------------------------------------------------------
	// INSTANCIACION DE COVERGROUPS
	// ------------------------------------------------------------------------
	inst_cases cvg;

	// ------------------------------------------------------------------------
	// TASK RESET
	// ------------------------------------------------------------------------
	task reset();

		intf.RSTn <= 0;
		scb.reset();

		repeat (2) @(intf.cb);

		intf.RSTn <= 1;

	endtask

	// ------------------------------------------------------------------------
	// TASK SELECCIONAR TIPO DE INSTRUCCION
	// ------------------------------------------------------------------------
	task set_tipo_inst(input tipo_inst value);

		req.tipo_r.constraint_mode(0);
		req.tipo_i_alu.constraint_mode(0);
		req.tipo_i_load.constraint_mode(0);
		req.tipo_i_jalr.constraint_mode(0);
		req.tipo_s.constraint_mode(0);
		req.tipo_b.constraint_mode(0);
		req.tipo_u_lui.constraint_mode(0);
		req.tipo_u_auipc.constraint_mode(0);
		req.tipo_j.constraint_mode(0);

		case (value)
			R:       req.tipo_r.constraint_mode(1);
			I_ALU:   req.tipo_i_alu.constraint_mode(1);
			I_LOAD:  req.tipo_i_load.constraint_mode(1);
			I_JALR:  req.tipo_i_jalr.constraint_mode(1);
			S:       req.tipo_s.constraint_mode(1);
			B:       req.tipo_b.constraint_mode(1);
			U_LUI:   req.tipo_u_lui.constraint_mode(1);
			U_AUIPC: req.tipo_u_auipc.constraint_mode(1);
			J:       req.tipo_j.constraint_mode(1);
			default: $fatal(1, "Tipo de instruccion no valido");
		endcase

	endtask

	// ------------------------------------------------------------------------
	// TASK EJECUTAR INSTRUCCION
	// ------------------------------------------------------------------------
	task ejecutar_instruccion(input logic [31:0] inst);

		intf.cb.ROM_Ins <= inst;

		@(intf.cb);

		scb.comprobar(inst, intf.cb.PC_out,
					  intf.cb.registros, intf.cb.memoria);

	endtask

	// ------------------------------------------------------------------------
	// TASK GENERAR Y EJECUTAR INSTRUCCION ALEATORIA
	// ------------------------------------------------------------------------
	task ejecutar_aleatoria();

		if (!req.randomize())
			$fatal(1, "Error de randomizacion");

		ejecutar_instruccion(req.inst);

		cvg.sample();

	endtask

	// ------------------------------------------------------------------------
	// TASK PRUEBAS
	// ------------------------------------------------------------------------
	task pruebas();

		int iteraciones;
		const int MAX_ITERACIONES = 100000;

		// Formato R  -----------------------------------
		set_tipo_inst(R);
		iteraciones = 0;

		while (cvg.cv_r.get_coverage() < 100) begin

			if (iteraciones >= MAX_ITERACIONES)
				$fatal(1, "Cobertura R incompleta");

			ejecutar_aleatoria();
			iteraciones++;

		end

		// Formato I: operaciones ALU y desplazamientos  ---
		set_tipo_inst(I_ALU);
		iteraciones = 0;

		while (cvg.cv_i_alu.get_coverage() < 100 ||
				cvg.cv_i_shift.get_coverage() < 100) begin

			if (iteraciones >= MAX_ITERACIONES)
				$fatal(1, "Cobertura I ALU incompleta");

			ejecutar_aleatoria();
			iteraciones++;

		end

		// Formato B  -----------------------------------
		set_tipo_inst(B);
		iteraciones = 0;

		while (cvg.cv_b.get_coverage() < 100) begin

			if (iteraciones >= MAX_ITERACIONES)
				$fatal(1, "Cobertura B incompleta");

			ejecutar_aleatoria();
			iteraciones++;

		end

		// Instrucciones con opcode exclusivo  ----------
		repeat (100) begin

			set_tipo_inst(I_LOAD);
			ejecutar_aleatoria();

			set_tipo_inst(I_JALR);
			ejecutar_aleatoria();

			set_tipo_inst(S);
			ejecutar_aleatoria();

			set_tipo_inst(U_LUI);
			ejecutar_aleatoria();

			set_tipo_inst(U_AUIPC);
			ejecutar_aleatoria();

			set_tipo_inst(J);
			ejecutar_aleatoria();

		end

		// Comprobacion final de cobertura  -------------
		if (cvg.get_coverage() < 100)
			$error("Cobertura de instrucciones incompleta");

		$display("Cobertura de instrucciones: %0.2f%%",
				 cvg.get_coverage());

	endtask

	// ------------------------------------------------------------------------
	// INITIAL: SECUENCIA PRINCIPAL DE VERIFICACION
	// ------------------------------------------------------------------------
	initial begin

		req = new();
		scb = new();
		cvg = new();

		reset();
		pruebas();
		scb.resumen();

		$stop;

	end

endprogram


// ============================================================================
// 5. ADAPTER
// ============================================================================

module adapter (tinuc_if.dut intf);

	// ------------------------------------------------------------------------
	// CONEXION DE LA INTERFACE CON EL CORE
	// ------------------------------------------------------------------------
	CORE core_dut (
		.CLK(intf.CLK),
		.RSTn(intf.RSTn),
		.PC_out(intf.PC_out),
		.ROM_Ins(intf.ROM_Ins),
		.CONTROL_MemRead(intf.CONTROL_MemRead),
		.CONTROL_MemWrite(intf.CONTROL_MemWrite),
		.RAM_Addr(intf.RAM_Addr),
		.RAM_R_Data(intf.RAM_R_Data),
		.RAM_W_Data(intf.RAM_W_Data)
	);

	// ------------------------------------------------------------------------
	// CONEXION O MODELO DE MEMORIA DE DATOS
	// ------------------------------------------------------------------------
	RAM ram_dut (
		.CLK(intf.CLK),
		.RSTn(intf.RSTn),
		.RAM_memRead(intf.CONTROL_MemRead),
		.RAM_memWrite(intf.CONTROL_MemWrite),
		.RAM_Addr(intf.RAM_Addr[11:2]),
		.RAM_R_Data(intf.RAM_R_Data),
		.RAM_W_Data(intf.RAM_W_Data)
	);

	// ------------------------------------------------------------------------
	// ACCESO A SEÑALES INTERNAS DEL CORE Y LA RAM
	// ------------------------------------------------------------------------
	assign intf.registros = core_dut.CORE_BR.registro;
	assign intf.memoria = ram_dut.memoria;

endmodule


// ============================================================================
// 6. MODULE TOP
// ============================================================================

module tb_singlecycle_avanzado;

	// ------------------------------------------------------------------------
	// PARAMETROS Y SEÑALES
	// ------------------------------------------------------------------------
	localparam CLK_PERIOD = 20;
	logic CLK = 0;

	// ------------------------------------------------------------------------
	// INSTANCIA DE LA INTERFACE
	// ------------------------------------------------------------------------
	tinuc_if intf (.CLK(CLK));

	// ------------------------------------------------------------------------
	// INSTANCIA DEL ADAPTER
	// ------------------------------------------------------------------------
	adapter dut (intf.dut);

	// ------------------------------------------------------------------------
	// INSTANCIA DEL PROGRAM
	// ------------------------------------------------------------------------
	test test_inst (intf.tb);

	// ------------------------------------------------------------------------
	// GENERACION DE RELOJ
	// ------------------------------------------------------------------------
	always #(CLK_PERIOD/2) CLK = ~CLK;

	// ------------------------------------------------------------------------
	// ASERCIONES CONCURRENTES
	// ------------------------------------------------------------------------
endmodule
