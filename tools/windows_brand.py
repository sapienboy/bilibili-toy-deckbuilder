"""Give an unsigned Godot 4.5.1 Windows export its game icon and version.

    python tools/windows_brand.py input.exe WhalefallPost.ico output.exe

Work on a private copy. Windows updates the executable's resources before
the original PCK is attached again, as in Godot's own Windows export order.
No editor settings, export templates or installed icon caches are touched.
"""
import argparse
import ctypes as ct
from ctypes import wintypes as win
from pathlib import Path
import re
import shutil
import struct
import sys
import tempfile

PROJECT = Path(__file__).resolve().parents[1] / 'game/project.godot'
SIZES = (16, 20, 24, 32, 40, 48, 64, 96, 128, 256)
ICON, GROUP, VERSION = 3, 14, 16
LANG = 0x0409  # Replace the original GODOT_ICON and version, including their language.
if sys.platform != 'win32':
    raise SystemExit('Windows resource updates require Windows.')

kernel = ct.WinDLL('kernel32', use_last_error=True)
imagehlp = ct.WinDLL('imagehlp', use_last_error=True)


def api(function, result, *args):
    function.argtypes = args
    function.restype = result
    return function


H, PTR, WORD, DWORD = win.HANDLE, ct.c_void_p, win.WORD, win.DWORD
begin = api(kernel.BeginUpdateResourceW, H, win.LPCWSTR, win.BOOL)
update = api(kernel.UpdateResourceW, win.BOOL, H, PTR, PTR, WORD, PTR, DWORD)
end = api(kernel.EndUpdateResourceW, win.BOOL, H, win.BOOL)
load = api(kernel.LoadLibraryExW, H, win.LPCWSTR, H, DWORD)
free = api(kernel.FreeLibrary, win.BOOL, H)
find = api(kernel.FindResourceExW, H, H, PTR, PTR, WORD)
load_data = api(kernel.LoadResource, H, H, H)
lock = api(kernel.LockResource, PTR, H)
size = api(kernel.SizeofResource, DWORD, H, H)
checksum = api(imagehlp.MapFileAndCheckSumW, DWORD, win.LPCWSTR, ct.POINTER(DWORD), ct.POINTER(DWORD))


def checked(value):
    if not value:
        raise ct.WinError(ct.get_last_error())
    return value


def fetch(module, kind, key):
    name = key if isinstance(key, int) else ct.c_wchar_p(key)
    ref = checked(find(module, kind, name, LANG))
    pointer = checked(lock(checked(load_data(module, ref))))
    return ct.string_at(pointer, checked(size(module, ref)))


def inspect_resources(path, expected=None):
    # Load only as a data file / image resource, never run the executable here.
    module = checked(load(str(path), None, 0x02 | 0x20))
    try:
        group = fetch(module, GROUP, 'GODOT_ICON')
        if not expected:
            if struct.unpack_from('<HHH', group) != (0, 1, 6):
                raise ValueError('Expected the six original Godot icon frames.')
        else:
            for (kind, key), payload in expected.items():
                if fetch(module, kind, key) != payload:
                    raise ValueError(f'Resource check failed: {kind}/{key}')
        return fetch(module, 24, 1)  # Application manifest.
    finally:
        checked(free(module))


def write_resources(path, items):
    handle = checked(begin(str(path), False))
    try:
        for (kind, key), payload in items.items():
            name = key if isinstance(key, int) else ct.c_wchar_p(key)
            checked(update(handle, kind, name, LANG, payload, len(payload)))
    except BaseException:
        end(handle, True)
        raise
    checked(end(handle, False))


