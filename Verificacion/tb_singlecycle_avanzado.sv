`timescale 1ns/10ps

// Nos olvidamos del PC. Generamos nosotros las instrucciones a mano en base a las especificaciones de RISC-V.
// No debemos basarnos en como hemos codificado las instrucciones ni en nada que hayamos hecho,
// podriamos saltarnos errores de diseño y no detectarlos.

interface TinuC_interface #(parameter N=10)
    (
    input logic CLK
    );

// Valores iniciales (evitar X al inicio)
    // Entradas
logic RSTn;
logic [31:0] BUS_INSTRUCCIONES, PC_out;
    // Salidas
logic [31:0]  PC_in, ALU_Result, Write_data;

// Contador fallos y operaciones
int fallos_prop;
int cubiertos[N]; // Número de operaciones que queremos testear

// Clocking block
clocking cbt @(posedge CLK);
    default input #1step output #1;
    input RSTn,BUS_INSTRUCCIONES, PC_out;
    output PC_in, ALU_Result, Write_data;
endclocking



endinterface
