module TinuC_peripherals (
    input RSTn,
    input CLK,
    input [15:0] DIN,
    output [15:0] DOUT
);

ROM #(.ROM_R_Addr_width(10), .ROM_Ins_length(32), .txt("Fibonacci_Maq.txt")
) ROM
(
	.ROM_R_Addr(ROM_R_Addr_sig) ,	// input [ROM_R_Addr_width-1:0] ROM_R_Addr_sig
	.ROM_Ins(ROM_Ins_sig) 	// output [ROM_Ins_length-1:0] ROM_Ins_sig
);

CORE CORE
(
	.CLK(CLK_sig) ,	// input  CLK_sig
	.RSTn(RSTn_sig) ,	// input  RSTn_sig
	.ROM_Ins(ROM_Ins_sig) ,	// input [31:0] ROM_Ins_sig
	.RAM_R_Data(RAM_R_Data_sig) ,	// input [31:0] RAM_R_Data_sig
	.PC_out(PC_out_sig) ,	// output [31:0] PC_out_sig
	.CONTROL_MemRead(CONTROL_MemRead_sig) ,	// output  CONTROL_MemRead_sig
	.CONTROL_MemWrite(CONTROL_MemWrite_sig) ,	// output  CONTROL_MemWrite_sig
	.RAM_W_Data(RAM_W_Data_sig) ,	// output [31:0] RAM_W_Data_sig
	.RAM_Addr(RAM_Addr_sig) 	// output [31:0] RAM_Addr_sig
);

RAM #(.addr_width(10), .data_width(32)
) RAM
(
	.CLK(CLK_sig) ,	// input  CLK_sig
	.RAM_Addr(RAM_Addr_sig) ,	// input [addr_width-1:0] RAM_Addr_sig
	.RAM_W_Data(RAM_W_Data_sig) ,	// input [data_width-1:0] RAM_W_Data_sig
	.RAM_R_Data(RAM_R_Data_sig) ,	// output [data_width-1:0] RAM_R_Data_sig
	.RAM_memWrite(RAM_memWrite_sig) ,	// input  RAM_memWrite_sig
	.RAM_memRead(RAM_memRead_sig) ,	// input  RAM_memRead_sig
	.RSTn(RSTn_sig) 	// input  RSTn_sig
);

endmodule