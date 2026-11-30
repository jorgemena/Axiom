/*
 * Axiom - 16-bit Mathematical Processor
 * Host Interface
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module axiom_host_interface (
    input  logic        clk,
    input  logic        rst_n,

    input  logic [7:0]  host_data,
    input  logic        host_valid,
    output logic        host_ready,

    input  logic        response_ready,
    output logic [7:0]  device_data,
    output logic        device_valid,

    output logic        program_write_enable,
    output logic [2:0]  program_write_address,
    output logic [15:0] program_write_data,
    output logic [3:0]  program_length,

    output logic        start,
    input  logic        done,
    input  logic [63:0] registers_flat
);

    localparam logic [2:0] ST_CMD       = 3'd0;
    localparam logic [2:0] ST_LENGTH    = 3'd1;
    localparam logic [2:0] ST_INSTR_LO  = 3'd2;
    localparam logic [2:0] ST_INSTR_HI  = 3'd3;
    localparam logic [2:0] ST_WAIT_DONE = 3'd4;
    localparam logic [2:0] ST_SEND      = 3'd5;

    localparam logic [7:0] CMD_LOAD_PROGRAM = 8'h01;
    localparam logic [7:0] CMD_EXECUTE      = 8'h02;

    logic [2:0]  state;
    logic [3:0]  program_length_reg;
    logic        program_loaded;
    logic [2:0]  write_address;
    logic [3:0]  words_remaining;
    logic [7:0]  low_byte;
    logic        start_reg;
    logic [63:0] result_register;
    logic [2:0]  send_index;

    assign host_ready = (state == ST_CMD) ||
                        (state == ST_LENGTH) ||
                        (state == ST_INSTR_LO) ||
                        (state == ST_INSTR_HI);

    assign device_valid = (state == ST_SEND);

    always_comb begin
        device_data = 8'h00;

        if (state == ST_SEND) begin
            device_data = result_register[{send_index, 3'b000} +: 8];
        end
    end

    assign program_write_enable = (state == ST_INSTR_HI) &&
                                  host_valid &&
                                  host_ready;

    assign program_write_address = write_address;
    assign program_write_data    = {host_data, low_byte};
    assign program_length        = program_length_reg;
    assign start                 = start_reg;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state              <= ST_CMD;
            program_length_reg <= 4'd0;
            program_loaded     <= 1'b0;
            write_address      <= 3'd0;
            words_remaining    <= 4'd0;
            low_byte           <= 8'h00;
            start_reg          <= 1'b0;
            result_register    <= 64'd0;
            send_index         <= 3'd0;
        end

        else begin
            start_reg <= 1'b0;

            case (state)
                ST_CMD: begin
                    if (host_valid && host_ready) begin
                        if (host_data == CMD_LOAD_PROGRAM) begin
                            program_loaded     <= 1'b0;
                            program_length_reg <= 4'd0;
                            write_address      <= 3'd0;
                            state              <= ST_LENGTH;
                        end

                        else if (host_data == CMD_EXECUTE) begin
                            if (program_loaded) begin
                                start_reg <= 1'b1;
                                state     <= ST_WAIT_DONE;
                            end
                        end
                    end
                end

                ST_LENGTH: begin
                    if (host_valid && host_ready) begin
                        if ((host_data >= 8'd1) && (host_data <= 8'd8)) begin
                            program_length_reg <= host_data[3:0];
                            words_remaining    <= host_data[3:0];
                            write_address      <= 3'd0;
                            low_byte           <= 8'h00;
                            state              <= ST_INSTR_LO;
                        end

                        else begin
                            program_length_reg <= 4'd0;
                            program_loaded     <= 1'b0;
                            state              <= ST_CMD;
                        end
                    end
                end

                ST_INSTR_LO: begin
                    if (host_valid && host_ready) begin
                        low_byte <= host_data;
                        state    <= ST_INSTR_HI;
                    end
                end

                ST_INSTR_HI: begin
                    if (host_valid && host_ready) begin
                        write_address <= write_address + 3'd1;

                        if (words_remaining == 4'd1) begin
                            words_remaining <= 4'd0;
                            program_loaded  <= 1'b1;
                            state           <= ST_CMD;
                        end

                        else begin
                            words_remaining <= words_remaining - 4'd1;
                            state           <= ST_INSTR_LO;
                        end
                    end
                end

                ST_WAIT_DONE: begin
                    if (done) begin
                        result_register <= registers_flat;
                        send_index      <= 3'd0;
                        state           <= ST_SEND;
                    end
                end

                ST_SEND: begin
                    if (device_valid && response_ready) begin
                        if (send_index == 3'd7) begin
                            send_index <= 3'd0;
                            state      <= ST_CMD;
                        end

                        else begin
                            send_index <= send_index + 3'd1;
                        end
                    end
                end

                default: begin
                    state <= ST_CMD;
                end
            endcase
        end
    end

endmodule

`default_nettype wire
