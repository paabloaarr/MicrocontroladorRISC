// Contador de programa: registra la dirección de la siguiente instrucción.
// Reset asíncrono activo a nivel bajo, como el BR.
module PC (
	input  logic        CLK,
	input  logic        RSTn,
	input  logic [31:0] PC_in,    // siguiente dirección (viene del CORE)
	output logic [31:0] PC_out    // dirección actual (va a la ROM y al CORE)
);

always_ff @(posedge CLK or negedge RSTn)
	if (!RSTn)
		PC_out <= 32'd0;          // al resetear, empieza en la primera instrucción
	else
		PC_out <= {2'b00,PC_in[31:2]};

endmodule
