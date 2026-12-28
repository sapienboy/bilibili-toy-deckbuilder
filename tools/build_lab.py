"""Create a Windows tuning desk without touching release builds or user profiles.

Run the standard editor import or build once so Godot's font cache is
available. The lab exports from a temporary copy. Only the entry point,
display name and user directory differ from this branch's game project.
"""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

import windows_brand

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
LAB = ROOT / "build" / "WhalefallLab"
WORK = ROOT / ".work" / "lab-build"
ENTRY = "res://lab/workshop.tscn"
PROFILE = "WhalefallPostLab"


def run(godot, name, project, *options):
    trace = WORK / (name + ".log")
    with trace.open("wb") as output:
        status = subprocess.run(
            [godot, "--headless", "--path", project, *options], cwd=ROOT,
            stdout=output, stderr=subprocess.STDOUT, timeout=400,
            creationflags=subprocess.CREATE_NO_WINDOW,
        )
    log = trace.read_text("utf-8", errors="replace")
    if status.returncode or re.search("SCRIPT ERROR|ERROR:|Parse Error|^FAIL ", log, re.M):
        print(log[-2500:])
        raise RuntimeError(f"Failed {name}, see {trace}")
    print("OK", name, flush=True)


def copy_for_export(project):
    for folder in ("assets", "credits", "scripts", "lab"):
        shutil.copytree(GAME / folder, project / folder)
    for name in ("main.tscn", "icon.png", "icon.png.import", "loader.html"):
        shutil.copy2(GAME / name, project / name)
    cache = GAME / ".godot" / "imported"
    if len(list(cache.glob("Tide*.ttf-*.fontdata"))) < 4:
        raise RuntimeError("Run tools/build.ps1 first to initialize the licensed fonts")
    shutil.copytree(cache, project / ".godot" / "imported")
    config = (GAME / "project.godot").read_text("utf-8")
    config = config.replace('config/name="鲸落邮局"', 'config/name="鲸落邮局 · 数值工坊"')
    config = config.replace('run/main_scene="res://main.tscn"', f'run/main_scene="{ENTRY}"')
    config = config.replace('config/custom_user_dir_name="WhalefallPost"', f'config/custom_user_dir_name="{PROFILE}"')
    if ENTRY not in config or PROFILE not in config or 'config/use_custom_user_dir=true' not in config:
        raise ValueError("Missing isolated profile")
    (project / "project.godot").write_text(config, "utf-8")
    presets = (GAME / "export_presets.cfg").read_text("utf-8")
    (project / "export_presets.cfg").write_text(presets.replace("tests/*,lab/*,", "tests/*,"), "utf-8")
    return re.search(r'^config/version="([^"]+)"', config, re.M)[1]


def launch_from_zip(package, scratch):
    """Start the unpacked client with a separate profile, outside the source tree."""
    location = scratch / "play"
    location.mkdir()
    with ZipFile(package) as z:
        z.extractall(location)
    environment = os.environ.copy()
    profile = location / "appdata"
    profile.mkdir()
    environment.update(APPDATA=str(profile), LOCALAPPDATA=str(profile))
    logs = WORK / "portable.log"
    startup = subprocess.STARTUPINFO()
    startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = 0
    launched = subprocess.run(
        [str(location / "WhalefallLab.exe"), "--position", "-4200,-4200",
         "--resolution", "1280x720", "--audio-driver", "Dummy",
         "--verbose", "--log-file", str(logs), "--quit-after", "100"],
        creationflags=subprocess.CREATE_NO_WINDOW, env=environment,
        startupinfo=startup, cwd=location, timeout=90,
    )
    text = logs.read_text("utf-8", errors="replace")
    if launched.returncode or any(mark in text for mark in ("ERROR:", "SCRIPT ERROR", "Parse Error", "Leaked instance:")):
        raise RuntimeError(f"Portable launch failed, see {logs}")
    if "workshop" not in text or "tale00" not in text:
        raise RuntimeError(f"Missing editor and opening card scene, see {logs}")
    print("OK extracted Windows client", flush=True)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--godot", type=Path, required=True)
    engine = cli.parse_args().godot.resolve(strict=True)
    LAB.mkdir(exist_ok=True, parents=True)
    WORK.mkdir(exist_ok=True, parents=True)
    for test in ("lab_store_test", "lab_rules_test", "lab_extremes_test"):
        run(engine, test, GAME, "--script", f"res://tests/{test}.gd")
    with tempfile.TemporaryDirectory(dir=WORK, prefix="desktop-") as scratch:
        scratch = Path(scratch)
        project = scratch / "game"
        version = copy_for_export(project)
        sample = scratch / "试一剑.json"
        run(engine, "sample", GAME, "--script", ROOT / "tools/lab_example.gd", "--", sample)
        run(engine, "import", project, "--import")
        raw = scratch / "desk-template.exe"
        run(engine, "export", project, "--export-release", "Windows", raw)
        payload = scratch / "WhalefallLab.exe"
        windows_brand.PROJECT = project / "project.godot"
        windows_brand.brand(raw, ROOT / "build" / "WhalefallPost.ico", payload)
        binary = payload.read_bytes()
        for name in (ENTRY, PROFILE, "lab/editor.gd", "lab/gift_fields.gd"):
            if name.encode() not in binary:
                raise ValueError(f"Missing {name} in embedded project")
        del binary
        guide = scratch / "先看这里.txt"
        source = (ROOT / "docs/balance-lab.md").read_text(encoding="utf-8")
        guide.write_text(source.replace("# ", "").replace("#", ""), encoding="utf-8-sig")
        files = (payload, sample, guide)
        package = scratch / f"WhalefallPost-Lab-{version}-Windows-x64.zip"
        with ZipFile(package, "w", ZIP_DEFLATED, compresslevel=7) as archive:
            for item in files:
                archive.write(item, item.name)
        with ZipFile(package) as archive:
            if archive.testzip() or len(archive.namelist()) != len(files):
                raise RuntimeError("ZIP validation failed")
            for item in files:
                if archive.read(item.name) != item.read_bytes():
                    raise RuntimeError(f"ZIP mismatch {item}")
        launch_from_zip(package, scratch)
        for item in files:
            os.replace(item, LAB / item.name)
        destination = LAB.parent / package.name
        os.replace(package, destination)
        digest = hashlib.sha256(destination.read_bytes()).hexdigest()
        destination.with_suffix(".sha256").write_text(f"{digest}  {destination.name}\n", encoding="ascii")
        print("Verified", destination, destination.stat().st_size, digest)


if __name__ == "__main__":
    main()
