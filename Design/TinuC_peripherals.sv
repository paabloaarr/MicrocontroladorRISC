module TinuC_FPGA_Fibonacci (
	input  logic        CLK,		// CLOCK_50 de la placa
	input  logic        RSTn,		// KEY[0] (0 al pulsar)
	input  logic [15:0] DIN,		// Switches
	output logic [6:0]  HEX0,		// Display 0
	output logic [6:0]  HEX1,		// Display 1
	output logic [6:0]  HEX2		// Display 2
);

	// CORE <-> ROM
	logic [31:0] PC_out;			// Dirección de instrucción (bytes)
	logic [31:0] ROM_Ins;			// Instrucción

	// CORE <-> MemController
	logic [31:0] RAM_Addr;			// Dirección de datos (bytes)
	logic [31:0] RAM_W_Data;		// Dato a escribir
	logic [31:0] RAM_R_Data;		// Dato leído
	logic        CONTROL_MemWrite;	// sw
	logic        CONTROL_MemRead;	// lw

	// MemController <-> RAM
	logic [8:0]  mem0_addr;
	logic [31:0] mem0_dw, mem0_dr;
	logic        mem0_we, mem0_re;

	// MemController <-> GPIO
	logic [8:0]  mem1_addr;
	logic [15:0] mem1_dout, mem1_din;
	logic        mem1_we, mem1_re;

	// GPIO -> decodificadores
	logic [15:0] DOUT;

	// ROM
	ROM #(.ROM_R_Addr_width(10), .ROM_Ins_length(32), .txt("Fibonacci_Maq.txt")) TOP_ROM (
		.ROM_R_Addr	(PC_out[11:2]),			// Quitamos los 2 LSB: bytes -> palabra
		.ROM_Ins	(ROM_Ins)
	);

	// CORE
	CORE TOP_CORE (
		.CLK				(CLK),
		.RSTn				(RSTn),
		.ROM_Ins			(ROM_Ins),
		.RAM_R_Data			(RAM_R_Data),
		.PC_out				(PC_out),
		.CONTROL_MemRead	(CONTROL_MemRead),
		.CONTROL_MemWrite	(CONTROL_MemWrite),
		.RAM_W_Data			(RAM_W_Data),
		.RAM_Addr			(RAM_Addr)
	);

	// MemController
	MemController TOP_MEMCTRL (
		.daddr		(RAM_Addr[11:2]),		// Quitamos los 2 LSB: bytes -> palabra
		.ddata_w	(RAM_W_Data),
		.ddata_r	(RAM_R_Data),
		.d_we		(CONTROL_MemWrite),
		.d_re		(CONTROL_MemRead),
		.mem0_addr	(mem0_addr),
		.mem0_dw	(mem0_dw),
		.mem0_dr	(mem0_dr),
		.mem0_we	(mem0_we),
		.mem0_re	(mem0_re),
		.mem1_addr	(mem1_addr),
		.mem1_dout	(mem1_dout),
		.mem1_din	(mem1_din),
		.mem1_we	(mem1_we),
		.mem1_re	(mem1_re)
	);

	// RAM: 512 posiciones (0..511)
	RAM #(.addr_width(9), .data_width(32)) TOP_RAM (
		.CLK			(CLK),
		.RSTn			(RSTn),
		.RAM_Addr		(mem0_addr),
		.RAM_W_Data		(mem0_dw),
		.RAM_R_Data		(mem0_dr),
		.RAM_memWrite	(mem0_we),
		.RAM_memRead	(mem0_re)
	);

	// GPIO: RAM de periféricos
	GPIO TOP_GPIO (
		.CLK		(CLK),
		.RSTn		(RSTn),
		.mem1_addr	(mem1_addr),
		.mem1_dout	(mem1_dout),
		.mem1_din	(mem1_din),
		.mem1_we	(mem1_we),
		.mem1_re	(mem1_re),
		.DIN		(DIN),
		.DOUT		(DOUT)
	);

	// Decodificadores 7 segmentos: un dígito por display
	DEC_7SEG TOP_DEC0 ( .DEC_7SEG_in(DOUT[3:0]),  .DEC_7SEG_out(HEX0) );
	DEC_7SEG TOP_DEC1 ( .DEC_7SEG_in(DOUT[7:4]),  .DEC_7SEG_out(HEX1) );
	DEC_7SEG TOP_DEC2 ( .DEC_7SEG_in(DOUT[11:8]), .DEC_7SEG_out(HEX2) );

endmodule
