"""Package Godot's Web export into a relative-path Toy distribution.

No application binary is modified. Binary data blocks hold XZ engine
and gzip resource streams. Verify all parts and compare the complete original before
making a ZIP, including the HTML and total-size checks on the expanded files.
"""
import hashlib
import gzip
import lzma
import json
from pathlib import Path
import re
import zlib
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'build/web'
DEST = ROOT / 'build/toy'
ZIP = ROOT / 'build/WhalefallPost-Toy.zip'
LIMIT = 50_000_000
BLOCK = 960_000
MIMES = {'index.wasm': 'application/wasm', 'index.pck': 'application/octet-stream'}


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError('Check the Godot loader version before bundling ' + old)
    return text.replace(old, new)


def engine_stream(raw: bytes) -> bytes:
    """Reuse only a verified, unchanged engine. The PCK is rebuilt every time."""
    key = hashlib.sha256(raw).hexdigest()
    cache = ROOT / '.work' / 'compression' / (key + '.6.xz')
    if cache.is_file():
        try:
            candidate = cache.read_bytes()
            if lzma.decompress(candidate, format=lzma.FORMAT_XZ, memlimit=16 << 20) == raw:
                return candidate
        except (OSError, EOFError, lzma.LZMAError):
            pass
    # The embedded reader accepts XZ with a CRC32 and an 8 MiB dictionary.
    data = lzma.compress(raw, format=lzma.FORMAT_XZ, check=lzma.CHECK_CRC32, preset=6)
    cache.parent.mkdir(parents=True, exist_ok=True)
    cache.write_bytes(data)
    return data


def engine_reader() -> bytes:
    package = ROOT / 'tools' / 'vendor' / 'xz-decompress-0.2.3.min.js'
    decoder = package.read_bytes().replace(b'\r\n', b'\n')
    if hashlib.sha256(decoder).hexdigest() != 'd83649874b6198df07340a88377613ccd2267aebb9f18b3be26c6904a81bac52':
        raise ValueError('Unexpected XZ decoder. Check the vendored release and license.')
    notice = (ROOT / 'game' / 'credits' / 'WEB-UNPACK.txt').read_text(encoding='utf-8')
    return ('/*!\n' + notice + '*/\n').encode('utf-8') + decoder


def resource_stream(raw: bytes) -> bytes:
    # The PCK mainly consists of already-compressed textures and audio. A
    # larger deflate buffer reduces overhead without re-encoding those assets.
    stream = zlib.compressobj(9, zlib.DEFLATED, 31, 9)
    return stream.compress(raw) + stream.flush()


def pack():
    modules = {}
    manifest = {}
    for filename, mime in MIMES.items():
        raw = (SOURCE / filename).read_bytes()
        data = engine_stream(raw) if filename.endswith('.wasm') else resource_stream(raw)
        pieces = []
        method = 'xz' if filename.endswith('.wasm') else 'gzip'
        entry = {'size': len(raw), 'type': mime, 'encoding': method, 'pieces': pieces}
        manifest[filename] = entry
        prefix = 'engine' if filename.endswith('.wasm') else 'voyage'
        for i, start in enumerate(range(0, len(data), BLOCK)):
            piece = data[start:start + BLOCK]
            fingerprint = hashlib.sha256(piece).hexdigest()[:16]
            name = f'{prefix}-{i:02}-{fingerprint}.data'
            modules[name] = piece
            if len(modules[name]) > 1_000_000:
                raise ValueError('Oversized asset module ' + name)
            pieces.append([name, len(piece)])
        returned = b''.join(modules[n] for n, _ in pieces)
        if (lzma.decompress if method == 'xz' else gzip.decompress)(returned) != raw:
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
    modules['xz-decompress.js'] = engine_reader()
    loader = (ROOT / 'tools/packs.js').read_text(encoding='utf-8')
    modules['packs.js'] = replace_once(loader, '__WHALEFALL_MANIFEST__',
                                         json.dumps(manifest, separators=(',', ':'))).encode('utf-8')
    html = (SOURCE / 'index.html').read_text(encoding='utf-8')
    html = replace_once(html, '<script src="index.js"></script>',
                        '<script src="xz-decompress.js"></script>\n<script src="packs.js"></script>\n<script src="index.js"></script>')
    modules['index.html'] = html.encode('utf-8')
    total = sum(map(len, modules.values()))
    print(f'Expanded Toy size {total:,}, index.html {len(modules["index.html"]):,} bytes')
    if total > LIMIT or len(modules['index.html']) > 1_000_000:
        raise ValueError('Toy budget exceeded, check resource sizes.')
    DEST.mkdir(parents=True, exist_ok=True)
    for f in DEST.iterdir():
        if re.fullmatch(r'(engine|voyage)-\d+(?:\.js|-[a-f0-9]{16}\.data)', f.name) and f.name not in modules:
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
