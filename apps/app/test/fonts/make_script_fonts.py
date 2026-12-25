"""Makes the fonts for Gujarati, Bengali, Tamil and Telugu, so that these
languages are drawn in the same Anek design as English and Hindi.

Source: the static Anek Gujarati, Anek Bangla, Anek Tamil and Anek Telugu
fonts at weights 400, 600 and 700 from Google Fonts (google/fonts, ofl/anek*).
They are used only as a fallback after Anek, so each keeps only its own
script, which makes the app smaller. The line is balanced like Anek's, so that
a word and a number sit on the same line.

Needs fonttools. Usage: python make_script_fonts.py <source folder> <fonts folder>
The source folder holds AnekGujarati-400.ttf and so on.
"""
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

SCRIPTS = {
    "AnekGujarati": "0A80-0AFF",
    "AnekBangla": "0980-09FF",
    "AnekTamil": "0B80-0BFF",
    "AnekTelugu": "0C00-0C7F",
}
# Danda, joiners, the dotted circle and the rupee sign go with every script.
SHARED = "0964-0965,200C-200D,25CC,20B9"
ANEK = TTFont(Path(__file__).parent / "Anek-Devanagari-Latin.ttf")["hhea"]

source, target = Path(sys.argv[1]), Path(sys.argv[2])
for name, block in SCRIPTS.items():
    for weight in (400, 600, 700):
        font = TTFont(source / f"{name}-{weight}.ttf")
        options = subset.Options()
        options.layout_features = ["*"]
        options.name_IDs = ["*"]
        options.notdef_outline = True
        subsetter = subset.Subsetter(options)
        subsetter.populate(unicodes=subset.parse_unicodes(f"{block},{SHARED}"))
        subsetter.subset(font)
        hhea, os2 = font["hhea"], font["OS/2"]
        total = hhea.ascent - hhea.descent
        hhea.ascent = round(total * ANEK.ascent / (ANEK.ascent - ANEK.descent))
        hhea.descent = hhea.ascent - total
        os2.sTypoAscender, os2.sTypoDescender = hhea.ascent, hhea.descent
        os2.sTypoLineGap = hhea.lineGap
        os2.usWinAscent = max(os2.usWinAscent, hhea.ascent)
        os2.usWinDescent = max(os2.usWinDescent, -hhea.descent)
        font.save(target / f"{name}-{weight}.ttf")
