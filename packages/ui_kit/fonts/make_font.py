"""Makes Anek-Devanagari-Latin.ttf from the original Anek Devanagari.

Source: ofl/anekdevanagari/AnekDevanagari[wdth,wght].ttf in google/fonts.
Needs fonttools. Usage: python make_font.py <source.ttf> <result.ttf>
"""
import sys

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

font = instantiateVariableFont(
    TTFont(sys.argv[1]), {"wdth": 100, "wght": (400, 500, 800)}
)
# Same line height as the original, moved so that words sit in the middle of
# buttons. The original leaves more room below than above.
up = 230
font["hhea"].ascent += up
font["hhea"].descent += up
font["OS/2"].sTypoAscender = font["hhea"].ascent
font["OS/2"].sTypoDescender = font["hhea"].descent
font["OS/2"].sTypoLineGap = font["hhea"].lineGap
font["OS/2"].usWinAscent = max(font["OS/2"].usWinAscent, font["hhea"].ascent)
font.save(sys.argv[2])
