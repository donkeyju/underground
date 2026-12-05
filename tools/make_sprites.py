"""픽셀아트 그림 만들기 (그림 시험용 샘플)

글자 하나 = 픽셀 하나. 글자마다 색을 정해 두고, 줄을 이어 붙여 그림을 만들어요.
- 외곽선(진한 테두리)은 자동으로 둘러줘요 → 도형이 '그림'처럼 보이는 가장 큰 차이
- 프레임(움직임 한 장면)을 가로로 이어 붙여서 한 장의 그림(스프라이트 시트)으로 저장

실행:  python3 tools/make_sprites.py   →  assets/sprites/*.png  (+ /tmp/sprite_preview.png 크게 본 그림)
"""
import os
import random

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sprites")


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


# ───────── 주인공 (발굴꾼) ─────────
PLAYER_PAL = {
    "Y": "#e8b830", "y": "#a8781c", "u": "#ffe070",   # 안전모 (밝은 면 / 그늘 / 반짝임)
    "L": "#fff4b0", "l": "#f0c860",                   # 헤드램프
    "S": "#eec7a0", "s": "#c4906c",                   # 피부
    "G": "#20242a", "g": "#5a7080",                   # 고글
    "B": "#3f73a0", "b": "#2a4c70", "h": "#6a9ac4",   # 작업복
    "R": "#7a5230",                                   # 멜빵
    "k": "#4a3022",                                   # 머리카락
    "W": "#6a4428", "w": "#d8b048",                   # 벨트, 버클
    "P": "#34343e", "q": "#24242c",                   # 바지 (앞다리 / 뒷다리)
    "O": "#5a3a22", "o": "#3a2414",                   # 장화
}
OUTLINE = hexc("#16121a")

PLAYER_TOP = [
    "................",
    "......yYYY......",
    "....yYYuYYYY....",
    "...yYYYuYYYYY...",
    "...yYYYYYYYYLL..",
    "..yyyyyyyyyyLLl.",
    "..yyyyyyyyyyyyy.",
    "....kSSSSSSSS...",
    "....kSSSSSgGG...",
    "....kSSSSSGGG...",
    "....sSSSSSSSS...",
    "....ssSSSSSSs...",
    ".....ssSSSSs....",
    "...bRBBBBBBBh...",
    "...bBRBBBBBBhh..",
    "...bBBRBBBBBhh..",
    "...bBBBRBBBBSS..",
    "...bBBBBRBBBSS..",
    "...bBBBBBBBBh...",
    "...WWWWWWwwWW...",
    "...bBBBBBBBBh...",
    "...bbBBBBBBhh...",
]
LEGS = {
    "idle": [
        "....qPP..PPP....",
        "....qPP..PPP....",
        "....qPP..PPP....",
        "....qPP..PPP....",
        "....oOOO.OOOO...",
        "....oooo.ooooo..",
        "................",
    ],
    "stride": [
        "....qqP..PPP....",
        "...qqP....PPP...",
        "...qqP.....PPP..",
        "..qqP......PPP..",
        "..oOO......OOOO.",
        "..ooo......ooooo",
        "................",
    ],
    "pass": [
        "....qPP..PPP....",
        "....qPP..PPP....",
        "....qPP.PPP.....",
        "....qPP.OOOO....",
        "....oOOOooooo...",
        "....oooo........",
        "................",
    ],
    "stride2": [
        "....PPq..qqq....",
        "...PPP....qqq...",
        "..PPP......qqq..",
        "..PPP.......qqq.",
        "..OOOO......ooo.",
        "..ooooo......oo.",
        "................",
    ],
    "hurt": [
        "....qPP..PPP....",
        "...qPP....PPP...",
        "...qPP....PPP...",
        "...qPP....PPP...",
        "...oOOO...OOOO..",
        "...oooo...ooooo.",
        "................",
    ],
}


def grid_to_img(rows, pal, w=None):
    h = len(rows)
    w = w or max(len(r) for r in rows)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != "." and ch in pal:
                px[x, y] = hexc(pal[ch])
    return img


def outline(img, col=OUTLINE):
    """비어 있는 칸 중에 그림과 맞닿은 칸을 진한 색으로 칠해요 (테두리)"""
    w, h = img.size
    src = img.load()
    out = img.copy()
    o = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] != 0:
                    o[x, y] = col
                    break
    return out


def shift(img, dy):
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, dy))
    return out


