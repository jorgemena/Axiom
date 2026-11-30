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
// Temporary output assignments

    // To-Do: Fix these values once established in the modules
    assign device_data = 8'h00;
    assign host_ready  = 1'b0;
    assign device_valid = 1'b0;

// ---------------------------------------------------------
// Unused signals
   
    // To-Do: connect these signals to internal modules
    wire _unused = &{ena, clk, rst_n, host_data,
                     host_valid, response_ready, 1'b0};

endmodule

`default_nettype wire