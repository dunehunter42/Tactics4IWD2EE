"""Read-only audit of IWD2 CREs, ARE actors, inventory and BAF potion rules."""

from __future__ import annotations

import argparse
from functools import lru_cache
import json
import re
import struct
from pathlib import Path


CRE_SCRIPTS = {
    'team': 0x1AC,
    'special1': 0x1B4,
    'override': 0x274,
    'special3': 0x27C,
    'special2': 0x284,
    'combat': 0x28C,
    'movement': 0x294,
}
ARE_SCRIPTS = (0x50, 0x58, 0x60, 0x68, 0x70, 0x78, 0x88, 0x90, 0x98)
POTION = re.compile(r'\b(?:HasItem|UseItem)\s*\(\s*"(00POTN\d{2})"', re.I)
BLOCK = re.compile(r'^IF\s*\n(?P<body>.*?)^END\s*$', re.I | re.M | re.S)


def u16(data: bytes, offset: int) -> int:
    return struct.unpack_from('<H', data, offset)[0]


def u32(data: bytes, offset: int) -> int:
    return struct.unpack_from('<I', data, offset)[0]


def ref(data: bytes, offset: int, size: int = 8) -> str:
    return data[offset:offset + size].split(b'\0', 1)[0].decode('latin1').strip()


def script_ref(data: bytes, offset: int) -> str:
    value = ref(data, offset)
    return '' if value.upper() == 'NONE' else value


def find_files(directory: Path, extension: str) -> dict[str, Path]:
    return {p.stem.upper(): p for p in directory.iterdir()
            if p.is_file() and p.suffix.upper() == extension}


def inspect_cre(path: Path) -> dict:
    data = path.read_bytes()
    if len(data) < 0x622 or data[:4] != b'CRE ':
        raise ValueError(f'{path}: invalid or truncated CRE')
    slot_base, item_base, item_count, effect_base = struct.unpack_from('<IIII', data, 0x612)
    if (slot_base + 52 * 2 > len(data) or item_count > 4096 or
            item_base + item_count * 0x14 > len(data) or effect_base > len(data)):
        raise ValueError(f'{path}: invalid item offsets or count')
    items = []
    for i in range(item_count):
        off = item_base + i * 0x14
        items.append({'index': i, 'resref': ref(data, off), 'charges': u16(data, off + 0x0A)})
    inventory = []
    warnings = []
    for slot in range(25, 49):
        index = u16(data, slot_base + slot * 2)
        if index == 0xFFFF:
            continue
        if index >= item_count:
            warnings.append(f'inventory slot {slot} references invalid item {index}')
            continue
        inventory.append({'slot': slot, **items[index]})
    general, race = data[0x385], data[0x386]
    return {
        'cre': path.stem.upper(), 'file': str(path), 'level': data[0x8A],
        'class_levels': list(data[0x8B:0x96]),
        'general': general, 'race': race,
        'undead': general == 4 or race == 167,
        'scripts': {name: script_ref(data, off) for name, off in CRE_SCRIPTS.items()},
        'inventory': inventory,
        'potions': [item for item in inventory if item['resref'].upper().startswith('00POTN')],
        'warnings': warnings,
    }


def scan_actors(area_files: dict[str, Path], targets: set[str]) -> dict[str, list[dict]]:
    result = {target: [] for target in targets}
    for area, path in area_files.items():
        data = path.read_bytes()
        if len(data) < 0x6A or data[:4] != b'AREA':
            continue
        base, count = u32(data, 0x64), u16(data, 0x68)
        if count > 10000 or base + count * 0x110 > len(data):
            continue
        for i in range(count):
            off = base + i * 0x110
            cre = ref(data, off + 0x80).upper()
            if cre in targets:
                scripts = {f'0x{slot:02X}': script_ref(data, off + slot)
                           for slot in ARE_SCRIPTS}
                result[cre].append({
                    'area': area, 'actor_index': i,
                    'actor_name': ref(data, off, 32), 'scripts': scripts,
                })
    return result


def index_bafs(directories: list[Path]) -> dict[str, list[Path]]:
    result: dict[str, list[Path]] = {}
    for directory in directories:
        if not directory.exists():
            continue
        for path in directory.rglob('*'):
            if path.is_file() and path.suffix.upper() == '.BAF':
                result.setdefault(path.stem.upper(), []).append(path)
    return result