def icon_resources(path):
    raw = path.read_bytes()
    if struct.unpack_from('<HHH', raw) != (0, 1, len(SIZES)):
        raise ValueError('Generate the multi-size icon with tools/windows_icon.gd.')
    group = bytearray(raw[:6])
    result = {}
    pos = 6 + 16 * len(SIZES)
    for i, side in enumerate(SIZES):
        at = 6 + 16 * i
        w, h, colors, planes, depth, length, start = struct.unpack_from('<BBHHHII', raw, at)
        png = raw[start:start + length]
        if ((w or 256, h or 256, colors, planes, depth) != (side, side, 0, 1, 32)
                or start != pos or length != len(png) or not png.startswith(b'\x89PNG\r\n\x1a\n')
                or struct.unpack_from('>II', png, 16) != (side, side)):
            raise ValueError(f'Invalid PNG frame for {side}px.')
        # An RT_GROUP_ICON entry refers to an RT_ICON ID instead of a byte offset.
        result[ICON, i + 1] = png
        group.extend(raw[at:at + 12] + struct.pack('<H', i + 1))
        pos += length
    if pos != len(raw):
        raise ValueError('Trailing icon data.')
    result[GROUP, 'GODOT_ICON'] = bytes(group)
    return result


def version_block(key, value='', children=()):
    def wide(text):
        return (text + '\0').encode('utf-16le')

    def padded(data):
        return data + bytes(-len(data) % 4)

    text = isinstance(value, str)
    payload = wide(value) if text and value else (b'' if text else value)
    data = padded(bytes(6) + wide(key)) + payload
    for item in children:
        data = padded(data) + item
    return struct.pack('<HHH', len(data), len(payload) // (2 if text else 1), int(text)) + data[6:]


def version_resource(title, version, filename):
    numbers = [int(n) for n in version.split('.')]
    if len(numbers) not in (2, 3, 4) or not all(0 <= x <= 65535 for x in numbers):
        raise ValueError('Windows requires two to four numeric version fields.')
    a, b, c, d = (numbers + [0, 0])[:4]
    hi, lo = (a << 16) | b, (c << 16) | d
    fixed = struct.pack('<13I', 0xFEEF04BD, 0x10000, hi, lo, hi, lo, 0x3F, 0, 0x40004, 1, 0, 0, 0)
    fields = {
        'FileDescription': title, 'FileVersion': version, 'ProductName': title,
        'ProductVersion': version, 'OriginalFilename': filename, 'InternalName': Path(filename).stem,
        'Comments': 'Powered by Godot Engine 4.5.1 (MIT)',
        'LegalCopyright': 'Godot Engine (c) 2007-present Juan Linietsky, Ariel Manzur and Godot Engine contributors',
    }
    table = version_block('040904b0', children=[version_block(k, v) for k, v in fields.items()])
    translation = version_block('Translation', struct.pack('<HH', LANG, 1200))
    return version_block('VS_VERSION_INFO', fixed, [
        version_block('StringFileInfo', children=[table]),
        version_block('VarFileInfo', children=[translation]),
    ])


def layout(file):
    """Read only the fields needed for the pinned x86_64 release template."""
    file.seek(0)
    header = file.read(4096)
    if len(header) != 4096:
        raise ValueError('Truncated Windows executable.')
    pe, = struct.unpack_from('<I', header, 60)
    if pe + 24 > len(header):
        raise ValueError('Invalid PE header offset.')
    magic, cpu, count, optional = struct.unpack_from('<4sHH12xH', header, pe)
    opt = pe + 24
    if (header[:2] != b'MZ' or magic != b'PE\0\0' or cpu != 0x8664
            or optional != 240 or opt + optional + count * 40 > len(header)
            or struct.unpack_from('<H', header, opt)[0] != 0x20B):
        raise ValueError('Expected a Godot Windows x86_64 release.')
    if any(struct.unpack_from('<II', header, opt + 112 + 4 * 8)):
        raise ValueError('Signed exports are not supported. Apply branding before signing.')
    rows = {}
    for i in range(count):
        at = opt + optional + 40 * i
        name, length, start = struct.unpack_from('<8s8xII', header, at)
        rows[name.rstrip(b'\0')] = (at, start, length)
    if not {b'pck', b'.rsrc', b'.text', b'.rdata', b'.pdata'} <= rows.keys():
        raise ValueError('Unrecognized Godot template sections.')
    return rows, opt + 64


def split_export(source, stage):
    # The exporter points the small "pck" placeholder to its appended bundle.
    # Reconnect the original zero-filled placeholder for the Windows updater.
    sections, _ = layout(source)
    section, start, count = sections[b'pck']
    _, data, length = sections[b'.rdata']
    placeholder = data + length
    gap = sections[b'.pdata'][1] - placeholder
    source.seek(placeholder)
    if gap != 512 or source.read(gap) != bytes(gap):
        raise ValueError('Unrecognized Godot 4.5.1 Windows PCK placeholder.')
    if start != max(pos + n for name, (_, pos, n) in sections.items() if name != b'pck'):
        raise ValueError('Unexpected data before the PCK.')
    source.seek(start)
    if source.read(20) != struct.pack('<4s4I', b'GDPC', 3, 4, 5, 1):
        raise ValueError('Expected the embedded Godot 4.5.1 PCK v3.')
    source.seek(-12, 2)
    if source.read(12) != struct.pack('<Q4s', count - 12, b'GDPC') or source.tell() != start + count:
        raise ValueError('Damaged or non-final PCK.')
    source.seek(0)
    with stage.open('xb') as out:
        while out.tell() < start:
            block = source.read(min(start - out.tell(), 1024 * 1024))
            if not block:
                raise EOFError('Export changed during packaging.')
            out.write(block)
        out.seek(section + 16)
        out.write(struct.pack('<II', gap, placeholder))
    return start, count


def append_pack(source, stage, start, count):
    # Godot 4.5.1: EditorExportPlatformWindows::fixup_embedded_pck.
    # PCK v3 directory and data offsets are relative to the pack itself.
    with stage.open('r+b') as out:
        sections, checksum_at = layout(out)
        offset = out.seek(0, 2)
        if offset % 512 or offset + count >= 2**32:
            raise ValueError('Invalid PE alignment or file size.')
        source.seek(start)
        shutil.copyfileobj(source, out)
        out.seek(sections[b'pck'][0] + 16)
        out.write(struct.pack('<II', count, offset))
    old, new = DWORD(), DWORD()
    if checksum(str(stage), ct.byref(old), ct.byref(new)) != 0:
        raise OSError('Could not compute Windows PE checksum.')
    with stage.open('r+b') as out:
        out.seek(checksum_at)
        out.write(struct.pack('<I', new.value))
        sections, _ = layout(out)
        _, actual, pack_size = sections[b'pck']
        if actual != offset or pack_size != count or out.seek(0, 2) != offset + count:
            raise ValueError('PCK section bounds changed.')
        out.seek(offset)
        source.seek(start)
        for block in iter(lambda: source.read(1024 * 1024), b''):
            if block != out.read(len(block)):
                raise ValueError('Embedded PCK changed.')


def brand(source, icon, target):
    if source == target or source.suffix.lower() != '.exe' or target.suffix.lower() != '.exe':
        raise ValueError('Use two different paths for the source and destination executables.')
    config = PROJECT.read_text(encoding='utf-8')
    title = re.search(r'^config/name="([^"]+)"', config, re.MULTILINE)[1]
    version = re.search(r'^config/version="([^"]+)"', config, re.MULTILINE)[1]
    items = icon_resources(icon)
    items[VERSION, 1] = version_resource(title, version, target.name)
    with tempfile.TemporaryDirectory(dir=target.parent, prefix='whalefall-') as temp:
        stage = Path(temp) / target.name
        with source.open('rb') as original:
            start, count = split_export(original, stage)
            manifest = inspect_resources(stage)
            write_resources(stage, items)
            append_pack(original, stage, start, count)
        if inspect_resources(stage, items) != manifest:
            raise ValueError('Application manifest changed.')
        stage.replace(target)
    print(f'{title} {version}: {target.name}, {target.stat().st_size:,} bytes; '
          f'{len(SIZES)} icon frames verified, {count:,} PCK bytes unchanged.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ('source', 'icon', 'target'):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    brand(args.source.resolve(strict=True), args.icon.resolve(strict=True), args.target.resolve())
