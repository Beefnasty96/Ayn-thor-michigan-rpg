"""Voices of the animals, all made from sines and noise: game/data/wildlife_sounds.bin (16 bit, mono, deflated) and .json.

    python3 tools/wildlife/sounds.py [--look=spectrogram.png]
"""
import json
import sys
import zlib
from pathlib import Path

import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "game" / "data"
rng = np.random.default_rng(7)


def line(secs, points):
    """A curve through (share of the time, value)."""
    x, y = zip(*points)
    return np.interp(np.linspace(0, 1, int(secs * RATE)), x, y)


def bell(n, up=0.02, down=0.05):
    """Fades in and out, in seconds."""
    a, b = max(int(up * RATE), 1), max(int(down * RATE), 1)
    e = np.ones(n)
    a, b = min(a, n // 2), min(b, n // 2)
    e[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    e[n - b:] = np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return e


def tone(secs, pitch, harmonics=(1.0,), up=0.01, down=0.03, rough=0.0, buzz=0.0, buzz_hz=70.0):
    """A voice: pitch is a curve or a number; rough: how much the pitch shakes; buzz: how much the loudness does."""
    n = int(secs * RATE)
    hz = np.full(n, pitch, float) if np.isscalar(pitch) else line(secs, pitch)
    if rough:
        shake = np.convolve(rng.normal(size=n), np.ones(40) / 40, "same") * 6.3
        hz = hz * (1 + rough * shake)
    turn = 2 * np.pi * np.cumsum(hz) / RATE
    out = np.zeros(n)
    for k, loud in enumerate(harmonics, 1):
        out += loud * np.sin(turn * k + k) * (hz * k < RATE * 0.47)
    out /= max(sum(abs(h) for h in harmonics), 1e-6)
    if buzz:
        out *= 1 - buzz * 0.5 * (1 + np.sin(2 * np.pi * buzz_hz * np.arange(n) / RATE))
    return out * bell(n, up, down)


def band(secs, low, high, up=0.01, down=0.05):
    """Noise between two pitches."""
    n = int(secs * RATE)
    f = np.fft.rfft(rng.normal(size=n))
    hz = np.fft.rfftfreq(n, 1 / RATE)
    f *= np.exp(-np.maximum(low - hz, 0) / (low * 0.25 + 20)) * np.exp(-np.maximum(hz - high, 0) / (high * 0.25))
    out = np.fft.irfft(f, n)
    return out / (np.abs(out).max() + 1e-9) * bell(n, up, down)


def formant(x, peaks):
    """Lets through what is near the peaks [(Hz, width, loudness)]: the throat."""
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / RATE)
    f *= sum(g / (1 + ((hz - c) / w) ** 2) for c, w, g in peaks)
    return np.fft.irfft(f, len(x))


def row(*parts):
    """One after the other: arrays, and seconds of silence."""
    return np.concatenate([np.zeros(int(p * RATE)) if np.isscalar(p) else p for p in parts])


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


REED = [1.0, 0.8, 0.9, 0.7, 0.6, 0.5, 0.4, 0.3, 0.22, 0.16, 0.1]


def cluck(high=1.0):
    return formant(tone(0.085, [(0, 330 * high), (0.3, 560 * high), (1, 300 * high)], REED, 0.004, 0.05, 0.03), [(900, 250, 1), (1900, 350, 0.6)])


def caw():
    return formant(tone(0.34, [(0, 480), (0.2, 610), (0.7, 570), (1, 420)], REED, 0.02, 0.09, 0.10, 0.5, 88), [(1250, 350, 1), (2100, 500, 0.7)]) + 0.04 * band(0.34, 900, 3000, 0.02, 0.1)


def honk(high):
    a = tone(0.13, [(0, 270 * high), (1, 330 * high)], REED, 0.015, 0.02, 0.02)
    b = tone(0.24, [(0, 520 * high), (0.3, 560 * high), (1, 430 * high)], REED, 0.008, 0.09, 0.02)
    return formant(row(a, b), [(800, 300, 1), (1500, 350, 0.8), (2600, 500, 0.3)])


def quack(loud=1.0):
    return loud * formant(tone(0.19, [(0, 290), (0.3, 265), (1, 205)], REED, 0.006, 0.06, 0.05), [(1050, 260, 1), (2100, 380, 0.8), (3000, 500, 0.3)])


def whistle(secs, pitch, **kw):
    return tone(secs, pitch, (1.0, 0.06, 0.02), kw.get("up", 0.012), kw.get("down", 0.03), 0.0, kw.get("buzz", 0.0), kw.get("buzz_hz", 60.0))


def robin(seed):
    """Cheerily, cheer up, cheer up."""
    r = np.random.default_rng(seed)
    parts = []
    for _ in range(r.integers(4, 7)):
        a = r.uniform(2100, 2900)
        for _n in range(r.integers(2, 4)):
            b = a * r.uniform(0.75, 1.35)
            parts += [whistle(r.uniform(0.09, 0.17), [(0, a), (0.4, b), (1, b * r.uniform(0.85, 1.15))]), r.uniform(0.01, 0.04)]
            a = b
        parts += [r.uniform(0.12, 0.26)]
    return row(*parts)


def cardinal(seed):
    r = np.random.default_rng(seed)
    parts = []
    for _ in range(r.integers(3, 5)):
        parts += [whistle(0.30, [(0, 4300), (0.6, 2300), (1, 1900)]), 0.07]
    for _ in range(r.integers(5, 9)):
        parts += [whistle(0.10, [(0, 1900), (0.5, 2900), (1, 2700)]), 0.035]
    return row(*parts)


def bluebird(seed):
    r = np.random.default_rng(seed)
    parts = []
    for _ in range(3):
        a = r.uniform(1900, 2500)
        parts += [whistle(0.16, [(0, a), (0.5, a * 0.82), (1, a * 0.95)], buzz=0.35, buzz_hz=38), 0.05, whistle(0.20, [(0, a * 1.1), (1, a * 0.75)], buzz=0.3, buzz_hz=32), 0.13]
    return row(*parts)


def chickadee():
    """Chick-a-dee-dee-dee."""
    dee = mix(*[tone(0.15, f, (1.0,), 0.012, 0.03) * g for f, g in [(3300, 0.5), (3750, 1), (4200, 0.7), (4650, 0.4)]]) * 0.4
    return row(whistle(0.06, [(0, 8300), (1, 6100)]), 0.03, whistle(0.05, [(0, 7000), (1, 5200)]), 0.04, dee, 0.035, dee, 0.035, dee, 0.035, dee * 0.8)


def feebee():
    return row(whistle(0.42, [(0, 3950), (1, 3820)], up=0.04, down=0.08), 0.07, whistle(0.46, [(0, 3330), (1, 3300)], up=0.04, down=0.10))


def dove():
    """Oo-AH, oo, oo, oo."""
    o = lambda secs, p: tone(secs, p, (1.0, 0.10, 0.03), 0.09, 0.14)
    return row(o(0.32, [(0, 480), (1, 530)]) * 0.7, o(0.40, [(0, 560), (0.35, 690), (1, 500)]), 0.22, o(0.52, [(0, 500), (0.5, 510), (1, 470)]), 0.24, o(0.52, [(0, 495), (1, 465)]) * 0.9, 0.26, o(0.50, [(0, 490), (1, 460)]) * 0.8)


def redwing():
    """Conk-la-ree."""
    return row(whistle(0.09, [(0, 1500), (1, 1750)]), 0.02, whistle(0.11, [(0, 2300), (1, 1900)]), 0.02,
               mix(tone(0.75, [(0, 3500), (0.3, 3900), (1, 3700)], (1.0, 0.2), 0.05, 0.16, 0.0, 0.95, 62), 0.4 * tone(0.75, [(0, 2850), (1, 3050)], (1.0,), 0.06, 0.16, 0.0, 0.95, 62)))


def jay():
    one = formant(tone(0.27, [(0, 2500), (0.2, 3000), (1, 2350)], (1, 0.7, 0.45, 0.2), 0.012, 0.07, 0.10, 0.4, 130), [(2900, 700, 1), (5200, 900, 0.5)])
    return row(one, 0.09, one * 0.95, 0.10, one * 0.8)


def goldfinch(seed):
    """Po-ta-to-chip."""
    r = np.random.default_rng(seed)
    parts = []
    for f in [3700, 3300, 3100, 4700]:
        parts += [whistle(0.07, [(0, f * r.uniform(0.98, 1.05)), (1, f * 0.85)]), 0.035]
    return row(*parts, 0.35, *parts)


def chirp(seed):
    r = np.random.default_rng(seed)
    parts = []
    for _ in range(r.integers(2, 5)):
        f = r.uniform(2700, 3900)
        parts += [tone(r.uniform(0.05, 0.09), [(0, f), (0.4, f * 1.3), (1, f * 0.8)], (1, 0.5, 0.2), 0.006, 0.03, 0.02), r.uniform(0.12, 0.35)]
    return row(*parts)


def rooster():
    """Cock-a-doodle-doo."""
    p = [(1000, 280, 1), (1900, 400, 0.8), (3100, 600, 0.4)]
    return formant(row(tone(0.17, [(0, 480), (0.5, 620), (1, 560)], REED, 0.02, 0.04, 0.03), 0.05, tone(0.13, [(0, 660), (1, 720)], REED, 0.015, 0.03, 0.03), 0.02,
        tone(0.34, [(0, 760), (0.4, 930), (1, 860)], REED, 0.02, 0.05, 0.02), 0.03, tone(1.05, [(0, 820), (0.12, 960), (0.45, 900), (0.8, 700), (1, 430)], REED, 0.03, 0.28, 0.025)), p)


def loon():
    """The wail: two notes, the second higher."""
    return row(tone(0.65, [(0, 560), (0.25, 640), (1, 650)], (1, 0.22, 0.08), 0.15, 0.03), tone(1.15, [(0, 660), (0.12, 960), (0.75, 940), (1, 700)], (1, 0.20, 0.07), 0.02, 0.35))


def crane():
    one = lambda s: formant(tone(s, [(0, 640), (0.15, 760), (1, 700)], REED, 0.02, 0.09, 0.02, 0.85, 27), [(900, 300, 1), (1700, 400, 0.8), (2700, 500, 0.4)])
    return row(one(0.42), 0.09, one(0.34), 0.08, one(0.30))


def hawk():
    return tone(1.5, [(0, 2300), (0.08, 3150), (0.4, 2900), (1, 2000)], (1, 0.5, 0.3, 0.12), 0.03, 0.5, 0.05, 0.35, 105) + 0.06 * band(1.5, 2200, 5000, 0.05, 0.5)


def gobble():
    parts = []
    for q in range(11):
        f = 560 + 170 * np.sin(q / 10 * np.pi)
        parts.append(tone(0.062, [(0, f), (0.4, f * 1.35), (1, f * 0.7)], REED, 0.004, 0.02, 0.05) * (0.6 + 0.4 * np.sin((q + 1) / 12 * np.pi)))
    return formant(row(*parts), [(1000, 330, 1), (1800, 450, 0.6)])


def pheasant():
    p = [(1300, 350, 1), (2500, 600, 0.7)]
    return row(formant(row(tone(0.13, [(0, 900), (1, 1150)], REED, 0.006, 0.03, 0.08), 0.05, tone(0.20, [(0, 1150), (1, 820)], REED, 0.006, 0.07, 0.08)), p), 0.12, wings(7, 15.0) * 0.35)


def wings(beats, hz):
    """Beats of wings: short puffs of air."""
    parts = []
    for q in range(beats):
        long = 1 / hz
        parts.append(band(long, 180, 1500, long * 0.25, long * 0.6) * (1 - 0.6 * q / beats) * rng.uniform(0.75, 1))
    return row(*parts)


def chatter():
    """A squirrel scolds: kuk kuk kuk, quaa."""
    kuk = lambda g: g * formant(tone(0.045, [(0, 1500), (0.3, 2100), (1, 1300)], REED[:5], 0.003, 0.025, 0.12), [(2300, 700, 1), (4200, 900, 0.6)])
    parts = []
    for q in range(9):
        parts += [kuk(0.6 + 0.4 * (q % 3 == 0)), 0.055 + 0.012 * q]
    return row(*parts, formant(tone(0.42, [(0, 1700), (0.3, 1950), (1, 1300)], REED[:6], 0.02, 0.15, 0.10, 0.5, 60), [(2100, 600, 1), (3900, 900, 0.5)]) * 0.8)


def snort():
    """A deer blows."""
    return mix(band(0.34, 900, 5200, 0.012, 0.25), 0.5 * band(0.20, 250, 900, 0.01, 0.15), 0.3 * tone(0.12, [(0, 1500), (1, 1100)], (1, 0.5, 0.3), 0.01, 0.08, 0.2))


def squawk():
    p = [(1200, 350, 1), (2300, 600, 0.8)]
    return formant(row(tone(0.12, [(0, 520), (1, 760)], REED, 0.006, 0.03, 0.08), 0.03, tone(0.30, [(0, 700), (0.25, 1050), (1, 640)], REED, 0.01, 0.12, 0.10)), p)


def thud():
    n = int(0.4 * RATE)
    t = np.arange(n) / RATE
    return np.sin(2 * np.pi * (62 * t + 9 * np.exp(-t * 20) / 6.0)) * np.exp(-t * 13) + 0.35 * band(0.4, 100, 700, 0.003, 0.35) * np.exp(-t * 16)


def knife():
    parts = []
    for _ in range(5):
        parts += [band(rng.uniform(0.18, 0.32), 900, 3800, 0.06, 0.12) * rng.uniform(0.3, 0.6), rng.uniform(0.2, 0.45), band(0.10, 250, 1100, 0.01, 0.07) * 0.5, rng.uniform(0.05, 0.2)]
    return row(*parts)


def drum():
    """A woodpecker: about twenty blows in a second."""
    parts = []
    for q in range(17):
        n = int(0.052 * RATE)
        t = np.arange(n) / RATE
        parts.append((np.sin(2 * np.pi * 950 * t) + 0.6 * np.sin(2 * np.pi * 1730 * t) + 0.5 * rng.normal(size=n) * np.exp(-t * 500)) * np.exp(-t * 140) * (1 - 0.6 * (q / 17) ** 2))
    return row(*parts)


VOICES = {
    "cluck": lambda: [row(cluck(), 0.14, cluck(0.95), 0.2, cluck(1.1)), row(cluck(1.05), 0.10, cluck(), 0.09, cluck(0.9), 0.25, cluck(1.25)), row(cluck(0.9), 0.3, cluck())],
    "squawk": lambda: [squawk(), row(cluck(1.2), 0.05, squawk())],
    "crow": lambda: [rooster()],
    "peep": lambda: [row(whistle(0.08, [(0, 3300), (0.5, 4100), (1, 3500)]), 0.11, whistle(0.08, [(0, 3400), (0.5, 4200), (1, 3400)]), 0.09, whistle(0.07, [(0, 3500), (1, 3900)]))],
    "caw": lambda: [row(caw(), 0.17, caw(), 0.17, caw()), row(caw(), 0.2, caw())],
    "honk": lambda: [honk(1.0), row(honk(1.08), 0.12, honk(0.97)), honk(0.90)],
    "quack": lambda: [row(quack(), 0.07, quack(0.9), 0.07, quack(0.75), 0.07, quack(0.6)), row(quack(), 0.13, quack(0.8))],
    "mew": lambda: [row(*[formant(tone(0.30, [(0, 900), (0.25, 1350), (1, 820)], REED[:7], 0.02, 0.10, 0.02), [(1400, 400, 1), (2700, 600, 0.7)]) if q % 2 == 0 else 0.07 for q in range(6)]),
                    formant(tone(0.75, [(0, 700), (0.35, 1280), (1, 760)], REED[:7], 0.06, 0.25, 0.02), [(1400, 400, 1), (2700, 600, 0.6)])],
    "wail": lambda: [loon()],
    "bugle": lambda: [crane()],
    "croak": lambda: [formant(tone(0.42, [(0, 250), (0.4, 215), (1, 160)], REED, 0.02, 0.15, 0.12, 0.6, 42), [(700, 260, 1), (1700, 400, 0.6)])],
    "scream": lambda: [hawk()],
    "gobble": lambda: [gobble()],
    "cackle": lambda: [pheasant()],
    "robin": lambda: [robin(1), robin(2), robin(3)],
    "cardinal": lambda: [cardinal(1), cardinal(5)],
    "bluebird": lambda: [bluebird(2)],
    "chickadee": lambda: [chickadee(), feebee()],
    "dove": lambda: [dove()],
    "redwing": lambda: [redwing()],
    "jay": lambda: [jay()],
    "goldfinch": lambda: [goldfinch(1)],
    "chirp": lambda: [chirp(1), chirp(2)],
    "drum": lambda: [drum()],
    "chatter": lambda: [chatter()],
    "snort": lambda: [row(snort(), 0.25, snort() * 0.7), snort()],
    "wings": lambda: [wings(9, 9.0), wings(11, 11.0)],
    "whirr": lambda: [wings(26, 19.0)],
    "thud": lambda: [thud()],
    "cut": lambda: [knife()],
}


def main():
    raw = bytearray()
    index = {}
    drawn = []
    for name, make in VOICES.items():
        index[name] = []
        for x in make():
            x = x - x.mean()
            x = x / np.abs(x).max() * 0.86
            if name in ("snort", "wings", "whirr", "thud", "cut"):
                x = np.tanh(x * 1.4) * 0.8
            index[name].append([len(raw) // 2, len(x)])
            raw += (x * 32767).astype("<i2").tobytes()
            drawn.append((name, x))
    packed = zlib.compress(bytes(raw), 9)
    (OUT / "wildlife_sounds.bin").write_bytes(packed)
    (OUT / "wildlife_sounds.json").write_text(json.dumps({"rate": RATE, "size": len(raw), "sounds": index}, separators=(",", ":")))
    print(f"{len(drawn)} sounds, {len(raw) / 2 / RATE:.0f} s, {len(raw) / 1e6:.1f} MB, packed {len(packed) / 1e6:.1f} MB")
    look = [a.split("=", 1)[1] for a in sys.argv if a.startswith("--look=")]
    if look:
        from PIL import Image, ImageDraw
        sheet = Image.new("RGB", (1500, 170 * ((len(drawn) + 5) // 6)))
        for q, (name, x) in enumerate(drawn):
            step, size = 128, 512
            frames = np.lib.stride_tricks.sliding_window_view(np.pad(x, size), size)[::step] * np.hanning(size)
            s = np.log10(np.abs(np.fft.rfft(frames, axis=1)) + 1e-3)
            im = Image.fromarray((np.clip((s.T[::-1] + 1) / 2.6, 0, 1) * 255).astype("uint8")).resize((min(len(frames) * 1, 244), 150))
            sheet.paste(im, (q % 6 * 250, q // 6 * 170 + 16))
            ImageDraw.Draw(sheet).text((q % 6 * 250, q // 6 * 170), f"{name} {len(x) / RATE:.1f}s", fill=(255, 255, 0))
        sheet.save(look[0])


if __name__ == "__main__":
    main()
