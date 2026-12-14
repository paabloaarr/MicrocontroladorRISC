`timescale 1ns/1ps
module tb_singlecycle();
// Nodos
logic        CLK, RSTn, CONTROL_MemRead, CONTROL_MemWrite;
logic [31:0] ROM_Ins, PC_out;
logic [31:0] RAM_R_Data, RAM_W_Data, RAM_Addr;
parameter T=20;

CORE core_dut (
        // Entradas
        .CLK(CLK),
        .RSTn(RSTn),
        .ROM_Ins(ROM_Ins),
        .RAM_R_Data(RAM_R_Data),
	.PC_out(PC_out),
        // Salidas
        .CONTROL_MemRead(CONTROL_MemRead),
        .CONTROL_MemWrite(CONTROL_MemWrite),
        .RAM_W_Data(RAM_W_Data),
        .RAM_Addr(RAM_Addr)
        );

ROM #(.txt("Fibonacci_Maq.txt")) rom_dut (		// FIBONACCI -> GENERA NUMERO CADA 10 CICLOS -> 200ns (este comentario era con Maq21)
        // Entradas
        .ROM_R_Addr(PC_out[11:2]),              // Solo aquí "quitamos" los 2 LSB -> El PC debe llevar la cuenta "real"
        // Salidas
        .ROM_Ins(ROM_Ins)
        );
RAM ram_dut (
        // Entradas
        .CLK(CLK),
        .RSTn(RSTn),
        .RAM_Addr(RAM_Addr[11:2]),
        .RAM_W_Data(RAM_W_Data),
        .RAM_memWrite(CONTROL_MemWrite),
        .RAM_memRead(CONTROL_MemRead),
        // Salidas
        .RAM_R_Data(RAM_R_Data)
        );

always #(T/2) CLK = ~CLK;

initial begin
	CLK=0;RSTn=0;
         @(negedge CLK)
        RSTn=1;
	end

endmodule
