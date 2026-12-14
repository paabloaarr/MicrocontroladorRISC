module MemController (
	// ---------------- Lado CORE ----------------
	input  logic [9:0]  daddr,		// Dirección de palabra que pide el CORE (RAM_Addr[11:2])
	input  logic [31:0] ddata_w,	// Dato que el CORE quiere escribir (RAM_W_Data)
	output logic [31:0] ddata_r,	// Dato leído que se devuelve al CORE (-> RAM_R_Data)
	input  logic        d_we,		// Petición de escritura del CORE (CONTROL_MemWrite) -> sw
	input  logic        d_re,		// Petición de lectura del CORE (CONTROL_MemRead)    -> lw

	// ---------------- Lado RAM (DMEM) ----------------
	output logic [8:0]  mem0_addr,	// Posición dentro de la RAM (0..511)
	output logic [31:0] mem0_dw,	// Dato a escribir en la RAM
	input  logic [31:0] mem0_dr,	// Dato leído de la RAM
	output logic        mem0_we,	// Habilita escritura en la RAM
	output logic        mem0_re,	// Habilita lectura de la RAM

	// ---------------- Lado GPIO (periféricos) ----------------
	output logic [8:0]  mem1_addr,	// Posición dentro de periféricos (0..511 = posiciones 512..1023)
	output logic [15:0] mem1_dout,	// Dato a escribir en el periférico (displays)
	input  logic [15:0] mem1_din,	// Dato leído del periférico (switches)
	output logic        mem1_we,	// Habilita escritura en el GPIO
	output logic        mem1_re		// Habilita lectura del GPIO
);

	// ---------------------------------------------------------------------------------
	// Hacia la RAM: solo se activa si daddr[9] = 0
	// ---------------------------------------------------------------------------------
	assign mem0_addr = daddr[8:0];			// Los 9 bits bajos eligen la posición dentro de la RAM
	assign mem0_dw   = ddata_w;				// El dato a escribir pasa tal cual
	assign mem0_we   = d_we & ~daddr[9];	// sw a la RAM: el CORE escribe Y la dirección es de RAM
	assign mem0_re   = d_re & ~daddr[9];	// lw de la RAM: el CORE lee Y la dirección es de RAM

	// ---------------------------------------------------------------------------------
	// Hacia el GPIO: solo se activa si daddr[9] = 1
	// ---------------------------------------------------------------------------------
	assign mem1_addr = daddr[8:0];			// Los 9 bits bajos eligen el periférico (512 -> 0, 513 -> 1, ...)
	assign mem1_dout = ddata_w[15:0];		// Los periféricos son de 16 bits: nos quedamos con la parte baja
	assign mem1_we   = d_we &  daddr[9];	// sw a un periférico (ej: escribir un número en el display)
	assign mem1_re   = d_re &  daddr[9];	// lw de un periférico (ej: leer los switches)

	// ---------------------------------------------------------------------------------
	// De vuelta al CORE: según la dirección, devolvemos el dato de la RAM o del GPIO
	// ---------------------------------------------------------------------------------
	assign ddata_r = daddr[9] ? {16'd0, mem1_din}	// Periférico: extendemos los 16 bits a 32 con ceros
	                          : mem0_dr;			// RAM: el dato de 32 bits tal cual

endmodule
