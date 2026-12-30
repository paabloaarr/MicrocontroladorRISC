`timescale 1ns/1ps

interface singlecycle_interface;

logic CLK = 0,RSTn = 1;
// CORE
logic [31:0] ROM_Ins, RAM_R_Data;   // Entradas
logic [31:0] PC_out,RAM_W_Data,RAM_Addr;    // Salidas
logic CONTROL_MemRead,CONTROL_MemWrite;    // Salidas
// ROM
    // Generamos nosotros los estimulos (solo randomizamos instrucciones)
// RAM
    //logic RAM_memWrite,RAM_memRead; // Entradas  NO NECESARIAS (NO TENEMOS RAM, LAS PODEMOS COMPROBAR PERO NO VAN A NINGÚN LADO)
// PC
    // logic [31:0] PC_in; // Entrada (NO NECESARIA)

clocking cb @(posedge CLK);
    default input #1step output #1; // salidas se leen justo antes del flanco, entradas se actualizan tras 1ns del flanco
    input   PC_out,RAM_W_Data,RAM_Addr,CONTROL_MemRead,CONTROL_MemWrite;
    output  ROM_Ins, RAM_R_Data;
endclocking

endinterface

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

program singlecycle_estimulos (singlecycle_interface bus );

initial
    begin
    end

endprogram

////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

module DUV ();

singlecycle_interface bus () ;

singlecycle_estimulos estimulos (bus);      // Instanciamos program

always #(20/2) bus.CLK = ~bus.CLK;            // 20 ns de periodo

CORE CORE_DUV (                             // Instanciamos CORE
    .CLK(bus.CLK), .RSTn(bus.RSTn),
    .ROM_Ins(bus.ROM_Ins) , .PC_out(bus.PC_out) ,
    .CONTROL_MemRead(bus.CONTROL_MemRead) , .CONTROL_MemWrite(bus.CONTROL_MemWrite),
    .RAM_W_Data(bus.RAM_W_Data), .RAM_Addr(bus.RAM_Addr), .RAM_R_Data(bus.RAM_R_Data)
    );

endmodule
