# Member 3 — Register File, Immediate Generator, and ID/EX

This contribution implements the Member 3 modules using the exact ports and widths in \`docs/PIPELINED_PROCESSOR_TEAM_GUIDE.md\`.

## RTL files

- \`rtl/ID/RegisterFile.v\` — 32 registers × 64 bits, two asynchronous read ports, one synchronous write port, hard-wired \`x0\`, and same-cycle write-through for WB-to-ID reads.
- \`rtl/ID/ImmediateGenerator.v\` — signed I-type and S-type immediates, B-type immediates with the low zero bit included, and zero-extended six-bit RV64 shift amounts. Unsupported encodings return zero.
- \`rtl/ID/ID_EX.v\` — synchronous active-high reset and flush; carries ID-stage data and controls into EX. Invalid entries have all side-effect controls cleared.

## Testbenches

- \`tb/tb_register_file.v\`
- \`tb/tb_immgen.v\`
- \`tb/tb_id_ex.v\`

Each testbench is self-checking and writes a VCD file in the repository root.

## Run with Icarus Verilog

Run these commands from the repository root in PowerShell after \`iverilog\`, \`vvp\`, and (optionally, \`gtkwave\`) are available on \`PATH\`:

\`\`\`powershell
New-Item -ItemType Directory -Force build | Out-Null

iverilog -g2012 -Wall -s tb_register_file -o build/tb_register_file rtl/ID/RegisterFile.v tb/tb_register_file.v
vvp build/tb_register_file

iverilog -g2012 -Wall -s tb_immgen -o build/tb_immgen rtl/ID/ImmediateGenerator.v tb/tb_immgen.v
vvp build/tb_immgen

iverilog -g2012 -Wall -s tb_id_ex -o build/tb_id_ex rtl/ID/ID_EX.v tb/tb_id_ex.v
vvp build/tb_id_ex
\`\`\`

Expected terminal messages are \`PASS tb_register_file\`, \`PASS tb_immgen\`, and \`PASS tb_id_ex\`.

To inspect a waveform:

\`\`\`powershell
gtkwave tb_register_file.vcd
gtkwave tb_immgen.vcd
gtkwave tb_id_ex.vcd
\`\`\`

## Scope and verification note

These are module-level tests only. The complete processor is not verified by this contribution; final integration depends on the other team members' modules and the shared top-level processor. The source should still be compiled and simulated locally before merging.
