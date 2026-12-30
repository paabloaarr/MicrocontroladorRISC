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

// Modos de prueba

typedef enum {ESTANDAR, CRITICOS} modo;

// Scoreboard

int pruebas,errores;

// Aserciones concurrentes

a_PC_rst : assert property (@(posedge bus.CLK)                          // Tras reset -> PC =0
        !bus.RSTn |-> bus.PC_out == 0)
        else begin errores++ ; $error("Tras reset -> PC = %d ", bus.PC_out); end

a_PC_RAM_X : assert property (@(posedge bus.CLK) disable iff (!bus.RSTn)    // PC y RAM nunca desconocidos
        !$isunknown ({bus.PC_out, bus.CONTROL_MemRead, bus.CONTROL_MemWrite}) &&
        ((bus.CONTROL_MemRead) -> !$isunknown (bus.RAM_Addr)) &&        // RAM_R_Data se genera en el program, si saltara error, seria por fallo del testbench (no de diseño)
        ((bus.CONTROL_MemWrite) -> !$isunknown ({bus.RAM_Addr,bus.RAM_W_Data}))
        ) else begin errores++ ; $error("Valor desconocido en PC o RAM"); end

a_X0 : assert property (@(posedge bus.CLK) disable iff (!bus.RSTn)      // Registro X0 siempre vale 0
        DUV.CORE_DUV.CORE_BR.registro[0] == 32'd0) else
        begin errores++ ; $error("Valor de X0 = %h",DUV.CORE_DUV.CORE_BR.registro[0] );end

a_RAM_R_W : assert property (@(posedge bus.CLK) disable iff (!bus.RSTn) // Nunca se lee y escribe a la vez
        (bus.CONTROL_MemRead && bus.CONTROL_MemWrite) == 0 ) else
        begin errores++; $error("Lectura y escritura en el mismo ciclo"); end

// Clases (R,I,S,B,U,J)

// Formato R: add, sub, sll, slt, sltu, xor, srl, sra, or, and
class InsR;
    rand logic [4:0] rs1,rs2,rd;
    rand logic [2:0] func3;
    rand logic  bit30;

    constraint R_legal {(bit30)-> (func3 == 3'b000 || func3 == 3'b101);}

    function logic [31:0] codigo();
        return {1'b0,bit30,5'b00000,rs2,rs1,func3,rd,7'b0110011};
    endfunction
endclass
InsR insR = new();

// Formato I: addi, slti, sltiu, xori, ori, andi, slli, srli, srai, lw, jalr
class InsI;
    rand logic [11:0] imm;
    rand logic [4:0] rs1,rd;
    rand logic [2:0] func3;
    rand logic [6:0] opcode;
    rand logic bit30;

    constraint I_legal {
        opcode == 7'b0010011 || opcode == 7'b0000011 || opcode == 7'b1100111;
        opcode == 7'b0000011 -> func3 == 3'b010;
        opcode == 7'b1100111 -> func3 == 3'b000;
        func3 == 3'b001 -> bit30 == 0;
    }

    function logic [31:0] codigo();
        if (opcode == 7'b0010011 && (func3 == 3'b001 || func3 == 3'b101))
            return {1'b0,bit30,5'b00000,imm[4:0],rs1,func3,rd,opcode};
        return {imm,rs1,func3,rd,opcode};
    endfunction
endclass
InsI insI = new();

// Formato S: sw
class InsS;
    rand logic [11:0] imm;
    rand logic [4:0] rs1,rs2;

    function logic [31:0] codigo();
        return {imm[11:5],rs2,rs1,3'b010,imm[4:0],7'b0100011};
    endfunction
endclass
InsS insS = new();

// Formato B: beq, bne, blt, bge, bltu, bgeu
class InsB;
    rand logic [12:0] imm;
    rand logic [4:0] rs1,rs2;
    rand logic [2:0] func3;

    constraint B_legal {imm[1:0] == 2'b00; func3 != 3'b010; func3 != 3'b011;}

    function logic [31:0] codigo();
        return {imm[12],imm[10:5],rs2,rs1,func3,imm[4:1],imm[11],7'b1100011};
    endfunction
endclass
InsB insB = new();

// Formato U: lui, auipc
class InsU;
    rand logic [19:0] imm;
    rand logic [4:0] rd;
    rand logic [6:0] opcode;

    constraint U_legal {opcode == 7'b0110111 || opcode == 7'b0010111;}

    function logic [31:0] codigo();
        return {imm,rd,opcode};
    endfunction
endclass
InsU insU = new();

// Formato J: jal
class InsJ;
    rand logic [20:0] imm;
    rand logic [4:0] rd;

    constraint J_legal {imm[1:0] == 2'b00;}

    function logic [31:0] codigo();
        return {imm[20],imm[10:1],imm[11],imm[19:12],rd,7'b1101111};
    endfunction
endclass
InsJ insJ = new();

// Datos aleatorios para los registros y la RAM
class Datos;
    rand logic [31:0] x [0:31];
    rand logic [31:0] ram;
endclass
Datos datos = new();


// Covergroups  (R,I,S,B,U,J)
// Formato R: add, sub, sll, slt, sltu, xor, srl, sra, or, and
covergroup cg_R;
    cp_func3: coverpoint insR.func3 {
        bins f3[] = {[0:7]};
    }
    cp_func7: coverpoint insR.bit30 {
        bins f7[] = {0, 1};
    }
    cp_rd: coverpoint insR.rd {
        bins x0    = {0};
        bins resto = {[1:31]};
    }
    operacion: cross cp_func3, cp_func7 {
        ignore_bins no_existe = binsof(cp_func7) intersect {1} &&
                                !binsof(cp_func3) intersect {0, 5};
    }
endgroup
cg_R covR = new();

// Formato I: addi, slti, sltiu, xori, ori, andi, slli, srli, srai, lw, jalr
covergroup cg_I;
    cp_opcode: coverpoint insI.opcode {
        bins op[] = {7'b0010011, 7'b0000011, 7'b1100111};
    }
    cp_func3: coverpoint insI.func3 iff (insI.opcode == 7'b0010011) {
        bins f3[] = {[0:7]};
    }
    cp_srli_srai: coverpoint insI.bit30 iff (insI.opcode == 7'b0010011 && insI.func3 == 3'b101) {
        bins f7[] = {0, 1};
    }
endgroup
cg_I covI = new();

// Formato S: sw
covergroup cg_S;
    cp_signo: coverpoint insS.imm[11] {
        bins signo[] = {0, 1};
    }
endgroup
cg_S covS = new();

// Formato B: beq, bne, blt, bge, bltu, bgeu
covergroup cg_B;
    cp_func3: coverpoint insB.func3 {
        bins f3[] = {0, 1, [4:7]};
    }
    cp_signo: coverpoint insB.imm[12] {
        bins signo[] = {0, 1};
    }
    salto: cross cp_func3, cp_signo;
endgroup
cg_B covB = new();

// Formato U: lui, auipc
covergroup cg_U;
    cp_opcode: coverpoint insU.opcode {
        bins op[] = {7'b0110111, 7'b0010111};
    }
endgroup
cg_U covU = new();

// Formato J: jal
covergroup cg_J;
    cp_signo: coverpoint insJ.imm[20] {
        bins signo[] = {0, 1};
    }
endgroup
cg_J covJ = new();

// Funciones

// Inmediato segun el formato
function automatic logic [31:0] inmediato(input logic [31:0] ins);
    case (ins[6:0])
        7'b0100011: return {{20{ins[31]}},ins[31:25],ins[11:7]};
        7'b1100011: return {{20{ins[31]}},ins[7],ins[30:25],ins[11:8],1'b0};
        7'b0110111, 7'b0010111: return {ins[31:12],12'b0};
        7'b1101111: return {{12{ins[31]}},ins[19:12],ins[20],ins[30:21],1'b0};
        default:    return {{20{ins[31]}},ins[31:20]};
    endcase
endfunction

// * Golden model del registro destino
function automatic logic [31:0] esperado_rd(input logic [31:0] ins,a,b,pc,dato);
    if (ins[6:0] != 7'b0110011) b = inmediato(ins);
    case (ins[6:0])
        7'b0110111: return b;
        7'b0010111: return pc + b;
        7'b0000011: return dato;
        7'b1101111, 7'b1100111: return pc + 4;
        default:
            case (ins[14:12])
                3'b000: if (ins[6:0] == 7'b0110011 && ins[30]) return a - b; else return a + b;
                3'b001: return a << b[4:0];
                3'b010: return $signed(a) < $signed(b);
                3'b011: return a < b;
                3'b100: return a ^ b;
                3'b101: if (ins[30]) return $signed(a) >>> b[4:0]; else return a >> b[4:0];
                3'b110: return a | b;
                3'b111: return a & b;
            endcase
    endcase
endfunction

// Golden model del PC
function automatic logic [31:0] esperado_pc(input logic [31:0] ins,a,b,pc);
    logic salta;
    case (ins[14:12])
        3'b000:  salta = (a == b);
        3'b001:  salta = (a != b);
        3'b100:  salta = ($signed(a) < $signed(b));
        3'b101:  salta = ($signed(a) >= $signed(b));
        3'b110:  salta = (a < b);
        default: salta = (a >= b);
    endcase
    case (ins[6:0])
        7'b1101111: return pc + inmediato(ins);
        7'b1100111: return (a + inmediato(ins)) & 32'hFFFFFFFE;
        7'b1100011: if (salta) return pc + inmediato(ins); else return pc + 4;
        default:    return pc + 4;
    endcase
endfunction

// Tasks

// Reset
task automatic reset();
    bus.RSTn = 0;
    bus.cb.ROM_Ins <= 32'h00000013;
    bus.cb.RAM_R_Data <= 0;
    repeat (2) @(bus.cb);
    bus.RSTn = 1;
    @(bus.cb);
endtask

// Valores aleatorios en x1-x31
task automatic registros();
    if (!datos.randomize()) $fatal(1,"Datos sin solucion");
    for (int i = 1; i < 32; i++) DUV.CORE_DUV.CORE_BR.registro[i] = datos.x[i];
endtask

// Valores limite en x1 y x2
task automatic limites();
    DUV.CORE_DUV.CORE_BR.registro[1] = 32'h80000000;
    DUV.CORE_DUV.CORE_BR.registro[2] = 32'd33;
endtask

// Scoreboard: compara y cuenta errores
task automatic comparar(input string nombre, input logic [31:0] ins,obtenido,esperado);
    if (obtenido !== esperado) begin
        errores++;
        $error("%s: ins=%h obtenido=%h esperado=%h",nombre,ins,obtenido,esperado);
    end
endtask

// Ejecuta una instruccion y comprueba registro, PC y RAM
task automatic probar(input logic [31:0] ins);
    logic [31:0] a,b,dato,rd_esp,pc_esp;
    logic sw,lw,salto;
    sw    = (ins[6:0] == 7'b0100011);
    lw    = (ins[6:0] == 7'b0000011);
    salto = (ins[6:0] == 7'b1100011);
    a     = DUV.CORE_DUV.CORE_BR.registro[ins[19:15]];
    b     = DUV.CORE_DUV.CORE_BR.registro[ins[24:20]];
    dato  = datos.ram;
    pc_esp = esperado_pc(ins,a,b,bus.PC_out);
    if (sw || salto)         rd_esp = DUV.CORE_DUV.CORE_BR.registro[ins[11:7]];
    else if (ins[11:7] == 0) rd_esp = 0;
    else                     rd_esp = esperado_rd(ins,a,b,bus.PC_out,dato);

    bus.cb.ROM_Ins    <= ins;
    bus.cb.RAM_R_Data <= dato;
    @(bus.cb);

    pruebas++;
    comparar("Registro",ins,DUV.CORE_DUV.CORE_BR.registro[ins[11:7]],rd_esp);
    comparar("PC",ins,bus.PC_out,pc_esp);
    comparar("MemWrite",ins,bus.cb.CONTROL_MemWrite,sw);
    comparar("MemRead",ins,bus.cb.CONTROL_MemRead,lw);
    if (sw || lw) comparar("RAM_Addr",ins,bus.cb.RAM_Addr,a + inmediato(ins));
    if (sw)       comparar("RAM_W_Data",ins,bus.cb.RAM_W_Data,b);
endtask

// Formato R: add, sub, sll, slt, sltu, xor, srl, sra, or, and
task automatic Formato_R(input modo tipo);
    if (tipo == ESTANDAR) begin
        repeat (1000) begin
            if (!insR.randomize()) $fatal(1,"InsR sin solucion");
            covR.sample();
            registros();
            probar(insR.codigo());
        end
        $display("Formato R: cobertura = %0.1f %%", covR.get_coverage());
    end
    else begin
        limites();
        insR.rs1 = 1; insR.rs2 = 2; insR.rd = 3;
        for (int i = 0; i < 8; i++) begin
            insR.func3 = i[2:0];
            insR.bit30 = 0;
            probar(insR.codigo());
            insR.bit30 = 1;
            if (i == 0 || i == 5) probar(insR.codigo());
        end
    end
endtask

// Formato I: addi, slti, sltiu, xori, ori, andi, slli, srli, srai, lw, jalr
task automatic Formato_I(input modo tipo);
    if (tipo == ESTANDAR) begin
        repeat (1000) begin
            if (!insI.randomize()) $fatal(1,"InsI sin solucion");
            covI.sample();
            registros();
            probar(insI.codigo());
        end
        $display("Formato I: cobertura = %0.1f %%", covI.get_coverage());
    end
    else begin
        limites();
        insI.rs1 = 1; insI.rd = 3; insI.imm = 12'hFFF; insI.opcode = 7'b0010011;
        for (int i = 0; i < 8; i++) begin
            insI.func3 = i[2:0];
            insI.bit30 = 0;
            probar(insI.codigo());
            insI.bit30 = 1;
            if (i == 5) probar(insI.codigo());
        end
    end
endtask

// Formato S: sw
task automatic Formato_S(input modo tipo);
    if (tipo == ESTANDAR) begin
        repeat (1000) begin
            if (!insS.randomize()) $fatal(1,"InsS sin solucion");
            covS.sample();
            registros();
            probar(insS.codigo());
        end
        $display("Formato S: cobertura = %0.1f %%", covS.get_coverage());
    end
    else begin
        limites();
        insS.rs1 = 1; insS.rs2 = 2;
        insS.imm = 12'h800; probar(insS.codigo());
        insS.imm = 12'h7FF; probar(insS.codigo());
    end
endtask

// Formato B: beq, bne, blt, bge, bltu, bgeu
task automatic Formato_B(input modo tipo);
    if (tipo == ESTANDAR) begin
        repeat (1000) begin
            if (!insB.randomize()) $fatal(1,"InsB sin solucion");
            covB.sample();
            registros();
            probar(insB.codigo());
        end
        $display("Formato B: cobertura = %0.1f %%", covB.get_coverage());
    end
    else begin
        limites();
        insB.imm = 13'h1FF8;
        for (int i = 0; i < 8; i++)
            if (i != 2 && i != 3) begin
                insB.func3 = i[2:0];
                insB.rs1 = 1; insB.rs2 = 2; probar(insB.codigo());
                insB.rs1 = 2; insB.rs2 = 1; probar(insB.codigo());
                insB.rs1 = 1; insB.rs2 = 1; probar(insB.codigo());
            end
    end
endtask

// Formato U: lui, auipc
task automatic Formato_U(input modo tipo);
    if (tipo == ESTANDAR) begin
        repeat (1000) begin
            if (!insU.randomize()) $fatal(1,"InsU sin solucion");
            covU.sample();
            registros();
            probar(insU.codigo());
        end
        $display("Formato U: cobertura = %0.1f %%", covU.get_coverage());
    end
    else begin
        limites();
        insU.rd = 3; insU.imm = 20'hFFFFF;
        insU.opcode = 7'b0110111; probar(insU.codigo());
        insU.opcode = 7'b0010111; probar(insU.codigo());
    end
endtask

// Formato J: jal
task automatic Formato_J(input modo tipo);
    if (tipo == ESTANDAR) begin
        repeat (1000) begin
            if (!insJ.randomize()) $fatal(1,"InsJ sin solucion");
            covJ.sample();
            registros();
            probar(insJ.codigo());
        end
        $display("Formato J: cobertura = %0.1f %%", covJ.get_coverage());
    end
    else begin
        limites();
        insJ.rd = 3; insJ.imm = 21'h1FFFF8; probar(insJ.codigo());
        insJ.rd = 0; insJ.imm = 21'h000010; probar(insJ.codigo());
    end
endtask

// Resumen final
task automatic informe();
    $display("Instrucciones probadas = %0d , errores = %0d",pruebas,errores);
    if (errores == 0) $display("RESULTADO: CORRECTO");
    else $display("RESULTADO: HAY FALLOS");
endtask


// Secuencia de prueba

//
initial begin
    reset();
    Formato_R(ESTANDAR);
    Formato_R(CRITICOS);
    Formato_I(ESTANDAR);
    Formato_I(CRITICOS);
    Formato_S(ESTANDAR);
    Formato_S(CRITICOS);
    Formato_B(ESTANDAR);
    Formato_B(CRITICOS);
    Formato_U(ESTANDAR);
    Formato_U(CRITICOS);
    Formato_J(ESTANDAR);
    Formato_J(CRITICOS);
    informe();
    $stop;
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
