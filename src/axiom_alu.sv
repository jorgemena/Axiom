/*
 * Axiom - 16-bit Mathematical Processor
 *
 * Arithmetic Logic Unit (ALU)
 *
 * Supported operations:
 * ADD, SUB, AND, OR, XOR, SHL, SHR
 *
 * Datapath width: 16 bits
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module axiom_alu (

    // ------------------------------------------------
    // Inputs
    // ------------------------------------------------

    input  logic [3:0]  operation,

    input  logic [15:0] operand_a,
    input  logic [15:0] operand_b,


    // ------------------------------------------------
    // Output
    // ------------------------------------------------

    output logic [15:0] result

);


    // ------------------------------------------------
    // Operation definitions
    // These values match the Axiom ISA opcodes.
    // ------------------------------------------------

    localparam logic [3:0] OP_ADD = 4'h3;
    localparam logic [3:0] OP_SUB = 4'h4;
    localparam logic [3:0] OP_AND = 4'h5;
    localparam logic [3:0] OP_OR  = 4'h6;
    localparam logic [3:0] OP_XOR = 4'h7;
    localparam logic [3:0] OP_SHL = 4'h8;
    localparam logic [3:0] OP_SHR = 4'h9;


    // ------------------------------------------------
    // Combinational ALU
    // ------------------------------------------------

    always_comb begin

        // Default result for unsupported operations
        result = 16'h0000;

        case (operation)

            // ----------------------------------------
            // ADDITION
            // result = A + B
            // ----------------------------------------

            OP_ADD: begin
                result = operand_a + operand_b;
            end


            // ----------------------------------------
            // SUBTRACTION
            // result = A - B
            // ----------------------------------------

            OP_SUB: begin
                result = operand_a - operand_b;
            end


            // ----------------------------------------
            // BITWISE AND
            // ----------------------------------------

            OP_AND: begin
                result = operand_a & operand_b;
            end


            // ----------------------------------------
            // BITWISE OR
            // ----------------------------------------

            OP_OR: begin
                result = operand_a | operand_b;
            end


            // ----------------------------------------
            // BITWISE XOR
            // ----------------------------------------

            OP_XOR: begin
                result = operand_a ^ operand_b;
            end


            // ----------------------------------------
            // LOGICAL SHIFT LEFT
            // Shift amount = operand_b[3:0]
            // ----------------------------------------

            OP_SHL: begin
                result = operand_a << operand_b[3:0];
            end


            // ----------------------------------------
            // LOGICAL SHIFT RIGHT
            // Shift amount = operand_b[3:0]
            // ----------------------------------------

            OP_SHR: begin
                result = operand_a >> operand_b[3:0];
            end


            // ----------------------------------------
            // UNSUPPORTED OPERATION
            // ----------------------------------------

            default: begin
                result = 16'h0000;
            end

        endcase

    end

endmodule

`default_nettype wire