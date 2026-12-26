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

interface tinuc_if (input logic CLK);

    // Declaracion de señales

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

    // Señales internas del CORE
    logic [31:0][31:0] registros;

    // Clocking block

    clocking cb @(negedge CLK);
        default input #1step output #1ns;
        input PC_out, CONTROL_MemRead, CONTROL_MemWrite, RAM_Addr, RAM_R_Data, RAM_W_Data, registros;
        output ROM_Ins;
    endclocking

    // Modports

    modport dut (
        input CLK, RSTn, ROM_Ins,
        output PC_out, CONTROL_MemRead, CONTROL_MemWrite, RAM_Addr, RAM_R_Data, RAM_W_Data, registros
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

module adapter (tinuc_if.dut intf);

    // Conexion de la interface con el CORE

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

    // Conexion o modelo de memoria de datos

    RAM ram_dut (
        .CLK(intf.CLK),
        .RSTn(intf.RSTn),
        .RAM_memRead(intf.CONTROL_MemRead),
        .RAM_memWrite(intf.CONTROL_MemWrite),
        .RAM_Addr(intf.RAM_Addr[11:2]),
        .RAM_R_Data(intf.RAM_R_Data),
        .RAM_W_Data(intf.RAM_W_Data)
    );

    // Acceso a señales internas del CORE

    assign intf.registros = core_dut.CORE_BR.registro;

endmodule


// ============================================================================
// 6. MODULE TOP
// ============================================================================

module tb_singlecycle_avanzado;

    // Parametros y señales
    localparam CLK_PERIOD = 20;
    logic CLK = 0;

    // Instancia de la interface
    tinuc_if intf (.CLK(CLK));

    // Instancia del adapter
    adapter dut (intf.dut);

    // Instancia del program
    test test_inst (intf.tb);

    // Generacion de reloj
    always #(CLK_PERIOD/2) CLK = ~CLK;

    // Aserciones concurrentes

endmodule
