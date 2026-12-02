"""효과음·환경음 합성기 (무료, 저작권 걱정 없음)

Kenney 무료 효과음(assets/sfx/kenney, CC0)에 없는 소리를 직접 만들어요.
  - 휘두르는 바람 소리, 적이 부서지는 소리, 맞는 소리, 폭발, 보스 포효, 반짝임
  - 맵 환경음(바람·동굴·밤)과 보스전 북소리는 끝과 처음이 이어지게(무한 반복) 만들어요.

실행:  python3 tools/make_sfx.py   →  assets/sfx/synth/*.wav
"""
import os
import wave

import numpy as np
from scipy.signal import butter, lfilter

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx", "synth")
rng = np.random.default_rng(7)   # 매번 같은 소리가 나오게 씨앗 고정


def t_(sec):
    return np.arange(int(SR * sec)) / SR


def noise(sec):
    return rng.uniform(-1, 1, int(SR * sec))


def lp(x, hz, order=2):
    b, a = butter(order, hz / (SR / 2), "low")
    return lfilter(b, a, x)


def hp(x, hz, order=2):
    b, a = butter(order, hz / (SR / 2), "high")
    return lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), hi / (SR / 2)], "band")
    return lfilter(b, a, x)


def env(n, attack, release_curve=3.0):
    """빨리 올라갔다가 천천히 사라지는 모양"""
    e = np.ones(n)
    a = max(1, int(SR * attack))
    e[:a] = np.linspace(0, 1, a)
    rest = n - a
    e[a:] = np.linspace(1, 0, rest) ** release_curve
    return e


def save(name, x, peak=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * peak
    data = (x * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)


def sweep_filter(x, f0, f1):
    """잘게 나눠서 저역 통과 주파수를 f0 → f1로 옮겨요 (휙 하는 느낌)"""
    out = np.zeros_like(x)
    chunks = 24
    size = len(x) // chunks + 1
    for i in range(chunks):
        s, e = i * size, min((i + 1) * size, len(x))
        if s >= e:
            break
        f = f0 + (f1 - f0) * (i / (chunks - 1))
        out[s:e] = bp(x[max(0, s - 400):e], f * 0.5, f)[-(e - s):]
    return out


def whoosh(sec, f0, f1):
    n = noise(sec)
    x = sweep_filter(n, f0, f1)
    e = np.sin(np.linspace(0, np.pi, len(x))) ** 1.6
    return x * e


def crunch(sec=0.32, pitch=1.0):
    """고철이 부서지는 소리: 낮은 쿵 + 거친 잡음 + 금속 조각"""
    t = t_(sec)
    thump = np.sin(2 * np.pi * (90 * pitch) * t * (1 - t * 1.2)) * env(len(t), 0.003, 4)
    grit = bp(noise(sec), 300 * pitch, 2400 * pitch) * env(len(t), 0.001, 2.5)
    # 조각이 흩어지는 짤그랑 몇 번
    clinks = np.zeros(len(t))
    for k in range(4):
        st = int(SR * (0.04 + 0.05 * k + rng.uniform(0, 0.02)))
        ln = int(SR * 0.06)
        f = rng.uniform(1800, 3200) * pitch
        tt = np.arange(ln) / SR
        piece = np.sin(2 * np.pi * f * tt) * np.exp(-tt * 70)
        clinks[st:st + ln] += piece[: max(0, min(ln, len(t) - st))] * 0.35
    x = thump * 1.0 + grit * 0.8 + clinks
    return np.tanh(x * 1.8)


def thud(sec=0.22):
    """주인공이 맞을 때: 둔탁한 쿵"""
    t = t_(sec)
    f = 110 * np.exp(-t * 9) + 45
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.002, 2.5)
    hit = lp(noise(sec), 900) * env(len(t), 0.001, 6)
    return np.tanh((body + hit * 0.7) * 2.0)


def boom(sec=0.9):
    t = t_(sec)
    f = 70 * np.exp(-t * 4) + 32
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.004, 2.2)
    rumble = lp(noise(sec), 500) * env(len(t), 0.002, 1.8)
    return np.tanh((body * 1.2 + rumble) * 2.2)


def roar(sec=1.4):
    """보스가 깨어날 때: 낮고 거친 울림"""
    t = t_(sec)
    vib = 1 + 0.04 * np.sin(2 * np.pi * 7 * t)
    f = (62 + 18 * np.sin(np.pi * t / sec)) * vib
    phase = np.cumsum(f) / SR
    saw = 2 * (phase % 1) - 1
    x = lp(saw, 700) + bp(noise(sec), 150, 900) * 0.6
    e = np.minimum(t / 0.15, 1) * np.linspace(1, 0, len(t)) ** 1.3
    return np.tanh(x * e * 2.5)


def chime(notes, sec=1.2, decay=4.0):
    """반짝임: 등불로 숨은 것을 찾았을 때 / 새 기억"""
    t = t_(sec)
    x = np.zeros(len(t))
    for i, f in enumerate(notes):
        st = int(SR * 0.09 * i)
        tt = t[: len(t) - st]
        tone = (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * f * 2.01 * tt)) * np.exp(-tt * decay)
        x[st:] += tone
    return x


