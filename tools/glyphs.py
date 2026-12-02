"""옛말(우물 글자) 글자판을 그려요.
- 글자 하나 = 뼈대(4종) + 속 획 + (필요하면) 바깥 표시
- 뼈대: 자리 ◇ / 것 ○ / 사람 △ / 함(동작) □
- 바깥 표시: 둘(아래 두 점) / 부탁(오른쪽 꼬리) / 아님(빗금) / 지난(왼쪽 위 점)
결과: samples/glyphs/glyph_sheet.png
나중에 게임(GDScript)으로 옮길 때도 이 표(GLYPHS)를 그대로 씀
"""
from PIL import Image, ImageDraw, ImageFont

G = 13          # 글자 칸 (픽셀)
C = 6           # 중심 (0~12 중 가운데)
SCALE = 6
INK = (40, 230, 200)
DIM = (110, 120, 120)


def frame(d, kind, col):
    if kind == "place":     # ◇ 마름모
        d.line([(C, 1), (11, C), (C, 11), (1, C), (C, 1)], fill=col)
    elif kind == "thing":   # ○ 팔각형
        d.line([(4, 1), (8, 1), (11, 4), (11, 8), (8, 11), (4, 11), (1, 8), (1, 4), (4, 1)], fill=col)
    elif kind == "person":  # △ 세모
        d.line([(C, 1), (11, 11), (1, 11), (C, 1)], fill=col)
    elif kind == "act":     # □ 네모
        d.rectangle([1, 1, 11, 11], outline=col)


# 속 획 (중심 근처에 그림)
def mark(d, m, col):
    p = d.point
    L = lambda pts: d.line(pts, fill=col)
    if m == "down":   L([(C, 3), (C, 8)]); L([(4, 6), (C, 8), (8, 6)])
    elif m == "up":   L([(C, 4), (C, 9)]); L([(4, 6), (C, 4), (8, 6)])
    elif m == "well": d.rectangle([4, 5, 8, 8], outline=col); L([(5, 7), (7, 7)])
    elif m == "door": d.rectangle([5, 4, 7, 8], outline=col)
    elif m == "road": L([(3, 8), (5, 5), (7, 7), (9, 4)])
    elif m == "house": L([(4, 6), (C, 4), (8, 6)]); d.rectangle([5, 6, 7, 8], outline=col)
    elif m == "village": L([(3, 7), (4, 6), (5, 7)]); L([(7, 7), (8, 6), (9, 7)]); L([(5, 5), (C, 4), (7, 5)])
    elif m == "water": L([(3, 5), (4, 4), (5, 5), (6, 4), (7, 5), (8, 4), (9, 5)]); L([(3, 8), (4, 7), (5, 8), (6, 7), (7, 8), (8, 7), (9, 8)])
    elif m == "light": p((C, C)); L([(C, 3), (C, 4)]); L([(C, 8), (C, 9)]); L([(3, C), (4, C)]); L([(8, C), (9, C)])
    elif m == "stone": d.rectangle([5, 5, 7, 7], fill=col)
    elif m == "name": L([(4, 7), (8, 7)]); p((C, 5))
    elif m == "song": p((4, 8)); p((C, C)); p((8, 4))
    elif m == "lamp": d.rectangle([5, 5, 7, 8], outline=col); p((C, 4)); p((C, 6))
    elif m == "mask": d.ellipse([4, 4, 8, 8], outline=col); p((5, C)); p((7, C))
    elif m == "person": p((C, 8))
    elif m == "mother": d.ellipse([5, 7, 7, 9], outline=col)
    elif m == "father": L([(4, 8), (8, 8)])
    elif m == "child": L([(C, 6), (8, 9), (4, 9), (C, 6)])
    elif m == "you": d.rectangle([5, 7, 7, 9], outline=col)
    elif m == "king": L([(5, 9), (5, 7), (C, 8), (7, 7), (7, 9), (5, 9)])
    elif m == "keeper": p((C, 7)); L([(4, 9), (8, 9)])
    elif m == "guard": L([(C, 3), (C, 9)]); L([(4, 5), (8, 5)])
    elif m == "write": L([(4, 9), (8, 3)])
    elif m == "erase": L([(4, 9), (8, 3)]); L([(3, C), (9, C)])
    elif m == "sink": L([(3, 5), (9, 5)]); p((C, 7)); p((C, 9))
    elif m == "return": L([(8, 4), (4, 4), (4, 8), (8, 8)]); L([(7, 7), (8, 8), (7, 9)])
    elif m == "remember": d.rectangle([3, 3, 9, 9], outline=col); d.rectangle([5, 5, 7, 7], outline=col)
    elif m == "forget": p((3, C)); p((5, C)); p((7, C)); p((9, C))
    elif m == "wait": L([(5, 4), (5, 8)]); L([(7, 4), (7, 8)])
    elif m == "hide": d.rectangle([3, C, 9, 9], fill=col)
    elif m == "abandon": L([(4, 4), (8, 8)]); L([(8, 8), (8, 6)]); L([(8, 8), (6, 8)])


def modifier(d, mods, col):
    if "two" in mods:     d.point((5, 12)); d.point((7, 12))          # 둘: 아래 두 점
    if "please" in mods:  d.line([(12, 9), (12, 11), (11, 12)], fill=col)  # 부탁·명령: 오른쪽 꼬리
    if "not" in mods:     d.line([(0, 12), (12, 0)], fill=col)          # 아님: 빗금
    if "past" in mods:    d.point((0, 0))                             # 지난: 왼쪽 위 점