def player_frames():
    frames = []
    # 순서: 0 서있기, 1 서있기(숨), 2~5 걷기, 6 맞음
    plan = [("idle", 0), ("idle", 1), ("stride", 0), ("pass", -1), ("stride2", 0), ("pass", -1), ("hurt", 0)]
    for legs, bob in plan:
        top = PLAYER_TOP
        if bob == 1:
            # 숨 쉬기: 윗몸을 한 칸 내려요 (어깨가 살짝 내려앉는 느낌)
            top = ["." * 16] + PLAYER_TOP[:-1]
        img = grid_to_img(top + LEGS[legs], PLAYER_PAL, 16)
        if bob == -1:
            # 발을 들 때 몸 전체가 살짝 올라가요
            body = grid_to_img(top, PLAYER_PAL, 16)
            leg = grid_to_img(LEGS[legs], PLAYER_PAL, 16)
            img = Image.new("RGBA", (16, 29), (0, 0, 0, 0))
            img.paste(body, (0, 0))
            img.paste(leg, (0, len(top)), leg)
            img = shift(img, -1)
        frames.append(outline(img))
    return frames


# ───────── 도끼 ─────────
AXE_PAL = {"H": "#7a5230", "h": "#a87a48", "M": "#b8bcc4", "m": "#7a7e88", "E": "#f4f6f8", "w": "#4a3020"}
AXE = [
    "..............mMME..",
    ".............mMMMME.",
    "............mMMMMMME",
    "wHhHhHhHhHhHmMMMMMME",
    "wHHHHHHHHHHHmMMMMMME",
    "............mMMMMMME",
    ".............mMMMME.",
    "..............mMME..",
]


# ───────── 고철 두더지 (기억을 먹어서 눈이 청록) ─────────
MOLE_PAL = {
    "M": "#5a4034", "m": "#3a281f", "H": "#7a5a48",
    "N": "#ff9eb0", "n": "#c86a80",
    "T": "#6ff0dc", "C": "#ece0c8", "c": "#b0a088",
    "X": "#9a9ea8", "x": "#5e626c", "Z": "#d4d8e0", "r": "#a0522d",
}
MOLE_BODY = [
    "......................",
    "........xXXXx.........",
    ".....xXXZZXXXxx.......",
    "....xXZXXXXxrXXx......",
    "...mMxXXXXXXXXxMH.....",
    "..mMMMxxxxxxxxMMHH....",
    "..mMMMMMMMMMMMMMHHH...",
    ".mMMMMMMMMMMMMMMMHTH..",
    ".mMMMMMMMMMMMMMMMHHHHN",
    ".mMMMMMMMMMMMMMMMMHHNn",
    ".mmMMMMMMMMMMMMMMMMHH.",
    "..mmMMMMMMMMMMMMMMMH..",
    "...mmmmMMMMMMMMMMm....",
]
MOLE_FEET = [
    [
        "....CcC.......CcC.....",
        "...CcC.......CcC......",
    ],
    [
        ".....CcC.....CcC......",
        "....CcC.......CcC.....",
    ],
]


# ───────── 쥐 ─────────
RAT_PAL = {"R": "#8a8490", "r": "#5a5460", "h": "#aaa4b0", "E": "#c89a9a", "N": "#ff9eb0", "k": "#101010", "t": "#c89a9a"}
RAT_BODY = [
    "..........EE....",
    ".........EhhE...",
    "....rRRRRhRRR...",
    "...rRRRRRRRRkRR.",
    "..rRRRRRRRRRRRRN",
    "..rRRRRRRRRRRRh.",
    "...rrRRRRRRRRR..",
]
RAT_FEET = [
    ["....r.r...r.r...", "................"],
    [".....r.r.r.r....", "................"],
]
RAT_TAIL = [
    [(1, 4), (0, 3), (0, 2)],
    [(1, 4), (0, 5), (0, 6)],
]


def simple_frames(body, feet_list, pal, w):
    frames = []
    for feet in feet_list:
        img = grid_to_img(["." * w] + body + feet + ["." * w], pal, w)
        frames.append(outline(img))
    return frames


def rat_frames():
    frames = []
    for i, feet in enumerate(RAT_FEET):
        img = grid_to_img(["." * 16] + RAT_BODY + feet + ["." * 16], RAT_PAL, 16)
        px = img.load()
        for (x, y) in RAT_TAIL[i]:
            px[x, y + 1] = hexc(RAT_PAL["t"])
        frames.append(outline(img))
    return frames


