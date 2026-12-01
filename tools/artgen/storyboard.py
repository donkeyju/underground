"""'푸른 우물' 컷신 스토리보드용 그림 생성 (밤 마을 광장, 우물, 아이 자세, 주인공)"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from PIL import Image
import gen
from gen import blob, ramp, hexc, K, BAYER
from r3d import render, MATS, R
from chars2x import hero_parts, child_parts

OUT = "/home/claude/game/samples/storyboard"
os.makedirs(OUT, exist_ok=True)
WW, WH = 640, 360          # 장면 전체 (카메라가 이 안에서 움직임)
WELL = (320, 196)          # 우물 바닥 기준점

def outline(img):
    a = np.array(img); al = a[:, :, 3] > 0; out = a.copy(); h, w = al.shape
    for y in range(h):
        for x in range(w):
            if not al[y, x] and any(0 <= y + dy < h and 0 <= x + dx < w and al[y + dy, x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y, x] = K
    return Image.fromarray(out)

# ───────── 바닥: 밤 마을 광장 ─────────
def ground():
    gen.DIRT = ramp('3e3a34', '48433b', '524c42', '5c5548')
    img = gen.make_ground(WW, WH, seed=21)
    rnd = random.Random(3)
    road = ramp('5e5444', '6a5e4c', '766a56')
    # 동쪽·남쪽 길
    for x in range(WW):
        for y in range(WH):
            on = (abs(y - 205) < 20 and x > 300) or (abs(x - 320) < 18 and y > 200)
            if on:
                v = rnd.random() * 2 + (BAYER[y % 4][x % 4] / 16 - 0.5)
                img.putpixel((x, y), road[max(0, min(2, int(v)))])
    # 광장 돌바닥 (타원)
    stone = ramp('4e4a48', '5a5652', '66615c', '726c66')
    cx, cy = WELL
    for y in range(WH):
        for x in range(WW):
            d = ((x - cx) / 118) ** 2 + ((y - (cy - 4)) / 70) ** 2
            if d <= 1:
                # 돌 블록 무늬
                bx = (x + (y // 8) * 5) // 11; by = y // 8
                edge = (x + (y // 8) * 5) % 11 == 0 or y % 8 == 0
                rr = random.Random(bx * 131 + by * 7).random()
                c = stone[0] if edge else stone[1 + int(rr * 3)]
                if d > 0.92:
                    c = stone[0]
                img.putpixel((x, y), c)
    # 풀
    for _ in range(60):
        x, y = rnd.randrange(WW), rnd.randrange(110, WH)
        if ((x - cx) / 118) ** 2 + ((y - cy) / 70) ** 2 <= 1.05: continue
        for k in range(rnd.randint(3, 5)):
            gx = x + rnd.randint(-3, 3)
            for j in range(rnd.randint(2, 4)):
                if 0 <= gx < WW and 0 <= y - j < WH:
                    img.putpixel((gx, y - j), hexc('34402c') if j < 2 else hexc('44522e'))
    img.save(f"{OUT}/ground.png")

# ───────── 뒤쪽 집들 (배경 한 장) ─────────
def houses():
    img = Image.new('RGBA', (WW, 130), (0, 0, 0, 0))
    rnd = random.Random(8)
    sky = None
    def house(x0, w, wall_h, roof_h, wall, roof, windows):
        base = 124
        for x in range(x0, x0 + w):
            for y in range(base - wall_h, base):
                lx = (x - x0) / w
                v = 2 if (x - x0) % 9 else 1
                c = wall[v] if lx > 0.15 else wall[1]
                img.putpixel((x, y), c)
        # 지붕 (사다리꼴)
        for y in range(base - wall_h - roof_h, base - wall_h + 2):
            t = (y - (base - wall_h - roof_h)) / roof_h
            inset = int((1 - t) * 10)
            for x in range(x0 - 5 + inset, x0 + w + 5 - inset):
                if 0 <= x < WW:
                    row = (y - (base - wall_h - roof_h)) % 5
                    img.putpixel((x, y), roof[0] if row == 0 else roof[2 if (x // 6 + y // 5) % 2 else 1])
        # 창문 (따뜻한 불빛 또는 꺼짐)
        for (wx, lit) in windows:
            for y in range(base - wall_h + 8, base - wall_h + 18):
                for x in range(x0 + wx, x0 + wx + 10):
                    c = hexc('ffd27a') if lit else hexc('1e2430')
                    if x == x0 + wx + 5 or y == base - wall_h + 13: c = hexc('3a2a20')
                    img.putpixel((x, y), c)
        # 문
        dx = x0 + w // 2 - 6
        for y in range(base - 22, base):
            for x in range(dx, dx + 12):
                img.putpixel((x, y), hexc('2a1e16'))
    wall = ramp('3a2e28', '5a4a3e', '6e5c4c', '806c5a')
    house(24, 120, 46, 30, wall, ramp('3a1e1a', '6a2e26', '7e3a30'), [(12, True), (96, False)])
    house(200, 96, 40, 26, ramp('34302c', '524a44', '665c54', '786c62'), ramp('1e2a3a', '2e3e52', '3a4c62'), [(10, False), (74, True)])
    house(420, 130, 48, 32, wall, ramp('2a2e1e', '42482c', '525a36'), [(14, True), (104, True)])
    # 굴뚝 하나
    for y in range(20, 44):
        for x in range(470, 480):
            img.putpixel((x, y), hexc('4a3e38'))
    img.save(f"{OUT}/houses.png")

# ───────── 우물 ─────────
def well(lit):
    w, h = 76, 74
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    cx, cy = 38, 54
    stone = ramp('2e2c2e', '4a4648', '625c5c', '7a7270', '928a84')
    # 돌 테두리 (두께 있는 타원 고리)
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / 30; dy = (y - cy) / 15
            d = dx * dx + dy * dy
            if d <= 1:
                inner = ((x - cx) / 22) ** 2 + ((y - (cy - 1)) / 10) ** 2
                if inner <= 1:
                    # 우물 속
                    depth = 1 - inner
                    if lit:
                        c = hexc('8afff0') if depth > 0.55 else hexc('48b8b0') if depth > 0.25 else hexc('2a7a76')
                    else:
                        c = hexc('0c1014') if depth > 0.3 else hexc('1a2026')
                    img.putpixel((x, y), c)
                else:
                    bx = int(math.atan2(y - cy, x - cx) / (math.tau / 14)) % 14
                    edge = abs(((math.atan2(y - cy, x - cx) / (math.tau / 14)) % 1) - 0.5) > 0.44
                    lightv = 3 if y < cy - 6 else 2 if y < cy + 4 else 1
                    c = stone[0] if edge else stone[min(4, lightv + (bx % 2))]
                    img.putpixel((x, y), c)
    # 앞쪽 벽면 (원통 아래)
    for x in range(8, 69):
        top = cy + int(15 * math.sqrt(max(0, 1 - ((x - cx) / 30) ** 2)))
        for y in range(top, min(h, top + 12)):
            row = (y - top) // 4
            c = stone[1] if ((x + row * 4) // 8) % 2 else stone[2]
            if (y - top) % 4 == 0: c = stone[0]
            img.putpixel((x, y), c)
    # 고대어 문양 (돌 틈)
    glyph_pts = [(14, 56), (20, 60), (30, 62), (46, 62), (56, 60), (62, 56), (24, 66), (52, 66)]
    for (gx, gy) in glyph_pts:
        col = hexc('7af0e0') if lit else hexc('3a4a4c')
        for (ox, oy) in ((0, 0), (1, 0), (0, 1)):
            img.putpixel((gx + ox, gy + oy), col)
    # 나무 기둥 2개 + 작은 지붕
    for px in (10, 63):
        for y in range(10, cy - 2):
            for x in range(px, px + 4):
                img.putpixel((x, y), hexc('5e3d22') if x == px else hexc('7a5232'))
    for y in range(2, 13):
        t = (y - 2) / 11
        for x in range(int(6 + (1 - t) * 14), int(70 - (1 - t) * 14)):
            img.putpixel((x, y), hexc('4a2a22') if y % 4 == 0 else hexc('6a3a2e'))
    # 도르래 줄
    for y in range(12, cy - 4):
        img.putpixel((38, y), hexc('8a7a60'))
    img.putpixel((37, 13), hexc('6a5a44')); img.putpixel((39, 13), hexc('6a5a44'))
    outline(img).save(f"{OUT}/well_{'on' if lit else 'off'}.png")

# ───────── 가로등 (2배 크기) ─────────
def lamp(on=True):
    w, h = 16, 56
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for y in range(14, h - 2):
        for x in (7, 8):
            img.putpixel((x, y), hexc('3a2a20') if x == 7 else hexc('54402e'))
    for x in range(5, 11):
        img.putpixel((x, h - 2), hexc('3a2a20')); img.putpixel((x, h - 1), hexc('2a1e16'))
    glass = hexc('ffd27a') if on else hexc('4a4030')
    for y in range(4, 14):
        for x in range(4, 12):
            edge = x in (4, 11) or y in (4, 13)
            img.putpixel((x, y), hexc('2a2220') if edge else glass)
    for x in range(3, 13):
        img.putpixel((x, 3), hexc('3a2e28'))
    for x in range(5, 11):
        img.putpixel((x, 2), hexc('3a2e28'))
    outline(img).save(f"{OUT}/lamp_{'on' if on else 'off'}.png")

# ───────── 아이 자세들 ─────────
def child_pose(name, mods, yaw, crop_top=None, emit=True):
    P = child_parts()
    P = mods(P)
    img = render(P, yaw, 48, 52, 24, 46, shadow=(7, 5), dither=0.3)
    if crop_top is not None:
        img = img.crop((0, 0, 48, crop_top))
    img.save(f"{OUT}/child_{name}.png")

def look_up(P):
    out = []
    for (c, r, m) in P:
        if m == 'eye':
            c = (c[0] - 0.8, c[1], c[2] + 1.8)
        out.append((c, r, m))
    return out

def sitting(P):
    out = []
    for (c, r, m) in P:
        if m == 'boot':
            c = (c[0] + 5.5, c[1], c[2] + 2.5)
        out.append((c, r, m))
    return out

def touch(P):
    out = [p for p in P if not (p[2] in ('skin',) and abs(p[0][1]) > 5 and p[0][1] < 0) and not (p[2] == 'robe' and p[0][1] < -5)]
    out += [((6.0, -5.0, 13.0), (5.6, 1.8, 1.8), 'robe'), ((11.5, -5.0, 13.0), (1.8, 1.8, 1.8), 'skin')]
    return out

def point(P):
    out = [p for p in P if not (p[2] in ('skin',) and abs(p[0][1]) > 5 and p[0][1] < 0) and not (p[2] == 'robe' and p[0][1] < -5)]
    out += [((4.0, -5.6, 19.5), (5.6, 1.7, 1.7), 'robe'), ((9.6, -5.6, 21.0), (1.7, 1.7, 1.7), 'skin')]
    return out

def hands():
    P = [((0, 4.0, 2.0), (2.2, 2.0, 1.6), 'skin'), ((0, -4.0, 2.0), (2.2, 2.0, 1.6), 'skin'),
         ((-2.5, 4.0, 0.8), (2.0, 1.6, 1.6), 'robe'), ((-2.5, -4.0, 0.8), (2.0, 1.6, 1.6), 'robe')]
    img = render(P, -90, 24, 14, 12, 10, shadow=None, dither=0.3)
    img.save(f"{OUT}/child_hands.png")

# ───────── 주인공 ─────────
def hero(name, yaw, drill_glow=False):
    P = hero_parts()
    if drill_glow:
        P = [((c, r, 'emit_teal') if (m == 'metal' and c[0] > 14) else (c, r, m)) for (c, r, m) in P]
    img = render(P, yaw, 56, 68, 28, 62, shadow=(11, 8), dither=0.3)
    img.save(f"{OUT}/hero_{name}.png")

def light_column():
    w, h = 48, 260
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            dx = abs(x - w / 2) / (w / 2)
            fade = (y / h) ** 0.6
            a = max(0.0, 1 - dx ** 1.5) * fade
            img.putpixel((x, y), (138, 255, 240, int(220 * a)))
    img.save(f"{OUT}/light_column.png")

if __name__ == "__main__":
    ground(); houses(); well(False); well(True); lamp(True); lamp(False); light_column()
    hands()
    child_pose("climb", lambda P: P, -95, crop_top=30)
    child_pose("sit_up", lambda P: look_up(sitting(P)), -100)
    child_pose("sit", sitting, -70)
    child_pose("touch", touch, -20)
    child_pose("point", point, 0)
    child_pose("stand", lambda P: P, -160)
    hero("walk", 35); hero("glow", -10, True); hero("stand", -10)
    print("ok")
