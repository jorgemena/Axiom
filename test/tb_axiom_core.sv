`timescale 1ns/1ps

module tb_axiom_core;

    logic        clk;
    logic        rst_n;
    logic        program_write_enable;
    logic [2:0]  program_write_address;
    logic [15:0] program_write_data;
    logic [3:0]  program_length;
    logic        start;
    logic        busy;
    logic        done;
    logic [63:0] registers_flat;

    logic [15:0] case_program [0:7];
    integer      case_index;

    axiom_core dut (
        .clk                  (clk),
        .rst_n                (rst_n),
        .program_write_enable (program_write_enable),
        .program_write_address(program_write_address),
        .program_write_data   (program_write_data),
        .program_length       (program_length),
        .start                (start),
        .busy                 (busy),
        .done                 (done),
        .registers_flat       (registers_flat)
    );

    always #5 clk = ~clk;

    task automatic reset_core;
        begin
            rst_n                = 1'b0;
            program_write_enable = 1'b0;
            program_write_address = 3'd0;
            program_write_data   = 16'h0000;
            program_length       = 4'd0;
            start                = 1'b0;
            repeat (2) @(negedge clk);
            rst_n = 1'b1;
            @(negedge clk);
        end
    endtask

    task automatic write_word(
        input logic [2:0]  address,
        input logic [15:0] data
    );
        begin
            @(negedge clk);
            program_write_enable  = 1'b1;
            program_write_address = address;
            program_write_data    = data;
            @(negedge clk);
            program_write_enable  = 1'b0;
        end
    endtask

    task automatic start_program(input logic [3:0] length);
        begin
            @(negedge clk);
            program_length = length;
            start          = 1'b1;
            @(negedge clk);
            start          = 1'b0;
        end
    endtask

    task automatic check_flat(input logic [63:0] expected);
        begin
            if (registers_flat !== expected) begin
                $fatal(1, "Register check failed: expected=%h actual=%h",
                       expected, registers_flat);
            end
        end
    endtask

    task automatic load_case(input integer length);
        begin
            for (case_index = 0; case_index < length;
                 case_index = case_index + 1) begin
                write_word(case_index[2:0], case_program[case_index]);
            end
        end
    endtask

    task automatic run_case(
        input integer      length,
        input logic [63:0] expected
    );
        begin
            reset_core;
            load_case(length);
            start_program(length[3:0]);
            wait (busy);
            wait (done);
            @(negedge clk);
            check_flat(expected);
        end
    endtask

    initial begin
        clk                  = 1'b0;
        rst_n                = 1'b0;
        program_write_enable = 1'b0;
        program_write_address = 3'd0;
        program_write_data   = 16'h0000;
        program_length       = 4'd0;
        start                = 1'b0;

        reset_core;

        if ((busy !== 1'b0) || (done !== 1'b0) ||
            (registers_flat !== 64'h0000_0000_0000_0000)) begin
            $fatal(1, "Reset state failed");
        end

        start_program(4'd0);
        repeat (3) @(negedge clk);
        if ((busy !== 1'b0) || (done !== 1'b0)) begin
            $fatal(1, "Zero-length program started");
        end

        start_program(4'd9);
        repeat (3) @(negedge clk);
        if ((busy !== 1'b0) || (done !== 1'b0)) begin
            $fatal(1, "Oversized program started");
        end

        write_word(3'd0, 16'h100F);
        write_word(3'd1, 16'h1419);
        write_word(3'd2, 16'h2800);
        write_word(3'd3, 16'h3900);
        write_word(3'd4, 16'h2E00);
        write_word(3'd5, 16'h4C00);
        write_word(3'd6, 16'h0000);

        start_program(4'd7);
        wait (busy);
        wait (done);
        @(negedge clk);
        check_flat(64'h0019_0028_0019_000F);

        reset_core;

        write_word(3'd0, 16'h1070);
        write_word(3'd1, 16'h1404);
        write_word(3'd2, 16'h5900);
        write_word(3'd3, 16'h6C00);
        write_word(3'd4, 16'h7D00);
        write_word(3'd5, 16'h8100);
        write_word(3'd6, 16'h9900);
        write_word(3'd7, 16'h0000);

        start_program(4'd8);
        wait (busy);
        wait (done);
        @(negedge clk);
        check_flat(64'h0074_0000_0004_0700);

        reset_core;

        write_word(3'd0, 16'h1005);
        write_word(3'd1, 16'h0000);
        write_word(3'd2, 16'h1409);

        start_program(4'd3);
        wait (busy);
        wait (done);
        @(negedge clk);
        check_flat(64'h0000_0000_0000_0005);

        reset_core;

        write_word(3'd0, 16'h10FF);
        write_word(3'd1, 16'h147F);

        start_program(4'd2);
        wait (busy);
        wait (done);
        @(negedge clk);
        check_flat(64'h0000_0000_007F_FFFF);

        case_program[0] = 16'h1003;
        case_program[1] = 16'h1405;
        case_program[2] = 16'h1807;
        case_program[3] = 16'h1C09;
        case_program[4] = 16'h3900;
        case_program[5] = 16'h0000;
        run_case(6, 64'h0009_000C_0005_0003);

        case_program[0] = 16'h1003;
        case_program[1] = 16'h1405;
        case_program[2] = 16'h1807;
        case_program[3] = 16'h1C09;
        case_program[4] = 16'h4900;
        case_program[5] = 16'h0000;
        run_case(6, 64'h0009_0002_0005_0003);

        case_program[0] = 16'h1003;
        case_program[1] = 16'h1405;
        case_program[2] = 16'h1807;
        case_program[3] = 16'h1C09;
        case_program[4] = 16'h5900;
        case_program[5] = 16'h0000;
        run_case(6, 64'h0009_0005_0005_0003);

        case_program[0] = 16'h1003;
        case_program[1] = 16'h1405;
        case_program[2] = 16'h1807;
        case_program[3] = 16'h1C09;
        case_program[4] = 16'h6900;
        case_program[5] = 16'h0000;
        run_case(6, 64'h0009_0007_0005_0003);

        case_program[0] = 16'h1003;
        case_program[1] = 16'h1405;
        case_program[2] = 16'h1807;
        case_program[3] = 16'h1C09;
        case_program[4] = 16'h7900;
        case_program[5] = 16'h0000;
        run_case(6, 64'h0009_0002_0005_0003);

        case_program[0] = 16'h1003;
        case_program[1] = 16'h1405;
        case_program[2] = 16'h1807;
        case_program[3] = 16'h1C09;
        case_program[4] = 16'h8900;
        case_program[5] = 16'h0000;
        run_case(6, 64'h0009_00E0_0005_0003);

        case_program[0] = 16'h1003;
        case_program[1] = 16'h1405;
        case_program[2] = 16'h1807;
        case_program[3] = 16'h1C09;
        case_program[4] = 16'h9900;
        case_program[5] = 16'h0000;
        run_case(6, 64'h0009_0000_0005_0003);

        case_program[0] = 16'h1003;
        case_program[1] = 16'h1405;
        case_program[2] = 16'h1807;
        case_program[3] = 16'h1C09;
        case_program[4] = 16'h2900;
        case_program[5] = 16'h0000;
        run_case(6, 64'h0009_0005_0005_0003);

        $display("AXIOM CORE TESTS PASSED");
        $finish;
    end

endmodule
