# 5-Stage Pipelined RISC-V Processor — Team Specification

**Purpose:** This document is the single shared reference for all four team members. Read it before writing Verilog or asking an AI tool to generate code. The same architecture, signal names, widths, instruction subset, and rules must be used by everyone.

**Language:** Verilog-2001 (`.v` files)  
**Target:** Simulation only; no FPGA board is required  
**Architecture:** 64-bit data path, 32-bit RISC-V instructions, classic 5-stage in-order pipeline  
**Pipeline:** IF → ID → EX → MEM → WB

---

## 0. IMPORTANT: What the official project asks for

The course file **Project Guidelines.pdf** describes a **Single-Cycle RISC-V Processor as the required project**. Its Section 10.1 lists the **Pipelined Processor as an optional bonus task**. Therefore:

1. Do not accidentally replace the required single-cycle deliverable with only a pipeline implementation.
2. Unless the instructor explicitly told your team that the pipeline is the main required implementation, first complete and verify the required single-cycle processor, then use this document for the pipeline bonus.
3. If the instructor explicitly approved or assigned the pipelined processor as your main design, use the architecture and division below as your team's agreed implementation contract.

This document specifies the pipeline extension. It does not change the official course requirements or grading instructions.

---

## 1. The processor we are building

A processor executes instructions. In this project, every instruction is 32 bits, while registers and data values are 64 bits because the required memory instructions are `ld` and `sd`.

A **single-cycle** processor completes one whole instruction in one long clock cycle. A **pipelined** processor splits the work into five stages. Different instructions can occupy different stages during the same clock cycle.

### 1.1 The five stages

| Stage | Full name | What happens | Main output |
|---|---|---|---|
| IF | Instruction Fetch | Use the PC to fetch an instruction from Instruction Memory. Calculate the sequential address `PC + 4`. | Current instruction and its PC |
| ID | Instruction Decode | Decode the instruction, read `rs1` and `rs2` from the Register File, generate the immediate, and generate control signals. | Operand values, immediate, control signals |
| EX | Execute | Select/forward operands, perform the ALU operation, calculate memory addresses, and resolve branches. | ALU result, store data, branch decision/target |
| MEM | Memory Access | Read from or write to Data Memory for `ld` and `sd`. Other instructions simply pass their ALU result forward. | Memory read data or passed-through ALU result |
| WB | Write Back | Select the value to write into the destination register. | Register File write data |

### 1.2 Why pipeline registers are necessary

The stages operate on different instructions at the same time. A pipeline register sits between every pair of stages and remembers the information needed by the next stage at the clock edge.

```text
PC -> IF -> [IF_ID] -> ID -> [ID_EX] -> EX -> [EX_MEM] -> MEM -> [MEM_WB] -> WB
 ^                                                                              |
 |-------------------------- Register File write-back -------------------------|
```

The four pipeline registers are **IF_ID**, **ID_EX**, **EX_MEM**, and **MEM_WB**. They are not optional. They are the boundaries that make the pipeline work.

### 1.3 One simple example

Consider these instructions:

```asm
addi x1, x0, 5
addi x2, x0, 7
add  x3, x1, x2
```

Their stages overlap like this:

| Clock cycle | Instruction 1 | Instruction 2 | Instruction 3 |
|---:|---|---|---|
| 1 | IF | — | — |
| 2 | ID | IF | — |
| 3 | EX | ID | IF |
| 4 | MEM | EX | ID |
| 5 | WB | MEM | EX |
| 6 | — | WB | MEM |
| 7 | — | — | WB |

The `add` needs values produced by earlier instructions. The processor must handle that dependency using **forwarding**. Pipeline problems like this are called **hazards**; Section 7 explains the rules we will implement.

---

## 2. Fixed design decisions — do not change these independently

These decisions are the team's contract. If a change is needed, discuss it with all four members and update this file before changing code.

| Item | Agreed choice |
|---|---|
| ISA style | RISC-V, 32-bit instruction encoding |
| Data/register width (`XLEN`) | 64 bits |
| Number of integer registers | 32 (`x0` through `x31`) |
| Register `x0` | Always reads as zero; writes are ignored |
| PC width | 64 bits |
| Sequential PC step | `PC + 4` |
| Pipeline stages | IF, ID, EX, MEM, WB |
| Pipeline type | In-order, single-issue, one instruction fetched per cycle when not stalled |
| Memories | Separate Instruction Memory and Data Memory (Harvard style) |
| Branch resolution | EX stage |
| Branch policy | No prediction; predict sequential `PC + 4`; flush younger instructions when branch is taken |
| Data hazard policy | Forwarding plus one-cycle stall for a load-use dependency |
| Reset | Active-high, synchronous reset |
| Pipeline bubbles | `valid = 0`; control signals must be zero for a bubble |
| Verilog | Verilog-2001; use `.v`, not SystemVerilog-only syntax |

### 2.1 Supported instruction subset

Implement this subset first. Do not add extra instructions until all of these work and the team agrees to extend the design.

| Type | Required instructions | Main behavior |
|---|---|---|
| R-type | `add`, `sub`, `and`, `or`, `xor`, `sll`, `srl` | Read two registers, perform ALU operation, write `rd` |
| I-type arithmetic | `addi`, `andi`, `ori`, `xori` | Read `rs1`, use sign-extended immediate, write `rd` |
| I-type shift | `slli`, `srli` | Shift `rs1` by the immediate shift amount, write `rd` |
| Load | `ld` | Address = `rs1 + immediate`; read 64-bit memory value; write `rd` |
| Store | `sd` | Address = `rs1 + immediate`; write `rs2` value to memory |
| Branch | `beq`, `blt` | Compare `rs1` and `rs2`; if condition is true, branch to target |