# ───────── 바닥 소품 (칸 12×12, 아래쪽 맞춤) ─────────
PROP_PAL = {
    "G": "#6f8f3c", "g": "#4c6a2a", "F": "#f0d860", "f": "#f4f0e0",
    "R": "#8a8078", "r": "#5e564f", "h": "#b0a69c",
    "X": "#9a9ea8", "x": "#5e626c", "Z": "#d4d8e0", "o": "#a0522d",
    "M": "#6ff0dc", "m": "#2f9a8a", "s": "#d8ccb8",
    "B": "#e8e0cc", "b": "#b0a890", "D": "#5a4a3a", "d": "#3a2e24",
}
PROPS = {
    "grass": [
        "...g...g....",
        "...gG.gG..g.",
        "..gGG.G..gG.",
        "...gGGGgGG..",
        "....gGGGG...",
    ],
    "grass2": [
        "......g.....",
        "..g..gG.....",
        "..Gg.G..g...",
        "...GgGgGG...",
    ],
    "flower": [
        "..F.....f...",
        ".FgF...fgf..",
        "..g..g..g...",
        "..gGgGgGg...",
    ],
    "rock": [
        "....rRRR....",
        "...rRhhRRr..",
        "..rRRhRRRRr.",
        "..rRRRRRRRr.",
        "...rrrrrrr..",
    ],
    "pebbles": [
        "............",
        "..Rh....h...",
        "..rR...rR...",
        "......Rh....",
        "......rr....",
    ],
    "scrap": [
        "...xXXZ.....",
        "..xXXXXXo...",
        "..xXoXXXXx..",
        "...xxxxxx...",
    ],
    "gearbit": [
        "....X.X.....",
        "...XXZXX....",
        "..XXx.xXX...",
        "...XXXXX....",
        "....X.X.....",
    ],
    "mushroom": [
        "...mMMm.....",
        "..mMMMMm.mM.",
        "....ss..mMMm",
        "....ss...s..",
    ],
    "bones": [
        "..B......B..",
        ".BbBBBBBBbB.",
        "..B......B..",
    ],
    "dirt": [
        "..dDDDDd....",
        ".dDDDDDDDd..",
        "..ddDDDdd...",
    ],
}
PROP_ORDER = list(PROPS.keys())


def props_sheet():
    cells = []
    for k in PROP_ORDER:
        rows = PROPS[k]
        grid = ["." * 12] * (11 - len(rows)) + rows + ["." * 12]
        cells.append(outline(grid_to_img(grid, PROP_PAL, 12), (22, 18, 26, 170)))
    return sheet(cells)


def sheet(frames):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


def ground_detail():
    """바닥 무늬: 투명 바탕에 자갈·흙덩이·풀 (바닥 색 위에 겹쳐서 이어 깔아요)"""
    random.seed(3)
    size = 64
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    dark = (0, 0, 0, 60)
    light = (255, 240, 220, 38)
    # 잔 점
    for _ in range(90):
        x, y = random.randrange(size), random.randrange(size)
        px[x, y] = dark if random.random() < 0.6 else light
    # 자갈 (윗면 밝게, 아래 그림자)
    for _ in range(7):
        x, y = random.randrange(2, size - 4), random.randrange(2, size - 3)
        for dx in range(3):
            px[(x + dx) % size, y] = (255, 240, 220, 70)
            px[(x + dx) % size, (y + 1) % size] = (0, 0, 0, 70)
        px[(x + 1) % size, (y - 1) % size] = (255, 240, 220, 50)
    # 금 간 자국
    for _ in range(3):
        x, y = random.randrange(size), random.randrange(size)
        for k in range(6):
            px[(x + k) % size, (y + (k // 2)) % size] = (0, 0, 0, 55)
    return img


def preview(sheets):
    """사람이 보기 좋게 8배로 키운 미리보기"""
    scale = 8
    gap = 8
    total_w = max(s.size[0] for s in sheets) * scale
    total_h = sum(s.size[1] * scale + gap for s in sheets)
    p = Image.new("RGBA", (total_w, total_h), (110, 80, 60, 255))
    y = 0
    for s in sheets:
        big = s.resize((s.size[0] * scale, s.size[1] * scale), Image.NEAREST)
        p.paste(big, (0, y), big)
        y += big.size[1] + gap
    p.save("/tmp/sprite_preview.png")


def main():
    os.makedirs(OUT, exist_ok=True)
    pf = player_frames()
    ps = sheet(pf)
    ps.save(os.path.join(OUT, "player.png"))
    axe = outline(grid_to_img(["." * 20] + AXE + ["." * 20], AXE_PAL, 20))
    axe.save(os.path.join(OUT, "axe.png"))
    ms = sheet(simple_frames(MOLE_BODY, MOLE_FEET, MOLE_PAL, 22))
    ms.save(os.path.join(OUT, "mole.png"))
    rs = sheet(rat_frames())
    rs.save(os.path.join(OUT, "rat.png"))
    ground_detail().save(os.path.join(OUT, "ground_detail.png"))
    pr = props_sheet()
    pr.save(os.path.join(OUT, "props.png"))
    print("props:", ",".join(PROP_ORDER))
    preview([ps, axe, ms, rs, pr])
    print("ok", ps.size, axe.size, ms.size, rs.size)


if __name__ == "__main__":
    main()
