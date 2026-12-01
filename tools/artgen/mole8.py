"""두더지 8방향 애니메이션 생성기
3D 모형(타원체 여러 개)을 쿼터뷰 각도로 '픽셀 렌더'해서 방향·동작별 프레임을 만든다.
모형 하나만 만들면 방향이 늘어나도 그릴 양이 늘지 않는 게 핵심.
"""
import math, os
from PIL import Image, ImageDraw, ImageFont

OUT = "/home/claude/game/samples/mole8"
os.makedirs(OUT, exist_ok=True)
FONT = "/home/claude/ext/galmuri/dist/Galmuri11-Bold.ttf"

def hexc(h, a=255):
    h = h.lstrip('#'); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

K = hexc('1a1216')
RAMPS = {
    'fur': [hexc(x) for x in ('2a1d18', '45322a', '614739', '7f604b', 'a07d62')],
    'belly': [hexc(x) for x in ('5a4436', '7a604c', '9a7c64', 'bb9c80')],
    'pink': [hexc(x) for x in ('8a3a4a', 'c4607a', 'f08ea4', 'ffc4d0')],
    'claw': [hexc(x) for x in ('8a7c6a', 'c8baa0', 'efe2cc', 'fffaf0')],
    'eye': [hexc(x) for x in ('0a0708', '0a0708', '1a1216', 'ffffff')],
    'red': [hexc(x) for x in ('3a1410', '6a2418', '9a3a24', 'c45a3a', 'e07a54')],
    'white': [hexc(x) for x in ('c8c0c0', 'e0d8d8', 'f4f0f0', 'ffffff', 'ffffff')],
}
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

PITCH = math.radians(40)        # 내려다보는 각도
CW, CH = 44, 36                 # 한 프레임 크기
OX, OY = CW // 2, CH - 7        # 발밑(바닥 원점)이 화면 어디에 오는지
LIGHT = (-0.55, 0.35, 0.76)

# 8방향: 화면 기준 이름, 모형이 바라볼 각도(바닥 평면, 0 = 오른쪽, 90 = 화면 위쪽)
DIRS = [("동", 0), ("남동", -45), ("남", -90), ("남서", -135),
        ("서", 180), ("북서", 135), ("북", 90), ("북동", 45)]
UNIQUE = {0, -45, -90, 90, 45}  # 이 5개만 실제로 렌더, 나머지 3개는 좌우 뒤집기


def mole_parts(pose):
    """pose: 동작 매개변수 → (중심, 반지름, 재질) 목록. 모형 좌표: x=앞, y=왼쪽, z=위"""
    sx, sz, shift, bob = pose.get('sx', 1), pose.get('sz', 1), pose.get('shift', 0), pose.get('bob', 0)
    fpaw, bpaw = pose.get('fpaw', 0), pose.get('bpaw', 0)
    eye_z = pose.get('eye_z', 1.0)
    fur = pose.get('fur', 'fur')
    pink = pose.get('pink', 'pink'); claw = pose.get('claw', 'claw'); belly = pose.get('belly', 'belly')
    z0 = 6 * sz + bob
    parts = [
        ((shift, 0, z0), (9 * sx, 7.4, 6 * sz), fur),                               # 몸통
        ((shift + 0.5, 0, z0 - 2.4 * sz), (7 * sx, 5.6, 3.6 * sz), belly),          # 배
        ((shift + 7.2 * sx, 0, z0 + 0.6), (5.2, 5, 4.6 * sz), fur),                 # 머리
        ((shift + 11.8 * sx, 0, z0 - 0.2), (2.6, 2.3, 2.1), pink),                  # 코
        ((shift + 9.6 * sx, 2.7, z0 + 2.2), (0.95, 0.95, 0.95 * eye_z), 'eye'),     # 눈
        ((shift + 9.6 * sx, -2.7, z0 + 2.2), (0.95, 0.95, 0.95 * eye_z), 'eye'),
        ((shift + 6.5 + fpaw, 5.2, 1.4 + bob * 0.3), (2.8, 1.7, 1.3), claw),        # 앞발
        ((shift + 6.5 - fpaw, -5.2, 1.4 + bob * 0.3), (2.8, 1.7, 1.3), claw),
        ((shift - 5.5 - bpaw, 5.0, 1.3), (2.4, 1.7, 1.2), fur),                     # 뒷발
        ((shift - 5.5 + bpaw, -5.0, 1.3), (2.4, 1.7, 1.2), fur),
        ((shift - 9.6 * sx, 0, z0 - 1.5), (2.2, 1.1, 1.1), pink),                   # 꼬리
    ]
    return parts


