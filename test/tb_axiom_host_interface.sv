`timescale 1ns/1ps

module tb_axiom_host_interface;

    logic        clk;
    logic        rst_n;
    logic [7:0]  host_data;
    logic        host_valid;
    logic        host_ready;
    logic        response_ready;
    logic [7:0]  device_data;
    logic        device_valid;
    logic        program_write_enable;
    logic [2:0]  program_write_address;
    logic [15:0] program_write_data;
    logic [3:0]  program_length;
    logic        start;
    logic        busy;
    logic        done;
    logic [63:0] registers_flat;

    logic [7:0] expected [0:7];
    logic [7:0] received_byte;
    integer     k;

    axiom_host_interface host (
        .clk                  (clk),
        .rst_n                (rst_n),
        .host_data            (host_data),
        .host_valid           (host_valid),
        .host_ready           (host_ready),
        .response_ready       (response_ready),
        .device_data          (device_data),
        .device_valid         (device_valid),
        .program_write_enable (program_write_enable),
        .program_write_address(program_write_address),
        .program_write_data   (program_write_data),
        .program_length       (program_length),
        .start                (start),
        .done                 (done),
        .registers_flat       (registers_flat)
    );

    axiom_core core (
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

    task automatic reset_dut;
        begin
            rst_n          = 1'b0;
            host_data      = 8'h00;
            host_valid     = 1'b0;
            response_ready = 1'b0;
            repeat (3) @(negedge clk);
            rst_n = 1'b1;
            repeat (2) @(negedge clk);
        end
    endtask

    task automatic send_byte(input logic [7:0] value);
        begin
            @(negedge clk);

            while (!host_ready) begin
                @(negedge clk);
            end

            host_data  = value;
            host_valid = 1'b1;
            @(posedge clk);
            @(negedge clk);
            host_valid = 1'b0;
            host_data  = 8'h00;
        end
    endtask

    task automatic send_word(input logic [15:0] word);
        begin
            send_byte(word[7:0]);
            send_byte(word[15:8]);
        end
    endtask

    task automatic send_byte_data_first(input logic [7:0] value);
        begin
            @(negedge clk);
            host_data  = value;
            host_valid = 1'b0;
            repeat (3) @(negedge clk);

            while (!host_ready) begin
                @(negedge clk);
            end

            host_valid = 1'b1;
            @(posedge clk);
            @(negedge clk);
            host_valid = 1'b0;
            host_data  = 8'h00;
        end
    endtask

    task automatic receive_byte(
        input  integer      stall_cycles,
        output logic [7:0]  value
    );
        begin
            while (!device_valid) begin
                @(negedge clk);
            end

            value = device_data;

            repeat (stall_cycles) begin
                @(negedge clk);

                if (!device_valid) begin
                    $fatal(1, "device_valid dropped during backpressure");
                end

                if (device_data !== value) begin
                    $fatal(1, "device_data changed during backpressure");
                end
            end

            @(negedge clk);
            response_ready = 1'b1;
            @(posedge clk);
            @(negedge clk);
            response_ready = 1'b0;
        end
    endtask

    task automatic receive_results;
        begin
            for (k = 0; k < 8; k = k + 1) begin
                receive_byte(k % 3, received_byte);

                if (received_byte !== expected[k]) begin
                    $fatal(1, "Result byte %0d failed: expected=%h actual=%h",
                           k, expected[k], received_byte);
                end
            end

            repeat (2) @(negedge clk);

            if (device_valid || !host_ready) begin
                $fatal(1, "Interface did not return to command reception");
            end
        end
    endtask

    initial begin
        clk = 1'b0;

        reset_dut;

        if ((device_valid !== 1'b0) || (host_ready !== 1'b1)) begin
            $fatal(1, "Reset state failed");
        end

        send_byte(8'h02);
        @(negedge clk);

        if (!host_ready) begin
            $fatal(1, "host_ready low unexpectedly");
        end

        send_byte(8'h01);
        send_byte(8'h00);
        repeat (3) @(negedge clk);

        if (device_valid || !host_ready) begin
            $fatal(1, "Invalid zero length not safely rejected");
        end

        send_byte(8'h01);
        send_byte(8'h09);
        repeat (3) @(negedge clk);

        if (device_valid || !host_ready) begin
            $fatal(1, "Invalid oversized length not safely rejected");
        end

        send_byte(8'h55);
        repeat (2) @(negedge clk);

        if (device_valid || !host_ready) begin
            $fatal(1, "Unknown command not safely ignored");
        end

        send_byte(8'h01);
        send_byte(8'd7);
        send_word(16'h100F);
        send_word(16'h1419);
        send_word(16'h2800);
        send_word(16'h3900);
        send_word(16'h2E00);
        send_word(16'h4C00);
        send_word(16'h0000);

        send_byte(8'h02);
        @(negedge clk);

        if (host_ready) begin
            $fatal(1, "host_ready high during execution");
        end

        expected[0] = 8'h0F;
        expected[1] = 8'h00;
        expected[2] = 8'h19;
        expected[3] = 8'h00;
        expected[4] = 8'h28;
        expected[5] = 8'h00;
        expected[6] = 8'h19;
        expected[7] = 8'h00;
        receive_results;

        send_byte(8'h02);
        receive_results;

        send_byte_data_first(8'h01);
        send_byte(8'd8);
        send_word(16'h1001);
        send_word(16'h1402);
        send_word(16'h1803);
        send_word(16'h1C04);
        send_word(16'h3900);
        send_word(16'h7D00);
        send_word(16'h8100);
        send_word(16'h0000);

        send_byte(8'h02);

        expected[0] = 8'h04;
        expected[1] = 8'h00;
        expected[2] = 8'h02;
        expected[3] = 8'h00;
        expected[4] = 8'h05;
        expected[5] = 8'h00;
        expected[6] = 8'h06;
        expected[7] = 8'h00;
        receive_results;

        send_byte(8'h01);
        send_byte(8'd3);
        send_word(16'h1001);

        @(negedge clk);
        rst_n = 1'b0;
        repeat (3) @(negedge clk);
        rst_n = 1'b1;
        repeat (2) @(negedge clk);

        if (device_valid || !host_ready || start) begin
            $fatal(1, "Reset during communication failed");
        end

        if (registers_flat !== 64'h0000_0000_0000_0000) begin
            $fatal(1, "Registers not cleared by reset");
        end

        send_byte(8'h01);
        send_byte(8'd2);
        send_word(16'h102A);
        send_word(16'h0000);
        send_byte(8'h02);

        expected[0] = 8'h2A;
        expected[1] = 8'h00;
        expected[2] = 8'h00;
        expected[3] = 8'h00;
        expected[4] = 8'h00;
        expected[5] = 8'h00;
        expected[6] = 8'h00;
        expected[7] = 8'h00;
        receive_results;

        $display("AXIOM HOST INTERFACE TESTS PASSED");
        $finish;
    end

endmodule
