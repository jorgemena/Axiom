/*
 * Copyright (c) 2026 Jorge Mêna & Sara Batista
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_jorgemena_axiom (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs

    input  wire [7:0] uio_in,  // Bidirectional pins: input path
    output wire [7:0] uio_out, // Bidirectional pins: output path
    output wire [7:0] uio_oe,  // Bidirectional pins: output enable

    input  wire       ena,     // Design enable
    input  wire       clk,     // Clock input
    input  wire       rst_n    // Active-low reset
);

// ---------------------------------------------------------
// Internal host-interface signals

    wire [7:0] host_data;
    wire [7:0] device_data;

    wire host_valid;
    wire host_ready;

    wire device_valid;
    wire response_ready;

// ---------------------------------------------------------
// Internal core/host-interface signals

    wire        program_write_enable;
    wire [2:0]  program_write_address;
    wire [15:0] program_write_data;
    wire [3:0]  program_length;

    wire        start;
    wire        busy;
    wire        done;
    wire [63:0] registers_flat;

// ---------------------------------------------------------
// TinyTapeout GPIO inputs to Axiom signals map

    assign host_data = ui_in;             // External host data inputs

    assign host_valid     = uio_in[0];    // Bidir lost handshake signals
    assign response_ready = uio_in[3];    // Bidir lost handshake signals

// ---------------------------------------------------------
// Axiom signals to TinyTapeout GPIO outputs map

    assign uo_out = device_data;          // Axiom data output > External Host

    // Bidirectional output pins = handshake signals.
    assign uio_out[0] = 1'b0;             // Unused
    assign uio_out[1] = host_ready;       // Axiom can receive data
    assign uio_out[2] = device_valid;     // Axiom has response data
    assign uio_out[3] = 1'b0;             // Unused

    assign uio_out[7:4] = 4'b0000;        // Unused bidir outputs


// ---------------------------------------------------------
// Configure bidirectional pin directions

    assign uio_oe = 8'b00000110;          // All remaining bidir pins are inputs


// ---------------------------------------------------------
// Host interface

    axiom_host_interface host_interface (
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

// ---------------------------------------------------------
// Processor core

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

// ---------------------------------------------------------
// Unused signals

    wire _unused = &{ena, clk, rst_n, host_data,
                     host_valid, response_ready, busy, 1'b0};

endmodule

`default_nettype wire