module GPIO (
	input  logic        CLK,
	input  logic        RSTn,

	// Lado MemController
	input  logic [8:0]  mem1_addr,	// Posición en periféricos (0..511, implementadas 0..9)
	input  logic [15:0] mem1_dout,	// Dato que escribe el CORE
	output logic [15:0] mem1_din,	// Dato que lee el CORE
	input  logic        mem1_we,	// Escritura (sw)
	input  logic        mem1_re,	// Lectura (lw)

	// Lado placa
	input  logic [15:0] DIN,		// Switches
	output logic [15:0] DOUT		// Dígitos hacia los decodificadores de 7 segmentos
);

	logic [15:0] perif [0:9];		// RAM de periféricos: 10 posiciones de 16 bits

	// Escritura en la RAM de periféricos
	always_ff @(posedge CLK or negedge RSTn) begin
		if (!RSTn)
			perif <= '{default: 16'd0};						// Reset: todo a 0
		else begin
			if (mem1_we && mem1_addr <= 9'd2)				// El CORE solo escribe displays (512..514)
				perif[mem1_addr[2:0]] <= mem1_dout;			// Guarda el dato en su posición
			perif[3] <= {15'd0, DIN[0]};					// 515: copia SW_0 cada ciclo
			perif[4] <= {15'd0, DIN[1]};					// 516: copia SW_1
			perif[5] <= {15'd0, DIN[2]};					// 517: copia SW_2
			perif[6] <= {15'd0, DIN[3]};					// 518: copia SW_3
			perif[7] <= {15'd0, DIN[4]};					// 519: copia SW_4
			perif[8] <= {15'd0, DIN[5]};					// 520: copia SW_5
			perif[9] <= {15'd0, DIN[6]};					// 521: copia SW_6
		end
	end

	// Los displays leen siempre su posición de la RAM
	assign DOUT = {4'd0, perif[2][3:0], perif[1][3:0], perif[0][3:0]};	// 4 bits de cada display

	// Lectura de la RAM de periféricos
	always_comb begin
		if (mem1_re && mem1_addr <= 9'd9)					// Solo existen las posiciones 0..9
			mem1_din = perif[mem1_addr[3:0]];				// Devuelve la posición pedida
		else
			mem1_din = 16'd0;								// Resto (522..1023): 0
	end

endmodule