**Not included in the first version:** `jal`, `jalr`, `lui`, `auipc`, `bne`, `bge`, exceptions, interrupts, caches, branch prediction, compressed instructions, and arithmetic right shift (`sra`). These can be extensions only after the required subset passes all tests.

### 2.2 Instruction encoding and control decode table

All instructions use standard 32-bit RISC-V field positions. The Control Unit must decode these fields consistently.

| Instruction | `opcode[6:0]` | `funct3` | `funct7` / shift constraint | `ALUControl` or branch control |
|---|---|---|---|---|
| `add` | `0110011` | `000` | `0000000` | ADD (`0010`) |
| `sub` | `0110011` | `000` | `0100000` | SUB (`0110`) |
| `and` | `0110011` | `111` | `0000000` | AND (`0000`) |
| `or` | `0110011` | `110` | `0000000` | OR (`0001`) |
| `xor` | `0110011` | `100` | `0000000` | XOR (`0011`) |
| `sll` | `0110011` | `001` | `0000000` | SLL (`0100`) |
| `srl` | `0110011` | `101` | `0000000` | SRL (`0101`) |
| `addi` | `0010011` | `000` | — | ADD (`0010`) |
| `andi` | `0010011` | `111` | — | AND (`0000`) |
| `ori` | `0010011` | `110` | — | OR (`0001`) |
| `xori` | `0010011` | `100` | — | XOR (`0011`) |
| `slli` | `0010011` | `001` | `instruction[31:26] = 000000` | SLL (`0100`) |
| `srli` | `0010011` | `101` | `instruction[31:26] = 000000` | SRL (`0101`) |
| `ld` | `0000011` | `011` | — | ADD (`0010`), `MemRead=1` |
| `sd` | `0100011` | `011` | — | ADD (`0010`), `MemWrite=1` |
| `beq` | `1100011` | `000` | — | `BranchEQ=1`, compare equal |
| `blt` | `1100011` | `100` | — | `BranchLT=1`, signed less-than |

Control signal defaults are all zero. Apply these rows only for a valid supported instruction:

| Instruction class | `RegWrite` | `MemRead` | `MemWrite` | `MemToReg` | `ALUSrc` | Branch control | `uses_rs1` | `uses_rs2` |
|---|---:|---:|---:|---:|---:|---|---:|---:|
| R-type | 1 | 0 | 0 | 0 | 0 | none | 1 | 1 |
| I-type arithmetic/shift | 1 | 0 | 0 | 0 | 1 | none | 1 | 0 |
| `ld` | 1 | 1 | 0 | 1 | 1 | none | 1 | 0 |
| `sd` | 0 | 0 | 1 | X | 1 | none | 1 | 1 |
| `beq` | 0 | 0 | 0 | X | 0 | `BranchEQ=1` | 1 | 1 |
| `blt` | 0 | 0 | 0 | X | 0 | `BranchLT=1` | 1 | 1 |

`X` means the value is unused for that instruction; for safe RTL, set the output to zero. `MemToReg=1` for `ld`, and `MemToReg=0` for ALU-result instructions.

### 2.3 Immediate rules

The Immediate Generator receives the full 32-bit instruction and produces a 64-bit immediate.

| Instruction format | Instructions | Required immediate |
|---|---|---|
| I-type | `addi`, `andi`, `ori`, `xori`, `ld` | Sign-extend `instruction[31:20]` (12 bits) to 64 bits |
| I-shift | `slli`, `srli` | Zero-extend `instruction[25:20]` (6-bit shift amount) to 64 bits; the ALU uses `B[5:0]` |
| S-type | `sd` | `{{52{instruction[31]}}, instruction[31:25], instruction[11:7]}` |
| B-type | `beq`, `blt` | `{{51{instruction[31]}}, instruction[31], instruction[7], instruction[30:25], instruction[11:8], 1'b0}`; branch target is `instruction_PC + immediate` |

**Important:** The B-type immediate already includes its low zero bit. Do not shift it left by one again in the EX stage.

### 2.4 Memory model

- Instruction Memory stores 32-bit instructions. Use a small simulation memory, for example 256 instruction entries.
- Data Memory stores 64-bit values. Use a small simulation memory, for example 256 entries of 64 bits each.
- Data addresses are **byte addresses**. Since `ld` and `sd` access 8 bytes, require 8-byte-aligned addresses in the first version (`address[2:0] == 3'b000`).
- For a 256-entry Data Memory, the word index is `address[10:3]`.
- Instruction fetch uses word-aligned PC addresses; for a 256-entry Instruction Memory, the index is `PC[9:2]`.
- Instruction Memory and Data Memory must be separate arrays. This avoids a structural conflict between fetching an instruction and accessing data in the same cycle.
- Initialize Instruction Memory from `program.hex` using `$readmemh` (one 32-bit instruction per line, normally 8 hexadecimal digits). Keep the file path consistent with the simulator working directory.
- Load reads are combinational in this educational simulation model; stores write on the rising clock edge. Data Memory contents are initialized by the testbench or a memory initialization file; reset suppresses writes but does not need to erase the whole RAM.

---

## 3. Exact team task division

The official project guide says each student is assigned **one individual task from Tasks 1–4**, while **Task 5 (memories and top-level integration) is shared by all team members**. The division below preserves that arrangement and adds the pipeline-specific work beside each person's closest core responsibility.

### Member 1 — Task 1: ALU and arithmetic logic (EX support)

**Individual task:** ALU and arithmetic operations.

**Owns these files/modules:**

