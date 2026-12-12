#!/bin/bash
# Write the last build (output_files/c5g.sof) into the C5G's configuration
# flash (EPCQ256), so the board starts the console at power-up. JTAG loads
# (quartus_pgm ... "p;output_files/c5g.sof") still work on top of it.
set -euo pipefail
cd "$(dirname "$0")"
Q=${QUARTUS_BIN:-$HOME/intelFPGA_lite/17.0/quartus/bin}
"$Q/quartus_cpf" -c -d EPCQ256 -s 5CGXFC5C6F27C7 output_files/c5g.sof output_files/c5g.jic
"$Q/quartus_pgm" -m jtag -o "pvi;output_files/c5g.jic"
