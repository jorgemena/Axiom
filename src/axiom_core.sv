/*
 * Axiom - 16-bit Mathematical Processor
 * Processor Core
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module axiom_core (
    input  logic        clk,
    input  logic        rst_n,

    input  logic        program_write_enable,
    input  logic [2:0]  program_write_address,
    input  logic [15:0] program_write_data,
    input  logic [3:0]  program_length,

    input  logic        start,
    output logic        busy,
    output logic        done,

    output logic [63:0] registers_flat
);

    localparam logic [1:0] ST_IDLE      = 2'd0;
    localparam logic [1:0] ST_FETCH     = 2'd1;
    localparam logic [1:0] ST_EXECUTE   = 2'd2;
    localparam logic [1:0] ST_WRITEBACK = 2'd3;

    logic [1:0]  state;
    logic [2:0]  program_counter;
    logic [3:0]  active_program_length;
    logic [15:0] instruction_register;
    logic [15:0] program_memory [0:7];

    logic [15:0] read_data_rd;
    logic [15:0] read_data_rs;
    logic [15:0] alu_result;
    logic [15:0] rf_write_data;
    logic        rf_write_enable;
    logic [3:0]  next_pc;

    integer i;

    assign next_pc = {1'b0, program_counter} + 4'd1;

    axiom_register_file register_file (
        .clk            (clk),
        .rst_n          (rst_n),
        .write_enable   (rf_write_enable),
        .write_address  (instruction_register[11:10]),
        .write_data     (rf_write_data),
        .read_address_a (instruction_register[11:10]),
        .read_address_b (instruction_register[9:8]),
        .read_data_a    (read_data_rd),
        .read_data_b    (read_data_rs),
        .registers_flat (registers_flat)
    );

    axiom_alu alu (
        .operation (instruction_register[15:12]),
        .operand_a (read_data_rd),
        .operand_b (read_data_rs),
        .result    (alu_result)
    );

    always_comb begin
        rf_write_enable = 1'b0;
        rf_write_data   = 16'h0000;

        if (state == ST_WRITEBACK) begin
            case (instruction_register[15:12])
                4'h1: begin
                    rf_write_enable = 1'b1;
                    rf_write_data   = {{8{instruction_register[7]}},
                                       instruction_register[7:0]};
                end

                4'h2: begin
                    rf_write_enable = 1'b1;
                    rf_write_data   = read_data_rs;
                end

                4'h3, 4'h4, 4'h5, 4'h6, 4'h7, 4'h8, 4'h9: begin
                    rf_write_enable = 1'b1;
                    rf_write_data   = alu_result;
                end

                default: begin
                    rf_write_enable = 1'b0;
                    rf_write_data   = 16'h0000;
                end
            endcase
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 8; i = i + 1) begin
                program_memory[i] <= 16'h0000;
            end

            state                 <= ST_IDLE;
            program_counter       <= 3'd0;
            active_program_length <= 4'd0;
            instruction_register  <= 16'h0000;
            busy                  <= 1'b0;
            done                  <= 1'b0;
        end

        else begin
            if ((state == ST_IDLE) && program_write_enable) begin
                program_memory[program_write_address] <= program_write_data;
            end

            case (state)
                ST_IDLE: begin
                    if (start && (program_length >= 4'd1) &&
                        (program_length <= 4'd8)) begin
                        active_program_length <= program_length;
                        program_counter       <= 3'd0;
                        state                 <= ST_FETCH;
                        busy                  <= 1'b1;
                        done                  <= 1'b0;
                    end

                    else begin
                        done <= 1'b0;
                    end
                end

                ST_FETCH: begin
                    instruction_register <= program_memory[program_counter];
                    state                <= ST_EXECUTE;
                end

                ST_EXECUTE: begin
                    state <= ST_WRITEBACK;
                end

                ST_WRITEBACK: begin
                    if ((instruction_register[15:12] == 4'h0) ||
                        (next_pc >= active_program_length)) begin
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end

                    else begin
                        program_counter <= program_counter + 3'd1;
                        state           <= ST_FETCH;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                    busy  <= 1'b0;
                    done  <= 1'b0;
                end
            endcase
        end
    end

endmodule

`default_nettype wire
