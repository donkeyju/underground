"""작은 3D → 픽셀아트 렌더러 (타원체를 붙여 만든 모형을 쿼터뷰로 찍어 픽셀아트로 만든다)"""
import math
from PIL import Image

def hexc(h, a=255):
    h = h.lstrip('#'); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

K = hexc('1a1216')
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def R(*hs):
    return [hexc(x) for x in hs]

MATS = {
    'fur': R('2a1d18', '45322a', '614739', '7f604b', 'a07d62'),
    'belly': R('5a4436', '7a604c', '9a7c64', 'bb9c80'),
    'pink': R('8a3a4a', 'c4607a', 'f08ea4', 'ffc4d0'),
    'claw': R('8a7c6a', 'c8baa0', 'efe2cc', 'fffaf0'),
    'eye': R('0a0708', '0a0708', '1a1216', 'ffffff'),
    'skin': R('8a5a44', 'b8806a', 'dca88a', 'f4caa8', 'ffe2c8'),
    'hair': R('1a1418', '2e2228', '46343a', '5e4850'),
    'coat': R('1e2a2c', '2e3e42', '405658', '56706e', '6e8a84'),
    'pants': R('1c1a24', '2a2836', '3a3848', '4c4a5c'),
    'boot': R('24160e', '3e2818', '5a3c24', '7a5434'),
    'leather': R('3a2214', '5e3a20', '84562e', 'a8743e'),
    'hat': R('2a1c14', '4a3222', '6a4a30', '8a6642', 'a6805a'),
    'teal': R('1a4a48', '2a7a76', '48b8b0', '7af0e0'),
    'scarf': R('4a1414', '7a2420', 'a83a2e', 'd05a44'),
    'metal': R('2a2c34', '4e5260', '7a8090', 'a8aebb', 'd8dde6'),
    'robe': R('6a604c', '8e826a', 'b0a486', 'd2c6a6', 'ece2c6'),
    'hood': R('4a3a24', '6e5634', '927448', 'b4945e'),
    'brass': R('4a3410', '7a5a1e', 'b08a36', 'e0bc5a', 'fff0a0'),
    'red': R('3a1410', '6a2418', '9a3a24', 'c45a3a', 'e07a54'),
    'white': R('c8c0c0', 'e0d8d8', 'f4f0f0', 'ffffff', 'ffffff'),
    'emit_amber': R('ffd070'), 'emit_teal': R('8afff0'),
}

def render(parts, yaw_deg, cw, ch, ox, oy, pitch=40, light=(-0.55, 0.35, 0.76), shadow=(11, 8), outline=True, dither=0.5):
    yaw = math.radians(yaw_deg); cy, sy = math.cos(yaw), math.sin(yaw)
    p = math.radians(pitch); cp, sp = math.cos(p), math.sin(p)
    v = (0.0, cp, -sp); up = (0.0, sp, cp)
    ln = math.sqrt(sum(a * a for a in light)); L = tuple(a / ln for a in light)
    img = Image.new('RGBA', (cw, ch), (0, 0, 0, 0))
    inside = [[False] * cw for _ in range(ch)]
    if shadow:
        for py in range(ch):
            for px in range(cw):
                u = px + 0.5 - ox; w = -(py + 0.5 - oy)
                if (u / shadow[0]) ** 2 + ((w / sp) / shadow[1]) ** 2 <= 1:
                    img.putpixel((px, py), (10, 6, 8, 95))
    dm = (v[0] * cy + v[1] * sy, -v[0] * sy + v[1] * cy, v[2])
    for py in range(ch):
        for px in range(cw):
            u = px + 0.5 - ox; w = -(py + 0.5 - oy)
            o = (u - v[0] * 300, w * up[1] - v[1] * 300, w * up[2] - v[2] * 300)
            om = (o[0] * cy + o[1] * sy, -o[0] * sy + o[1] * cy, o[2])
            best = None
            for (c, r, mat) in parts:
                oo = [(om[i] - c[i]) / r[i] for i in range(3)]
                dd = [dm[i] / r[i] for i in range(3)]
                a = sum(x * x for x in dd); b = 2 * sum(oo[i] * dd[i] for i in range(3)); cc = sum(x * x for x in oo) - 1
                disc = b * b - 4 * a * cc
                if disc < 0: continue
                t = (-b - math.sqrt(disc)) / (2 * a)
                if t <= 0: continue
                if best is None or t < best[0]:
                    pt = [om[i] + dm[i] * t for i in range(3)]
                    n = [(pt[i] - c[i]) / (r[i] * r[i]) for i in range(3)]
                    best = (t, n, mat)
            if best is None: continue
            inside[py][px] = True
            _, n, mat = best
            nl = math.sqrt(sum(x * x for x in n)); n = [x / nl for x in n]
            nw = (n[0] * cy - n[1] * sy, n[0] * sy + n[1] * cy, n[2])
            ramp = MATS[mat]
            if mat.startswith('emit'):
                img.putpixel((px, py), ramp[0]); continue
            lam = max(0.0, sum(nw[i] * L[i] for i in range(3))) * 0.85 + 0.15
            vv = lam * (len(ramp) - 1) + (BAYER[py % 4][px % 4] / 16.0 - 0.5) * dither
            if mat == 'eye':
                vv = 3 if (nw[0] * L[0] + nw[2] * L[2]) > 0.8 else 0
            img.putpixel((px, py), ramp[max(0, min(len(ramp) - 1, int(round(vv))))])
    if outline:
        out = img.copy()
        for py in range(ch):
            for px in range(cw):
                if inside[py][px]: continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    x, y = px + dx, py + dy
                    if 0 <= x < cw and 0 <= y < ch and inside[y][x]:
                        out.putpixel((px, py), K); break
        img = out
    return img

def scale_parts(parts, s):
    return [((c[0] * s, c[1] * s, c[2] * s), (r[0] * s, r[1] * s, r[2] * s), m) for (c, r, m) in parts]