- `ALU.v`
- `ForwardingUnit.v` (pipeline extension)
- `EX_MEM.v` (pipeline register for the EX stage)
- `tb_alu.v` / `tb_ex.v`

**Responsibilities:**

1. Implement the 64-bit ALU for ADD, SUB, AND, OR, XOR, SLL, and SRL.
2. Use the shared ALU encodings listed in Section 3.5.
3. Implement EX/MEM-to-EX and MEM/WB-to-EX forwarding selection.
4. Respect the rule that a load's address in EX/MEM is not its loaded value.
5. Test every ALU operation and all forwarding priorities.

### Member 2 — Task 2: Control Unit (ID control + hazard detection)

**Individual task:** Main Control and ALU Control merged into one Control Unit.

**Owns these files/modules:**

- `ControlUnit.v`
- `HazardDetectionUnit.v` (pipeline extension)
- `tb_control.v` / `tb_hazard.v`

**Responsibilities:**

1. Decode opcode, `funct3`, and `funct7` as needed.
2. Generate `RegWrite`, `MemRead`, `MemWrite`, `MemToReg`, `ALUSrc`, branch controls, and `ALUControl`.
3. Generate `uses_rs1` and `uses_rs2` so the hazard unit knows which source fields are real operands for each instruction.
4. Detect the load-use case described in Section 6.2.
5. Test every required instruction decode and hazard true/false cases.

### Member 3 — Task 3: Register File and Immediate Generator (ID support)

**Individual task:** Register File and Immediate Generator.

**Owns these files/modules:**

- `RegisterFile.v`
- `ImmediateGenerator.v`
- `ID_EX.v` (pipeline register after the ID stage)
- `tb_register_file.v` / `tb_immgen.v` / `tb_id_ex.v`

**Responsibilities:**

1. Implement 32 registers, each 64 bits wide.
2. Provide two asynchronous read ports and one synchronous write port.
3. Ensure `x0` always reads as zero and ignores writes.
4. Implement I-type, S-type, B-type, and shift immediates.
5. Implement ID/EX to carry register values, immediate, register numbers, and decoded control signals into EX.
6. Test register reads/writes, x0, all immediate formats, and ID/EX reset/flush behavior.

### Member 4 — Task 4: Program Counter and Branch Logic (IF/redirect support)

**Individual task:** PC, PC+4, branch target, branch decision, and next-PC selection.

**Owns these files/modules:**

- `ProgramCounter.v`
- `BranchUnit.v` (pipeline extension: branch comparison/target/redirect decision in EX)
- `IF_ID.v` (pipeline register after IF)
- `tb_pc_branch.v` / `tb_if_id.v`

**Responsibilities:**

1. Reset PC to zero.
2. Normally update PC to `PC + 4`.
3. Hold PC during a load-use stall.
4. Redirect PC to the branch target when EX reports a taken branch. Redirect must have priority over hold.
5. Calculate `branch_target = instruction_PC + sign_extended_B_immediate`.
6. Implement BEQ equality and signed BLT comparison using the forwarded register operands supplied by the EX datapath.
7. Implement IF/ID hold and flush behavior.
8. Test sequential PC, hold, redirect, taken/not-taken branches, and IF/ID reset/flush.


### 3.5 Shared ALU and forwarding encodings

All four members must use these exact values. Do not let an AI assistant choose a different encoding.

| `ALUControl` | Operation |
|---|---|
| `4'b0010` | ADD |
| `4'b0110` | SUB |
| `4'b0000` | AND |
| `4'b0001` | OR |
| `4'b0011` | XOR |
| `4'b0100` | SLL |
| `4'b0101` | SRL |

These preserve the ADD/SUB/AND/OR encodings from the course material and define the remaining required operations. For `ld`, `sd`, and I-type arithmetic address calculation, select ADD. For branches, `BranchUnit` performs the comparison; the Control Unit may set `ALUControl=SUB` for consistency.

Forwarding select values:

| Select | Meaning |
|---|---|
| `2'b00` | Use original ID/EX register value |
| `2'b10` | Forward EX/MEM ALU result |
| `2'b01` | Forward MEM/WB final write-back data |

Forwarding rules:

1. EX/MEM has priority over MEM/WB when both match.
2. Never forward a destination of `x0`.
3. Never forward `EX/MEM.alu_result` when `EX/MEM.MemRead=1`; it is a load address, not the loaded data.
4. The forwarded `rs2` value feeds both the ALU's register-input mux and the store-data path.
5. Branch comparisons use forwarded operands.
6. Because a bubble has `valid=0`, gate forwarding and write enables with the relevant pipeline `valid` flag in `Processor.v`.

### Shared by all four members — Task 5 and pipeline integration

These are shared responsibilities according to the course project guide. One person may coordinate commits to the top-level file, but no one should make architectural decisions alone.

- `InstructionMemory.v`
- `DataMemory.v`
- `MEM_WB.v`
- `Processor.v` (top-level wiring)
- `tb_processor.v` and the full-system program
- Final integration, waveforms, expected register/memory state, report, and presentation

**How to avoid merge conflicts:** choose one integration coordinator for `Processor.v` and `MEM_WB.v`. The coordinator connects modules using this document, while the other three members review every connection touching their own module. The coordinator role is not a fifth task and does not remove the shared responsibility.

## 4. Pipeline register specification — exact contents

The names below are the agreed names for the information carried between stages. Use these names consistently in the top-level design.

### 4.1 IF/ID

| Signal | Width | Meaning |
|---|---:|---|
| `valid` | 1 | Whether this entry contains a real instruction |
| `pc` | 64 | Address of the fetched instruction |
| `instruction` | 32 | The fetched instruction |

### 4.2 ID/EX

