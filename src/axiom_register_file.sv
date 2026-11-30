/*
 * Axiom - 16-bit Mathematical Processor
 * Register File
 *
 * Four 16-bit general-purpose registers:
 * R0, R1, R2, R3
 *
 * Features:
 * - Two asynchronous read ports
 * - One synchronous write port
 * - Active-low asynchronous reset
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module axiom_register_file (
    input  logic        clk,
    input  logic        rst_n,

    // Write port
    input  logic        write_enable,
    input  logic [1:0]  write_address,
    input  logic [15:0] write_data,

    // Read ports
    input  logic [1:0]  read_address_a,
    input  logic [1:0]  read_address_b,

    output logic [15:0] read_data_a,
    output logic [15:0] read_data_b,

    // All four registers exposed as one 64-bit bus
    output logic [63:0] registers_flat
);

    // ------------------------------------------------
    // 1. Internal register storage
    // ------------------------------------------------

    logic [15:0] registers [0:3];


    // ------------------------------------------------
    // 2. Synchronous register write
    //    Asynchronous active-low reset
    // ------------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            registers[0] <= 16'h0000;
            registers[1] <= 16'h0000;
            registers[2] <= 16'h0000;
            registers[3] <= 16'h0000;

        end

        else if (write_enable) begin

            registers[write_address] <= write_data;

        end

    end


    // ------------------------------------------------
    // 3. Asynchronous read ports
    // ------------------------------------------------

    always_comb begin

        read_data_a = registers[read_address_a];
        read_data_b = registers[read_address_b];

    end


    // ------------------------------------------------
    // 4. Flatten registers into a 64-bit output bus
    // ------------------------------------------------

    always_comb begin

        registers_flat = {
            registers[3],  // Bits [63:48] = R3
            registers[2],  // Bits [47:32] = R2
            registers[1],  // Bits [31:16] = R1
            registers[0]   // Bits [15:0]  = R0
        };

    end

endmodule

`default_nettype wire