"""픽셀아트 샘플 생성기: 스프라이트·타일·절벽을 PNG로 만든다."""
import math, random, os
from PIL import Image

OUT = "/home/claude/game/samples/art"
os.makedirs(OUT, exist_ok=True)

def hexc(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

K = hexc('1a1216')

# ───────── 손으로 찍는 스프라이트 ─────────
def grid_sprite(rows, pal, name, w=None):
    w = w or max(len(r) for r in rows)
    img = Image.new('RGBA', (w, len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r.ljust(w, '.')):
            if ch != '.':
                img.putpixel((x, y), pal[ch])
    img.save(f"{OUT}/{name}.png")
    return img

MINER_PAL = {
    'K': K, 'y': hexc('f0bf45'), 'Y': hexc('c48a2c'), 'h': hexc('ffe99a'), 'l': hexc('fffbe0'),
    's': hexc('f2c9a0'), 'S': hexc('c98f6a'), 'g': hexc('2b2433'), 'G': hexc('7fe0e6'),
    'b': hexc('3e6f9e'), 'B': hexc('294b6e'), 'c': hexc('6a9bcc'), 'w': hexc('6e4527'), 'W': hexc('e2b65a'),
    'p': hexc('3a3548'), 'P': hexc('24212f'), 'o': hexc('7a4b2c'), 'O': hexc('4a2c1a'),
    'm': hexc('dfe5ec'), 'M': hexc('9aa3ae'), 'n': hexc('5d6573'), 'e': hexc('8a5d36'), 'r': hexc('b04a3a'),
}
MINER = [
    "......KKKKKK",
    ".....KhhyyyyK",
    "....KhyyyyyyyK",
    "....KyyyyyyyYKKK",
    "...KKyyyyyyyYKllK",
    "..KYYYYYYYYYYYKKK",
    "...KKKKKKKKKKKK",
    "....KssssssggggK",
    "....KsssssgGGGgK",
    "....KSssssgggggK",
    ".....KSSsssssSK",
    "....KKrrrrrrrKK",
    "...KccbbbbbbbbBK",
    "...KcbbWbbbbWbBBK",
    "...KcbbbbbbbbsseKKK",
    "...KwwwwWwwwwsseKmmMKK",
    "...KcbbbbbbbbBKeKMMMnnnK",
    "...KcbbbbbbbBBKKKMnnnKK",
    "....KbbbbbbbBK..KKKK",
    "....KppppKpppPK",
    "....KppPK.KppPK",
    "...KooooK.KoooOK",
    "..KoooooOKKooooOK",
    "...KKKKKK.KKKKKK",
]

BOT_PAL = {
    'K': K, 'r': hexc('9a5a38'), 'R': hexc('6e3a22'), 'q': hexc('c27a50'), 'x': hexc('5a3020'),
    'm': hexc('8a919b'), 'M': hexc('5d6470'), 'e': hexc('ff4a30'), 'E': hexc('ffb39a'), 'd': hexc('2a2228'),
    'a': hexc('4a4450'), 'A': hexc('2e2a33'),
}
BOT = [
    "........KK",
    ".........K",
    "......KKKKKK",
    "....KKqqqqqqKK",
    "...KqqrrrrrrrrK",
    "...KqrrrdddddrRK",
    "..KKqrrdEeeedrRKK",
    ".KmKqrrdeeeedrRKmK",
    ".KmKqrrrdddddrRKmK",
    ".KMKqrrrrrrrrrRKMK",
    ".KMKrrxrrrrrxrRKMK",
    ".KMKrMMMMMMMMRRKMK",
    "..KKrmmmmmmmmMRKK",
    "...KrrrrxrrrrrRK",
    "...KRRRRRRRRRRRK",
    "....KaaK...KaaK",
    "....KaAK...KaAK",
    "...KaaaAK.KaaaAK",
    "...KKKKKK.KKKKKK",
]

LANTERN_PAL = {'K': K, 'w': hexc('8a5d36'), 'W': hexc('5e3d22'), 'v': hexc('b07a48'),
               'g': hexc('fff0b0'), 'G': hexc('ffc860'), 'm': hexc('6d7078')}
LANTERN_POST = [
    "..KKKKKKKKKK",
    "..KvvwwwwwwWK",
    "..KKKKKKKwWK",
    ".......KwWK",
    "....KKKKwWK",
    "....K.KmmK.",
    "...KmmmmmK",
    "...KgggGgK",
    "...KggggGK",
    "...KGgggGK",
    "...KmmmmmK",
    "....KKKKwWK",
] + ["........KwWK"] * 22 + [
    ".......KvwwWK",
    "......KKKKKKK",
]

CRATE_PAL = {'K': K, 'w': hexc('a0723f'), 'W': hexc('6e4a26'), 'v': hexc('c49158'), 'n': hexc('d8d0c0')}
CRATE = [
    "KKKKKKKKKKKKKK",
    "KvvvvvvvvvvvvK",
    "KwKKKKKKKKKKwK",
    "KwKvwwwwwwvKwK",
    "KwKwvwwwwvwKwK",
    "KwKwwvwwvwwKwK",
    "KwKwwwvvwwwKwK",
    "KwKwwwvvwwwKwK",
    "KwKwwvwwvwwKwK",
    "KwKwvwwwwvwKwK",
    "KwKvwwwwwwvKwK",
    "KwKKKKKKKKKKwK",
    "KnWWWWWWWWWWnK",
    "KKKKKKKKKKKKKK",
]

# ───────── 자동 음영 (둥근 것들) ─────────
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def blob(w, h, ellipses, ramp, light=(-0.55, -0.75, 0.5), outline=K, extra=None, seed=1, dither=0.9, jitter=0.08):
    """ellipses: (cx, cy, rx, ry) 들을 합친 모양. ramp: 어두운→밝은 색 목록"""
    rnd = random.Random(seed)
    L = light
    ln = math.sqrt(sum(v * v for v in L)); L = [v / ln for v in L]
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    inside = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            best = None
            for (cx, cy, rx, ry) in ellipses:
                dx = (x + 0.5 - cx) / rx; dy = (y + 0.5 - cy) / ry
                d = dx * dx + dy * dy
                if d <= 1.0 and (best is None or d < best[0]):
                    best = (d, dx, dy)
            if best is None:
                continue
            inside[y][x] = True
            d, dx, dy = best
            nz = math.sqrt(max(0.0, 1 - d))
            lam = max(0.0, -(dx * L[0] + dy * L[1]) * 0.9 + nz * L[2])
            lam = min(1.0, lam + (rnd.random() - 0.5) * jitter)
            v = lam * (len(ramp) - 1) + (BAYER[y % 4][x % 4] / 16.0 - 0.5) * dither
            idx = max(0, min(len(ramp) - 1, int(round(v))))
            img.putpixel((x, y), ramp[idx])
    if outline:
        for y in range(h):
            for x in range(w):
                if inside[y][x]:
                    continue
                for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + ox, y + oy
                    if 0 <= xx < w and 0 <= yy < h and inside[yy][xx]:
                        img.putpixel((x, y), outline); break
    if extra:
        extra(img)
    return img

def ramp(*hs):
    return [hexc(x) for x in hs]

FUR = ramp('2e211c', '4a352c', '664a3c', '86664f', 'a48268')
ROCK = ramp('2c2628', '4a4044', '6a5e5e', '8c7e78', 'ad9e92')
ORE = ramp('3a3030', '5e5250', '8a7a70', 'b6a690')

def mole_extra(img, windup=False):
    p = img.putpixel
    # 배 (밝은 색), 코, 눈, 발톱
    for (x, y) in [(4, 9), (5, 9), (6, 9), (5, 10), (6, 10), (7, 10), (8, 10), (4, 10)]:
        p((x, y), hexc('b8987a'))
    p((1, 6), K); p((0, 7), K)
    for (x, y) in [(1, 7), (2, 7), (1, 8), (2, 6)]:
        p((x, y), hexc('ff9fb2'))
    p((2, 8), hexc('d0708a')); p((1, 7), hexc('ffd0da'))
    p((4, 5), hexc('0d0a0c')); p((4, 4), hexc('ffffff'))
    for (x, y) in [(2, 11), (3, 12), (5, 12), (4, 12), (12, 12), (13, 12), (14, 12)]:
        p((x, y), hexc('efe2cc'))
    for (x, y) in [(3, 13), (5, 13), (13, 13)]:
        p((x, y), K)

def make_mole(name, windup=False):
    fur = ramp('3a1c18', '5e2e24', '8a4434', 'b06048', 'c87a5c') if windup else FUR
    img = blob(17, 14, [(9, 7, 7.6, 6.2), (4, 7.6, 3.6, 3.4)], fur, seed=3, dither=0.45, jitter=0.0)
    mole_extra(img)
    img.save(f"{OUT}/{name}.png")
    return img

def make_rock(name, seed):
    rnd = random.Random(seed)
    es = [(12, 12, 10, 8), (7, 14, 6, 5), (17, 14, 6, 5), (11, 8, 6, 5)]
    img = blob(24, 20, es, ROCK, seed=seed)
    # 금
    for i in range(4):
        x, y = rnd.randint(6, 17), rnd.randint(8, 15)
        img.putpixel((x, y), ROCK[0]); img.putpixel((x + 1, y + 1), ROCK[0])
    img.save(f"{OUT}/{name}.png")

def make_cart():
    w, h = 30, 22
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ore = blob(26, 10, [(6, 7, 5, 4.5), (13, 6, 6, 5), (20, 7, 5, 4.5)], ORE, seed=7)
    img.alpha_composite(ore, (2, 0))
    # 초록빛 광석 한 덩이
    for (x, y) in [(14, 3), (15, 3), (14, 4), (15, 4), (16, 4)]:
        img.putpixel((x, y), hexc('5ff0c0'))
    img.putpixel((15, 2), hexc('d0fff0'))
    body = hexc('8a5a3a'); dark = hexc('5e3a24'); lit = hexc('b07a50'); rim = hexc('6d7078')
    for y in range(7, 17):
        inset = (y - 7) // 3
        for x in range(1 + inset, w - 1 - inset):
            c = body
            if x in (1 + inset, w - 2 - inset) or y in (7, 16):
                c = K
            elif y in (8,):
                c = rim
            elif (x - inset) % 7 == 0:
                c = dark
            elif y == 9:
                c = lit
            img.putpixel((x, y), c)
    for cx in (8, 21):
        whl = blob(7, 7, [(3.5, 3.5, 3.4, 3.4)], ramp('1e1c22', '3a3844', '5a5866', '7a7888'), seed=cx)
        img.alpha_composite(whl, (cx - 3, 15))
    img.save(f"{OUT}/cart.png")

def make_scrap():
    img = Image.new('RGBA', (26, 18), (0, 0, 0, 0))
    metal = ramp('2a2830', '4e4c58', '74747e', '9ea2aa', 'c8ccd2')
    rust = ramp('3a2018', '6a3820', '9a5a38', 'c27a50')
    parts = [blob(14, 10, [(7, 5, 6.5, 4.5)], metal, seed=11), blob(12, 9, [(6, 4.5, 5.5, 4)], rust, seed=12),
             blob(10, 10, [(5, 5, 4.6, 4.6)], metal, seed=13)]
    img.alpha_composite(parts[1], (13, 8)); img.alpha_composite(parts[0], (1, 7)); img.alpha_composite(parts[2], (9, 1))
    # 톱니 구멍
    img.putpixel((14, 6), K); img.putpixel((13, 5), metal[0])
    img.save(f"{OUT}/scrap.png")

def make_glyph_stone():
    img = blob(20, 24, [(10, 13, 9, 11)], ramp('22262e', '363c48', '4c5464', '667080'), seed=21)
    cyan = hexc('7af0e0'); dim = hexc('2f8a86')
    marks = ["..x..x..", ".xxx.x..", "..x.xxx.", "........", ".x.x..x.", ".xxx.xxx", "..x...x."]
    for j, row in enumerate(marks):
        for i, ch in enumerate(row):
            if ch == 'x':
                img.putpixel((6 + i, 6 + j * 2 // 1 if j < 4 else 7 + j * 2), cyan if (i + j) % 3 else dim)
    img.save(f"{OUT}/glyph_stone.png")

def make_mushroom(name, cap, glow):
    img = Image.new('RGBA', (9, 9), (0, 0, 0, 0))
    c = blob(9, 6, [(4.5, 4, 4.3, 3.2)], ramp(*cap), seed=5, light=(-0.3, -0.9, 0.4))
    img.alpha_composite(c, (0, 0))
    for y in range(5, 9):
        img.putpixel((4, y), hexc('d8d0c0')); img.putpixel((3, y), K) if y > 5 else None
    img.putpixel((5, 8), K)
    img.putpixel((3, 2), hexc(glow)); img.putpixel((6, 3), hexc(glow))
    img.save(f"{OUT}/{name}.png")

def make_core():
    img = blob(9, 9, [(4.5, 4.5, 4.2, 4.2)], ramp('7a2a10', 'c44a18', 'ff7a2a', 'ffc070', 'fff0c0'), seed=8)
    img.save(f"{OUT}/core_fire.png")

def make_gearcoin():
    img = Image.new('RGBA', (9, 9), (0, 0, 0, 0))
    col = hexc('e8c050'); dark = hexc('9a7020'); hi = hexc('fff0a0')
    pts = [(4, 0), (1, 1), (7, 1), (0, 4), (8, 4), (1, 7), (7, 7), (4, 8)]
    for y in range(9):
        for x in range(9):
            d = math.hypot(x - 4, y - 4)
            if d <= 3.2:
                img.putpixel((x, y), hi if (x + y) < 6 else col)
            elif d <= 3.9:
                img.putpixel((x, y), dark)
    for p in pts:
        img.putpixel(p, col)
    img.putpixel((4, 4), dark)
    img.save(f"{OUT}/gear.png")

# ───────── 바닥 타일 ─────────
DIRT = ramp('3e2f28', '4a382f', '574236', '634c3d')

def make_ground(w, h, seed=2):
    rnd = random.Random(seed)
    img = Image.new('RGBA', (w, h))
    # 저주파 잡음으로 얼룩 만들기
    grid = 12
    cells = {(i, j): rnd.random() for i in range(w // grid + 2) for j in range(h // grid + 2)}
    def noise(x, y):
        gx, gy = x / grid, y / grid
        i, j = int(gx), int(gy); fx, fy = gx - i, gy - j
        fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
        a = cells[(i, j)] * (1 - fx) + cells[(i + 1, j)] * fx
        b = cells[(i, j + 1)] * (1 - fx) + cells[(i + 1, j + 1)] * fx
        return a * (1 - fy) + b * fy
    for y in range(h):
        for x in range(w):
            v = noise(x, y) * 0.8 + rnd.random() * 0.2
            v = v * (len(DIRT) - 1) + (BAYER[y % 4][x % 4] / 16 - 0.5) * 0.8
            img.putpixel((x, y), DIRT[max(0, min(len(DIRT) - 1, int(round(v))))])
    # 자갈
    pal = ramp('2c2224', '6a5a50', '8a786a')
    for _ in range(w * h // 260):
        x, y = rnd.randrange(1, w - 2), rnd.randrange(1, h - 2)
        img.putpixel((x, y), pal[2]); img.putpixel((x + 1, y), pal[1]); img.putpixel((x, y + 1), pal[0]); img.putpixel((x + 1, y + 1), pal[0])
    # 풀 대신 이끼 점
    for _ in range(w * h // 900):
        x, y = rnd.randrange(w), rnd.randrange(h)
        img.putpixel((x, y), hexc('4e5a3a'))
    return img

def make_rails(img, y0):
    w = img.width
    tie = ramp('2a1c14', '4a3222', '64462e')
    for x in range(2, w, 11):
        for yy in range(y0 - 7, y0 + 9):
            for xx in range(x, x + 6):
                c = tie[1]
                if xx == x or yy == y0 + 8: c = tie[0]
                elif yy == y0 - 7: c = tie[2]
                img.putpixel((xx, yy), c)
    for ry in (y0 - 4, y0 + 4):
        for x in range(w):
            img.putpixel((x, ry - 1), hexc('9aa0a8'))
            img.putpixel((x, ry), hexc('5d6470'))
            img.putpixel((x, ry + 1), hexc('2a2830'))

def make_hole(img, cx, cy):
    for y in range(cy - 7, cy + 8):
        for x in range(cx - 14, cx + 15):
            d = ((x - cx) / 14) ** 2 + ((y - cy) / 7) ** 2
            if d <= 0.55:
                img.putpixel((x, y), hexc('0e0a0a'))
            elif d <= 1.0:
                img.putpixel((x, y), hexc('2a1e18') if (x + y) % 2 else hexc('3a2a20'))
    rnd = random.Random(cx)
    for k in range(9):
        a = k / 9 * math.tau
        x = int(cx + math.cos(a) * 16 + rnd.randint(-1, 1)); y = int(cy + math.sin(a) * 8)
        for (ox, oy) in ((0, 0), (1, 0), (0, 1)):
            img.putpixel((x + ox, y + oy), hexc('6e5444') if oy == 0 else hexc('3a2a20'))

# ───────── 지층 절벽 (위쪽 배경) ─────────
def make_cliff(w, h, seed=4):
    rnd = random.Random(seed)
    img = Image.new('RGBA', (w, h + 16), (0, 0, 0, 0))
    bands = [  # (두께, 색 목록)
        (9, ramp('241a18', '2e2220', '382a26')),
        (8, ramp('4a2a22', '5e3428', '6e3e2e')),
        (11, ramp('3a3638', '4a4446', '5a5254')),
        (7, ramp('6a4a2a', '7e5a34', '8e6a3e')),
        (10, ramp('2e2a30', '3a3640', '46404c')),
        (9, ramp('4e3a2e', '5e4636', '6a503e')),
    ]
    edge = [int(h - 6 + 3 * math.sin(x * 0.11) + 2 * math.sin(x * 0.37 + 1)) for x in range(w)]
    for x in range(w):
        y = 0
        wob = int(2 * math.sin(x * 0.05) + 1.5 * math.sin(x * 0.17 + 2))
        bi = 0
        boundary = bands[0][0] + wob
        for y in range(edge[x]):
            while y >= boundary and bi < len(bands) - 1:
                bi += 1
                boundary += bands[bi][0] + (1 if rnd.random() < 0.1 else 0)
            pal = bands[bi][1]
            v = rnd.random() * 0.7 + 0.3 * math.sin(x * 0.3 + y)
            idx = int(v * len(pal)) % len(pal)
            if y == boundary - 1:
                idx = 0
            img.putpixel((x, y), pal[idx])
        # 아래 가장자리 하이라이트·그림자
        for k in range(3):
            yy = edge[x] - 1 - k
            if yy >= 0:
                img.putpixel((x, yy), hexc('1a1216') if k == 0 else hexc('5a4436') if k == 1 else img.getpixel((x, yy)))
    # 지층 속에 박힌 것들: 톱니바퀴, 뼈, 화석 조개
    def gear(cx, cy, r):
        for y in range(cy - r - 2, cy + r + 3):
            for x in range(cx - r - 2, cx + r + 3):
                if 0 <= x < w and 0 <= y < h:
                    d = math.hypot(x - cx, y - cy)
                    a = math.atan2(y - cy, x - cx)
                    tooth = r + 1.6 if (math.cos(a * 8) > 0.3) else r
                    if d <= 1.4:
                        img.putpixel((x, y), hexc('1a1216'))
                    elif d <= tooth:
                        img.putpixel((x, y), hexc('8a6a3a') if d < r - 1.5 else hexc('6a4a26'))
    gear(70, 30, 7); gear(250, 21, 5); gear(330, 38, 4)
    for (x0, y0) in [(150, 33), (205, 18)]:
        for i in range(10):
            img.putpixel((x0 + i, y0 + (i // 4)), hexc('d8ccb0'))
        img.putpixel((x0 - 1, y0 - 1), hexc('d8ccb0')); img.putpixel((x0 - 1, y0 + 1), hexc('d8ccb0'))
        img.putpixel((x0 + 10, y0 + 1), hexc('d8ccb0')); img.putpixel((x0 + 10, y0 + 3), hexc('d8ccb0'))
    for (cx, cy) in [(110, 12), (290, 45)]:
        for a in range(0, 360, 12):
            r = 1 + a / 120
            x = int(cx + math.cos(math.radians(a)) * r); y = int(cy + math.sin(math.radians(a)) * r)
            img.putpixel((x, y), hexc('b8a890'))
    # 매달린 뿌리
    for x0 in (40, 120, 185, 270, 360):
        y = edge[x0] - 2; x = x0
        for k in range(rnd.randint(6, 12)):
            img.putpixel((x, y), hexc('5a4030')); img.putpixel((x + 1, y), hexc('3a2a20'))
            y += 1; x += rnd.choice((-1, 0, 0, 1))
    return img, edge

def make_lights():
    n = 128
    img = Image.new('RGBA', (n, n))
    for y in range(n):
        for x in range(n):
            d = math.hypot(x - n / 2 + 0.5, y - n / 2 + 0.5) / (n / 2)
            v = max(0.0, 1 - d)
            v = v ** 1.6
            img.putpixel((x, y), (255, 255, 255, int(255 * v)))
    img.save(f"{OUT}/light_radial.png")
    w, h = 200, 120
    img = Image.new('RGBA', (w, h))
    for y in range(h):
        for x in range(w):
            dx = x - w / 2; dy = y - h / 2
            if dx <= 0:
                v = max(0.0, 1 - math.hypot(dx, dy) / 10) * 0.6
            else:
                ang = abs(math.atan2(dy, dx))
                spread = 0.42
                a = max(0.0, 1 - ang / spread)
                r = max(0.0, 1 - dx / (w / 2))
                v = (a ** 0.8) * (r ** 1.2) + max(0.0, 1 - math.hypot(dx, dy) / 10) * 0.6
            img.putpixel((x, y), (255, 255, 255, int(255 * min(1.0, v))))
    img.save(f"{OUT}/light_cone.png")


if __name__ == "__main__":
    make_lights()
    grid_sprite(MINER, MINER_PAL, "miner")
    grid_sprite(BOT, BOT_PAL, "bot")
    grid_sprite(LANTERN_POST, LANTERN_PAL, "lantern_post")
    grid_sprite(CRATE, CRATE_PAL, "crate")
    make_mole("mole")
    make_mole("mole_windup", windup=True)
    make_rock("rock1", 31); make_rock("rock2", 47)
    make_cart(); make_scrap(); make_glyph_stone(); make_core(); make_gearcoin()
    make_mushroom("mush_teal", ('1a4a4a', '2a7a78', '48b8b0', '8ef0e0'), 'e0fff8')
    make_mushroom("mush_red", ('4a1a1a', '8a2a2a', 'c04a3a', 'f08060'), 'ffe0c0')

    W, H = 384, 216
    ground = make_ground(W, H)
    make_rails(ground, 150)
    make_hole(ground, 300, 182)
    make_hole(ground, 62, 196)
    ground.save(f"{OUT}/ground.png")
    cliff, edge = make_cliff(W, 64)
    cliff.save(f"{OUT}/cliff.png")
    print("ok")