| Signal | Width | Meaning |
|---|---:|---|
| `valid` | 1 | Valid instruction flag |
| `pc` | 64 | PC of this instruction (needed for branch target) |
| `rs1_data` | 64 | First register operand |
| `rs2_data` | 64 | Second register operand |
| `immediate` | 64 | Generated immediate |
| `rs1` | 5 | Source register 1 number |
| `rs2` | 5 | Source register 2 number |
| `rd` | 5 | Destination register number |
| `RegWrite` | 1 | Write a register in WB |
| `MemRead` | 1 | Read Data Memory in MEM |
| `MemWrite` | 1 | Write Data Memory in MEM |
| `MemToReg` | 1 | Select memory data at WB |
| `ALUSrc` | 1 | Select immediate instead of forwarded `rs2` for ALU input B |
| `ALUControl` | 4 | ALU operation |
| `BranchEQ` | 1 | This is a BEQ instruction |
| `BranchLT` | 1 | This is a BLT instruction |

### 4.3 EX/MEM

| Signal | Width | Meaning |
|---|---:|---|
| `valid` | 1 | Valid instruction flag |
| `alu_result` | 64 | ALU result / effective data address |
| `store_data` | 64 | Forwarded value to write for `sd` |
| `rd` | 5 | Destination register number |
| `RegWrite` | 1 | Must eventually write a register |
| `MemRead` | 1 | Perform a load in MEM |
| `MemWrite` | 1 | Perform a store in MEM |
| `MemToReg` | 1 | Select memory result in WB |

### 4.4 MEM/WB

| Signal | Width | Meaning |
|---|---:|---|
| `valid` | 1 | Valid instruction flag |
| `memory_read_data` | 64 | Value returned by Data Memory |
| `alu_result` | 64 | ALU result carried around Data Memory |
| `rd` | 5 | Destination register number |
| `RegWrite` | 1 | Write enable for Register File |
| `MemToReg` | 1 | Select memory data or ALU result |

**Do not remove a field because it seems unused in your own module.** A later stage may need it. If the team changes a field, update this specification first.

---

## 5. Required module interfaces

### 5.0 IF-stage and instruction-fetch interfaces

```verilog
module ProgramCounter (
    input  wire        clk,
    input  wire        reset,
    input  wire        pc_enable,
    input  wire        redirect_valid,
    input  wire [63:0] redirect_pc,
    output reg  [63:0] pc
);
```

Behavior: on reset, `pc <= 0`; otherwise, if `redirect_valid`, load `redirect_pc`; otherwise, if `pc_enable`, load `pc + 4`; otherwise hold. Redirect has priority over enable/hold.

```verilog
module InstructionMemory (
    input  wire [63:0] address,
    output wire [31:0] instruction
);
```

Use a 256 × 32-bit array indexed by `address[9:2]`, initialized from `program.hex` with `$readmemh`. The memory read is combinational.

```verilog
module IF_ID (
    input  wire        clk,
    input  wire        reset,
    input  wire        enable,
    input  wire        flush,
    input  wire        valid_in,
    input  wire [63:0] pc_in,
    input  wire [31:0] instruction_in,
    output reg         valid_out,
    output reg  [63:0] pc_out,
    output reg  [31:0] instruction_out
);
```

Behavior: reset clears the entry; otherwise flush clears it; otherwise enable captures inputs; otherwise it holds its current values. Flush has priority over hold.

The port names below are a contract. You may add extra debug ports only after discussing them with the team. Do not rename or resize the agreed ports independently.

### 5.1 Register File

```verilog
module RegisterFile (
    input  wire        clk,
    input  wire        reset,
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    input  wire [4:0]  rd,
    input  wire [63:0] write_data,
    input  wire        RegWrite,
    output wire [63:0] read_data1,
    output wire [63:0] read_data2
);
```

Reads are combinational. Writes occur on the rising edge. `x0` always reads zero and ignores writes. Include write-through behavior for a same-cycle WB-to-ID read: if `RegWrite && rd != 0 && rd == rs1`, `read_data1` should return `write_data` (same rule for `rs2`). This avoids a read-after-write problem at the Register File boundary.

### 5.2 Immediate Generator

```verilog
module ImmediateGenerator (
    input  wire [31:0] instruction,
    output reg  [63:0] immediate
);
```

It must decode the opcode and construct I, S, and B immediates exactly as Section 2.2 specifies. For unsupported opcodes, output zero.

### 5.3 Control Unit

```verilog
module ControlUnit (
    input  wire [31:0] instruction,
    output reg         RegWrite,
    output reg         MemRead,
    output reg         MemWrite,
    output reg         MemToReg,
    output reg         ALUSrc,
    output reg         BranchEQ,
    output reg         BranchLT,
    output reg         uses_rs1,
    output reg         uses_rs2,
    output reg  [3:0]  ALUControl
);
```

For unsupported instructions, set every control output to zero. Avoid inferred latches: assign safe defaults at the beginning of the combinational `always @(*)` block.

### 5.4 ALU

```verilog
module ALU (
    input  wire [63:0] A,
    input  wire [63:0] B,
    input  wire [3:0]  ALUControl,
    output reg  [63:0] result,
    output wire        Zero
);
```

`Zero` is 1 when `result == 0`. Use the shared ALU encodings in Section 3. The shift amount is `B[5:0]` for RV64.

### 5.5 Forwarding Unit

```verilog
module ForwardingUnit (
    input  wire [4:0] rs1,
    input  wire [4:0] rs2,
    input  wire [4:0] exmem_rd,
    input  wire       exmem_RegWrite,
    input  wire       exmem_MemRead,
    input  wire [4:0] memwb_rd,
    input  wire       memwb_RegWrite,
    output reg  [1:0] ForwardA,
    output reg  [1:0] ForwardB
);
```