@lru_cache(maxsize=None)
def potion_rules(path: Path) -> list[dict]:
    source = path.read_text(encoding='latin1')
    result = []
    for match in BLOCK.finditer(source):
        body = match.group('body')
        potions = sorted({item.upper() for item in POTION.findall(body)})
        if not potions:
            continue
        thresholds = [int(x) for x in re.findall(r'HPPercentLT\s*\(\s*Myself\s*,\s*(\d+)\s*\)', body, re.I)]
        result.append({
            'file': str(path), 'line': source.count('\n', 0, match.start()) + 1,
            'potions': potions, 'hp_below': thresholds,
            'checks_invisibility': bool(re.search(r'!StateCheck\s*\(\s*Myself\s*,\s*STATE_INVISIBLE', body, re.I)),
            'checks_heal_timer': 'I2TPA_Heal' in body,
        })
    return result


def audit(game: Path, names: list[str], source_dirs: list[Path]) -> list[dict]:
    override = game / 'Override'
    if not override.is_dir():
        raise ValueError(f'Override directory not found: {override}')
    cre_files = find_files(override, '.CRE')
    area_files = find_files(override, '.ARE')
    bafs = index_bafs(source_dirs)
    targets = {name.upper().removesuffix('.CRE') for name in names}
    actors = scan_actors(area_files, targets)
    reports = []
    for name in sorted(targets):
        path = cre_files.get(name)
        if path is None:
            reports.append({'cre': name, 'error': 'CRE not present in Override (BIFF not inspected)'})
            continue
        entry = inspect_cre(path)
        entry['actors'] = actors[name]
        script_refs = {value.upper() for value in entry['scripts'].values() if value}
        for actor in actors[name]:
            script_refs.update(value.upper() for value in actor['scripts'].values() if value)
        entry['potion_rules'] = [rule for script in sorted(script_refs)
                                 for baf in bafs.get(script, [])
                                 for rule in potion_rules(baf)]
        entry['unmatched_scripts'] = sorted(script for script in script_refs if script not in bafs)
        reports.append(entry)
    return reports


def show_text(reports: list[dict]) -> None:
    for entry in reports:
        print(f"\n{entry['cre']}")
        if 'error' in entry:
            print(f"  {entry['error']}")
            continue
        print(f"  level={entry['level']} general={entry['general']} race={entry['race']} undead={entry['undead']}")
        scripts = ', '.join(f'{k}={v}' for k, v in entry['scripts'].items() if v)
        print('  CRE scripts: ' + (scripts or '-'))
        print('  inventory potions: ' + (', '.join(f"{x['resref']} x{x['charges']} (slot {x['slot']})" for x in entry['potions']) or '-'))
        if entry['actors']:
            for actor in entry['actors']:
                scripts = ', '.join(f'{k}={v}' for k, v in actor['scripts'].items() if v)
                print(f"  actor: {actor['area']} #{actor['actor_index']} {actor['actor_name']} [{scripts}]")
        else:
            print('  actor: none found in Override ARE files')
        for rule in entry['potion_rules']:
            print(f"  BAF potion rule: {Path(rule['file']).name}:{rule['line']} "
                  f"{','.join(rule['potions'])} HP<{','.join(map(str, rule['hp_below'])) or '?'} "
                  f"invisibility={rule['checks_invisibility']} timer={rule['checks_heal_timer']}")
        for warning in entry['warnings']:
            print(f'  WARNING: {warning}')


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('cre', nargs='+', help='CRE resource names, with or without .CRE')
    parser.add_argument('--game', type=Path, required=True, help='IWD2 game directory')
    parser.add_argument('--source-dir', type=Path, action='append', default=[],
                        help='BAF source tree to inspect; may be repeated')
    parser.add_argument('--json', action='store_true', help='emit machine-readable JSON')
    args = parser.parse_args()
    source_dirs = args.source_dir or [args.game / 'Tactics4IWD2EE']
    reports = audit(args.game, args.cre, source_dirs)
    if args.json:
        print(json.dumps(reports, ensure_ascii=False, indent=2))
    else:
        show_text(reports)


if __name__ == '__main__':
    main()
