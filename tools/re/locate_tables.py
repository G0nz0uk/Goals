"""Find where numeric const arrays in v1's scripts live in the SR and SPS executables.
Read-only. usage:
  python locate_tables.py <v1_scripts_dir> <sr_payload> <sps_master.dex> [out.json]
Prints, per array: element encoding, SR address, SPS address (payload base $5900; the SPS
payload starts at master.dex file offset 0x22). Arrays not found are probably derived in
code rather than copied from data."""
import json
import pathlib
import re
import struct
import sys

GENERATED = {'original_aerial_tables.gd', 'original_aim_table.gd', 'original_header_tables.gd',
             'original_kickoff_tables.gd', 'original_overhead_tables.gd', 'original_shot_table.gd',
             'original_throw_tables.gd'}
BASE = 0x5900
ARRAY = re.compile(r'(?:const|var)\s+(\w+)[^=\n]*=\s*\[([^\]]*)\]', re.S)


def encodings(vals):
    out = {}
    for enc, fmt in (('s16', 'h'), ('u16', 'H'), ('s8', 'b'), ('u8', 'B'), ('s32', 'i')):
        try:
            out[enc] = struct.pack(f'>{len(vals)}{fmt}', *vals)
        except struct.error:
            pass
    return out


def main():
    scripts = pathlib.Path(sys.argv[1])
    sr = open(sys.argv[2], 'rb').read()
    sps = open(sys.argv[3], 'rb').read()[0x22:]
    result = {}
    for path in sorted(scripts.glob('*.gd')):
        text = path.read_text(encoding='utf-8')
        for m in ARRAY.finditer(text):
            name, body = m.group(1), re.sub(r'#.*', '', m.group(2))
            if re.search(r'[A-Za-z_]', body):
                continue
            vals = [int(v) for v in re.findall(r'-?\d+', body)]
            if len(vals) < 8 and path.name not in GENERATED:
                continue
            found = None
            for enc, blob in encodings(vals).items():
                a, b = sr.find(blob), sps.find(blob)
                if a >= 0 and b >= 0:
                    found = {'enc': enc, 'sr': hex(a + BASE), 'sps': hex(b + BASE),
                             'unique': [sr.count(blob), sps.count(blob)]}
                    break
            key = f'{path.name}:{name}'
            result[key] = dict(count=len(vals), **(found or {'enc': None}))
            print(key, result[key])
    if len(sys.argv) > 4:
        json.dump(result, open(sys.argv[4], 'w'), indent=1)


if __name__ == '__main__':
    main()
