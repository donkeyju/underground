"""2배 크기 기준 미리보기 장면의 배경·소품 생성 (폐허 들판, 해질녘)"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from PIL import Image
import gen
from gen import blob, ramp, hexc, K, BAYER

OUT = "/home/claude/game/samples/preview2x"
W, H = 576, 324

def ground():
    gen.DIRT = ramp('4a3c2c', '564634', '62503c', '6e5c44')
    img = gen.make_ground(W, H, seed=9)
    rnd = random.Random(5)
    # 흙길 (밝은 띠)
    path = ramp('6e5a40', '7a6448', '866e50')
    for x in range(W):
        cy = 268 + 10 * math.sin(x * 0.012) + 4 * math.sin(x * 0.05)
        half = 15 + 2 * math.sin(x * 0.07)
        for y in range(int(cy - half), int(cy + half)):
            if 0 <= y < H:
                edge = abs(y - cy) > half - 2
                v = rnd.random() * 2 + (BAYER[y % 4][x % 4] / 16 - 0.5)
                c = path[0] if edge else path[max(0, min(2, int(v)))]
                img.putpixel((x, y), c)
    # 풀 무더기
    grass = ramp('2e3a24', '3e4c2e', '52623a')
    for _ in range(70):
        x, y = rnd.randrange(4, W - 4), rnd.randrange(80, H - 4)
        for k in range(rnd.randint(3, 6)):
            gx = x + rnd.randint(-3, 3); h = rnd.randint(2, 5)
            for j in range(h):
                if 0 <= y - j < H and 0 <= gx < W:
                    img.putpixel((gx, y - j), grass[min(2, j // 2)])
    # 두더지 굴
    gen.make_hole(img, 452, 254)
    img.save(f"{OUT}/ground.png")

def cliff():
    img, _ = gen.make_cliff(W, 76, seed=12)
    img.save(f"{OUT}/cliff.png")

def pillar():
    w, h = 26, 64
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    stone = ramp('3a3434', '544c4a', '6e6460', '8a7e78', 'a69890')
    top = [int(6 + 5 * math.sin(x * 0.9) + (3 if x in (8, 9, 17) else 0)) for x in range(w)]
    for x in range(3, w - 3):
        for y in range(top[x], h - 4):
            lx = (x - 3) / (w - 6)
            v = (1 - abs(lx - 0.3) * 1.6) * 4 + (BAYER[y % 4][x % 4] / 16 - 0.5) * 0.7
            img.putpixel((x, y), stone[max(0, min(4, int(round(v))))])
    for x in range(1, w - 1):   # 받침
        for y in range(h - 6, h):
            img.putpixel((x, y), stone[1] if y > h - 3 else stone[2])
    for (x, y) in [(9, 20), (10, 21), (10, 22), (11, 23), (16, 34), (15, 35), (15, 36)]:
        img.putpixel((x, y), stone[0])
    teal = hexc('7af0e0')
    glyph = ["x.x", "xxx", ".x.", "...", "xx.", ".xx", "...", "x.x", ".x.", "x.x"]
    for j, row in enumerate(glyph):
        for i, ch in enumerate(row):
            if ch == 'x':
                img.putpixel((11 + i, 26 + j * 2), teal)
    # 외곽선
    arr = np.array(img); out = arr.copy()
    a = arr[:, :, 3] > 0
    for y in range(h):
        for x in range(w):
            if not a[y, x] and any(0 <= y + dy < h and 0 <= x + dx < w and a[y + dy, x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y, x] = K
    Image.fromarray(out).save(f"{OUT}/pillar.png")

def glyph_stone():
    img = blob(36, 48, [(18, 26, 16, 21)], ramp('22262e', '363c48', '4c5464', '667080', '808aa0'), seed=21, dither=0.4, jitter=0.0)
    cyan = hexc('7af0e0'); dim = hexc('2f8a86')
    marks = ["x.x.xx", "xxx..x", ".x.xxx", "......", "xx.x.x", ".xxx.x", "......", "x.xx.x", "xx..xx"]
    for j, row in enumerate(marks):
        for i, ch in enumerate(row):
            if ch == 'x':
                img.putpixel((12 + i * 2, 13 + j * 3), cyan if (i + j) % 4 else dim)
    img.save(f"{OUT}/glyph_stone.png")

def rocks():
    big = blob(44, 34, [(22, 20, 19, 13), (12, 23, 10, 9), (32, 24, 10, 8), (20, 13, 11, 8)],
               ramp('2c2628', '4a4044', '6a5e5e', '8c7e78', 'ad9e92'), seed=33, dither=0.4, jitter=0.03)
    big.save(f"{OUT}/rock_big.png")
    small = blob(26, 20, [(13, 12, 11, 7), (8, 13, 6, 5)], ramp('2c2628', '4a4044', '6a5e5e', '8c7e78'), seed=34, dither=0.4)
    small.save(f"{OUT}/rock_small.png")

def mushroom(name, s=1.0):
    w, h = int(16 * s), int(16 * s)
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    stem = hexc('d8d0c0')
    for y in range(int(7 * s), h - 1):
        for x in range(w // 2 - 1, w // 2 + 2):
            img.putpixel((x, y), stem if x != w // 2 + 1 else hexc('a89c88'))
    cap = blob(w, int(10 * s), [(w / 2, 6 * s, w / 2 - 1, 4.2 * s)], ramp('1a4a4a', '2a7a78', '48b8b0', '8ef0e0'), seed=5, light=(-0.3, -0.9, 0.4), dither=0.3)
    img.alpha_composite(cap, (0, 0))
    img.putpixel((w // 2 - 3, int(4 * s)), hexc('e0fff8')); img.putpixel((w // 2 + 2, int(5 * s)), hexc('e0fff8'))
    img.save(f"{OUT}/{name}.png")

def pocket_watch():
    w, h = 20, 14
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    brass = ramp('4a3410', '7a5a1e', 'b08a36', 'e0bc5a', 'fff0a0')
    cx, cy = 9, 6
    for y in range(h):
        for x in range(w):
            d = math.hypot(x - cx, (y - cy) * 1.25)
            if d <= 6.5:
                if d <= 4.6:
                    img.putpixel((x, y), hexc('e8e0cc') if d < 4.0 else brass[1])
                else:
                    img.putpixel((x, y), brass[3] if x + y < cx + cy else brass[2])
    for (x, y) in [(9, 6), (9, 5), (9, 4), (10, 6), (11, 7)]:
        img.putpixel((x, y), hexc('2a2020'))
    img.putpixel((7, 3), hexc('ffffff')); img.putpixel((9, 0), brass[3]); img.putpixel((9, 1), brass[2])
    for x in range(14, 19):   # 사슬
        img.putpixel((x, 9 + (x % 2)), brass[2])
    for x in range(0, w):     # 흙에 반쯤 묻힘
        for y in range(9, h):
            if (x - cx) ** 2 / 64 + (y - 11) ** 2 / 9 <= 1:
                img.putpixel((x, y), hexc('5a4834') if (x + y) % 2 else hexc('4a3c2c'))
    img.save(f"{OUT}/watch.png")

def rat():
    src = Image.open('/home/claude/work/rat/rat_clean_0.png').convert('RGBA')
    s = 42 / src.width
    g = src.resize((round(src.width * s), round(src.height * s)), Image.BOX)
    a = np.asarray(g).copy(); a[:, :, 3] = np.where(a[:, :, 3] > 110, 255, 0)
    q = np.asarray(Image.fromarray(a, 'RGBA').convert('RGB').quantize(colors=12, method=Image.Quantize.MEDIANCUT).convert('RGB')).copy()
    sa = np.asarray(src); ys, xs = np.where((sa[:, :, 1] == 240) & (sa[:, :, 0] == 122))
    for y, x in zip(ys, xs):
        q[min(int(y * s), q.shape[0] - 1), min(int(x * s), q.shape[1] - 1)] = (122, 240, 224)
    arr = np.dstack([q, a[:, :, 3]]).astype(np.uint8)
    h, w = arr.shape[:2]
    pad = np.zeros((h + 2, w + 2, 4), np.uint8); pad[1:-1, 1:-1] = arr
    out = pad.copy(); al = pad[:, :, 3] > 0
    for y in range(h + 2):
        for x in range(w + 2):
            if not al[y, x] and any(0 <= y + dy < h + 2 and 0 <= x + dx < w + 2 and al[y + dy, x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y, x] = K
    img = Image.fromarray(out)
    img.save(f"{OUT}/rat_right.png")
    img.transpose(Image.FLIP_LEFT_RIGHT).save(f"{OUT}/rat_left.png")

if __name__ == "__main__":
    ground(); cliff(); pillar(); glyph_stone(); rocks(); mushroom("mush"); mushroom("mush_big", 1.3); pocket_watch(); rat()
    Image.open("/home/claude/game/samples/art/gear.png").save(f"{OUT}/gear.png")
    print("ok")
