module AddSub16 #(
    parameter WIDTH = 16
)(
    input  logic [WIDTH-1:0] a,
    input  logic [WIDTH-1:0] b,
    input  logic             sub,
    output logic [WIDTH-1:0] s,
    output logic             cout
);

    // Sinais estendidos com 1 bit a mais para capturar o carry/borrow (análogo ao unsigned(4 downto 0))
    logic [WIDTH:0] s_a;
    logic [WIDTH:0] s_b;
    logic [WIDTH:0] s_s;

    // Extensão com '0' à esquerda para permitir a deteção correta de overflow/cout
    assign s_a = {1'b0, a};
    assign s_b = {1'b0, b};

    // Operação: Soma se sub == 0, Subtração se sub == 1
    assign s_s = (sub == 1'b0) ? (s_a + s_b) : (s_a - s_b);

    // Atribuição dos resultados finais
    assign s    = s_s[WIDTH-1:0];
    assign cout = s_s[WIDTH];

endmodule

