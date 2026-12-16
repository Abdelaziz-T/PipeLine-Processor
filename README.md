# 5-Stage Pipelined RISC-V Processor

This repository follows the shared design contract in
[`docs/PIPELINED_PROCESSOR_TEAM_GUIDE.md`](docs/PIPELINED_PROCESSOR_TEAM_GUIDE.md).
The target is a 64-bit, in-order RISC-V pipeline with 32-bit instructions and
the stages IF, ID, EX, MEM, and WB.

## Repository layout

- `rtl/` contains the Verilog modules grouped by pipeline stage.
- `tb/` contains module-level testbenches and the processor testbench.
- `programs/` contains instruction-memory images such as `program.hex`.
- `docs/` contains the shared architecture, interface, encoding, and testing
  specification.

## Member 2 checks

The Control Unit and load-use Hazard Detection Unit can be simulated with
Icarus Verilog from the repository root:

```sh
mkdir -p waveforms
iverilog -g2001 -s tb_control -o /tmp/tb_control rtl/ID/ControlUnit.v tb/tb_control.v
vvp /tmp/tb_control
iverilog -g2001 -s tb_hazard -o /tmp/tb_hazard rtl/ID/HazardDetectionUnit.v tb/tb_hazard.v
vvp /tmp/tb_hazard
```

These testbenches write VCD traces under `waveforms/`. Open them in Surfer with
`surfer waveforms/tb_control.vcd` or `surfer waveforms/tb_hazard.vcd`.

The project is being implemented module by module; empty RTL/testbench files
are reserved for the remaining team assignments and integration work.
