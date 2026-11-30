module Adder16 (
    input  logic [15:0] a,
    input  logic [15:0] b,
    input  logic        cin,
    output logic [15:0] s,
    output logic        cout
);

    // Fios para propagação do carry entre os 16 full adders
    logic [16:0] c;
    
    assign c[0] = cin;
    assign cout = c[16];

    // Geração automática dos 16 blocos FullAdder em cascata
    genvar i;
    generate
        for (i = 0; i < 16; i++) begin : fa_gen
            FullAdder fa_inst (
                .a    (a[i]),
                .b    (b[i]),
                .cin  (c[i]),
                .cout (c[i+1]),
                .s    (s[i])
            );
        end
    endgenerate

endmodule