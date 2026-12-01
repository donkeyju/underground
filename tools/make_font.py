"""게임 글꼴(Galmuri11 Bold)에서 쓰는 글자만 골라 작은 글꼴 파일을 만들어요.
- 자주 쓰는 한글 2350자(KS X 1001) + 영문/숫자 + 코드(scripts/*.gd)에 실제로 쓰인 모든 글자
사용법: python3 tools/make_font.py <원본 Galmuri11-Bold.ttf 경로>
"""
import glob, sys
from fontTools import subset
from fontTools.ttLib import TTFont

src = sys.argv[1]
chars = set(chr(c) for c in range(0x20, 0x7F))
for b1 in range(0xB0, 0xC9):          # KS X 1001 한글 2350자
    for b2 in range(0xA1, 0xFF):
        try:
            chars.add(bytes([b1, b2]).decode("cp949"))
        except UnicodeDecodeError:
            pass
for f in glob.glob("scripts/*.gd") + glob.glob("tests/*.gd"):
    chars |= set(open(f, encoding="utf-8").read())
chars |= set("←→↑↓「」…·×▲▼◆◇◈▽△")
cmap = TTFont(src).getBestCmap()
keep = sorted(c for c in chars if ord(c) in cmap)
missing = sorted(c for c in chars if ord(c) not in cmap and ord(c) > 0x7F and c not in "\n\t")
opts = subset.Options()
opts.layout_features = ["*"]
opts.notdef_outline = True
fnt = TTFont(src)
sub = subset.Subsetter(opts)
sub.populate(unicodes=[ord(c) for c in keep])
sub.subset(fnt)
fnt.save("assets/fonts/galmuri11_bold.ttf")
print("glyphs:", len(keep), "missing in font:", "".join(missing))