Use the exact select encodings and priority in Section 3. `exmem_MemRead` prevents forwarding a load's address as if it were its loaded data.

### 5.6 Data Memory

```verilog
module DataMemory (
    input  wire        clk,
    input  wire        reset,
    input  wire        MemRead,
    input  wire        MemWrite,
    input  wire [63:0] address,
    input  wire [63:0] write_data,
    output wire [63:0] read_data
);
```

Use a 256-entry array of 64-bit words. The word index is `address[10:3]`. Reads are combinational; writes happen on the rising clock edge. Ignore writes when the address is not 8-byte aligned, or flag them as an error in simulation. Do not use a single shared memory for both instructions and data.

### 5.6A Branch Unit and Hazard Detection Unit

```verilog
module BranchUnit (
    input  wire        BranchEQ,
    input  wire        BranchLT,
    input  wire [63:0] operand_a,
    input  wire [63:0] operand_b,
    input  wire [63:0] instruction_pc,
    input  wire [63:0] immediate,
    output wire        branch_taken,
    output wire [63:0] branch_target
);
```

`branch_target = instruction_pc + immediate`. `branch_taken` is true for BEQ when `operand_a == operand_b`, or for BLT when `$signed(operand_a) < $signed(operand_b)`. The operands connected here must already be forwarded EX operands.

```verilog
module HazardDetectionUnit (
    input  wire       ifid_valid,
    input  wire [4:0] ifid_rs1,
    input  wire [4:0] ifid_rs2,
    input  wire       ifid_uses_rs1,
    input  wire       ifid_uses_rs2,
    input  wire       idex_valid,
    input  wire       idex_MemRead,
    input  wire [4:0] idex_rd,
    output wire       load_use_hazard
);
```

### 5.6B ID/EX pipeline register

```verilog
module ID_EX (
    input wire clk, input wire reset, input wire flush,
    input wire valid_in,
    input wire [63:0] pc_in,
    input wire [63:0] rs1_data_in, input wire [63:0] rs2_data_in,
    input wire [63:0] immediate_in,
    input wire [4:0] rs1_in, input wire [4:0] rs2_in, input wire [4:0] rd_in,
    input wire RegWrite_in, input wire MemRead_in, input wire MemWrite_in,
    input wire MemToReg_in, input wire ALUSrc_in,
    input wire BranchEQ_in, input wire BranchLT_in,
    input wire [3:0] ALUControl_in,
    output reg valid_out,
    output reg [63:0] pc_out,
    output reg [63:0] rs1_data_out, output reg [63:0] rs2_data_out,
    output reg [63:0] immediate_out,
    output reg [4:0] rs1_out, output reg [4:0] rs2_out, output reg [4:0] rd_out,
    output reg RegWrite_out, output reg MemRead_out, output reg MemWrite_out,
    output reg MemToReg_out, output reg ALUSrc_out,
    output reg BranchEQ_out, output reg BranchLT_out,
    output reg [3:0] ALUControl_out
);
```

On reset or flush, set `valid_out=0` and every control output to zero. Data outputs may be set to zero for clean waveforms. Otherwise capture every input on the rising edge.

### 5.6C EX/MEM pipeline register

```verilog
module EX_MEM (
    input wire clk, input wire reset,
    input wire valid_in,
    input wire [63:0] alu_result_in,
    input wire [63:0] store_data_in,
    input wire [4:0] rd_in,
    input wire RegWrite_in, input wire MemRead_in,
    input wire MemWrite_in, input wire MemToReg_in,
    output reg valid_out,
    output reg [63:0] alu_result_out,
    output reg [63:0] store_data_out,
    output reg [4:0] rd_out,
    output reg RegWrite_out, output reg MemRead_out,
    output reg MemWrite_out, output reg MemToReg_out
);
```

On reset, clear `valid_out` and all control outputs. Otherwise capture all inputs on the rising edge. EX/MEM is not flushed by a taken branch; the branch itself is older than the wrong-path instructions and must be allowed to advance.

### 5.6D MEM/WB pipeline register

```verilog
module MEM_WB (
    input wire clk, input wire reset,
    input wire valid_in,
    input wire [63:0] memory_read_data_in,
    input wire [63:0] alu_result_in,
    input wire [4:0] rd_in,
    input wire RegWrite_in, input wire MemToReg_in,
    output reg valid_out,
    output reg [63:0] memory_read_data_out,
    output reg [63:0] alu_result_out,
    output reg [4:0] rd_out,
    output reg RegWrite_out, output reg MemToReg_out
);
```

On reset, clear `valid_out` and all control outputs. Otherwise capture all inputs on the rising edge. MEM/WB normally advances every cycle.

### 5.7 Pipeline register port contract

- All four pipeline registers include `clk`, `reset`, `valid_in`, and `valid_out`.
- IF/ID has `enable` and `flush`: it holds on a stall and flushes on a taken branch.
- ID/EX has `flush`: it becomes a bubble on a load-use stall or a taken branch.
- EX/MEM and MEM/WB do not have a normal stall/flush input in this design; they advance every cycle and support reset/valid tracking. A taken branch must not erase the branch instruction already in EX.

The field names and widths are those in Section 4. Use explicit ports rather than an undocumented packed bus, so all four members can read and review the interface.

---

## 6. Exact pipeline control behavior

This section defines who holds, who advances, and who is flushed. Follow it exactly.

### 6.1 Normal cycle

When there is no reset, no load-use hazard, and no taken branch:

