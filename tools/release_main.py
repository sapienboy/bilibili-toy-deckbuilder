"""Check the committed game and downloads. Only --push writes to origin/main."""
import argparse
import gzip
import hashlib
import re
import struct
import subprocess
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
LATEST = "https://github.com/sapienboy/whalefall-post/releases/latest"
PACKS = ("WhalefallPost-Web.zip", "WhalefallPost-Windows-x64.zip")


def git(*args):
    return subprocess.check_output(
        ["git", *args], cwd=ROOT, encoding="utf-8"
    ).strip()


def require(ok, reason):
    if not ok:
        raise SystemExit(reason)


def check_config(data, version, label):
    # Godot 4.5 project.binary stores a length-prefixed String Variant.
    # Read the serialized setting, not a version string in a changelog.
    raw = version.encode("ascii")
    size = 8 + ((len(raw) + 3) // 4) * 4
    key = b"application/config/version" + struct.pack("<III", size, 4, len(raw))
    require(key + raw in data, f"{label} 内的 Godot 版本与工程不一致，请重新导出。")


def sample_packet(path):
    """Godot stores Vorbis packets, without their original Ogg page headers."""
    stream = path.read_bytes()
    cursor = 0
    pending = bytearray()
    largest = b""
    while cursor < len(stream):
        require(stream[cursor:cursor + 4] == b"OggS" and cursor + 27 <= len(stream),
                f"音效页损坏 {path.name}")
        count = stream[cursor + 26]
        start = cursor + 27
        cursor = start + count
        for length in stream[start:cursor]:
            pending.extend(stream[cursor:cursor + length])
            cursor += length
            if length < 255:
                # Audio packets have a zero type bit. Ignore shared codec headers.
                if len(pending) > len(largest) and (pending[0] & 1) == 0:
                    largest = bytes(pending)
                pending.clear()
    require(cursor == len(stream) and not pending and largest, f"音效不完整 {path.name}")
    return largest


def check_foley(data, label):
    # A same-version update must not accept the last build by version alone.
    # This works on a fresh clone, without Godot's local import cache.
    notice = (ROOT / "game/credits/EARSHOT.txt").read_bytes().strip()
    require(notice in data, f"{label} 缺少音效许可。")
    ledger = (ROOT / "game/scripts/foley_onsets.gd").read_text(encoding="utf-8")
    names = set(re.findall(r'"(\w+)":\d+', ledger))
    require(names, "音效清单为空。")
    for name in sorted(names):
        source = ROOT / "game/assets/audio" / (name + ".ogg")
        require(f"assets/audio/{name}.ogg".encode() in data and sample_packet(source) in data,
                f"{label} 缺少新版音效 {name}，请重新导出。")
    print(f"{label}  ·  {len(names)-1} 段音效与胜利曲抽样一致，许可已随包附上。")


def check_files():
    config = (ROOT / "game/project.godot").read_text(encoding="utf-8")
    match = re.search(r'^config/version="(\d+\.\d+\.\d+)"$', config, re.M)
    require(match, "请使用三段式版本号。")
    version = match[1]
    page = (ROOT / "README.md").read_text(encoding="utf-8")
    links = re.findall(r'\]\(([^)\s]+)', page)
    downloads = [s for s in links if "/releases" in s or "/downloads/" in s or s.endswith(".zip")]
    require(downloads == [LATEST] and f"下载《鲸落邮局》{version}" in page,
            "首页只保留一个最新下载入口，请核对显示的版本号。")
    images = re.findall(r'!\[.*?\]\((.*?)\)', page)
    require(images and all(s.startswith("docs/press/") and (ROOT / s).is_file() for s in images),
            "宣传图缺失或尚未放入公开图集。")
    folder = ROOT / "downloads"
    require(sorted(p.name for p in folder.glob("*.zip")) == list(PACKS),
            "下载目录应只包含当前 Windows 和 Web 两个压缩包。")
    sums = []
    for name in PACKS:
        path = folder / name
        with ZipFile(path) as archive:
            require(archive.testzip() is None, f"{name} 损坏。")
            if name.endswith("-Web.zip"):
                parts = sorted(n for n in archive.namelist() if re.fullmatch(r'voyage-\d+-[0-9a-f]{16}\.data', n))
                require(parts and "index.html" in archive.namelist(), "缺少网页入口或资源。")
                data = gzip.decompress(b"".join(archive.read(n) for n in parts))
            else:
                title = archive.read("值夜须知.txt").decode("utf-8-sig").splitlines()[0]
                require(title.split()[-1] == version, "Windows 包内说明版本不一致。")
                data = archive.read("WhalefallPost.exe")
            check_config(data, version, name)
            check_foley(data, name)
            del data
        sums.append(f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {name}")
    require((folder / "SHA256SUMS.txt").read_text(encoding="ascii").splitlines() == sums,
            "压缩包校验值已变化，请重新执行 tools/portable.py。")
    print(f"鲸落邮局 {version}  ·  两端版本及校验值一致，首页有 {len(images)} 幅宣传图。")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--push", action="store_true", help="显式授权后，将当前提交快进推送到 main 并回读")
    modes.add_argument("--verify", action="store_true", help="只读核对远端 main 与当前提交")
    args = parser.parse_args()
    check_files()
    if not args.push and not args.verify:
        return
    require(not git("status", "--porcelain", "--untracked-files=all", "--", "README.md", "docs/press", "game", "downloads", "tools"),
            "先提交待交付的工程、发布工具、首页和双端包。")
    head = git("rev-parse", "HEAD")
    if args.push:
        # A regular fast-forward push rejects divergence and concurrent edits.
        git("-c", "http.version=HTTP/1.1", "-c", "http.postBuffer=536870912",
            "push", "origin", f"{head}:refs/heads/main")
    refs = git("ls-remote", "--symref", "origin", "HEAD", "refs/heads/main").splitlines()
    require("ref: refs/heads/main\tHEAD" in refs and f"{head}\trefs/heads/main" in refs,
            "远端默认分支或 main 提交不符，暂停发布。")
    print("已核对远端 main", head)


if __name__ == "__main__":
    main()
