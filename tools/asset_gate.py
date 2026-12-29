"""Keep a review tied to the exact source, texture settings and proof shown.

Run with no arguments before export. Recording is a separate explicit action
after looking at a named proof. No artwork is generated or edited here.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASSET = ROOT / 'game/assets'
EMBLEMS = {ROOT / 'game/icon.png': 256, ASSET / 'whale_seal.png': 192}
REVIEW = ROOT / 'docs/review'
ACCEPTED = REVIEW / 'assets.json'
RETIRED = REVIEW / 'retired.json'
REFS = ('heroes', 'rivals', 'monsters', 'wardens')
HEADS = {11, 12, 13, 14, 15, 16, *range(100, 112)}
ART = {'watchmarks', 'confluence', 'titlecloth', 'kite_story', 'shore_story', 'threads', 'seaemblems', 'waymarks', 'huaihua', 'belowstairs', 'knock', 'sundepth', 'dayseal', 'dayseal2', 'dayseal3', 'stillmorning', *(f'gifts{i}' for i in range(9)), *(f'lastport{i}' for i in range(6)),
       'charms', 'lampfish', 'cinema', 'cover', 'depths', 'embers', 'objects', 'outskirts',
       *REFS, *(f'{group}{i}' for group in ('boss', 'sea') for i in range(6)),
       *(f'head{i}' for i in range(5)), 'drake16', 'drake16b', 'drake110', 'drake111',
       *(f'tale{h}{p}' for h in range(4) for p in range(5)),
       *(f'keepsake{i}' for i in range(4))}
WARE = {'locust', 'topsail', 'peony', 'orrery', 'nautilus', 'vermillion', 'wick', 'inkstone', 'receipts'}
SPARE = {'islands', 'print0', 'print2', 'print4'}


def digest(path: Path) -> str:
    if path.suffix == '.md':
        return hashlib.sha256(path.read_text(encoding='utf-8').encode('utf-8')).hexdigest()
    return hashlib.sha256(path.read_bytes()).hexdigest()


def uid(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding='utf-8'))


def signature(path: Path) -> str:
    source = path.with_suffix(path.suffix + '.import').read_text(encoding='utf-8')
    values = source.split('[params]')[-1].replace('\r', '').strip().encode()
    return hashlib.sha256(values).hexdigest()


def inspect(path: Path, blacklist: dict) -> dict:
    key = digest(path)
    if key in blacklist:
        raise ValueError(f'{path.name} retired: {blacklist[key]}')
    settings = signature(path)
    if path in EMBLEMS:
        header = path.read_bytes()[:26]
        size = EMBLEMS[path].to_bytes(4, 'big')
        if (not header.startswith(b'\x89PNG\r\n\x1a\n') or header[12:16] != b'IHDR' or
                header[16:24] != size * 2 or header[24:26] != b'\x08\x06'):
            raise ValueError('Expected a square RGBA game emblem in ' + path.name)
    if path.suffix == '.glb':
        header = path.read_bytes()[:12]
        if header[:8] != b'glTF\x02\0\0\0' or int.from_bytes(header[8:], 'little') != path.stat().st_size:
            raise ValueError('Invalid binary glTF ' + path.name)
    if path.suffix == '.webp':
        header = path.read_bytes()[:30]
        if header[:4] != b'RIFF' or header[8:12] != b'WEBP':
            raise ValueError('Invalid WEBP ' + path.name)
        if path.stem.startswith(('head', 'drake', 'lampfish', 'dayseal')) and not (header[12:16] == b'VP8X' and header[20] & 16):
            raise ValueError('Missing alpha in ' + path.name)
    if path.suffix == '.ogg' and not path.read_bytes().startswith(b'OggS'):
        raise ValueError('Invalid Ogg ' + path.name)
    return {'sha256': key, 'import': settings}


def sources() -> set[Path]:
    art = {ASSET / 'art' / (name + '.webp') for name in ART}
    music = set((ASSET / 'audio').glob('*.ogg'))
    models = {ASSET / 'ware' / (name + '.glb') for name in WARE}
    return art | music | models | set(EMBLEMS)


def required_audio() -> set[str]:
    common = {'boss112', 'moor', 'storm', 'subsea', 'harbor', 'route', 'eclipse', 'letter',
              'blade', 'paw', 'ink', 'anchor', 'leviathan', 'victory'}
    common |= {f'boss{i}' for i in HEADS} | {f'field{i}' for i in range(4)}
    # Each calibrated onset names an actual one-shot.
    ledger = (ROOT / 'game/scripts/foley_onsets.gd').read_text(encoding='utf-8')
    common.update(re.findall(r'"(\w+)":\d+', ledger))
    return common | {f'hero{i}' for i in range(4)} | {f'headhit{i}' for i in HEADS - {15}}


def references() -> dict:
    return {k: digest(ASSET / 'art' / (k + '.webp')) for k in REFS}


def record(names, proofs, note, reviewer):
    if not note or not reviewer or not proofs:
        raise ValueError('Provide --proof, --note and --reviewer for the reviewed batch')
    evidence = {}
    for title in proofs:
        proof = (ROOT / title).resolve()
        if REVIEW not in proof.parents or not proof.is_file() or proof.suffix not in {'.webp', '.jpg', '.png', '.md'}:
            raise ValueError('Use an actual proof or audio note under docs/review')
        evidence[uid(proof)] = digest(proof)
    allowed = {uid(p): p for p in sources()}
    checks = load(ACCEPTED) if ACCEPTED.exists() else {}
    banned = load(RETIRED)
    basis = references()
    for name in names:
        if name not in allowed:
            raise ValueError(f'{name} is outside the release manifest')
        if name.endswith(('.webp', '.png', '.glb')) and not any(k.endswith(('.webp', '.jpg', '.png')) for k in evidence):
            raise ValueError('A drawing requires a visual proof')
        checks[name] = {**inspect(allowed[name], banned), 'evidence': evidence,
                        'reviewer': reviewer, 'result': note}
        if name.endswith(('.webp', '.png')):
            checks[name]['references'] = basis
    ACCEPTED.write_text(json.dumps(checks, ensure_ascii=False, sort_keys=True, indent=2) + '\n',
                        encoding='utf-8', newline='\n')
    print('Recorded', len(names), 'assets. Run the gate again without options.')


def verify():
    failures = []
    checks = load(ACCEPTED) if ACCEPTED.exists() else {}
    banned = load(RETIRED)
    basis = references()
    expected = sources()
    for f in (ASSET / 'art').iterdir():
        if f.is_file() and not f.name.endswith('.import') and f not in expected and f.name not in {n+'.webp' for n in SPARE}:
            failures.append('Unregistered art in production directory: ' + f.name)
    for f in (ASSET / 'ware').iterdir():
        if f.is_file() and not f.name.endswith('.import') and f not in expected:
            failures.append('Unregistered stage model: ' + f.name)
    for f in (ASSET / 'audio').iterdir():
        if f.is_file() and not f.name.endswith('.import') and f not in expected:
            failures.append('Unregistered audio file: ' + f.name)
    for name in sorted(required_audio()):
        if not (ASSET / 'audio' / (name + '.ogg')).is_file():
            failures.append('Missing audio ' + name)
    for old in set(checks) - {uid(p) for p in expected}:
        failures.append('Orphaned record ' + old)
    evidence_cache = {}
    for path in sorted(expected):
        key = uid(path)
        try:
            actual = inspect(path, banned)
            row = checks.get(key, {})
            if not row:
                failures.append('Needs review: ' + key)
                continue
            for field, value in actual.items():
                if row.get(field) != value:
                    failures.append(f'Changed {field}: {key}')
            if path.suffix == '.webp' and row.get('references') != basis:
                failures.append('Changed style reference for ' + key)
            if not all(row.get(k) for k in ('evidence', 'result', 'reviewer')):
                failures.append('Incomplete sign-off: ' + key)
            for proof, stamp in row.get('evidence', {}).items():
                file = (ROOT / proof).resolve()
                if REVIEW not in file.parents:
                    failures.append('Outside review directory: ' + proof)
                    continue
                if file not in evidence_cache:
                    evidence_cache[file] = digest(file)
                if stamp != evidence_cache[file]:
                    failures.append('Proof changed: ' + proof)
        except (OSError, ValueError) as problem:
            failures.append(str(problem))
    if failures:
        raise SystemExit('Review required before export\n' + '\n'.join(dict.fromkeys(failures)))
    print(f'Art and audio review: {len(expected)} files, {len(evidence_cache)} proofs, '
          f'{len(banned)} retired versions. OK.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--record', nargs='+', help='exact paths relative to repository root')
    parser.add_argument('--proof', action='append', help='one evidence path per option')
    parser.add_argument('--reviewer')
    parser.add_argument('--note')
    args = parser.parse_args()
    if args.record:
        record(args.record, args.proof, args.note, args.reviewer)
    else:
        verify()
