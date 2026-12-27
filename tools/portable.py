"""Create the two agreed, self-contained branch downloads from a verified build."""
import hashlib
import re
import shutil
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
DIST = ROOT / "downloads"
DIST.mkdir(exist_ok=True)
config = (ROOT / "game/project.godot").read_text(encoding="utf-8")
version = re.search(r'^config/version="([^"]+)"', config, re.MULTILINE)[1]
name = "WhalefallPost"
windows = DIST / (name + "-Windows-x64.zip")
web = DIST / (name + "-Web.zip")
exe = BUILD / (name + ".exe")
with ZipFile(windows, "w", ZIP_DEFLATED, compresslevel=8) as z:
    z.write(exe, exe.name)
    z.write(BUILD / (name + ".ico"), name + ".ico")
    z.writestr("值夜须知.txt", ("鲸落邮局  " + version + "\r\n\r\n请先解压到常用的文件夹，再打开 WhalefallPost.exe。\r\n若想留盏灯在桌面，右键点它，选择发送到桌面快捷方式。\r\n\r\nF11 切换全屏。航行中 F5 快存，F9 读回。暂停时另有三本手动存档。\r\n打到一半，点暂停回邮局。想接着打就选「继续战斗」，想换个打法就选「从头再战」。\r\n存档在 %APPDATA%\\WhalefallPost，和这个文件夹分开保管。\r\n制作与许可请在邮局首页打开设置查看。\r\n").encode("utf-8-sig"))
shutil.copyfile(BUILD / (name + "-Toy.zip"), web)
for archive in (windows, web):
    with ZipFile(archive) as z:
        if z.testzip() is not None:
            raise ValueError("Damaged ZIP")
        if archive == windows and z.read(exe.name) != exe.read_bytes():
            raise ValueError("Executable differs from verified export")
        if archive == web and "index.html" not in z.namelist():
            raise ValueError("Missing web entry point")
        print(archive.name, archive.stat().st_size, len(z.namelist()), "entries OK")

# Only write the manifest after both archives passed verification.
(DIST / "SHA256SUMS.txt").write_bytes("".join(
    f"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.name}\n"
    for path in (web, windows)
).encode("ascii"))
