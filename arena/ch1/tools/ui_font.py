#!/usr/bin/env python3
"""ui_font.py: writes src/shared/UiFont.lua = how wide every letter of Oswald and Merriweather (what people say) is, out of the font files Roblox itself uses.
Ui needs it to place letters and break lines before the engine has loaded the font. Run it again only for a new letter in CHARS.
needs: pip install fonttools uharfbuzz"""
import glob, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import core
from fontTools.ttLib import TTFont
import uharfbuzz as hb

CHARS = "".join(map(chr, range(32, 127))) + "\u00a0¡¿ÁÉÍÓÚÜÑáéíóúüñ·–—‘’“”…°×"
PAIRS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,-'"
LEAST = 12  # thousandths of the letter size: closer pairs nobody sees


def studio(name):
    return glob.glob(str(core.HOME / f".local/share/rustudio/studio/**/{name}"), recursive=True)[0]


FILES = {"Regular": studio("Oswald-Regular.ttf"), "Medium": core.STORE / "8075211253", "SemiBold": core.STORE / "8075212180", "Bold": studio("Oswald-Bold.ttf")}
MORE = {"MerriweatherRegular": studio("Merriweather-Regular.ttf"), "LondrinaRegular": core.STORE / "105807312260296", "LondrinaHeavy": core.STORE / "86988649826829"}  # another family: name and weight in one word


def main():
    out = ["-- made by tools/ui_font.py, do not write in here. Thousandths of the letter size (CSS px). Regular Medium SemiBold Bold = Oswald, others have their name before the weight",
           "-- wide = one number for every letter of CHARS, close = pairs of letters that move together (kerning)", "return {",
           '\tCHARS = "%s",' % CHARS.replace("\\", "\\\\").replace('"', '\\"')]
    for name, f in {**FILES, **MORE}.items():
        t, font = TTFont(f), hb.Font(hb.Face(Path(f).read_bytes()))
        cm, u = t.getBestCmap(), t["head"].unitsPerEm

        def length(s, kern):
            b = hb.Buffer()
            b.add_str(s)
            b.guess_segment_properties()
            hb.shape(font, b, {"kern": kern, "liga": False})
            return sum(p.x_advance for p in b.glyph_positions) * 1000 / u
        wide = ",".join(str(round(t["hmtx"][cm[ord(c)] if ord(c) in cm else cm[ord("-")]][0] * 1000 / u)) for c in CHARS)
        close = []
        for a in PAIRS:
            for b in PAIRS:
                d = round(length(a + b, True) - length(a + b, False))
                if abs(d) >= LEAST:
                    close.append(f"{a}{b}{d}")
        out += [f"\t{name} = {{", f'\t\twide = "{wide}",', f'\t\tclose = "{" ".join(close)}",', "\t},"]
    out.append("}\n")
    (core.CH1 / "src/shared/UiFont.lua").write_text("\n".join(out))
    print("UiFont.lua:", len(CHARS), "letters,", len(FILES) + len(MORE), "weights")


if __name__ == "__main__":
    main()
