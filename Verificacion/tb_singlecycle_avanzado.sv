// ============================================================================
// Archivo: tb_singlecycle_avanzado.sv
// Banco de pruebas avanzado del microcontrolador TinuC SingleCycle.
// ----------------------------------------------------------------------------
// Generamos instrucciones segun las especificaciones de RISC-V.
// El modelo de referencia debe ser independiente del diseno del CORE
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
	logic salto_tomado;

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
		logic [31:0] operando2;

		// Direccion de memoria y siguiente PC
		logic [31:0] direccion;
		logic [31:0] pc_sig;

		// Extraccion de campos
		opcode = inst[6:0];
		funct3 = inst[14:12];
		rd = inst[11:7];
		rs1 = inst[19:15];
		rs2 = inst[24:20];

		// Leer ambos operandos antes de escribir rd, por si coinciden.
		rs1_val = registros_ref[rs1];
		rs2_val = registros_ref[rs2];

		// Obtencion de inmediatos
		imm_i = {{20{inst[31]}}, inst[31:20]};
		imm_s = {{20{inst[31]}}, inst[31:25], inst[11:7]};
		imm_b = {{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
		imm_u = {inst[31:12], 12'b0};
		imm_j = {{11{inst[31]}}, inst[31], inst[19:12], inst[20], inst[30:21], 1'b0};


		// Siguiente PC por defecto
		pc_sig = pc_ref + 4;
		salto_tomado = 0;

		case (opcode)

			// Formatos R e I: operaciones ALU comunes
			7'b0110011, 7'b0010011: begin
				operando2 = (opcode == 7'b0110011) ? rs2_val : imm_i;
				case (funct3)
					3'b000: registros_ref[rd] = (opcode == 7'b0110011 && inst[30]) ? rs1_val - operando2 : rs1_val + operando2; // SUB / ADD
					3'b001: registros_ref[rd] = rs1_val << operando2[4:0]; // SLL
					3'b010: registros_ref[rd] = ($signed(rs1_val) < $signed(operando2)); // SLT
					3'b011: registros_ref[rd] = (rs1_val < operando2); // SLTU
					3'b100: registros_ref[rd] = rs1_val ^ operando2; // XOR
					3'b101: begin
						if (inst[30])
							registros_ref[rd] = $signed(rs1_val) >>> operando2[4:0]; // SRA
						else
							registros_ref[rd] = rs1_val >> operando2[4:0]; // SRL
					end
					3'b110: registros_ref[rd] = rs1_val | operando2; // OR
					3'b111: registros_ref[rd] = rs1_val & operando2; // AND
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
					3'b000: salto_tomado = (rs1_val == rs2_val); // BEQ
					3'b001: salto_tomado = (rs1_val != rs2_val); // BNE
					3'b100: salto_tomado = ($signed(rs1_val) < $signed(rs2_val)); // BLT
					3'b101: salto_tomado = ($signed(rs1_val) >= $signed(rs2_val)); // BGE
					3'b110: salto_tomado = (rs1_val < rs2_val); // BLTU
					3'b111: salto_tomado = (rs1_val >= rs2_val); // BGEU
					default: $fatal(1, "funct3 no valido");
				endcase

				if (salto_tomado)
					pc_sig = pc_ref + imm_b;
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
		salto_tomado = 0;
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

		// Comparar con !== para detectar diferencias incluso con X o Z.
		// Se comprueba todo el estado para detectar modificaciones inesperadas.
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
	// DECLARACION DE SENALES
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

	// Senales internas del CORE y la RAM
	logic [31:0][31:0] registros;
	logic [31:0] memoria [0:1023];

	// Contador de fallos de las aserciones concurrentes
	int fallos_prop = 0;

	// ------------------------------------------------------------------------
	// CLOCKING BLOCK
	// ------------------------------------------------------------------------
	// Muestreo en bajada para separar el TB de la ejecucion del CORE en subida.
	// Capturar antes del flanco y aplicar la instruccion 1 ns despues.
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
		input fallos_prop,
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
	covergroup inst_cases with function sample(input logic [31:0] inst, input logic salto_tomado,
		input logic [31:0] rs1_val, rs2_val);

		option.per_instance = 1;
		// Cada instruccion requiere 100 muestras; las coberturas auxiliares, una por bin.
		option.at_least = 100;

		// Formato R  -----------------------------------
		cv_r: coverpoint {inst[30], inst[14:12]}
			iff (intf.RSTn && inst[6:0] == 7'b0110011) {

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
		cv_i_alu: coverpoint inst[14:12]
			iff (intf.RSTn &&
				 inst[6:0] == 7'b0010011 &&
				 inst[14:12] != 3'b001 &&
				 inst[14:12] != 3'b101) {

			bins addi  = {3'b000};
			bins slti  = {3'b010};
			bins sltiu = {3'b011};
			bins xori  = {3'b100};
			bins ori   = {3'b110};
			bins andi  = {3'b111};
		}

		// Formato I: desplazamientos
		cv_i_shift: coverpoint {inst[30], inst[14:12]}
			iff (intf.RSTn &&
				 inst[6:0] == 7'b0010011 &&
				 (inst[14:12] == 3'b001 ||
				  inst[14:12] == 3'b101)) {

			bins slli = {4'b0001};
			bins srli = {4'b0101};
			bins srai = {4'b1101};
		}

		// Formato B  -----------------------------------
		cv_b: coverpoint inst[14:12]
			iff (intf.RSTn && inst[6:0] == 7'b1100011) {

			bins beq  = {3'b000};
			bins bne  = {3'b001};
			bins blt  = {3'b100};
			bins bge  = {3'b101};
			bins bltu = {3'b110};
			bins bgeu = {3'b111};
		}

		// Instrucciones con opcode exclusivo  ----------
		cv_opcode: coverpoint inst[6:0]
			iff (intf.RSTn) {

			bins lw    = {7'b0000011};
			bins sw    = {7'b0100011};
			bins jalr  = {7'b1100111};
			bins lui   = {7'b0110111};
			bins auipc = {7'b0010111};
			bins jal   = {7'b1101111};
		}

		// Cobertura de registros fuente y destino (un bin por registro y rol).

		cv_rs1: coverpoint inst[19:15]
			iff (intf.RSTn && (
				inst[6:0] == 7'b0110011 ||
				inst[6:0] == 7'b0010011 ||
				inst[6:0] == 7'b0000011 ||
				inst[6:0] == 7'b1100111 ||
				inst[6:0] == 7'b0100011 ||
				inst[6:0] == 7'b1100011)) {
			option.at_least = 1;
			bins registros[] = {[0:31]};
		}

		cv_rs2: coverpoint inst[24:20]
			iff (intf.RSTn && (
				inst[6:0] == 7'b0110011 ||
				inst[6:0] == 7'b0100011 ||
				inst[6:0] == 7'b1100011)) {
			option.at_least = 1;
			bins registros[] = {[0:31]};
		}

		cv_rd: coverpoint inst[11:7]
			iff (intf.RSTn && (
				inst[6:0] == 7'b0110011 ||
				inst[6:0] == 7'b0010011 ||
				inst[6:0] == 7'b0000011 ||
				inst[6:0] == 7'b1100111 ||
				inst[6:0] == 7'b0110111 ||
				inst[6:0] == 7'b0010111 ||
				inst[6:0] == 7'b1101111)) {
			option.at_least = 1;
			bins registros[] = {[0:31]};
		}

		// Cobertura de inmediatos: extremos, cero y rangos de ambos signos.

		cv_imm_i: coverpoint $signed(inst[31:20])
			iff (intf.RSTn && (
				(inst[6:0] == 7'b0010011 &&
				inst[14:12] != 3'b001 &&
				inst[14:12] != 3'b101) ||
				inst[6:0] == 7'b0000011 ||
				inst[6:0] == 7'b1100111)) {
			option.at_least = 1;
			bins minimo    = {-2048};
			bins negativos = {[-2047:-1]};
			bins cero      = {0};
			bins positivos = {[1:2046]};
			bins maximo    = {2047};
		}

		cv_imm_s: coverpoint $signed({inst[31:25], inst[11:7]})
			iff (intf.RSTn && inst[6:0] == 7'b0100011) {
			option.at_least = 1;
			bins minimo    = {-2048};
			bins negativos = {[-2047:-1]};
			bins cero      = {0};
			bins positivos = {[1:2046]};
			bins maximo    = {2047};
		}

		cv_imm_b: coverpoint $signed({inst[31], inst[7],
				inst[30:25], inst[11:8], 1'b0})
			iff (intf.RSTn && inst[6:0] == 7'b1100011) {
			option.at_least = 1;
			bins minimo    = {-4096};
			bins negativos = {[-4094:-2]};
			bins cero      = {0};
			bins positivos = {[2:4092]};
			bins maximo    = {4094};
		}

		cv_imm_u: coverpoint $signed(inst[31:12])
			iff (intf.RSTn && (
				inst[6:0] == 7'b0110111 ||
				inst[6:0] == 7'b0010111)) {
			option.at_least = 1;
			bins minimo    = {-524288};
			bins negativos = {[-524287:-1]};
			bins cero      = {0};
			bins positivos = {[1:524286]};
			bins maximo    = {524287};
		}

		cv_imm_j: coverpoint $signed({inst[31], inst[19:12],
				inst[20], inst[30:21], 1'b0})
			iff (intf.RSTn && inst[6:0] == 7'b1101111) {
			option.at_least = 1;
			bins minimo    = {-1048576};
			bins negativos = {[-1048574:-2]};
			bins cero      = {0};
			bins positivos = {[2:1048572]};
			bins maximo    = {1048574};
		}

		cv_shamt: coverpoint inst[24:20]
			iff (intf.RSTn && inst[6:0] == 7'b0010011 &&
				(inst[14:12] == 3'b001 ||
				inst[14:12] == 3'b101)) {
			option.at_least = 1;
			bins desplazamientos[] = {[0:31]};
		}

		// Cobertura de saltos condicionales segun la condicion del Golden Model.

		cv_salto: coverpoint {inst[14:12], salto_tomado}
			iff (intf.RSTn && inst[6:0] == 7'b1100011) {
			option.at_least = 1;

			bins beq_no = {4'b0000};
			bins beq_si = {4'b0001};
			bins bne_no = {4'b0010};
			bins bne_si = {4'b0011};
			bins blt_no = {4'b1000};
			bins blt_si = {4'b1001};
			bins bge_no = {4'b1010};
			bins bge_si = {4'b1011};
			bins bltu_no = {4'b1100};
			bins bltu_si = {4'b1101};
			bins bgeu_no = {4'b1110};
			bins bgeu_si = {4'b1111};
		}

		// Cobertura cruzada: operacion y categoria del operando.
		cv_signo_rs1_r: coverpoint $signed(rs1_val)
			iff (intf.RSTn && inst[6:0] == 7'b0110011) {
			option.at_least = 1;
			bins negativo = {[32'sh80000000:-1]};
			bins cero = {0};
			bins positivo = {[1:32'sh7FFFFFFF]};
		}
		cv_signo_rs2_r: coverpoint $signed(rs2_val)
			iff (intf.RSTn && inst[6:0] == 7'b0110011) {
			option.at_least = 1;
			bins negativo = {[32'sh80000000:-1]};
			bins cero = {0};
			bins positivo = {[1:32'sh7FFFFFFF]};
		}
		cv_signo_imm_alu: coverpoint $signed(inst[31:20])
			iff (intf.RSTn && inst[6:0] == 7'b0010011 && inst[14:12] != 3'b001 && inst[14:12] != 3'b101) {
			option.at_least = 1;
			bins negativo = {[-2048:-1]};
			bins cero = {0};
			bins positivo = {[1:2047]};
		}
		cv_signo_imm_branch: coverpoint $signed({inst[31], inst[7], inst[30:25], inst[11:8], 1'b0})
			iff (intf.RSTn && inst[6:0] == 7'b1100011) {
			option.at_least = 1;
			bins negativo = {[-4096:-1]};
			bins cero = {0};
			bins positivo = {[1:4094]};
		}

		cr_rs1_r: cross cv_r, cv_signo_rs1_r {
			option.at_least = 1;
		}

		cr_rs2_r: cross cv_r, cv_signo_rs2_r {
			option.at_least = 1;
		}

		cr_imm_alu: cross cv_i_alu, cv_signo_imm_alu {
			option.at_least = 1;
		}

		cr_imm_branch: cross cv_b, cv_signo_imm_branch {
			option.at_least = 1;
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

		// Mantener una instruccion valida mientras el reset esta activo.
		@(intf.cb);
		intf.cb.ROM_Ins <= 32'h00000013; // NOP (ADDI x0, x0, 0)
		@(intf.cb);

		intf.RSTn <= 1;

	endtask

	// ------------------------------------------------------------------------
	// TASK SELECCIONAR TIPO DE INSTRUCCION
	// ------------------------------------------------------------------------
	// Las constraints de opcode son incompatibles entre si: activar solo una.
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
	// Secuencia comun: aplicar estimulo, esperar un ciclo, comprobar y muestrear.
	task ejecutar_instruccion(input logic [31:0] inst);

		logic [31:0] rs1_val, rs2_val;

		// Guardar operandos de referencia antes de actualizar el estado.
		rs1_val = scb.registros_ref[inst[19:15]];
		rs2_val = scb.registros_ref[inst[24:20]];

		intf.cb.ROM_Ins <= inst;

		@(intf.cb);

		scb.comprobar(inst, intf.cb.PC_out,
					  intf.cb.registros, intf.cb.memoria);

		// Muestrear tras comprobar, cuando salto_tomado ya esta actualizado.
		cvg.sample(inst, scb.salto_tomado, rs1_val, rs2_val);

	endtask

	// ------------------------------------------------------------------------
	// TASK GENERAR Y EJECUTAR INSTRUCCION ALEATORIA
	// ------------------------------------------------------------------------
	task ejecutar_aleatoria();

		if (!req.randomize())
			$fatal(1, "Error de randomizacion");

		ejecutar_instruccion(req.inst);

	endtask

	// ------------------------------------------------------------------------
	// TASK CARGAR REGISTRO
	// ------------------------------------------------------------------------
	// Construir un dato de 32 bits con LUI y ADDI, sin escribir directamente en el BR.
	task cargar_registro(input logic [4:0] rd, input logic [31:0] dato);

		logic [19:0] parte_alta;

		// ADDI extiende el signo de los 12 bits bajos; compensar si son negativos.
		parte_alta = dato[31:12] + dato[11];

		// lui rd, parte_alta
		ejecutar_instruccion({parte_alta, rd, 7'b0110111});

		// addi rd, rd, dato[11:0]
		ejecutar_instruccion({dato[11:0], rd, 3'b000, rd, 7'b0010011});

	endtask

	// ------------------------------------------------------------------------
	// TASK INICIALIZAR MEMORIA
	// ------------------------------------------------------------------------
	// Sustituir los X iniciales de la RAM por datos aleatorios de 32 bits.
	// Requiere x2 = 0 al inicio; al finalizar x2 = 4096.
	task inicializar_memoria();

		// lui  x1, PARTE_ALTA
		// addi x1, x1, PARTE_BAJA
		// sw   x1, 0(x2)
		// addi x2, x2, 4

		logic [31:0] dato;

		for (int i = 0; i < 1024; i++) begin

			// Cargar dato aleatorio de 32 bits en x1
			dato = $random;
			cargar_registro(5'd1, dato);

			// Escribir x1 en la direccion indicada por x2
			ejecutar_instruccion({7'd0, 5'd1, 5'd2, 3'b010, 5'd0, 7'b0100011});

			// Incrementar x2 en 4 bytes
			ejecutar_instruccion({12'd4, 5'd2, 3'b000, 5'd2, 7'b0010011});

		end

	endtask

	// ------------------------------------------------------------------------
	// TASK INICIALIZAR REGISTROS
	// ------------------------------------------------------------------------
	// Renovar los operandos mediante instrucciones reales; x0 no se modifica.
	task inicializar_registros();

		logic [31:0] dato;

		for (int i = 1; i < 32; i++) begin
			dato = $random;
			cargar_registro(i[4:0], dato);
		end

	endtask

	// ------------------------------------------------------------------------
	// TASK PRUEBAS DIRIGIDAS
	// ------------------------------------------------------------------------
	// Forzar casos limite y condiciones poco probables en la generacion aleatoria.
	task pruebas_dirigidas();

		// Inmediatos I y U: extremos, cero y valores de distinto signo.
		ejecutar_instruccion(32'h80000293); // addi x5, x0, -2048
		ejecutar_instruccion(32'h7FF00313); // addi x6, x0, 2047
		ejecutar_instruccion(32'h00000393); // addi x7, x0, 0
		ejecutar_instruccion(32'h80000437); // lui x8, 0x80000 (minimo)
		ejecutar_instruccion(32'h7FFFF4B7); // lui x9, 0x7ffff (maximo)
		ejecutar_instruccion(32'h00000537); // lui x10, 0

		// Operaciones de ALU con valores conocidos y desplazamientos extremos.
		ejecutar_instruccion(32'h00100093); // addi x1, x0, 1
		ejecutar_instruccion(32'hFFF00193); // addi x3, x0, -1

		// Completar el cross I ALU con inmediato cero (ADDI ya comprobada).
		ejecutar_instruccion(32'h0001AE93); // slti x29, x3, 0
		ejecutar_instruccion(32'h0001BE93); // sltiu x29, x3, 0
		ejecutar_instruccion(32'h0001CE93); // xori x29, x3, 0
		ejecutar_instruccion(32'h0001EE93); // ori x29, x3, 0
		ejecutar_instruccion(32'h0001FE93); // andi x29, x3, 0

		ejecutar_instruccion(32'h0011A5B3); // slt x11, x3, x1
		ejecutar_instruccion(32'h0011B633); // sltu x12, x3, x1
		ejecutar_instruccion(32'h00019693); // slli x13, x3, 0
		ejecutar_instruccion(32'h01F09713); // slli x14, x1, 31
		ejecutar_instruccion(32'h01F1D793); // srli x15, x3, 31
		ejecutar_instruccion(32'h41F1D813); // srai x16, x3, 31
		ejecutar_instruccion(32'h00100013); // addi x0, x0, 1 (x0 debe seguir a cero)

		// Desbordamientos de 32 bits y desplazamientos R mayores de 31.
		cargar_registro(5'd25, 32'h80000000); // minimo con signo
		cargar_registro(5'd26, 32'd33);       // desplazamiento efectivo = 1
		cargar_registro(5'd27, 32'h7FFFFFFF); // maximo con signo
		cargar_registro(5'd28, 32'd1);
		ejecutar_instruccion(32'h01CD8EB3); // add x29, x27, x28 -> 80000000
		ejecutar_instruccion(32'h41CC8EB3); // sub x29, x25, x28 -> 7FFFFFFF
		ejecutar_instruccion(32'h001D8E93); // addi x29, x27, 1 -> 80000000
		ejecutar_instruccion(32'h01BCAEB3); // slt x29, x25, x27 -> 1
		ejecutar_instruccion(32'h01BCBEB3); // sltu x29, x25, x27 -> 0
		ejecutar_instruccion(32'h01AE1EB3); // sll x29, x28, x26 -> 00000002
		ejecutar_instruccion(32'h01ACDEB3); // srl x29, x25, x26 -> 40000000
		ejecutar_instruccion(32'h41ACDEB3); // sra x29, x25, x26 -> C0000000
		cargar_registro(5'd26, 32'd32);       // desplazamiento efectivo = 0
		ejecutar_instruccion(32'h01AE1EB3); // sll x29, x28, x26 -> 00000001

		// Accesos a RAM con inmediatos extremos y direcciones alineadas.
		// x2 vale 4096 al terminar inicializar_memoria().
		ejecutar_instruccion(32'h80312023); // sw x3, -2048(x2) -> direccion 2048
		ejecutar_instruccion(32'h80012883); // lw x17, -2048(x2)
		ejecutar_instruccion(32'h00500093); // addi x1, x0, 5
		ejecutar_instruccion(32'h7E60AFA3); // sw x6, 2047(x1) -> direccion 2052
		ejecutar_instruccion(32'h7FF0A903); // lw x18, 2047(x1)
		ejecutar_instruccion(32'h00102223); // sw x1, 4(x0)
		ejecutar_instruccion(32'h00402983); // lw x19, 4(x0)

		// Saltos condicionales: cada condicion verdadera y falsa, con offset 8.
		ejecutar_instruccion(32'h00100093); // addi x1, x0, 1
		ejecutar_instruccion(32'h00108463); // beq x1, x1, 8 (tomado)
		ejecutar_instruccion(32'h00308463); // beq x1, x3, 8 (no tomado)
		ejecutar_instruccion(32'h00309463); // bne x1, x3, 8 (tomado)
		ejecutar_instruccion(32'h00109463); // bne x1, x1, 8 (no tomado)
		ejecutar_instruccion(32'h0011C463); // blt x3, x1, 8 (tomado)
		ejecutar_instruccion(32'h0030C463); // blt x1, x3, 8 (no tomado)
		ejecutar_instruccion(32'h0030D463); // bge x1, x3, 8 (tomado)
		ejecutar_instruccion(32'h0011D463); // bge x3, x1, 8 (no tomado)
		ejecutar_instruccion(32'h0030E463); // bltu x1, x3, 8 (tomado)
		ejecutar_instruccion(32'h0011E463); // bltu x3, x1, 8 (no tomado)
		ejecutar_instruccion(32'h0011F463); // bgeu x3, x1, 8 (tomado)
		ejecutar_instruccion(32'h0030F463); // bgeu x1, x3, 8 (no tomado)

		// Inmediatos B y J: extremos codificables, cero y salto hacia atras.
		// El extremo positivo codificable es par, no multiplo de 4.
		// Se comprueba el PC aritmetico del TinuC (sin excepciones de alineacion).
		ejecutar_instruccion(32'h80000063); // beq x0, x0, -4096
		ejecutar_instruccion(32'h00000063); // beq x0, x0, 0

		// Completar el cross B con offset cero (BEQ ya comprobada).
		ejecutar_instruccion(32'h00309063); // bne x1, x3, 0
		ejecutar_instruccion(32'h0011C063); // blt x3, x1, 0
		ejecutar_instruccion(32'h0030D063); // bge x1, x3, 0
		ejecutar_instruccion(32'h0030E063); // bltu x1, x3, 0
		ejecutar_instruccion(32'h0011F063); // bgeu x3, x1, 0

		ejecutar_instruccion(32'h7E000FE3); // beq x0, x0, 4094
		ejecutar_instruccion(32'h00000067); // jalr x0, 0(x0) (restablecer PC alineado)
		ejecutar_instruccion(32'h80000A6F); // jal x20, -1048576
		ejecutar_instruccion(32'h00000AEF); // jal x21, 0
		ejecutar_instruccion(32'h7FFFFB6F); // jal x22, 1048574
		ejecutar_instruccion(32'h00100BE7); // jalr x23, 1(x0) (el bit 0 del destino se borra)

		// Prueba dirigida de AUIPC.
		ejecutar_instruccion(32'h00001C17); // auipc x24, 1
	endtask

	// ------------------------------------------------------------------------
	// TASK PRUEBAS
	// ------------------------------------------------------------------------
	task pruebas();

		int iteraciones;
		real cobertura_inst;
		const int MAX_ITERACIONES = 100000;
		const int RENOVAR_OPERANDOS = 100;

		// Inicializar memoria  -------------------------
		inicializar_memoria();

		// Casos limite y saltos dirigidos antes de las pruebas aleatorias.
		pruebas_dirigidas();

		// Renovar los operandos cada 100 operaciones R/I ALU para evitar datos sesgados.
		// Usar while cuando un opcode agrupa varias instrucciones aleatorias.
		// Formato R  -----------------------------------
		set_tipo_inst(R);
		iteraciones = 0;

		while (cvg.cv_r.get_inst_coverage() < 100 ||
				cvg.cr_rs1_r.get_inst_coverage() < 100 ||
				cvg.cr_rs2_r.get_inst_coverage() < 100) begin

			if (iteraciones >= MAX_ITERACIONES)
				$fatal(1, "Cobertura R incompleta: instrucciones=%0.2f%%, cross rs1=%0.2f%%, cross rs2=%0.2f%%",
					cvg.cv_r.get_inst_coverage(), cvg.cr_rs1_r.get_inst_coverage(), cvg.cr_rs2_r.get_inst_coverage());

			if (iteraciones % RENOVAR_OPERANDOS == 0)
				inicializar_registros();

			ejecutar_aleatoria();
			iteraciones++;

		end

		// Formato I: operaciones ALU  -------------------
		set_tipo_inst(I_ALU);
		iteraciones = 0;

		while (cvg.cv_i_alu.get_inst_coverage() < 100 ||
				cvg.cr_imm_alu.get_inst_coverage() < 100) begin

			if (iteraciones >= MAX_ITERACIONES)
				$fatal(1, "Cobertura I ALU incompleta: instrucciones=%0.2f%%, cross=%0.2f%%",
					cvg.cv_i_alu.get_inst_coverage(), cvg.cr_imm_alu.get_inst_coverage());

			if (iteraciones % RENOVAR_OPERANDOS == 0)
				inicializar_registros();

			// Excluir desplazamientos: se prueban por separado.
			if (!req.randomize() with {
				inst[14:12] != 3'b001;
				inst[14:12] != 3'b101;
			})
				$fatal(1, "Error de randomizacion I ALU");

			ejecutar_instruccion(req.inst);
			iteraciones++;

		end

		// Formato I: desplazamientos  ------------------
		// Evitar que los pocos encodings de shift queden diluidos entre los demas.
		iteraciones = 0;

		while (cvg.cv_i_shift.get_inst_coverage() < 100 ||
				cvg.cv_shamt.get_inst_coverage() < 100) begin

			if (iteraciones >= MAX_ITERACIONES)
				$fatal(1, "Cobertura I shift incompleta: instrucciones=%0.2f%%, shamt=%0.2f%%",
					cvg.cv_i_shift.get_inst_coverage(), cvg.cv_shamt.get_inst_coverage());

			if (iteraciones % RENOVAR_OPERANDOS == 0)
				inicializar_registros();

			if (!req.randomize() with {
				inst[14:12] == 3'b001 || inst[14:12] == 3'b101;
			})
				$fatal(1, "Error de randomizacion I shift");

			ejecutar_instruccion(req.inst);
			iteraciones++;

		end

		// Formato B  -----------------------------------
		inicializar_registros(); // Los saltos condicionales no modifican el BR.
		set_tipo_inst(B);
		iteraciones = 0;

		while (cvg.cv_b.get_inst_coverage() < 100 ||
				cvg.cr_imm_branch.get_inst_coverage() < 100 ||
				cvg.cv_salto.get_inst_coverage() < 100) begin

			if (iteraciones >= MAX_ITERACIONES)
				$fatal(1, "Cobertura B incompleta: instrucciones=%0.2f%%, cross=%0.2f%%, saltos=%0.2f%%",
					cvg.cv_b.get_inst_coverage(), cvg.cr_imm_branch.get_inst_coverage(), cvg.cv_salto.get_inst_coverage());

			ejecutar_aleatoria();
			iteraciones++;

		end

		// Un opcode exclusivo garantiza la instruccion: basta repetir 100 veces.
		// Instrucciones con opcode exclusivo  ----------
		inicializar_registros();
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
		// Ponderar los cinco coverpoints por su numero de instrucciones.
		cobertura_inst = (10*cvg.cv_r.get_inst_coverage() +
			6*cvg.cv_i_alu.get_inst_coverage() +
			3*cvg.cv_i_shift.get_inst_coverage() +
			6*cvg.cv_b.get_inst_coverage() +
			6*cvg.cv_opcode.get_inst_coverage()) / 31.0;

		if (cobertura_inst < 100.0)
			$error("Cobertura de instrucciones incompleta");

		$display("\n----- COBERTURA TINUC -----");
		$display("Instrucciones (100 muestras por bin): %0.2f%%", cobertura_inst);
		$display("R: %0.2f%% | I ALU: %0.2f%% | I shift: %0.2f%% | B: %0.2f%% | Opcode exclusivo: %0.2f%%",
			cvg.cv_r.get_inst_coverage(), cvg.cv_i_alu.get_inst_coverage(),
			cvg.cv_i_shift.get_inst_coverage(), cvg.cv_b.get_inst_coverage(),
			cvg.cv_opcode.get_inst_coverage());
		$display("Registros rs1: %0.2f%% | rs2: %0.2f%% | rd: %0.2f%%",
			cvg.cv_rs1.get_inst_coverage(), cvg.cv_rs2.get_inst_coverage(),
			cvg.cv_rd.get_inst_coverage());
		$display("Inmediatos I: %0.2f%% | S: %0.2f%% | B: %0.2f%% | U: %0.2f%% | J: %0.2f%%",
			cvg.cv_imm_i.get_inst_coverage(), cvg.cv_imm_s.get_inst_coverage(),
			cvg.cv_imm_b.get_inst_coverage(), cvg.cv_imm_u.get_inst_coverage(),
			cvg.cv_imm_j.get_inst_coverage());
		$display("Desplazamientos: %0.2f%% | Saltos condicionales: %0.2f%%",
			cvg.cv_shamt.get_inst_coverage(), cvg.cv_salto.get_inst_coverage());
		$display("Cruces R-rs1: %0.2f%% | R-rs2: %0.2f%% | I-inmediato: %0.2f%% | B-inmediato: %0.2f%%",
			cvg.cr_rs1_r.get_inst_coverage(), cvg.cr_rs2_r.get_inst_coverage(),
			cvg.cr_imm_alu.get_inst_coverage(), cvg.cr_imm_branch.get_inst_coverage());
		$display("Cobertura global: %0.2f%%", cvg.get_inst_coverage());
		$display("----- FIN COBERTURA -----");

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
		$display("Fallos de aserciones concurrentes: %0d", intf.fallos_prop);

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
	// El Program sustituye a la ROM y proporciona directamente ROM_Ins.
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
	// Direccion por bytes a indice de palabra: bits [11:2] para 1024 palabras.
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
	// ACCESO A SENALES INTERNAS DEL CORE Y LA RAM
	// ------------------------------------------------------------------------
	assign intf.registros = core_dut.CORE_BR.registro;
	assign intf.memoria = ram_dut.memoria;

endmodule


// ============================================================================
// 6. MODULE TOP
// ============================================================================

module tb_singlecycle_avanzado;

	// ------------------------------------------------------------------------
	// PARAMETROS Y SENALES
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

	// Muestreo en subida con los operandos previos a la actualizacion del CORE.
	// Las propiedades de memoria comprueban los buses, no solo el estado final.

	// Reset activo: el PC debe estar a cero.
	assert property (@(posedge CLK)
		(intf.RSTn === 1'b0) |-> (intf.PC_out === 32'd0))
	else begin
		intf.fallos_prop++;
		$error("Asercion: PC distinto de cero durante reset");
	end

	// El estado del CORE y el control no deben contener X ni Z tras el reset.
	assert property (@(posedge CLK) disable iff (intf.RSTn !== 1'b1)
		!$isunknown({intf.PC_out, intf.ROM_Ins, intf.CONTROL_MemRead,
			intf.CONTROL_MemWrite, intf.registros}))
	else begin
		intf.fallos_prop++;
		$error("Asercion: valor desconocido en el CORE");
	end

	// La RAM comienza en X; comprobar los buses solo cuando se usan.
	assert property (@(posedge CLK) disable iff (intf.RSTn !== 1'b1)
		(intf.CONTROL_MemRead === 1'b1) |->
		(!$isunknown({intf.RAM_Addr, intf.RAM_R_Data})))
	else begin
		intf.fallos_prop++;
		$error("Asercion: valor desconocido durante lectura de RAM");
	end

	assert property (@(posedge CLK) disable iff (intf.RSTn !== 1'b1)
		(intf.CONTROL_MemWrite === 1'b1) |->
		(!$isunknown({intf.RAM_Addr, intf.RAM_W_Data})))
	else begin
		intf.fallos_prop++;
		$error("Asercion: valor desconocido durante escritura de RAM");
	end

	assert property (@(posedge CLK) disable iff (intf.RSTn !== 1'b1)
		intf.registros[0] === 32'd0)
	else begin
		intf.fallos_prop++;
		$error("Asercion: x0 distinto de cero");
	end

	assert property (@(posedge CLK) disable iff (intf.RSTn !== 1'b1)
		(intf.CONTROL_MemRead === (intf.ROM_Ins[6:0] == 7'b0000011)) &&
		(intf.CONTROL_MemWrite === (intf.ROM_Ins[6:0] == 7'b0100011)))
	else begin
		intf.fallos_prop++;
		$error("Asercion: control de memoria incorrecto");
	end

	// LW: comprobar la direccion completa, antes del recorte de la RAM.
	assert property (@(posedge CLK) disable iff (intf.RSTn !== 1'b1)
		(intf.ROM_Ins[6:0] == 7'b0000011) |->
		(intf.RAM_Addr === (intf.registros[intf.ROM_Ins[19:15]] +
			{{20{intf.ROM_Ins[31]}}, intf.ROM_Ins[31:20]})))
	else begin
		intf.fallos_prop++;
		$error("Asercion: direccion de LW incorrecta");
	end

	// SW: comprobar direccion completa y dato a escribir.
	assert property (@(posedge CLK) disable iff (intf.RSTn !== 1'b1)
		(intf.ROM_Ins[6:0] == 7'b0100011) |->
		((intf.RAM_Addr === (intf.registros[intf.ROM_Ins[19:15]] +
			{{20{intf.ROM_Ins[31]}}, intf.ROM_Ins[31:25], intf.ROM_Ins[11:7]})) &&
		(intf.RAM_W_Data === intf.registros[intf.ROM_Ins[24:20]])))
	else begin
		intf.fallos_prop++;
		$error("Asercion: direccion o dato de SW incorrecto");
	end

endmodule