def render(parts, yaw_deg, shadow_r=11.0):
    yaw = math.radians(yaw_deg)
    cy, sy = math.cos(yaw), math.sin(yaw)
    cp, sp = math.cos(PITCH), math.sin(PITCH)
    v = (0.0, cp, -sp)                 # 카메라가 보는 방향 (화면 안쪽·아래)
    up = (0.0, sp, cp)                 # 화면 위쪽
    L = LIGHT; ln = math.sqrt(sum(a * a for a in L)); L = tuple(a / ln for a in L)
    img = Image.new('RGBA', (CW, CH), (0, 0, 0, 0))
    inside = [[False] * CW for _ in range(CH)]
    # 바닥 그림자
    for py in range(CH):
        for px in range(CW):
            u = px + 0.5 - OX; w = -(py + 0.5 - OY)
            gx, gy = u, w / sp
            if (gx / shadow_r) ** 2 + (gy / (shadow_r * 0.75)) ** 2 <= 1:
                img.putpixel((px, py), (10, 6, 8, 95))
    for py in range(CH):
        for px in range(CW):
            u = px + 0.5 - OX; w = -(py + 0.5 - OY)
            o = (u * 1 + w * up[0] - v[0] * 200, w * up[1] - v[1] * 200, w * up[2] - v[2] * 200)
            # 모형 좌표로 (yaw만큼 반대로 회전)
            om = (o[0] * cy + o[1] * sy, -o[0] * sy + o[1] * cy, o[2])
            dm = (v[0] * cy + v[1] * sy, -v[0] * sy + v[1] * cy, v[2])
            best = None
            for (c, r, mat) in parts:
                oo = [(om[i] - c[i]) / r[i] for i in range(3)]
                dd = [dm[i] / r[i] for i in range(3)]
                a = sum(x * x for x in dd); b = 2 * sum(oo[i] * dd[i] for i in range(3)); cc = sum(x * x for x in oo) - 1
                disc = b * b - 4 * a * cc
                if disc < 0:
                    continue
                t = (-b - math.sqrt(disc)) / (2 * a)
                if t <= 0:
                    continue
                if best is None or t < best[0]:
                    p = [om[i] + dm[i] * t for i in range(3)]
                    n = [(p[i] - c[i]) / (r[i] * r[i]) for i in range(3)]
                    best = (t, n, mat)
            if best is None:
                continue
            inside[py][px] = True
            _, n, mat = best
            nl = math.sqrt(sum(x * x for x in n)); n = [x / nl for x in n]
            nw = (n[0] * cy - n[1] * sy, n[0] * sy + n[1] * cy, n[2])   # 다시 세상 좌표로
            lam = max(0.0, sum(nw[i] * L[i] for i in range(3))) * 0.85 + 0.15
            ramp = RAMPS[mat]
            vv = lam * (len(ramp) - 1) + (BAYER[py % 4][px % 4] / 16.0 - 0.5) * 0.55
            if mat == 'eye':
                vv = 3 if (nw[0] * L[0] + nw[2] * L[2]) > 0.75 else 0
            img.putpixel((px, py), ramp[max(0, min(len(ramp) - 1, int(round(vv))))])
    # 외곽선
    out = img.copy()
    for py in range(CH):
        for px in range(CW):
            if inside[py][px]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                x, y = px + dx, py + dy
                if 0 <= x < CW and 0 <= y < CH and inside[y][x]:
                    out.putpixel((px, py), K); break
    return out


# ───────── 동작(애니메이션) 정의 ─────────
def anims():
    A = []
    A += [("대기", {'bob': 0}), ("대기", {'bob': 0.6, 'sz': 1.04})]
    A += [("걷기", {'bob': 0.0, 'fpaw': 2.0, 'bpaw': -1.5}),
          ("걷기", {'bob': 1.0, 'fpaw': 0.0, 'bpaw': 0.0}),
          ("걷기", {'bob': 0.0, 'fpaw': -2.0, 'bpaw': 1.5}),
          ("걷기", {'bob': 1.0, 'fpaw': 0.0, 'bpaw': 0.0})]
    A += [("공격 준비", {'sx': 1.08, 'sz': 0.88, 'shift': -1.5, 'fur': 'red'}),
          ("공격 준비", {'sx': 1.14, 'sz': 0.8, 'shift': -2.5, 'fur': 'red'}),
          ("돌진", {'sx': 1.22, 'sz': 0.9, 'shift': 4.0, 'fpaw': 2.5, 'bob': 1.5}),
          ("돌진", {'sx': 1.12, 'sz': 0.95, 'shift': 2.5, 'fpaw': 1.0})]
    A += [("피격", {'fur': 'white', 'belly': 'white', 'pink': 'white', 'claw': 'white', 'shift': -2.0, 'sz': 0.92})]
    A += [("죽음", {'sz': 0.8, 'eye_z': 0.15}), ("죽음", {'sz': 0.6, 'sx': 1.1, 'eye_z': 0.1}),
          ("죽음", {'sz': 0.4, 'sx': 1.2, 'eye_z': 0.05})]
    return A


