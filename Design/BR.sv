module BR (
    input  logic        CLK, 			//Reloj
    input  logic        RSTn,	   //Pone a cero. Activo a nivel bajo.
    input  logic        BR_RegWrite,  //Habilitación a nivel alto
    input  logic [4:0]  BR_R_reg1,  //Elige que registro leer
    input  logic [4:0]  BR_R_reg2,  //Elige que registro leer
    input  logic [4:0]  BR_W_reg,  //Elige en que registro escribir
    input  logic [31:0] BR_W_Data, //Dato a escribir
    output logic [31:0] BR_R_Data1, //Dato a leer
    output logic [31:0] BR_R_Data2  //Dato a leer
);
//Declaración de los registros
logic [31:0][31:0] registro; //La posición cero debe estar a cero siempre

//Escritura síncrona
always_ff @(posedge CLK or negedge RSTn)
	if (!RSTn)
		registro <= '0;
	else if (BR_RegWrite) begin

		if (BR_W_reg == 0)
			registro[BR_W_reg] <= '0;
		else
			registro[BR_W_reg] <= BR_W_Data;
	end

//Lectura asíncrona
assign BR_R_Data1 = registro[BR_R_reg1];
assign BR_R_Data2 = registro[BR_R_reg2];
endmodule
