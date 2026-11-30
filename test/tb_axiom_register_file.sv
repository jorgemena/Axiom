`timescale 1ns/1ps

module tb_axiom_register_file;

    logic        clk;
    logic        rst_n;
    logic        write_enable;
    logic [1:0]  write_address;
    logic [15:0] write_data;
    logic [1:0]  read_address_a;
    logic [1:0]  read_address_b;
    logic [15:0] read_data_a;
    logic [15:0] read_data_b;
    logic [63:0] registers_flat;

    axiom_register_file dut (
        .clk            (clk),
        .rst_n          (rst_n),
        .write_enable   (write_enable),
        .write_address  (write_address),
        .write_data     (write_data),
        .read_address_a (read_address_a),
        .read_address_b (read_address_b),
        .read_data_a    (read_data_a),
        .read_data_b    (read_data_b),
        .registers_flat (registers_flat)
    );

    always #5 clk = ~clk;

    task automatic write_register(
        input logic [1:0]  address,
        input logic [15:0] data
    );
        begin
            @(negedge clk);
            write_enable  = 1'b1;
            write_address = address;
            write_data    = data;
            @(negedge clk);
            write_enable  = 1'b0;
        end
    endtask

    initial begin
        clk             = 1'b0;
        rst_n           = 1'b0;
        write_enable    = 1'b0;
        write_address   = 2'd0;
        write_data      = 16'h0000;
        read_address_a  = 2'd0;
        read_address_b  = 2'd0;

        #12;
        if (registers_flat !== 64'h0000_0000_0000_0000) begin
            $fatal(1, "Reset failed: registers_flat=%h", registers_flat);
        end

        if ((read_data_a !== 16'h0000) || (read_data_b !== 16'h0000)) begin
            $fatal(1, "Reset read ports failed: A=%h B=%h",
                   read_data_a, read_data_b);
        end

        rst_n = 1'b1;
        @(negedge clk);

        write_register(2'd0, 16'h000F);
        write_register(2'd1, 16'h0019);
        write_register(2'd2, 16'h0028);
        write_register(2'd3, 16'h0019);

        if (registers_flat !== 64'h0019_0028_0019_000F) begin
            $fatal(1, "Flattened output failed: %h", registers_flat);
        end

        read_address_a = 2'd2;
        read_address_b = 2'd0;
        #1;
        if ((read_data_a !== 16'h0028) || (read_data_b !== 16'h000F)) begin
            $fatal(1, "Read port test 1 failed: A=%h B=%h",
                   read_data_a, read_data_b);
        end

        read_address_a = 2'd3;
        read_address_b = 2'd1;
        #1;
        if ((read_data_a !== 16'h0019) || (read_data_b !== 16'h0019)) begin
            $fatal(1, "Read port test 2 failed: A=%h B=%h",
                   read_data_a, read_data_b);
        end

        @(negedge clk);
        rst_n = 1'b0;
        #1;
        if (registers_flat !== 64'h0000_0000_0000_0000) begin
            $fatal(1, "Asynchronous reset failed: %h", registers_flat);
        end

        $display("AXIOM REGISTER FILE TESTS PASSED");
        $finish;
    end

endmodule
