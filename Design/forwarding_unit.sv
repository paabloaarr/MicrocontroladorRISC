module forwarding_unit (
  input  logic [4:0] EX_Rs1, EX_Rs2,
  input  logic [4:0] MEM_Ins, WB_Ins,
  input  logic       MEM_RegWrite, WB_RegWrite,
  output logic [1:0] ForwardA, ForwardB
);

  always_comb begin
    // Operando 1 (rs1)
    ForwardA = 2'b00;                                               // banco de registros
    if (MEM_RegWrite && MEM_Ins != 5'd0 && MEM_Ins == EX_Rs1)
      ForwardA = 2'b10;                                             // dato de MEM
    else if (WB_RegWrite && WB_Ins != 5'd0 && WB_Ins == EX_Rs1)
      ForwardA = 2'b01;                                             // dato de WB

    // Operando 2 (rs2)
    ForwardB = 2'b00;
    if (MEM_RegWrite && MEM_Ins != 5'd0 && MEM_Ins == EX_Rs2)
      ForwardB = 2'b10;
    else if (WB_RegWrite && WB_Ins != 5'd0 && WB_Ins == EX_Rs2)
      ForwardB = 2'b01;
  end

endmodule
