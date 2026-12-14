module DEC_7SEG (
	input  logic [3:0] DEC_7SEG_in,		// Dígito a mostrar (0..F)
	output logic [6:0] DEC_7SEG_out		// Segmentos {g,f,e,d,c,b,a}, activos a nivel bajo
);

	always_comb begin
		case (DEC_7SEG_in)		//   gfedcba
			4'h0: DEC_7SEG_out = 7'b1000000;
			4'h1: DEC_7SEG_out = 7'b1111001;
			4'h2: DEC_7SEG_out = 7'b0100100;
			4'h3: DEC_7SEG_out = 7'b0110000;
			4'h4: DEC_7SEG_out = 7'b0011001;
			4'h5: DEC_7SEG_out = 7'b0010010;
			4'h6: DEC_7SEG_out = 7'b0000010;
			4'h7: DEC_7SEG_out = 7'b1111000;
			4'h8: DEC_7SEG_out = 7'b0000000;
			4'h9: DEC_7SEG_out = 7'b0010000;
			4'hA: DEC_7SEG_out = 7'b0001000;
			4'hB: DEC_7SEG_out = 7'b0000011;	// "b" minúscula (si no, se confunde con el 8)
			4'hC: DEC_7SEG_out = 7'b1000110;
			4'hD: DEC_7SEG_out = 7'b0100001;	// "d" minúscula (si no, se confunde con el 0)
			4'hE: DEC_7SEG_out = 7'b0000110;
			4'hF: DEC_7SEG_out = 7'b0001110;
			default: DEC_7SEG_out = 7'b1111111;	// Todo apagado
		endcase
	end

endmodule
