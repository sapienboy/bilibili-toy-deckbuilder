"""Rebuild the in-game subsets from the four upstream OFL fonts.

Only needed after adding new characters. See docs/typography.md for sources.
"""
from pathlib import Path
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

from postmark_digits import replace_digits

ROOT = Path(__file__).resolve().parents[1]
FONTS = ROOT / "game/assets/fonts"
WORK = ROOT / ".work"
TITLE = "鲸落邮局阿翎钟伯砚璃橘九归航"  # Other headings use the less cursive face.
TEXT = "".join(p.read_text(encoding="utf-8") for p in (ROOT / "game/scripts").rglob("*.gd"))
TEXT += "鲸落邮局…“”《》！？。·、，：；％×＋－（）【】 /+-0123456789"
TEXT += "".join(chr(i) for i in range(32, 127))


def rename(font, family):
    """Identify the subset by a new name in every locale and style field."""
    names = font["name"]
    updates = {
        1: family, 2: "Regular", 3: "WhalefallPost-" + family + "-1.0",
        4: family, 6: family + "-Regular", 16: family, 17: "Regular",
        18: family, 20: family, 21: family, 22: "Regular", 25: family,
    }
    for entry in list(names.names):
        if entry.nameID in updates:
            names.removeNames(entry.nameID, entry.platformID, entry.platEncID, entry.langID)
    for key in (1, 2, 3, 4, 6, 16, 17):
        names.setName(updates[key], key, 3, 1, 0x409)


def make_font(src, family):
    chars = TITLE if family == "TideTitle" else TEXT
    font = TTFont(src, recalcTimestamp=False)
    cmap = font.getBestCmap()
    missing = {c for c in chars if ord(c) >= 128 and ord(c) not in cmap}
    print(family, "characters", len(set(chars)), "fallback", ascii("".join(sorted(missing))))
    if missing and family != "TideBrush":
        raise ValueError(f"Body or title glyph missing in {src}: {missing}")
    options = subset.Options()
    options.layout_features = []
    options.hinting = False
    sub = subset.Subsetter(options=options)
    sub.populate(text=chars)
    sub.subset(font)
    if "fvar" in font:
        instantiateVariableFont(font, {"wght": 620}, inplace=True)
    if family == "TideKai":
        replace_digits(font)
    rename(font, family)
    font.recalcTimestamp = False
    font.save(FONTS / (family + ".ttf"))


if __name__ == "__main__":
    for i, (source, name) in enumerate([
        ("serif.ttf", "TideSerif"), ("brush.ttf", "TideBrush"),
        ("type/wenkai.ttf", "TideKai"), ("type/zhi.ttf", "TideTitle")
    ], start=1):
        make_font(Path(sys.argv[i]) if len(sys.argv) > i else WORK / source, name)