def glyph(kind, m, mods=(), col=INK):
    im = Image.new("RGBA", (G, G), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    frame(d, kind, col)
    if m:
        mark(d, m, col)
    modifier(d, mods, col)
    return im.resize((G * SCALE, G * SCALE), Image.NEAREST)


# (뜻, 뼈대, 속 획, 배우는 층)
GLYPHS = [
    ("아래", "place", "down", 1), ("우물", "place", "well", 1), ("문", "place", "door", 1),
    ("위", "place", "up", 2), ("집", "place", "house", 2), ("마을", "place", "village", 2), ("길", "place", "road", 3),
    ("물", "thing", "water", 1), ("빛", "thing", "light", 1), ("돌", "thing", "stone", 1), ("이름", "thing", "name", 1),
    ("노래", "thing", "song", 2), ("등불", "thing", "lamp", 2), ("가면", "thing", "mask", 3),
    ("왕", "person", "king", 1), ("사람", "person", "person", 2), ("엄마", "person", "mother", 2), ("아빠", "person", "father", 2),
    ("아이", "person", "child", 2), ("우물지기", "person", "keeper", 2), ("너", "person", "you", 4),
    ("지키다", "act", "guard", 1), ("적다", "act", "write", 1), ("지우다", "act", "erase", 1), ("잠들다*", "act", "sink", 1),
    ("돌아오다", "act", "return", 2), ("기억하다", "act", "remember", 2), ("잊다", "act", "forget", 3),
    ("숨기다", "act", "hide", 3), ("버리다", "act", "abandon", 3), ("기다리다", "act", "wait", 4),
]
FLOOR_COL = {1: (40, 230, 200), 2: (240, 200, 90), 3: (230, 120, 90), 4: (200, 150, 240)}

font = ImageFont.truetype("/home/claude/ext/galmuri/dist/Galmuri11-Bold.ttf", 12)
fbig = ImageFont.truetype("/home/claude/ext/galmuri/dist/Galmuri11-Bold.ttf", 16)
CW, CH = 96, 118
cols = 7
rows_def = [("자리 ◇", "place"), ("것 ○", "thing"), ("사람 △", "person"), ("함(동작) □", "act")]
W = 120 + cols * CW
H = 60 + len(rows_def) * CH * 2 + 520
sheet = Image.new("RGB", (W, H), (20, 18, 22))
d = ImageDraw.Draw(sheet)
d.text((20, 16), "옛말 · 우물 글자 (뼈대 + 속 획 + 바깥 표시)", font=fbig, fill=(240, 230, 210))
lx = 560
for f, c in FLOOR_COL.items():
    d.rectangle([lx, 20, lx + 10, 30], fill=c)
    d.text((lx + 14, 18), "%d층" % f, font=font, fill=(200, 200, 200))
    lx += 60
y = 56
for title, kind in rows_def:
    items = [g for g in GLYPHS if g[1] == kind]
    d.text((16, y + 30), title, font=font, fill=(200, 190, 170))
    for i, (name, k, m, fl) in enumerate(items):
        r, cidx = divmod(i, cols)
        x = 120 + cidx * CW
        yy = y + r * CH
        sheet.paste(glyph(k, m, col=FLOOR_COL[fl] + (255,)), (x, yy), glyph(k, m, col=FLOOR_COL[fl] + (255,)))
        d.text((x + 2, yy + 82), name, font=font, fill=(230, 220, 200))
    y += CH * ((len(items) - 1) // cols + 1) + 10

# 바깥 표시
d.text((16, y + 30), "바깥 표시", font=font, fill=(200, 190, 170))
mods = [("둘 (두 점)", ("two",)), ("부탁·명령 (꼬리)", ("please",)), ("아님 (빗금)", ("not",)), ("지난 (왼쪽 위 점)", ("past",))]
for i, (name, md) in enumerate(mods):
    x = 120 + i * CW * 1.5
    im = glyph("act", "", md, col=(200, 200, 200, 255))
    sheet.paste(im, (int(x), y), im)
    d.text((int(x), y + 82), name, font=font, fill=(230, 220, 200))
y += CH + 10


def sentence(y, label, parts, note):
    d.text((16, y), label, font=fbig, fill=(240, 230, 210))
    x = 20
    for (k, m, md, col, mean) in parts:
        im = glyph(k, m, md, col=col + (255,))
        sheet.paste(im, (x, y + 26), im)
        d.text((x + 2, y + 108), mean, font=font, fill=(230, 220, 200))
        x += 100
    d.text((x + 10, y + 60), note, font=font, fill=(170, 170, 170))
    return y + 140


t = (40, 230, 200)
y = sentence(y, "누리가 전한 말 (지금 게임의 ◈▽ ◇△ ▲◈▽)", [
    ("person", "you", ("two",), FLOOR_COL[4], "너희 둘"),
    ("place", "down", (), FLOOR_COL[1], "아래(로)"),
    ("act", "return", ("please",), FLOOR_COL[2], "돌아오렴"),
], "1층: 아래 / 2~3층: 돌아오렴 / 4층: 너희 둘")
y = sentence(y, "자장가 마지막 줄 (할머니가 늘 멈추던 곳)", [
    ("person", "you", ("two",), FLOOR_COL[4], "너희 둘"),
    ("place", "house", (), FLOOR_COL[2], "집(으로)"),
    ("act", "return", ("please",), FLOOR_COL[2], "돌아오렴"),
], "누리의 말과 딱 한 글자(집 → 아래)만 다르다")
sheet = sheet.crop((0, 0, W, y + 10))
sheet.save("samples/glyphs/glyph_sheet.png")
print(sheet.size)
