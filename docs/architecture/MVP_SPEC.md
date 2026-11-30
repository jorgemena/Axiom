# Axiom — MVP Architecture Specification

## 1. Project Overview

Axiom is a compact programmable mathematical processor.
An external host loads a sequence of instructions, starts
execution, and retrieves the resulting register values.

The host is responsible only for program loading and result
retrieval. Instruction execution and arithmetic take place
inside the ASIC.

## 2. Design Parameters

- Datapath: 16-bit
- Registers: 4 × 16-bit
- Instruction width: 16-bit
- Instruction memory: 8 words
- Program counter: 3-bit
- Architecture: accumulator-style two-operand ISA
- Execution: sequential
- ALU: combinational
- Host interface: GPIO valid/ready handshake

## 3. Instruction Format

[Insert the 16-bit instruction format from Section 5.]

## 4. Instruction Set

[Insert the opcode table from Section 5.]

## 5. Register File

R0, R1, R2 and R3.
All registers are 16 bits wide.

## 6. Host Interface

- ui_in[7:0]: host data
- uo_out[7:0]: device data
- uio[0]: host_valid
- uio[1]: host_ready
- uio[2]: device_valid
- uio[3]: response_ready

## 7. Host Protocol

LOAD_PROGRAM = 0x01
EXECUTE = 0x02

Instruction bytes are transferred low byte first.
Results are returned low byte first.

## 8. Execution

IDLE -> FETCH -> DECODE -> EXECUTE -> WRITEBACK -> FETCH

HALT terminates execution.

## 9. Demonstration Program

LOADI R0, 15
LOADI R1, 25
MOV R2, R0
ADD R2, R1
MOV R3, R2
SUB R3, R0
HALT

Expected:
R0 = 15
R1 = 25
R2 = 40
R3 = 25