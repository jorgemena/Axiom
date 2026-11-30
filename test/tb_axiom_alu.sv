`timescale 1ns/1ps

module tb_axiom_alu;

    // --------------------------------------------
    // DUT inputs
    // --------------------------------------------

    logic [3:0]  operation;
    logic [15:0] operand_a;
    logic [15:0] operand_b;

    // --------------------------------------------
    // DUT output
    // --------------------------------------------

    logic [15:0] result;


    // --------------------------------------------
    // Instantiate ALU
    // --------------------------------------------

    axiom_alu dut (

        .operation(operation),

        .operand_a(operand_a),
        .operand_b(operand_b),

        .result(result)
    );


    // --------------------------------------------
    // Test helper
    // --------------------------------------------

    task automatic check_result(
        input logic [3:0]  test_operation,
        input logic [15:0] test_a,
        input logic [15:0] test_b,
        input logic [15:0] expected,
        input string       test_name
    );

        begin

            operation = test_operation;
            operand_a = test_a;
            operand_b = test_b;

            // Allow combinational logic to settle
            #10;

            if (result !== expected) begin

                $display("FAIL: %s", test_name);

                $display("  Operation : %h", operation);
                $display("  Operand A : %h", operand_a);
                $display("  Operand B : %h", operand_b);
                $display("  Expected  : %h", expected);
                $display("  Received  : %h", result);

                $fatal(1, "ALU test failed");

            end

            else begin

                $display("PASS: %s | Result = %h",
                         test_name, result);

            end

        end

    endtask


    // --------------------------------------------
    // Main test sequence
    // --------------------------------------------

    initial begin

        $display("----------------------------------");
        $display("       AXIOM ALU TESTBENCH");
        $display("----------------------------------");


        // ----------------------------------------
        // ADDITION
        // ----------------------------------------

        check_result(
            4'h3,
            16'd15,
            16'd25,
            16'd40,
            "ADD 15 + 25"
        );


        // ----------------------------------------
        // SUBTRACTION
        // ----------------------------------------

        check_result(
            4'h4,
            16'd40,
            16'd15,
            16'd25,
            "SUB 40 - 15"
        );


        // ----------------------------------------
        // SUBTRACTION UNDERFLOW
        // ----------------------------------------

        check_result(
            4'h4,
            16'd5,
            16'd10,
            16'hFFFB,
            "SUB 5 - 10"
        );


        // ----------------------------------------
        // BITWISE AND
        // ----------------------------------------

        check_result(
            4'h5,
            16'h00FF,
            16'h0F0F,
            16'h000F,
            "AND"
        );


        // ----------------------------------------
        // BITWISE OR
        // ----------------------------------------

        check_result(
            4'h6,
            16'h00FF,
            16'h0F0F,
            16'h0FFF,
            "OR"
        );


        // ----------------------------------------
        // BITWISE XOR
        // ----------------------------------------

        check_result(
            4'h7,
            16'h00FF,
            16'h0F0F,
            16'h0FF0,
            "XOR"
        );


        // ----------------------------------------
        // SHIFT LEFT
        // ----------------------------------------

        check_result(
            4'h8,
            16'h0003,
            16'd2,
            16'h000C,
            "SHL 3 by 2"
        );


        // ----------------------------------------
        // SHIFT RIGHT
        // ----------------------------------------

        check_result(
            4'h9,
            16'h00F0,
            16'd4,
            16'h000F,
            "SHR F0 by 4"
        );


        // ----------------------------------------
        // SHIFT LEFT BY ZERO
        // ----------------------------------------

        check_result(
            4'h8,
            16'h1234,
            16'd0,
            16'h1234,
            "SHL by zero"
        );


        // ----------------------------------------
        // SHIFT RIGHT BY ZERO
        // ----------------------------------------

        check_result(
            4'h9,
            16'h1234,
            16'd0,
            16'h1234,
            "SHR by zero"
        );


        // ----------------------------------------
        // SHIFT LEFT BY 15
        // ----------------------------------------

        check_result(
            4'h8,
            16'h0001,
            16'd15,
            16'h8000,
            "SHL by 15"
        );


        // ----------------------------------------
        // SHIFT RIGHT BY 15
        // ----------------------------------------

        check_result(
            4'h9,
            16'h8000,
            16'd15,
            16'h0001,
            "SHR by 15"
        );


        // ----------------------------------------
        // INVALID OPERATION
        // ----------------------------------------

        check_result(
            4'hF,
            16'h1234,
            16'h5678,
            16'h0000,
            "Invalid operation"
        );


        // ----------------------------------------
        // FINISH
        // ----------------------------------------

        $display("----------------------------------");
        $display(" ALL ALU TESTS PASSED");
        $display("----------------------------------");

        $finish;

    end

endmodule