"""Package Godot's Web export into a relative-path Toy distribution.

No application binary is modified. JS asset modules bundle the two gzip
streams. Decode each generated module and compare the complete original before
making a ZIP, including the HTML and total-size checks on the expanded files.
"""
import base64
import gzip
import json
from pathlib import Path
import re
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'build/web'
DEST = ROOT / 'build/toy'
ZIP = ROOT / 'build/WhalefallPost-Toy.zip'
LIMIT = 50_000_000
BLOCK = 768_000
RECORD = re.compile(rb'WhalefallPackages\.accept\("([-\w.]+)","([^"\\]+)"\);\n')
MIMES = {'index.wasm': 'application/wasm', 'index.pck': 'application/octet-stream'}


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError('Check the Godot loader version before bundling ' + old)
    return text.replace(old, new)


def unpack(filename, data):
    match = RECORD.fullmatch(data)
    if not match or match[1].decode('ascii') != filename:
        raise ValueError('Invalid module ' + filename)
    return base64.b85decode(match[2])


def pack():
    modules = {}
    manifest = {}
    for filename, mime in MIMES.items():
        raw = (SOURCE / filename).read_bytes()
        data = gzip.compress(raw, compresslevel=9, mtime=0)
        pieces = []
        entry = {'size': len(raw), 'type': mime, 'pieces': pieces}
        manifest[filename] = entry
        prefix = 'engine' if filename.endswith('.wasm') else 'voyage'
        for i, start in enumerate(range(0, len(data), BLOCK)):
            piece = data[start:start + BLOCK]
            name = f'{prefix}-{i:02}.js'
            script = f'WhalefallPackages.accept("{name}","'.encode()
            modules[name] = script + base64.b85encode(piece) + b'");\n'
            if len(modules[name]) > 1_000_000:
                raise ValueError('Oversized asset module ' + name)
            pieces.append([name, len(piece)])
        returned = b''.join(unpack(n, modules[n]) for n, _ in pieces)
        if gzip.decompress(returned) != raw:
            raise ValueError('Round-trip failure for ' + filename)
        print(f'{filename} {len(raw):,} -> {len(data):,} bytes in {len(pieces)} parts')

    for name in ('index.icon.png', 'index.apple-touch-icon.png', 'index.audio.worklet.js',
                 'index.audio.position.worklet.js', 'index.png'):
        modules[name] = (SOURCE / name).read_bytes()
    js = (SOURCE / 'index.js').read_text(encoding='utf-8')
    js = replace_once(js, 'return fetch(file).then(function (response) {',
                      'return WhalefallPackages.load(file).then(function (response) {')
    # A truncated stream must fail visibly rather than leave loading at 99%.
    js = replace_once(js, 'controller.close();\n\t\t\t\t});',
                      'controller.close();\n\t\t\t\t}).catch(error => controller.error(error));')
    modules['index.js'] = js.encode('utf-8')
    loader = (ROOT / 'tools/packs.js').read_text(encoding='utf-8')
    modules['packs.js'] = replace_once(loader, '__WHALEFALL_MANIFEST__',
                                         json.dumps(manifest, separators=(',', ':'))).encode('utf-8')
    html = (SOURCE / 'index.html').read_text(encoding='utf-8')
    html = replace_once(html, '<script src="index.js"></script>',
                        '<script src="packs.js"></script>\n<script src="index.js"></script>')
    modules['index.html'] = html.encode('utf-8')
    total = sum(map(len, modules.values()))
    print(f'Expanded Toy size {total:,}, index.html {len(modules["index.html"]):,} bytes')
    if total > LIMIT or len(modules['index.html']) > 1_000_000:
        raise ValueError('Toy budget exceeded, review import settings')
    DEST.mkdir(parents=True, exist_ok=True)
    for f in DEST.iterdir():
        if re.fullmatch(r'(engine|voyage)-\d+\.js', f.name) and f.name not in modules:
            f.unlink()
    work = ZIP.with_suffix('.tmp')
    with ZipFile(work, 'w', ZIP_DEFLATED, compresslevel=9) as archive:
        for name, data in modules.items():
            (DEST / name).write_bytes(data)
            archive.writestr(name, data)
    with ZipFile(work) as archive:
        if archive.testzip() is not None or set(archive.namelist()) != set(modules):
            raise ValueError('Corrupt ZIP')
        if sum(row.file_size for row in archive.infolist()) != total or work.stat().st_size > LIMIT:
            raise ValueError('Unexpected ZIP size')
    work.replace(ZIP)
    print(f'{ZIP.name} {ZIP.stat().st_size:,} bytes, {len(modules)} files')


if __name__ == '__main__':
    pack()
