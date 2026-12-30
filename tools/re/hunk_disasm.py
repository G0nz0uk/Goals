"""Disassemble the code hunks of an Amiga hunk executable (read-only).
usage: python hunk_disasm.py <file> <out.lst>
Each hunk is listed at its own base 0x<hunk>0000000 + offset, so addresses read as hunk:offset.
"""
import struct, sys
from capstone import Cs, CS_ARCH_M68K, CS_MODE_BIG_ENDIAN, CS_MODE_M68K_000

def hunks(d):
    p = 0
    w = lambda: struct.unpack('>I', d[p:p+4])[0]
    assert w() == 0x3f3; p += 4
    while w(): p += 4 + 4 * w()   # resident library names
    p += 4
    n = w(); first = struct.unpack('>I', d[p+4:p+8])[0]; last = struct.unpack('>I', d[p+8:p+12])[0]
    p += 12 + 4 * (last - first + 1)
    out = []; idx = 0
    while p < len(d):
        t = w() & 0x3fffffff; p += 4
        if t in (0x3e9, 0x3ea):          # CODE / DATA
            n = (w() & 0x3fffffff) * 4; p += 4; out.append((idx, t, d[p:p+n])); p += n
        elif t == 0x3eb: p += 4; out.append((idx, t, b''))   # BSS
        elif t == 0x3ec:                 # RELOC32
            while True:
                n = w(); p += 4
                if n == 0: break
                p += 4 + 4 * n
        elif t == 0x3f2: idx += 1       # END
        elif t in (0x3f0, 0x3f1):       # SYMBOL / DEBUG
            if t == 0x3f1: n = w(); p += 4 + n * 4
            else:
                while True:
                    n = w(); p += 4
                    if n == 0: break
                    p += (n & 0xffffff) * 4 + 4
        else: raise ValueError(hex(t))
    return out

d = open(sys.argv[1], 'rb').read()
md = Cs(CS_ARCH_M68K, CS_MODE_BIG_ENDIAN + CS_MODE_M68K_000)
with open(sys.argv[2], 'w') as f:
    for idx, t, data in hunks(d):
        f.write(f'; hunk {idx} {"CODE" if t == 0x3e9 else "DATA" if t == 0x3ea else "BSS"} {len(data)} bytes\n')
        if t != 0x3e9: continue
        base = idx << 24; off = 0
        while off < len(data):
            got = False
            for ins in md.disasm(data[off:], base + off):
                f.write(f'{ins.address:08x}  {ins.bytes.hex():24s} {ins.mnemonic:10s} {ins.op_str}\n')
                off = ins.address - base + ins.size; got = True
            if off < len(data):
                f.write(f'{base+off:08x}  {data[off:off+2].hex():24s} dc.w\n'); off += 2
