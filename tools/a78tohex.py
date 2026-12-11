#!/usr/bin/env python3
"""a78tohex.py GAME.a78 OUT.hex OUT.vh

The ROM part of an .a78 (after the 128-byte header) as a hex file for
$readmemh (one byte a line, padded with FF to a power of two of at least
32 KB), and the header fields the core needs as Verilog defines, read as
the MiSTer wrapper (Atari7800.sv) reads them:
  bytes 49-52 ROM size (big-endian; 0 or larger than the file: the file),
  53-54 cart flags, 58 save device, 59-61 "ACM" (math unit), 63 XM,
  64 mapper (header version 4 only).
"""
import sys

def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    data = open(sys.argv[1], 'rb').read()
    if len(data) < 128 or data[1:10] != b'ATARI7800':
        sys.exit(f"{sys.argv[1]}: not an .a78 with a header")
    h, rom = data[:128], data[128:]
    declared = int.from_bytes(h[49:53], 'big')
    size = declared if 0 < declared < len(rom) else len(rom)
    if size > 0x60000:
        sys.exit(f"{sys.argv[1]}: {size} bytes; the SRAM holds 384 KB of ROM")
    pad = 32768
    while pad < size:
        pad *= 2
    with open(sys.argv[2], 'w') as f:
        for i in range(pad):
            f.write(f"{rom[i] if i < size else 0xFF:02X}\n")
    mapper = h[64] if h[0] >= 4 else 0
    with open(sys.argv[3], 'w') as f:
        f.write(f"// from {sys.argv[1].split('/')[-1]} by tools/a78tohex.py\n")
        f.write(f"`define ROM_SIZE    19'd{size}\n")
        f.write(f"`define ROM_BYTES   {pad}\n")
        f.write(f"`define CART_FLAGS  16'h{int.from_bytes(h[53:55], 'big'):04X}\n")
        f.write(f"`define CART_SAVE   8'h{h[58]:02X}\n")
        f.write(f"`define CART_MATH   1'b{1 if h[59:62] == b'ACM' else 0}\n")
        f.write(f"`define CART_XM     8'h{h[63]:02X}\n")
        f.write(f"`define CART_MAPPER 8'h{mapper:02X}\n")
    print(f"{sys.argv[1]}: {size} bytes (image {pad}), flags {int.from_bytes(h[53:55], 'big'):04X}, "
          f"math {h[59:62] == b'ACM'}, mapper {mapper}")

if __name__ == '__main__':
    main()