- PC updates to `PC + 4`.
- IF/ID captures the fetched instruction and PC.
- ID/EX captures decoded operands, immediate, register numbers, and controls.
- EX/MEM captures the EX result and memory controls.
- MEM/WB captures memory data, ALU result, destination, and WB controls.

### 6.2 Load-use stall

Example:

```asm
ld  x5, 0(x1)
add x6, x5, x2
```

The `add` needs the value being loaded by the preceding `ld`. That value is not ready soon enough for the immediately following EX stage. Insert one bubble.

When `load_use_hazard = 1`:

| Signal/action | Required behavior |
|---|---|
| PC | Hold current value (`pc_enable = 0`) |
| IF/ID | Hold current instruction (`enable = 0`) |
| ID/EX | Flush to bubble (`flush = 1`) |
| EX/MEM | Continue normally |
| MEM/WB | Continue normally |

Do **not** freeze the whole pipeline. Only the front of the pipeline is held; older instructions must continue toward WB.

### 6.3 Taken branch flush

Branch comparison and branch target are resolved in EX. If a branch is taken:

- Set `redirect_valid = 1` and `redirect_pc = branch_target`.
- Flush IF/ID.
- Flush the instruction that would otherwise enter ID/EX.
- Do not flush EX/MEM: the branch itself must be allowed to move forward as a completed instruction with no register or memory side effect.

### 6.4 Priority

The control priority is:

1. Reset.
2. Taken branch redirect/flush.
3. Load-use stall.
4. Normal advance.

A branch redirect must never be blocked by a PC stall. Implement the PC so `redirect_valid` has priority over `pc_enable`. In IF/ID, use priority `reset > flush > hold (enable=0) > capture`. In ID/EX, use priority `reset > flush > capture`.

### 6.5 Valid-bit gating

A pipeline register can contain arbitrary/zero data while `valid=0`; that entry must have no side effect. In `Processor.v`, use these effective enables:

```verilog
rf_write_enable = memwb_valid && memwb_RegWrite;
dmem_read_enable = exmem_valid && exmem_MemRead;
dmem_write_enable = exmem_valid && exmem_MemWrite;
exmem_forward_enable = exmem_valid && exmem_RegWrite;
memwb_forward_enable = memwb_valid && memwb_RegWrite;
branch_taken_effective = idex_valid && branch_taken_from_BranchUnit;
```

Use the effective enables when wiring the Register File, Data Memory, Forwarding Unit, and PC redirect. This prevents a bubble or reset entry from accidentally writing a register or memory.

### 6.6 Forwarding paths

```text
EX/MEM.ALUResult -----------+
                             +--> Forward MUX --> EX operand
MEM/WB.WBData --------------+

ID/EX.register_data --------+
```

- Forwarding to ALU operand A uses `rs1`.
- Forwarding to the register-data side of operand B uses `rs2`.
- Then `ALUSrc` chooses between forwarded `rs2` and the immediate for the ALU's B input.
- Store data is the forwarded `rs2` value, not the ALU B input after the immediate mux.
- Branch comparisons use the same forwarded A and B register operands.

---

## 7. Top-Level wiring map

`Processor.v` connects the modules. It should not contain a second copy of the logic that already belongs inside a module.

```text
                         +----------------------+
         redirect ------>| ProgramCounter       |---- PC ----------------+
         stall/enable -->|                      |                         |
                         +----------------------+                         v
                                                                  +------------------+
                                                                  | InstructionMemory|
                                                                  +------------------+
                                                                           |
                                                                           v
                                                                    +------------+
                                                                    |   IF_ID    |
                                                                    +------------+
                                                                           |
                                                                           v
      +----------------+   +----------------------+   +------------------+
      | RegisterFile   |<--| Write Back (WB MUX)  |<--|      MEM_WB       |
      +----------------+   +----------------------+   +------------------+
              ^                                                    ^
              |                                                    |
              |             +----------------+     +--------------------+
              +-------------|      ID_EX     |---->|        EX_MEM       |
                            +----------------+     +--------------------+
                                     ^                         |
                                     |                         v
                            +----------------+        +----------------+
                            | Control Unit   |        |   DataMemory   |
                            | Immediate Gen  |        +----------------+
                            | Hazard Detect  |
                            +----------------+
                                     ^
                                     |
                                   IF_ID

       ForwardingUnit takes register numbers/control from ID_EX, EX_MEM and MEM_WB.
       Branch compare/target are calculated in EX and feed redirect/flush control.
```

### 7.1 Main connections to check during integration

1. `IF_ID.instruction_out` goes to the Control Unit, Immediate Generator, and register-number extraction (`rs1`, `rs2`, `rd`).
2. Register File read values and generated immediate go into ID/EX.
3. Control signals generated in ID must be stored in ID/EX. Do not send fresh ID control signals directly to EX or MEM; they may belong to a different instruction by then.
4. ID/EX register values go through forwarding muxes before entering the ALU.
5. EX result, forwarded store data, `rd`, and memory/write-back controls go into EX/MEM.
6. EX/MEM drives Data Memory.
7. Data Memory read data and EX/MEM ALU result go into MEM/WB.
8. MEM/WB drives the WB mux and writes the Register File.
9. MEM/WB write-back data is also an input to the Forwarding Unit.
10. EX branch decision feeds the PC redirect and both younger-stage flush controls.

---

## 8. Build order — what the team should do first

Do not start by asking an AI to generate the entire processor. Build and test small blocks first, then connect them.

### Step 0 — Team meeting (before coding)

All four members must agree on:

- Whether the pipeline is the official main task or the optional bonus extension.
- The instruction subset in Section 2.1.
- The 64-bit data path and memory model.
- The exact module ports and signal names in this document.
- Who owns each file and who coordinates `Processor.v`.

