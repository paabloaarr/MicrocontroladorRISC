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

    // Variables aleatorias

    // Constraints por formato de instruccion

    // Seleccion del tipo de instruccion

endclass


// ============================================================================
// 2. CLASS SCOREBOARD
// ============================================================================

class scoreboard;

    // Estado de referencia del microcontrolador

    // Golden Model

    // Contador de operaciones y registro de errores

    // Task Reset

    // Task Comprobar

    // Task Resumen

endclass


// ============================================================================
// 3. INTERFACE
// ============================================================================

interface TinuC_interface (input logic CLK);

    // Declaracion de señales
	 
    // Entradas del CORE
    logic RSTn;
    logic [31:0] ROM_Ins;
    logic [31:0] RAM_R_Data;

    // Salidas del CORE
    logic [31:0] PC_out;
    logic CONTROL_MemRead;
    logic CONTROL_MemWrite;
    logic [31:0] RAM_W_Data;
    logic [31:0] RAM_Addr;

    // Clocking block

    // Modports

endinterface


// ============================================================================
// 4. PROGRAM
// ============================================================================

program test;

    // Declaracion e instanciacion de objetos

    // Declaracion e instanciacion de covergroups

    // Task Reset

    // Task Ejecutar instruccion

    // Task Pruebas

    // Initial: secuencia principal de verificacion

endprogram


// ============================================================================
// 5. ADAPTER
// ============================================================================

module adapter;

    // Conexion de la interface con el CORE

    // Conexion o modelo de memoria de datos

    // Acceso a señales internas del CORE

endmodule


// ============================================================================
// 6. MODULE TOP
// ============================================================================

module tb_singlecycle_avanzado;

    // Parametros y señales

    // Instancia de la interface

    // Instancia del adapter

    // Instancia del program

    // Generacion de reloj

    // Aserciones concurrentes

endmodule