def spin(sec=0.55):
    """회전 베기: 휙휙휙"""
    t = t_(sec)
    x = whoosh(sec, 500, 2600)
    am = 0.55 + 0.45 * np.sin(2 * np.pi * 9 * t)
    return x * am


def loop_crossfade(x, fade_sec=1.0):
    """끝부분을 처음에 겹쳐서, 반복해도 이음매가 안 들리게"""
    f = int(SR * fade_sec)
    body = x[:-f].copy()
    tail = x[-f:]
    ramp = np.linspace(0, 1, f)
    body[:f] = body[:f] * ramp + tail * (1 - ramp)
    return body


def wind(sec=10.0):
    n = noise(sec + 1.0)
    t = np.arange(len(n)) / SR
    gust = 0.55 + 0.45 * np.sin(2 * np.pi * 0.11 * t) * np.sin(2 * np.pi * 0.047 * t + 1.0)
    x = lp(n, 420) * gust + bp(n, 600, 1400) * 0.08 * gust ** 2
    return loop_crossfade(x)


def cave(sec=12.0):
    """동굴: 낮은 웅웅거림 + 이따금 물방울"""
    total = sec + 1.0
    t = t_(total)
    drone = (np.sin(2 * np.pi * 55 * t) * 0.5 + np.sin(2 * np.pi * 82.5 * t) * 0.25) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.08 * t))
    air = lp(noise(total), 260) * 0.8
    drips = np.zeros(len(t))
    for _ in range(7):
        st = int(rng.uniform(0.2, sec - 0.5) * SR)
        ln = int(SR * 0.12)
        tt = np.arange(ln) / SR
        f = rng.uniform(1100, 1900)
        d = np.sin(2 * np.pi * (f + 900 * tt * 8) * tt) * np.exp(-tt * 45)
        drips[st:st + ln] += d * rng.uniform(0.25, 0.5)
    x = drone * 0.35 + air + drips
    return loop_crossfade(x)


def night(sec=10.0):
    """밤 마을: 아주 약한 바람 + 풀벌레"""
    total = sec + 1.0
    t = t_(total)
    base = lp(noise(total), 300) * 0.6
    cricket = np.zeros(len(t))
    for k in range(int(sec * 1.2)):
        st = int(rng.uniform(0, sec) * SR)
        ln = int(SR * 0.18)
        tt = np.arange(ln) / SR
        chirp = np.sin(2 * np.pi * 4300 * tt) * (np.sin(2 * np.pi * 40 * tt) > 0) * np.exp(-tt * 10)
        cricket[st:st + ln] += chirp * 0.06
    return loop_crossfade(base + cricket)


def boss_drums(bpm=96, bars=2):
    """보스전: 둥 · 둥둥 · 둥 + 낮은 웅웅거림 (정확히 마디 길이라 이음매 없음)"""
    beat = 60.0 / bpm
    sec = beat * 4 * bars
    t = t_(sec)
    x = np.zeros(len(t))

    def kick(at, amp=1.0, low=48):
        st = int(at * SR)
        ln = int(SR * 0.45)
        tt = np.arange(ln) / SR
        f = 120 * np.exp(-tt * 18) + low
        k = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 7)
        e = min(ln, len(x) - st)
        x[st:st + e] += k[:e] * amp

    def tom(at, amp=0.5):
        st = int(at * SR)
        ln = int(SR * 0.25)
        tt = np.arange(ln) / SR
        k = np.sin(2 * np.pi * (140 * np.exp(-tt * 6) + 80) * tt) * np.exp(-tt * 14)
        k += lp(rng.uniform(-1, 1, ln), 1800) * np.exp(-tt * 30) * 0.4
        e = min(ln, len(x) - st)
        x[st:st + e] += k[:e] * amp

    for b in range(bars):
        o = b * beat * 4
        kick(o)
        kick(o + beat * 1.5, 0.7)
        kick(o + beat * 2)
        tom(o + beat * 3, 0.45)
        tom(o + beat * 3.5, 0.55 if b == bars - 1 else 0.35)
    drone = np.sin(2 * np.pi * 41.2 * t) * 0.18 + lp(saw_wave(82.4, t), 300) * 0.08
    return np.tanh((x + drone) * 1.4)


def saw_wave(f, t):
    return 2 * ((f * t) % 1) - 1


def main():
    os.makedirs(OUT, exist_ok=True)
    save("whoosh1", whoosh(0.16, 700, 2400))
    save("whoosh2", whoosh(0.17, 800, 2800))
    save("whoosh_big", whoosh(0.28, 400, 2200))
    save("crunch1", crunch(0.32, 1.0))
    save("crunch2", crunch(0.34, 0.85))
    save("crunch_big", crunch(0.6, 0.6))
    save("thud", thud())
    save("boom", boom())
    save("roar", roar())
    save("spin", spin())
    save("reveal", chime([880, 1318.5, 1760], 1.3, 3.5), 0.6)
    save("memory", chime([659.3, 987.8], 1.0, 4.5), 0.55)
    save("upgrade", chime([523.3, 659.3, 784, 1046.5], 1.4, 3.0), 0.6)
    save("amb_wind", wind(), 0.5)
    save("amb_cave", cave(), 0.5)
    save("amb_night", night(), 0.45)
    save("boss_loop", boss_drums(), 0.8)
    print("ok:", sorted(os.listdir(OUT)))


if __name__ == "__main__":
    main()