**Deliverable:** This file is accepted by all four members as the common specification.

### Step 1 — Create the repository structure

```text
pipelined-riscv/
├── README.md
├── docs/
│   └── PIPELINED_PROCESSOR_TEAM_GUIDE.md
├── rtl/
│   ├── riscv_defs.vh
│   ├── IF/
│   │   ├── ProgramCounter.v
│   │   ├── InstructionMemory.v
│   │   └── IF_ID.v
│   ├── ID/
│   │   ├── RegisterFile.v
│   │   ├── ImmediateGenerator.v
│   │   ├── ControlUnit.v
│   │   ├── ID_EX.v
│   │   └── HazardDetectionUnit.v
│   ├── EX/
│   │   ├── ALU.v
│   │   ├── ForwardingUnit.v
│   │   └── EX_MEM.v
│   ├── MEM_WB/
│   │   ├── DataMemory.v
│   │   └── MEM_WB.v
│   └── Processor.v
├── tb/
│   ├── tb_if.v
│   ├── tb_id.v
│   ├── tb_ex.v
│   ├── tb_mem_wb.v
│   └── tb_processor.v
└── programs/
    └── program.hex
```

### Step 2 — Make module skeletons first

Each member creates the module file with the agreed module name and ports, even before the logic is finished. Compile all skeletons together. This catches port-name and width disagreements early.

### Step 3 — Implement individual modules

Each member implements only their assigned modules and writes the local testbench. Do not wait for another member's internal implementation; the agreed interface is enough to work independently.

### Step 4 — Test every module alone

A module is not “done” just because it compiles. Its testbench must check correct outputs for normal cases, edge cases, reset, and invalid/bubble behavior where applicable.

### Step 5 — Integrate gradually

Integrate in this order:

1. PC + Instruction Memory + IF/ID.
2. Add Register File + Immediate Generator + Control Unit + ID/EX.
3. Add ALU + Forwarding + EX/MEM.
4. Add Data Memory + MEM/WB + write-back.
5. Add load-use stall.
6. Add taken-branch redirect and flush.
7. Run the full program.

At every step, compile and run the testbench before adding another feature.

### Step 6 — Full processor verification

Test the whole CPU using short programs first. Then write one original team program that covers every required instruction and hazard case. Record expected register values, expected memory values, and the final PC.

---

## 9. Test plan — do not skip these tests

### 9.1 Individual tests

| Owner | Minimum required tests |
|---|---|
| Member 1 | ADD, SUB, AND, OR, XOR, SLL, SRL; zero result; EX/MEM forwarding; MEM/WB forwarding; EX/MEM priority; no forwarding from x0 or from an EX/MEM load; EX/MEM reset/valid behavior |
| Member 2 | All required instruction decodes; all control signals; `uses_rs1`/`uses_rs2`; load-use true and false cases; safe controls for unsupported instructions |
| Member 3 | x0 cannot change; two simultaneous reads; register write; same-cycle read/write; I/S/B immediates; shift amount; ID/EX reset/flush |
| Member 4 | Reset PC to zero; PC increments by 4; PC holds during stall; redirect loads branch target; BEQ/BLT taken and not taken; IF/ID holds and flushes |
| All members | Instruction fetch; store then load the same address; aligned address behavior; MEM/WB mux; full processor tests and final state |


### 9.2 Full-processor tests

Run separate short programs for each scenario:

**A. Independent arithmetic (no hazard)**

```asm
addi x1, x0, 5
addi x2, x0, 7
addi x4, x0, 9
```

Expected: `x1=5`, `x2=7`, `x4=9`.

**B. EX/MEM forwarding**

```asm
addi x1, x0, 5
add  x2, x1, x1
```

Expected: `x2=10`. The second instruction needs the first instruction's result without waiting for register write-back.

**C. MEM/WB forwarding**

```asm
addi x1, x0, 5
addi x7, x0, 1
add  x2, x1, x7
```

Expected: `x2=6`. Check the forwarding path selected from MEM/WB when the dependency is older.

**D. Load-use stall**

```asm
ld  x5, 0(x1)
add x6, x5, x2
```

Before running, initialize memory at address held in `x1` and initialize `x2`. Expected: the correct sum in `x6`, with exactly the required one-cycle front-end stall.

**E. Store-data forwarding**

```asm
addi x3, x0, 42
sd   x3, 0(x1)
```

Expected: memory at address `x1` contains 42. This checks that the forwarded `rs2` reaches the store-data input.

**F. Taken branch and flush**

```asm
addi x1, x0, 4
addi x2, x0, 4
beq  x1, x2, target
addi x3, x0, 99      # must be flushed; must not execute
 target:
addi x4, x0, 8
```

Expected: `x3` is not written by the wrong-path instruction; `x4=8`.

**G. Not-taken branch**

```asm
addi x1, x0, 4
addi x2, x0, 5
beq  x1, x2, target
addi x3, x0, 12      # must execute
 target:
addi x4, x0, 8
```

Expected: `x3=12`.

**H. BLT signed comparison**

Use one positive and one negative 64-bit value to verify that BLT uses signed comparison, not unsigned comparison.

### 9.3 Program termination in simulation

The supported instruction subset does not include a HALT instruction. Do not assume the processor stops when it reaches the end of `program.hex`. In the testbench, run a known number of clock cycles (long enough for the pipeline to drain), check the expected final state, then call `$finish`. Alternatively, place a deliberate self-branch at the end and stop the testbench after observing it. Clearly state the expected final PC for the program.

### 9.4 Required waveform/debug signals

At minimum, make these signals easy to inspect in `tb_processor.v`:

