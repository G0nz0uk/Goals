"""Bring v1's simulation scripts and research scenes into v2, with no original data.

    python tools/sync_v1.py [--v1 C:/goal!-port] [--dry-run]

Reads v1 (never writes to it) and:
  1. copies game/scripts/*.gd (+ .uid) to v2 game/scripts/, and the research scenes to
     game/v1/ (main.tscn becomes lab.tscn);
  2. rewrites loads of res://assets/original/* to OriginalAssets.texture()/json(), which
     decode the player's disks at runtime;
  3. replaces every numeric literal array that also exists in the original executable with
     OriginalBinary.table(key). The values are read from the player's SPS 1817 master.dex.
     Each table is located in both the SR binary (v1's reference) and SPS master.dex, and
     the SPS values are compared with v1's literal; any difference is reported;
  4. writes game/data/sps1817_tables.json (addresses only) and docs/v1-sync.json (provenance).
Needs the SR payload v1 prepared (reverse-engineering/binaries/sr-text-data.bin) and the
SPS master.dex v1 extracted, both in the v1 folder on this machine.
"""
import argparse
import hashlib
import json
import pathlib
import re
import shutil
import struct
import subprocess
import sys

V2 = pathlib.Path(__file__).resolve().parents[1]
BASE = 0x5900
ARRAY_START = re.compile(r'^(?P<indent>[ \t]*)(?:const|static var|var)\s+(?P<name>\w+)\s*(?::\s*[\w\[\]]+\s*)?:?=\s*\[', re.M)
ASSET_LOAD = re.compile(r'\b(?:pre)?load\("(res://assets/original/[^"]+\.png)"\)')
ASSET_JSON = re.compile(r'JSON\.parse_string\(FileAccess\.get_file_as_string\("(res://assets/original/[^"]+\.json)"\)\)')
# Targeted rewrites beyond the mechanical ones. Each must match exactly once, or the sync stops,
# so a v1 change is noticed. In --v1-reference mode the virtual paths map back to v1's files,
# which keeps the equivalence check byte-for-byte.
TARGETED = [
    # v1 uses one sample team for both sides; give the opponents the away team's stats.
    # ...and each side its own team's default tactic (v1 plays 4-4-2 for both).
    ('simulation.gd', 'opponents = OutfieldTeam.new(formation.roles,sample)',
     'opponents = OutfieldTeam.new(OriginalAssets.json("res://assets/original/tactics/away-tactic.json").roles,'
     'OriginalAssets.json("res://assets/original/tactics/sample-team-away.json"))'),
    ('simulation.gd', 'formation = OriginalAssets.json("res://assets/original/tactics/4-4-2.json")',
     'formation = OriginalAssets.json("res://assets/original/tactics/home-tactic.json")'),
]
SCENES = {'main.tscn': 'lab.tscn', 'throw_in_test.tscn': None, 'corner_test.tscn': None,
          'goal_kick_test.tscn': None, 'controlled_ball_test.tscn': None}


def literal_span(text, start):
    """Index just past the ']' matching the '[' at text[start]."""
    depth = 0
    for i in range(start, len(text)):
        c = text[i]
        if c == '[':
            depth += 1
        elif c == ']':
            depth -= 1
            if depth == 0:
                return i + 1
        elif c == '#':
            while i < len(text) and text[i] != '\n':
                i += 1
    raise ValueError('unbalanced array literal')


def parse_numbers(body):
    """Returns (values, shape) for a flat int list or a list of Vector2i(x, y); else None."""
    body = re.sub(r'#[^\n]*', '', body)
    inner = body.strip()[1:-1]
    if not inner.strip():
        return None
    if re.fullmatch(r'[\s,\-\d]+', inner):
        return [int(v) for v in re.findall(r'-?\d+', inner)], 'flat'
    rows = re.findall(r'\[([\s,\-\d]*)\]', inner)
    if rows and re.fullmatch(r'(\s*\[[\s,\-\d]*\]\s*,?)+\s*', inner):
        widths = {len(re.findall(r'-?\d+', r)) for r in rows}
        if len(widths) == 1:
            return [int(v) for r in rows for v in re.findall(r'-?\d+', r)], f'rows{widths.pop()}'
    if re.fullmatch(r'(\s*Vector2i\(\s*-?\d+\s*,\s*-?\d+\s*\)\s*,?)+\s*', inner):
        return [int(v) for v in re.findall(r'-?\d+', inner.replace('Vector2i', ''))], 'vec2'
    return None


