#!/bin/bash
# Build the bitstream on peel: quartus/build.sh  (ROM=x.a78 to choose the ROM)
# Prints the timing summary; exit status is Quartus'.
set -o pipefail
cd "$(dirname "$0")"
Q=${QUARTUS_BIN:-$HOME/intelFPGA_lite/17.0/quartus/bin}
# The ROM the boot loader copies into the SRAM (milestone 2): ROM=x.a78 ./build.sh
ROM=${ROM:-../roms/mathtest.a78}
python3 ../tools/a78tohex.py "$ROM" rom.hex rom_cfg.vh || exit 1
rm -f output_files/c5g.*.summary output_files/c5g.sta.rpt output_files/c5g.sof
"$Q/quartus_sh" --flow compile c5g > build.log 2>&1
status=$?
grep -E "^Error|Critical Warning" build.log | head -20
grep -E "Logic utilization|Total (pins|block memory|PLLs|DSP)" output_files/c5g.fit.summary 2>/dev/null
echo "worst slack per clock and check (ns):"
awk '/^Type/{t=$0; sub(/^Type *: */,"",t)} /^Slack/{print $3, t}' output_files/c5g.sta.summary 2>/dev/null |
    awk '{k=$0; sub(/^[^ ]+ /,"",k); sub(/^(Slow|Fast) [0-9]+mV [0-9]+C Model /,"",k); if (!(k in m) || $1 < m[k]) m[k]=$1} END{for (k in m) printf "%8.3f  %s\n", m[k], k}' | sort -n
grep -E "Unconstrained|unconstrained" output_files/c5g.sta.rpt 2>/dev/null | grep -vE "^;  *;" | head -5
echo "EXIT $status"
exit $status