- `pc`
- `IF_ID.valid`, `IF_ID.pc`, `IF_ID.instruction`
- `ID_EX.valid`, `ID_EX.rs1`, `ID_EX.rs2`, `ID_EX.rd`
- `EX_MEM.valid`, `EX_MEM.alu_result`, `EX_MEM.MemRead`, `EX_MEM.MemWrite`
- `MEM_WB.valid`, `MEM_WB.rd`, `wb_data`, `RegWrite`
- `ForwardA`, `ForwardB`
- `load_use_hazard`
- `branch_taken`, `branch_target`
- Register File write address/data/enable
- Data Memory address/write-data/read-data/write-enable

---

## 10. Coding rules for everyone

1. Use **named port connections**, not positional connections, in `Processor.v`.
2. Use the exact names and widths in this document.
3. Use `wire` for combinational connections and `reg` for values assigned in procedural `always` blocks (Verilog-2001).
4. Use `always @(*)` for combinational logic and assign safe defaults to every output before `case` statements.
5. Use blocking assignment (`=`) in combinational logic.
6. Use non-blocking assignment (`<=`) in clocked sequential logic.
7. Never put `# delays` in synthesizable modules. Delays belong only in testbenches.
8. Do not leave control signals undefined. A bubble/unsupported instruction must not write a register or memory.
9. Use the same reset polarity and behavior everywhere: active-high synchronous reset.
10. Do not silently change a module's ports. Change this spec first, then update all dependent modules.
11. Add comments explaining *why* a mux/control decision is made, not comments that merely repeat the line of code.
12. Keep one module per file unless the team explicitly agrees otherwise.

---

## 11. Git and integration workflow

Use one shared repository and separate branches:

```text
main
├── feature/if-pc
├── feature/id-control
├── feature/ex-forwarding
└── feature/mem-wb
```

Rules:

- Do not commit unfinished work directly to `main`.
- Each member commits their owned files to their branch.
- Open a Pull Request when the module compiles and its testbench passes.
- Include the testbench in the same PR as the module.
- Do not edit another member's module without discussing it first.
- The integration coordinator reviews port names and widths before merging.
- Merge one module group at a time; compile the full project after every merge.
- If a port changes, update this document and notify all members before merging.

Suggested commit messages:

```text
feat(if): add program counter and instruction memory
feat(id): add register file and immediate generator
feat(ex): add ALU and forwarding unit
feat(mem): add data memory and writeback register
test(cpu): add load-use and branch hazard tests
```

---

## 12. How to use AI without getting four incompatible designs

All four members should give their AI assistant this document (or the exact relevant sections) before requesting code. Do **not** ask for “a RISC-V pipeline CPU” with no constraints; different assistants may choose different widths, ports, encodings, branch timing, or hazard behavior.

### 12.1 Shared prompt — paste this before every task

```text
We are implementing the 5-stage pipelined RISC-V processor described in
PIPELINED_PROCESSOR_TEAM_GUIDE.md. Treat that document as the source of truth.

Strict rules:
1. Use Verilog-2001, not SystemVerilog.
2. Use 64-bit registers/data and 32-bit instructions.
3. Support only the instruction subset listed in Section 2.1.
4. Preserve every module name, port name, port width, control encoding,
   pipeline-register field, reset rule, and hazard rule from the document.
5. Do not invent extra features or change the architecture.
6. Use named port connections in examples.
7. Write synthesizable RTL with no delays; delays are allowed only in testbenches.
8. Before writing code, explain the module's job, inputs, outputs, and how it
   connects to the previous and next stages.
9. Then provide the complete Verilog module and a self-checking testbench.
10. List the exact compile/simulation command and expected test result.
11. If the document does not specify something essential, ask us or clearly
    state the smallest assumption. Do not silently choose a different interface.

My assigned modules are: [WRITE MODULE NAMES HERE].
Generate only these modules and their testbench. Do not generate the whole CPU.
```

### 12.2 Before accepting AI-generated code

The assigned member must verify:

- Does the module declaration exactly match this file?
- Are all port widths correct?
- Does the code use the agreed control encodings?
- Does it follow reset/flush/stall rules?
- Does the testbench check outputs rather than only print them?
- Can the member explain every input, output, and important line?

AI-generated code is a draft, not proof that the hardware is correct. The team member who owns a module is responsible for understanding and testing it.

---

## 13. First meeting checklist — do these in order

- [ ] All four members read Sections 0–8.
- [ ] Confirm with the instructor whether pipeline is the optional bonus or the main assigned task.
- [ ] Agree to the supported instruction list.
- [ ] Agree to 64-bit data path, 32-bit instructions, memory sizes, and address rules.
- [ ] Agree on ALU and forwarding encodings.
- [ ] Assign the four members exactly as Section 3.
- [ ] Create the Git repository and folder structure.
- [ ] Create module skeletons with exact ports.
- [ ] Compile the empty/skeleton project once before implementing logic.
- [ ] Each member begins only their assigned modules and local testbench.

**The first coding milestone is not a working CPU. It is four sets of modules that compile against the same agreed interfaces.** Then integrate one stage boundary at a time.

---

## 14. Reference material used

- `Project Guidelines.pdf` — CSC311 course project. The required design is single-cycle; Section 10.1 lists the pipelined processor as an optional bonus. The document also specifies the required instruction categories, four individual tasks, shared integration, and verification expectations.
- `Lab08_v1.2.pdf` — explains the single-cycle datapath/control signals, five pipeline stages, performance motivation, and structural/data/control hazards.
- `Lect8_V2.pdf` — pipeline overview and hazard concepts.

If an instructor gives a newer or more specific instruction, the instructor's instruction takes priority; update this team specification before changing the RTL.
