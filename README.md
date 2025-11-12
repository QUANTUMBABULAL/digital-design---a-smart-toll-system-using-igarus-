# How to compile & run this Icarus Verilog project

This repository contains Verilog source files (for example `atc_system.v` and `atc_system.tb`). This README explains how to compile and run them using Icarus Verilog (iverilog) and view waveforms with GTKWave.

## Quick contract
- Input: one or more `.v` files (design + testbench)
- Output: `*.vvp` simulation binary and optionally a `*.vcd` waveform file
- Success: simulation runs with `vvp` and (if generated) waveforms open in GTKWave

## Install Icarus Verilog and GTKWave

Windows (PowerShell, using Chocolatey):
1. Open an elevated PowerShell (Run as Administrator).
2. Install Chocolatey if you don't have it: https://chocolatey.org/install
3. Install Icarus Verilog and GTKWave:

```powershell
choco install iverilog -y
choco install gtkwave -y
```

Note: If you don't want Chocolatey, you can install Icarus Verilog via MSYS2 or download a Windows binary from the Icarus Verilog site. Ensure `iverilog`, `vvp`, and `gtkwave` are on your PATH.

Linux (Ubuntu/Debian):

```bash
sudo apt update
sudo apt install iverilog gtkwave -y
```

macOS (Homebrew):

```bash
brew install icarus-verilog gtkwave
```

## Compile and run (PowerShell examples)

Assuming your design is `atc_system.v` and your testbench is `atc_system.tb` and both are in the project root:

1. Compile:

```powershell
# Recommended flags: -g2012 (SystemVerilog support), -Wall (warnings enabled)
iverilog -g2012 -Wall -o atc_sim.vvp atc_system.v atc_system.tb
```

2. Run simulation:

```powershell
vvp .\atc_sim.vvp
```

If the testbench generates a VCD file (e.g., using $dumpfile("dump.vcd"); $dumpvars;), a file like `dump.vcd` will be created in the current directory.

3. Open waveform in GTKWave (PowerShell):

```powershell
gtkwave .\dump.vcd
```

## Compile and run (Linux/macOS examples)

```bash
iverilog -g2012 -Wall -o atc_sim.vvp atc_system.v atc_system.tb
vvp atc_sim.vvp
gtkwave dump.vcd
```

## Useful flags and tips
- `-g2012` — enable SystemVerilog (if your code uses SystemVerilog features).
- `-Wall` — enable useful warnings.
- `-I path/to/includes` — add search path for `
`include` files.
- `-DNAME=value` — define macro `NAME` for conditional compilation.
- To explicitly set the top-level module (if multiple top-level modules exist):
  - `iverilog -o sim.vvp file1.v file2.v -s top_module_name`
- If your testbench does not generate a VCD, you can add these lines to produce one:

```verilog
initial begin
  $dumpfile("dump.vcd");
  $dumpvars(0, top_module_name);
end
```

Replace `top_module_name` with your testbench/top module identifier.

## Example full workflow (one-liner for PowerShell)

```powershell
iverilog -g2012 -Wall -o atc_sim.vvp atc_system.v atc_system.tb; vvp .\atc_sim.vvp
```

If a VCD is produced, open it with:

```powershell
gtkwave .\dump.vcd
```

## Troubleshooting
- "command not found" for `iverilog` / `vvp` / `gtkwave`: ensure they are installed and on your PATH. Restart the shell after install.
- Syntax or compile errors: check the `.v` file and any include paths. Use `-Wall` to see more warnings.
- If no waveform is produced: ensure the testbench contains `$dumpfile` and `$dumpvars` or similar calls.
- If you need a specific Verilog standard, try `-g2012` (SystemVerilog) or omit it for older Verilog.

## Advanced
- For multi-file projects, list all `.v` files when invoking `iverilog`, or create a script that enumerates them.
- You can redirect simulation output to a log file: `vvp atc_sim.vvp > sim.log 2>&1` (PowerShell: `vvp .\atc_sim.vvp *> sim.log`).

## Where this README was added
This `README.md` was created at the project root next to your Verilog files (for example `atc_system.v` and `atc_system.tb`).

If you want, I can also add a small `run_sim.ps1` PowerShell script to automate compile+run+open waveform steps for Windows.