def encodings(vals):
    for enc, fmt in (('s16', 'h'), ('u16', 'H'), ('s8', 'b'), ('u8', 'B'), ('s32', 'i')):
        try:
            yield enc, struct.pack(f'>{len(vals)}{fmt}', *vals)
        except struct.error:
            pass


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--v1', default='C:/goal!-port')
    ap.add_argument('--dry-run', action='store_true')
    args = ap.parse_args()
    v1 = pathlib.Path(args.v1)
    sr = (v1 / 'reverse-engineering/binaries/sr-text-data.bin').read_bytes()
    sps = (v1 / 'extracted/original/disk.1/master.dex').read_bytes()[0x22:]
    src_scripts = v1 / 'game/scripts'
    dst_scripts = V2 / 'game/scripts'

    tables, report, files = {}, [], {}
    for path in sorted(src_scripts.glob('*.gd')):
        text = path.read_text(encoding='utf-8')
        files[path.name] = hashlib.sha256(text.encode('utf-8')).hexdigest()
        # Table literals, processed back to front so offsets stay valid.
        edits = []
        for m in ARRAY_START.finditer(text):
            open_at = m.end() - 1
            end = literal_span(text, open_at)
            parsed = parse_numbers(text[open_at:end])
            if not parsed:
                continue
            vals, shape = parsed
            if len(vals) < 8 and 'tables' not in path.name and 'table.gd' not in path.name:
                continue
            hit = None
            for enc, blob in encodings(vals):
                a = sr.find(blob)
                if a >= 0:
                    hit = (enc, a, blob)
                    break
            key = f'{path.name}:{m["name"]}'
            if not hit and shape.startswith('rows'):
                # Rows stored separately: locate each row on its own.
                w = int(shape[4:])
                row_entries = []
                for r in range(0, len(vals), w):
                    row = vals[r:r + w]
                    found = next(((enc, sr.find(blob), blob) for enc, blob in encodings(row) if sr.find(blob) >= 0), None)
                    if not found or sps.find(found[2]) < 0:
                        row_entries = None
                        break
                    cands = [i for i in range(len(sps)) if sps.startswith(found[2], i)]
                    b = min(cands, key=lambda i: abs(i - found[1]))
                    row_entries.append({'address': b + BASE, 'enc': found[0], 'count': w, 'sr_address': found[1] + BASE})
                if row_entries:
                    tables[key] = {'rows': row_entries}
                    call = f'OriginalBinary.table("{key}")'
                    edits.append((open_at, end, call) if m['indent'] else (m.start(), end, f'static var {m["name"]}: Array = {call}'))
                    continue
            if not hit:
                report.append(f'kept literal (not in SR binary): {path.name}:{m["name"]} ({len(vals)} values)')
                continue
            enc, a, blob = hit
            matches = [i for i in range(len(sps)) if sps.startswith(blob, i)] if sps.count(blob) > 1 else [sps.find(blob)]
            # Several matches (short code tables): take the one nearest the SR address.
            b = min(matches, key=lambda i: abs(i - a))
            if b < 0:
                # Same table, different contents in v1.1: locate by the neighbourhood shift.
                report.append(f'WARNING {path.name}:{m["name"]}: SR values not found verbatim in SPS; kept literal')
                continue
            if sps.count(blob) > 1:
                report.append(f'note {path.name}:{m["name"]}: {sps.count(blob)} SPS matches, nearest used (SR ${a + BASE:x} -> SPS ${b + BASE:x})')
            tables[key] = {'address': b + BASE, 'enc': enc, 'count': len(vals) if shape == 'flat' else len(vals),
                           'shape': shape, 'sr_address': a + BASE}
            indent = m['indent']
            call = f'OriginalBinary.table("{key}")'
            if indent:
                # Local inside a function: keep the declaration, swap only the literal.
                edits.append((open_at, end, call))
            else:
                edits.append((m.start(), end, f'static var {m["name"]}: Array = {call}'))
        for s, e, r in reversed(edits):
            text = text[:s] + r + text[e:]
        # Asset loads.
        text = ASSET_JSON.sub(lambda m: f'OriginalAssets.json("{m[1]}")', text)
        text = ASSET_LOAD.sub(lambda m: f'OriginalAssets.texture("{m[1]}")', text)
        for fname, old, new in TARGETED:
            if fname == path.name:
                if text.count(old) != 1:
                    sys.exit(f'targeted rewrite no longer matches in {fname}: {old!r}')
                text = text.replace(old, new)
                report.append(f'targeted rewrite: {fname}: {new[:70]}')
        text = text.replace('"res://main.tscn"', '"res://v1/lab.tscn"')
        text = re.sub(r'"res://(\w+_test)\.tscn"', r'"res://v1/\1.tscn"', text)
        if re.search(r'(?:load\(|get_file_as_string\()"res://assets/', text):
            report.append(f'WARNING {path.name}: unconverted res://assets reference')
        if not args.dry_run:
            (dst_scripts / path.name).write_text(text, encoding='utf-8')
            uid = path.with_name(path.name + '.uid')
            if uid.exists():
                shutil.copyfile(uid, dst_scripts / uid.name)

    if not args.dry_run:
        (V2 / 'game/v1').mkdir(exist_ok=True)
        for scene, new in SCENES.items():
            t = (v1 / 'game' / scene).read_text(encoding='utf-8')
            (V2 / 'game/v1' / (new or scene)).write_text(t, encoding='utf-8')
        (V2 / 'game/data').mkdir(exist_ok=True)
        (V2 / 'game/data/sps1817_tables.json').write_text(json.dumps(
            {'note': 'Addresses of original tables in SPS 1817 master.dex (payload base $5900). '
                     'Generated by tools/sync_v1.py; contains no game data.',
             'tables': tables}, indent=1) + '\n', encoding='utf-8')
        head = subprocess.run(['git', '-C', str(v1), 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
        dirty = subprocess.run(['git', '-C', str(v1), 'status', '--porcelain', 'game/scripts'], capture_output=True, text=True).stdout
        (V2 / 'docs/v1-sync.json').write_text(json.dumps(
            {'v1_head': head, 'v1_scripts_uncommitted': len(dirty.splitlines()), 'files_sha256': files,
             'tables_from_master_dex': len(tables), 'report': report}, indent=1) + '\n', encoding='utf-8')
    for line in report:
        print(line)
    print(f'{len(files)} scripts, {len(tables)} tables now read from master.dex')


if __name__ == '__main__':
    sys.exit(main())
