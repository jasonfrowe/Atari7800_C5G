#!/usr/bin/env python3
"""Print a file of a FAT32 card image (as mkfat32.py makes them) to stdout.

  fatcat.py CARD.img /ASTROCART/HSC.SAV > hsc.bin

8.3 names (compared without case; a longer name as its first "~1" short
name, as mkfat32.py makes them); follows the cluster chain.
"""
import struct
import sys


def main():
    img = open(sys.argv[1], "rb")
    path = [p for p in sys.argv[2].upper().split("/") if p]

    def rd(lba, n=1):
        img.seek(lba * 512)
        return img.read(512 * n)

    mbr = rd(0)
    part = 0
    if mbr[510:512] == b"\x55\xaa" and mbr[0x1C2] in (0x0B, 0x0C):
        part = struct.unpack_from("<I", mbr, 0x1C6)[0]
    bs = rd(part)
    spc = bs[13]
    rsv, nfat = struct.unpack_from("<H", bs, 14)[0], bs[16]
    fatsz, root = struct.unpack_from("<II", bs, 36)[0], struct.unpack_from("<I", bs, 44)[0]
    fat = part + rsv
    data = fat + nfat * fatsz

    def chain(c):
        while 2 <= c < 0x0FFFFFF8:
            yield c
            c = struct.unpack_from("<I", rd(fat + c * 4 // 512), (c * 4) % 512)[0] & 0x0FFFFFFF

    def read_chain(c):
        return b"".join(rd(data + (k - 2) * spc, spc) for k in chain(c))

    def name83(p):
        b, _, e = p.partition(".")
        if len(b) > 8:
            b = b[:6] + "~1"
        return (b.ljust(8) + e.ljust(3)).encode()

    clus, size = root, None
    for i, p in enumerate(path):
        d = read_chain(clus)
        for o in range(0, len(d), 32):
            e = d[o:o + 32]
            if e[0] == 0:
                sys.exit("not found: " + p)
            if e[0] == 0xE5 or e[11] == 0x0F:
                continue
            if e[:11] == name83(p):
                clus = struct.unpack_from("<H", e, 20)[0] << 16 | struct.unpack_from("<H", e, 26)[0]
                size = struct.unpack_from("<I", e, 28)[0]
                break
        else:
            sys.exit("not found: " + p)
    sys.stdout.buffer.write(read_chain(clus)[:size])


if __name__ == "__main__":
    main()
