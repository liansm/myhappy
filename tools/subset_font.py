"""Refresh UI glyphs with fontTools, retaining every previously supported character."""
import argparse
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

root = Path(__file__).resolve().parents[1] / "Light"
parser = argparse.ArgumentParser()
parser.add_argument("source", type=Path, help="Noto Sans SC variable TTF")
args = parser.parse_args()
output = root / "Assets" / "Fonts" / "noto.ttf"
codepoints = set(TTFont(output).getBestCmap())
# Names are entered at runtime. Keep CJK and alphanumerics even when absent from UI text.
for start, stop in [(0x20,0x7f), (0x3400,0x4dc0), (0x4e00,0xa000)]:
    codepoints.update(range(start, stop))
for path in root.rglob("*"):
    if path.suffix in {".gd", ".json", ".po"}:
        codepoints.update(ord(c) for c in path.read_text(encoding="utf8") if ord(c) >= 32)

font = TTFont(args.source)
chars = codepoints.intersection(font.getBestCmap())
sub = subset.Subsetter()
sub.populate(unicodes=chars)
sub.subset(font)
font = instantiateVariableFont(font, {"wght": 500}, inplace=True)
if not chars.issubset(font.getBestCmap()):
    raise RuntimeError("Missing UI glyphs")
font.save(output)
print(f"{len(chars)} glyphs in {output}")
