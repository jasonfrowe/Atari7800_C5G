#!/bin/bash
# Build the bitstream on peel: quartus/build.sh
# Prints the timing summary; exit status is Quartus'.
set -o pipefail
cd "$(dirname "$0")"
Q=${QUARTUS_BIN:-$HOME/intelFPGA_lite/17.0/quartus/bin}
# The menu ROM (menu/menu.bin, built by menu/build.sh) for the bitstream
python3 -c "import sys; d=open(sys.argv[1],'rb').read(); assert len(d)==32768; open(sys.argv[2],'w').write(''.join('%02X\\n'%b for b in d))" ../menu/menu.bin menu.hex || exit 1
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