def main():
    A = anims()
    frames = {}   # (yaw, i) → Image
    for yaw in sorted(UNIQUE):
        for i, (_, pose) in enumerate(A):
            frames[(yaw, i)] = render(mole_parts(pose), yaw)
    # 뒤집어서 나머지 3방향
    mirror = {-135: -45, 180: 0, 135: 45}
    for yaw, src in mirror.items():
        for i in range(len(A)):
            frames[(yaw, i)] = frames[(src, i)].transpose(Image.FLIP_LEFT_RIGHT)

    # ── 시트 (게임용 원본 크기) ──
    sheet = Image.new('RGBA', (CW * len(A), CH * len(DIRS)), (0, 0, 0, 0))
    for r, (_, yaw) in enumerate(DIRS):
        for i in range(len(A)):
            sheet.alpha_composite(frames[(yaw, i)], (i * CW, r * CH))
    sheet.save(f"{OUT}/mole_8dir_sheet_raw.png")

    # ── 보기 좋은 확대 시트 (이름표 포함) ──
    S = 3
    lw, th = 120, 54
    big = Image.new('RGBA', (lw + CW * S * len(A) + 20, th + CH * S * len(DIRS) + 20), hexc('3a2e2a'))
    dr = ImageDraw.Draw(big)
    f = ImageFont.truetype(FONT, 22)
    groups = []
    for i, (name, _) in enumerate(A):
        if not groups or groups[-1][0] != name:
            groups.append([name, i, i])
        else:
            groups[-1][2] = i
    for name, a, b in groups:
        x0 = lw + a * CW * S; x1 = lw + (b + 1) * CW * S
        dr.rectangle([x0 + 2, 8, x1 - 2, th - 8], fill=hexc('2a201c'))
        tw = dr.textlength(name, font=f)
        dr.text(((x0 + x1 - tw) / 2, 14), name, font=f, fill=hexc('f0d8b0'))
    for r, (label, yaw) in enumerate(DIRS):
        y = th + r * CH * S
        if r % 2 == 0:
            dr.rectangle([0, y, big.width, y + CH * S - 1], fill=hexc('42342f'))
        dr.text((12, y + CH * S / 2 - 24), label, font=f, fill=hexc('f0d8b0') if yaw in UNIQUE else hexc('9a8a7a'))
        dr.text((12, y + CH * S / 2 + 2), "렌더" if yaw in UNIQUE else "뒤집기", font=f, fill=hexc('c8a070') if yaw in UNIQUE else hexc('7a6a5a'))
        for i in range(len(A)):
            fr = frames[(yaw, i)].resize((CW * S, CH * S), Image.NEAREST)
            big.alpha_composite(fr, (lw + i * CW * S, y))
    big.save(f"{OUT}/mole_8dir_sheet.png")

    # ── 움직이는 미리보기: 8방향을 나침반처럼 배치 ──
    S2 = 4
    cell = (CW * S2, CH * S2)
    pos = {0: (2, 1), -45: (2, 2), -90: (1, 2), -135: (0, 2), 180: (0, 1), 135: (0, 0), 90: (1, 0), 45: (2, 0)}
    seq = [1, 2, 3, 4] * 3 + [0, 1, 0, 1] + [5, 5, 6, 6, 7, 8, 8] + [1, 2, 3, 4] * 2 + [9, 9, 0, 1] + [10, 11, 12, 12, 12, 12]
    gif = []
    f2 = ImageFont.truetype(FONT, 22)
    for k, i in enumerate(seq):
        canvas = Image.new('RGBA', (cell[0] * 3, cell[1] * 3 + 40), hexc('2e2420'))
        d2 = ImageDraw.Draw(canvas)
        for yaw, (gx, gy) in pos.items():
            canvas.alpha_composite(frames[(yaw, i)].resize(cell, Image.NEAREST), (gx * cell[0], gy * cell[1]))
        name = A[i][0]
        tw = d2.textlength(name, font=f2)
        d2.text(((canvas.width - tw) / 2, cell[1] * 1 + cell[1] / 2 - 12), name, font=f2, fill=hexc('f0d8b0'))
        d2.text((10, canvas.height - 32), "8방향 · 5방향만 렌더, 3방향은 좌우 뒤집기", font=f2, fill=hexc('9a8a7a'))
        gif.append(canvas.convert('RGB').convert('P', palette=Image.ADAPTIVE, colors=128))
    durs = [130] * len(seq)
    gif[0].save(f"{OUT}/mole_8dir_preview.gif", save_all=True, append_images=gif[1:], duration=durs, loop=0, disposal=2)
    print("frames:", len(A), "x 8 dirs =", len(A) * 8, "| unique rendered:", len(A) * len(UNIQUE))


if __name__ == "__main__":
    main()
