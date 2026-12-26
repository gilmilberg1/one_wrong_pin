"""Every sound and the music of board 13, synthesised here from nothing. No samples and
no outside source, so nobody else has rights in them. See audio/README.md.

python3 tools/audio/make.py          writes audio/*.ogg and prints what was measured
python3 tools/audio/make.py burp     only that one
"""
import os
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../audio")
rng = np.random.default_rng(13)


def T(d):
    return np.arange(int(d * SR)) / SR


def flt(x, f, kind="low", o=2):
    return sosfilt(butter(o, np.array(f) / (SR / 2), kind, output="sos"), x)


def noise(d):
    return rng.normal(size=int(d * SR))


def env(t, a, r, hold=0.0):
    """Quick rise in a seconds, stay, fall with time constant r."""
    return np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(t - a - hold, 0) / r)


def edges(x, a=0.004, r=0.02):
    n, m = int(a * SR), int(r * SR)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    return x


def curve(d, points):
    t = T(d)
    return np.interp(t, [p[0] * d for p in points], [p[1] for p in points])


def sine(f):
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def saw(f):
    p = (np.cumsum(f) / SR) % 1
    dt = np.maximum(f / SR, 1e-6)
    y = 2 * p - 1
    a = p < dt
    y[a] -= 2 * (p[a] / dt[a]) - (p[a] / dt[a]) ** 2 - 1
    b = p > 1 - dt
    z = (p[b] - 1) / dt[b]
    y[b] -= z * z + 2 * z + 1
    return y


def mix(d, *parts):
    """parts are (start, gain, sound)."""
    out = np.zeros(int(d * SR))
    for at, g, s in parts:
        i = int(at * SR)
        s = s[:max(0, len(out) - i)]
        out[i:i + len(s)] += g * s
    return out


def room(x, wet=0.18, size=0.7, tone=(250, 5200)):
    """A stone chamber around it."""
    ir = noise(size) * np.exp(-T(size) * 6.0 / size)
    ir = flt(ir, tone, "band")
    ir /= np.sqrt((ir ** 2).sum())
    x = np.concatenate([x, np.zeros(int(size * 0.8 * SR))])
    return x + wet * fftconvolve(x, ir)[:len(x)]


# --- Voices -------------------------------------------------------------------
# A buzz like that of vocal cords through the resonances of a mouth. No words, only
# the noises that a cartoon makes.

VOWELS = {
    "a": (760, 1180, 2500), "e": (520, 1800, 2500), "i": (300, 2250, 3000), "o": (520, 860, 2400), "u": (320, 760, 2250),
    "m": (240, 1050, 2150), "w": (300, 610, 2150), "ae": (680, 1600, 2450),
}


def mouth(src, vowel, size):
    y = np.zeros(len(src))
    for f, w, g in zip(VOWELS[vowel], (90, 120, 170), (1.0, 0.62, 0.30)):
        f = f * size
        y += g * flt(src, [f - w * size, f + w * size], "band", 1)
    return y * (0.35 if vowel == "m" else 1.0)


def voice(d, pitch, vowels, loud=None, size=1.0, breath=0.05, rough=0.0, wobble=(5.5, 0.012)):
    """pitch and loud are curves of (share of the time, value), vowels (share, vowel)."""
    t = T(d)
    f = curve(d, pitch) * (1 + wobble[1] * np.sin(2 * np.pi * wobble[0] * t + 0.7))
    f *= 1 + 0.008 * flt(noise(d), 30) * 12
    src = saw(f)
    src = flt(src, 1500 if f.mean() < 200 else 2600, o=1) + 0.25 * src
    if rough:
        src *= 1 - rough * (0.5 + 0.5 * np.sign(sine(f / 2)))
        src *= 1 - 0.5 * rough * (0.5 + 0.5 * np.sin(2 * np.pi * 31 * t))
    src += breath * noise(d) * 2.2
    out = np.zeros(len(t))
    places = [v[0] * d for v in vowels]
    for i, (_, v) in enumerate(vowels):
        w = np.interp(t, places, [1.0 if k == i else 0.0 for k in range(len(vowels))]) if len(vowels) > 1 else 1.0
        out += w * mouth(src, v, size)
    if loud:
        out *= curve(d, loud)
    return edges(np.tanh(out * 1.6), 0.012, 0.03)


HE = 1.12  # the miner: a small mouth
CROC = 0.72  # the crocodile: a long one


# --- Things -------------------------------------------------------------------

def metal(f0, d, parts, bright=1.0):
    t = T(d)
    return sum(a * np.sin(2 * np.pi * f0 * r * t + r) * np.exp(-t * k * (1 + 0.2 * r) / bright) for r, a, k in parts)


RING = ((1, 1, 5), (2.76, 0.6, 7), (5.4, 0.42, 10), (8.93, 0.26, 16), (13.3, 0.15, 24))


def thump(f0=130, f1=45, d=0.35, k=11):
    t = T(d)
    return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * 34)) / SR) * np.exp(-t * k)


def click(d=0.03, band=(1500, 7000)):
    return flt(noise(d), band, "band") * np.exp(-T(d) * 160)


def bubble(f=300, d=0.09, up=2.2):
    t = T(d)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + (up - 1) * (t / d) ** 2)) / SR) * np.sin(np.pi * np.minimum(t / d, 1)) ** 0.7


def bubbles(d, n, low=180, high=620, seed=1):
    r = np.random.default_rng(seed)
    out = np.zeros(int((d + 0.2) * SR))
    for _ in range(n):
        s = bubble(r.uniform(low, high), r.uniform(0.04, 0.13), r.uniform(1.4, 2.8)) * r.uniform(0.3, 1.0)
        i = int(r.uniform(0, d) * SR)
        out[i:i + len(s)] += s[:len(out) - i]
    return out


def pour(d, dark=1.0, shape=None):
    n = noise(d)
    x = 1.2 * flt(n, [180 * dark, 900 * dark], "band") + 0.7 * flt(n, [1200 * dark, 4200 * dark], "band") + 0.25 * flt(n, 5200 * dark, "high")
    slow = 1 + 0.35 * flt(noise(d), 9) * 18
    return x * slow * curve(d, shape or [(0, 0), (0.12, 1), (0.7, 0.8), (1, 0)])


def whoosh(d, low=400, high=3800, up=True):
    k = np.linspace(0, 1, int(d * SR))
    k = k if up else 1 - k
    n = noise(d)
    return (flt(n, [low, low * 3], "band") * (1 - k) + flt(n, [high * 0.4, high * 1.8], "band") * k) * (k ** 2 if up else k ** 1.4 + 0.02)


def boing(f=170, d=0.5):
    t = T(d)
    f_ = f * (1 + 0.9 * np.exp(-t * 9)) * (1 + 0.16 * np.sin(2 * np.pi * 13 * t) * np.exp(-t * 4))
    return (sine(f_) + 0.45 * sine(2.01 * f_) + 0.25 * sine(3.98 * f_)) * np.exp(-t * 7)


def squeal(d, f0, f1, stick=70):
    """Skin on glass: it holds and slips many times a second."""
    t = T(d)
    f = np.interp(t, [0, d * 0.6, d], [f0, f1, f1 * 0.9]) * (1 + 0.03 * np.sin(2 * np.pi * 23 * t))
    s = saw(f) * (0.55 + 0.45 * np.abs(np.sin(np.pi * stick * t)))
    return flt(s, [f0 * 0.8, 5200], "band") * np.sin(np.pi * np.minimum(1, t / d)) ** 0.5


def bell(f, d=0.9):
    return metal(f, d, ((1, 1, 5), (2.0, 0.5, 8), (3.01, 0.35, 12), (5.4, 0.2, 20)))


def horn(f, d, shut=1.0, shake=0.012):
    """A trombone with a plunger: wah."""
    t = T(d)
    f_ = f * (1 + shake * np.sin(2 * np.pi * 6 * t) * np.minimum(1, t * 4))
    s = saw(f_)
    open_ = np.sin(np.pi * np.minimum(1, t / d)) ** 0.8
    return edges((flt(s, 520) * (1 - open_ * shut) + flt(s, 2100) * open_ * shut) * 0.9, 0.02, 0.06)


def coin_rain(d=1.2, n=16, seed=3):
    r = np.random.default_rng(seed)
    out = np.zeros(int((d + 0.5) * SR))
    for k in range(n):
        s = metal(r.choice([2093, 2349, 2794, 3136, 3520]) * r.uniform(0.99, 1.01), 0.4, ((1, 1, 14), (2.4, 0.5, 20), (4.1, 0.3, 30))) * r.uniform(0.4, 1.0)
        i = int((d * (k / n) ** 1.2 + r.uniform(0, 0.03)) * SR)
        out[i:i + len(s)] += s[:len(out) - i]
    return out


def chord(notes, d, f=bell):
    return sum(f(440 * 2 ** ((m - 69) / 12), d) for m in notes)


def note(m):
    return 440 * 2 ** ((m - 69) / 12)


# --- The list -----------------------------------------------------------------

def sounds():
    s = {}
    # The player's own hands.
    s["ring_touch"] = mix(0.16, (0, 0.5, click()), (0, 0.5, metal(1650, 0.16, ((1, 1, 30), (2.7, 0.4, 40)))))
    s["ring_arm"] = mix(0.2, (0, 0.9, click(0.03, (900, 5000))), (0.012, 0.8, thump(260, 150, 0.1, 40)), (0.01, 0.4, metal(980, 0.2, RING)))
    scrape = flt(noise(0.24), [1400, 6500], "band") * curve(0.24, [(0, 0.2), (0.7, 1), (1, 0)]) * (0.6 + 0.4 * np.sin(2 * np.pi * 95 * T(0.24)))
    s["pin_out"] = room(mix(0.95, (0, 0.55, scrape), (0.19, 1.0, metal(620, 0.75, RING)), (0.19, 0.5, click())), 0.16)
    s["gate"] = room(mix(0.9, (0, 0.5, scrape), (0.0, 0.5, squeal(0.22, 420, 760, 60)), (0.21, 0.9, metal(410, 0.65, RING)), (0.22, 0.6, thump(150, 70, 0.2, 18))), 0.18)
    s["grip"] = edges(mix(0.42, (0, 0.6, squeal(0.40, 150, 235, 26)), (0, 0.5, flt(noise(0.40), [900, 3200], "band") * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 26 * T(0.40)))) * curve(0.40, [(0, 0.2), (0.8, 1), (1, 0)]))), 0.02, 0.05)
    s["tok"] = room(mix(0.16, (0, 1.0, thump(520, 300, 0.09, 45)), (0, 0.8, click(0.02, (600, 3500)))), 0.25, 0.5)
    s["step"] = mix(0.1, (0, 1.0, thump(150, 80, 0.08, 45)), (0, 0.7, click(0.02, (400, 2600))))
    s["blow"] = edges(flt(noise(0.34), [350, 1900], "band") * curve(0.34, [(0, 0), (0.25, 1), (0.7, 0.8), (1, 0)]), 0.02, 0.05)
    s["pfft"] = edges(flt(noise(0.4), [1800, 7000], "band") * np.exp(-T(0.4) * 9), 0.004, 0.05)
    s["ptoo"] = mix(0.35, (0, 1.0, bubble(300, 0.05, 3.0)), (0.03, 0.9, click(0.05, (500, 3000))), (0.03, 0.6, pour(0.25, 1.1, [(0, 1), (1, 0)])))
    s["exhale"] = voice(0.95, [(0, 262), (0.2, 250), (1, 130)], [(0, "a"), (0.5, "a"), (1, "u")], [(0, 0), (0.1, 1), (0.5, 0.5), (1, 0)], HE, 0.45)
    s["tap"] = mix(0.12, (0, 0.6, click(0.02, (700, 4000))), (0, 0.7, thump(420, 240, 0.08, 50)))
    # Lava, water, stone, steam.
    d = 2.6
    s["lava_pour"] = room(mix(d + 0.3, (0, 1.0, pour(d, 0.42, [(0, 0), (0.08, 1), (0.55, 0.8), (1, 0)])), (0.25, 0.8, bubbles(2.0, 26, 60, 190, 2)), (0.55, 0.8, thump(90, 38, 0.8, 5))), 0.12)
    s["water_pour"] = room(pour(1.7), 0.14)
    s["hiss"] = room(flt(noise(1.7), [2300, 9500], "band") * curve(1.7, [(0, 0), (0.05, 1), (0.35, 0.5), (1, 0)]) + 0.35 * pour(1.7, 1.6, [(0, 0), (0.06, 1), (0.4, 0.3), (1, 0)]), 0.12)
    grit = np.random.default_rng(7)
    crackle = np.zeros(int(1.0 * SR))
    for _ in range(46):
        i = int(grit.beta(1.3, 2.2) * 0.9 * SR)
        c = click(0.02, (600, grit.uniform(2500, 7000))) * grit.uniform(0.2, 1)
        crackle[i:i + len(c)] += c[:len(crackle) - i]
    s["stone_set"] = room(mix(1.2, (0, 1.0, crackle), (0.05, 0.5, thump(100, 55, 0.4, 9))), 0.15)
    s["crack"] = room(mix(0.6, (0, 1.0, crackle[:int(0.3 * SR)] * 1.5), (0, 0.9, thump(210, 80, 0.2, 20)), (0.0, 0.6, click(0.05, (400, 3000)))), 0.2)
    s["plip"] = room(mix(0.35, (0, 1.0, bubble(620, 0.07, 2.6)), (0.0, 0.3, click(0.01)), (0.07, 0.35, bubble(1150, 0.05, 1.5))), 0.45, 1.0)
    s["bubble"] = mix(0.35, (0, 1.0, bubble(230, 0.13, 2.4)), (0.12, 0.6, bubble(380, 0.08, 2.0)))
    # The crocodile.
    s["paws"] = mix(0.7, *[(0.03 + i * 0.062, 0.6 + 0.3 * (i % 2), mix(0.08, (0, 1, thump(190, 90, 0.08, 40)), (0, 0.35, click(0.02, (1200, 5000))))) for i in range(9)])
    wood = mix(0.2, (0, 1.0, thump(330, 170, 0.12, 34)), (0, 0.9, click(0.03, (700, 3500))), (0.004, 0.5, metal(840, 0.1, ((1, 1, 45), (1.7, 0.7, 60)))))
    s["clap_shut"] = room(wood, 0.2, 0.5)
    s["clap_open"] = mix(0.25, (0, 0.8, whoosh(0.12, 300, 1500)), (0.10, 0.5, wood))
    s["chomp"] = room(mix(0.6, (0, 1.0, wood), (0, 1.0, thump(150, 42, 0.45, 9)), (0.0, 0.7, click(0.04, (300, 2500))), (0.02, 0.35, pour(0.18, 0.8))), 0.2)
    squelch = lambda f, seed: mix(0.2, (0, 0.8, flt(noise(0.14), [f, f * 4], "band") * np.sin(np.pi * np.linspace(0, 1, int(0.14 * SR))) ** 2), (0.03, 0.7, bubble(f * 0.6, 0.09, 1.8)), (0.09, 0.5, bubble(f, 0.06, 0.6)))
    s["chew"] = mix(0.24, (0, 1.0, squelch(420, 1)), (0.0, 0.5, thump(120, 70, 0.12, 26)))
    s["squish"] = squelch(300, 2)
    s["crunch"] = mix(0.2, (0, 1.0, crackle[:int(0.14 * SR)] * 2.0), (0, 0.7, thump(200, 90, 0.1, 30)))
    s["lips"] = mix(0.35, (0, 0.8, squelch(700, 3)), (0.13, 0.6, squelch(900, 4)))
    whistle_line = [(0.0, 880), (0.16, 1175), (0.17, 1047), (0.33, 1047), (0.34, 1319), (0.52, 1175), (0.54, 988), (0.78, 988), (0.80, 1175), (1, 880)]
    f = curve(0.95, whistle_line)
    gaps = 1 - 0.95 * sum(np.exp(-((T(0.95) - x * 0.95) / 0.012) ** 2) for x in (0.165, 0.335, 0.53, 0.79))
    s["whistle"] = room(edges((sine(f * (1 + 0.006 * np.sin(2 * np.pi * 6 * T(0.95)))) + 0.05 * flt(noise(0.95), [800, 2500], "band")) * gaps, 0.03, 0.06), 0.3)
    s["eye_roll"] = edges(sine(curve(0.34, [(0, 210), (0.5, 420), (1, 330)])) * 0.7 + 0.3 * squeal(0.34, 300, 520, 34), 0.02, 0.05)
    s["rumble_belly"] = voice(0.62, [(0, 46), (0.5, 62), (0.8, 95), (1, 130)], [(0, "u"), (1, "o")], [(0, 0.3), (0.6, 0.8), (1, 1)], CROC, 0.04, 0.6) + 0.5 * mix(0.62, (0, 1, bubbles(0.5, 16, 70, 190, 5)))[:int(0.62 * SR)]
    burp = voice(1.05, [(0, 92), (0.12, 118), (0.4, 84), (0.75, 74), (1, 48)], [(0, "o"), (0.2, "ae"), (0.6, "a"), (0.85, "o"), (1, "u")], [(0, 0.6), (0.06, 1), (0.6, 0.95), (0.85, 0.6), (1, 0)], CROC, 0.12, 0.92, (9, 0.05))
    s["burp"] = room(np.tanh(1.8 * mix(1.15, (0, 1.0, burp), (0, 0.9, thump(120, 40, 0.4, 8)), (0.0, 0.25, pour(1.0, 0.5)))), 0.32, 1.1)
    s["mmm"] = voice(0.75, [(0, 88), (0.3, 112), (0.6, 104), (1, 74)], [(0, "m"), (0.5, "m"), (0.75, "m"), (1, "m")], [(0, 0), (0.15, 1), (0.8, 0.9), (1, 0)], CROC, 0.02, 0.15)
    s["proud"] = voice(0.62, [(0, 74), (0.35, 98), (0.5, 82), (0.75, 124), (1, 116)], [(0, "m"), (0.45, "m"), (0.55, "u"), (1, "m")], [(0, 0), (0.12, 1), (0.42, 0.2), (0.55, 1), (1, 0)], CROC, 0.02, 0.2)
    s["sigh"] = voice(0.8, [(0, 96), (0.2, 90), (1, 54)], [(0, "a"), (1, "u")], [(0, 0), (0.1, 0.9), (0.5, 0.5), (1, 0)], CROC, 0.35, 0.3) + 0.4 * edges(flt(noise(0.8), [300, 1400], "band") * curve(0.8, [(0, 0), (0.2, 1), (1, 0)]))
    s["croc_yelp"] = voice(0.42, [(0, 170), (0.3, 420), (1, 210)], [(0, "a"), (0.5, "i"), (1, "a")], [(0, 0.6), (0.2, 1), (1, 0)], 0.85, 0.08, 0.35)
    s["croc_laugh"] = mix(1.35, *[(i * 0.26, 1.0 - i * 0.08, voice(0.19, [(0, 98 - i * 3), (1, 66)], [(0, "a"), (1, "u")], [(0, 0.2), (0.25, 1), (1, 0)], CROC, 0.12, 0.5)) for i in range(5)])
    # The miner.
    s["hm"] = voice(0.34, [(0, 170), (0.4, 165), (1, 275)], [(0, "m"), (0.7, "m"), (1, "m")], [(0, 0), (0.2, 1), (0.8, 1), (1, 0)], HE)
    s["ooh"] = voice(0.55, [(0, 210), (0.4, 330), (1, 235)], [(0, "u"), (0.5, "o"), (1, "u")], [(0, 0), (0.2, 1), (0.7, 0.9), (1, 0)], HE)
    s["uh_oh"] = mix(0.72, (0, 1.0, voice(0.17, [(0, 250), (1, 235)], [(0, "a")], [(0, 0.8), (0.6, 1), (1, 0)], HE)), (0.27, 1.0, voice(0.40, [(0, 196), (1, 165)], [(0, "o"), (1, "u")], [(0, 0.5), (0.2, 1), (1, 0)], HE)))
    s["hum"] = mix(1.9, *[(at, 0.9, voice(d_, [(0, note(m)), (1, note(m))], [(0, "m")], [(0, 0), (0.12, 1), (0.8, 0.8), (1, 0)], HE, 0.03, 0.0, (5, 0.02))) for at, d_, m in ((0, 0.26, 55), (0.28, 0.26, 57), (0.56, 0.26, 59), (0.84, 0.5, 62), (1.36, 0.22, 59), (1.6, 0.3, 55))])
    s["yell"] = room(voice(0.72, [(0, 300), (0.25, 560), (0.7, 500), (1, 360)], [(0, "a"), (0.4, "ae"), (1, "a")], [(0, 0.5), (0.1, 1), (0.8, 0.9), (1, 0)], HE, 0.12, 0.25, (11, 0.05)), 0.2)
    s["scream"] = room(voice(1.55, [(0, 330), (0.08, 620), (0.3, 700), (0.6, 640), (0.85, 760), (1, 800)], [(0, "a"), (0.3, "ae"), (0.7, "a"), (1, "ae")], [(0, 0.6), (0.05, 1), (0.95, 1), (1, 0)], HE, 0.16, 0.3, (12, 0.06)), 0.2)
    t = T(1.7)
    s["yell_round"] = room(voice(1.7, [(0, 520), (0.25, 480), (0.5, 560), (0.7, 470), (0.85, 600), (1, 900)], [(0, "a"), (0.2, "o"), (0.35, "a"), (0.5, "o"), (0.65, "a"), (0.8, "o"), (1, "u")], [(0, 1), (0.6, 0.8), (0.9, 0.5), (1, 0)], HE, 0.12, 0.2, (4.2, 0.10)) * (0.55 + 0.45 * np.sin(2 * np.pi * (1.4 * t + 0.9 * t * t))), 0.25)
    s["hello"] = mix(0.62, (0, 0.9, voice(0.2, [(0, 215), (1, 250)], [(0, "e"), (1, "ae")], [(0, 0.3), (0.3, 1), (1, 0.2)], HE, 0.12)), (0.19, 1.0, voice(0.36, [(0, 300), (0.4, 340), (1, 230)], [(0, "o"), (1, "u")], [(0, 0.3), (0.2, 1), (1, 0)], HE, 0.08)))
    s["strain"] = voice(0.42, [(0, 180), (0.7, 265), (1, 300)], [(0, "m"), (0.4, "i"), (1, "i")], [(0, 0.3), (0.5, 1), (1, 0.4)], HE, 0.1, 0.55, (23, 0.05))
    s["gulp"] = mix(0.34, (0, 0.9, bubble(330, 0.09, 0.5)), (0.10, 1.0, bubble(150, 0.13, 1.9)), (0.09, 0.4, thump(130, 80, 0.12, 26)))
    s["sniff"] = edges(flt(noise(0.14), [1500, 5200], "band") * curve(0.14, [(0, 0.1), (0.7, 1), (1, 0)]) + 0.4 * flt(noise(0.14), [500, 900], "band"), 0.01, 0.02)
    s["breath"] = edges(flt(noise(0.6), [500, 2600], "band") * curve(0.6, [(0, 0), (0.25, 1), (1, 0)]), 0.02, 0.1)
    s["blink"] = mix(0.12, (0, 0.8, bubble(900, 0.035, 1.6)), (0.05, 0.7, bubble(1200, 0.03, 0.7)))
    # Slapstick.
    s["hop"] = mix(0.3, (0, 1.0, edges(sine(curve(0.22, [(0, 240), (1, 620)])) * np.exp(-T(0.22) * 6))))
    s["whoosh_up"] = edges(whoosh(0.5) * 0.7 + 0.5 * sine(curve(0.5, [(0, 300), (1, 1250)])) * curve(0.5, [(0, 0.2), (0.6, 0.6), (1, 0)]))
    s["whoosh_near"] = np.concatenate([whoosh(0.30, 200, 3000) * 1.4, np.zeros(200)])
    s["clink"] = room(mix(0.3, (0, 0.8, metal(1900, 0.3, ((1, 1, 14), (2.7, 0.5, 20)))), (0, 0.4, click())), 0.2)
    s["lamp_click"] = mix(0.2, (0, 1.0, click(0.02, (1200, 6000))), (0.035, 0.7, click(0.02, (800, 3500))), (0.03, 0.25, metal(1400, 0.15, ((1, 1, 30),))))
    s["ding"] = room(bell(1568, 0.9), 0.2)
    s["creak"] = room(edges(squeal(0.55, 95, 210, 17) * 1.2 + 0.4 * flt(crackle[:int(0.55 * SR)], 2500), 0.02, 0.06), 0.18)
    s["land"] = mix(0.5, (0, 1.0, thump(150, 55, 0.3, 14)), (0.0, 0.8, squelch(380, 5)), (0.03, 0.4, pour(0.35, 1.2, [(0, 1), (0.3, 0.4), (1, 0)])))
    s["bonk"] = room(mix(0.6, (0, 1.0, metal(392, 0.35, ((1, 1, 13), (1.52, 0.8, 16), (2.6, 0.4, 26)))), (0, 0.9, thump(240, 90, 0.25, 16)), (0, 0.5, click(0.02, (500, 3000)))), 0.22)
    s["cork"] = room(mix(0.4, (0, 1.2, bubble(260, 0.05, 4.0)), (0.0, 0.8, thump(400, 120, 0.12, 26)), (0.03, 0.4, whoosh(0.2, 400, 2000, False))), 0.3)
    s["boing"] = boing()
    s["boing_eyes"] = boing(330, 0.38)
    s["clang"] = room(mix(0.9, (0, 1.0, metal(740, 0.85, RING, 1.3)), (0, 0.7, click(0.02)), (0, 0.4, thump(200, 90, 0.15, 22))), 0.2)
    s["ignite"] = mix(0.8, (0, 1.0, flt(noise(0.75), [300, 2400], "band") * curve(0.75, [(0, 0), (0.12, 1), (0.35, 0.35), (1, 0.05)])), (0.1, 0.5, crackle[:int(0.6 * SR)]))
    s["fuse"] = edges(flt(noise(1.3), [3000, 9000], "band") * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 27 * T(1.3)))) * curve(1.3, [(0, 1), (1, 0.4)]))
    s["rocket"] = room(np.tanh(1.5 * mix(1.3, (0, 1.0, flt(noise(1.25), [90, 1300], "band") * curve(1.25, [(0, 0.2), (0.08, 1), (0.8, 0.8), (1, 0)]) * 1.5), (0, 0.45, edges(sine(curve(1.25, [(0, 500), (0.3, 1500), (1, 2300)])) * 0.6)))), 0.15)
    s["splat"] = room(np.tanh(1.7 * mix(0.75, (0, 1.2, thump(170, 38, 0.5, 8)), (0, 1.0, click(0.05, (250, 2600))), (0.0, 0.9, flt(noise(0.3), [300, 2600], "band") * np.exp(-T(0.3) * 15)), (0.05, 0.7, squelch(260, 6)))), 0.12)
    s["squeak"] = edges(squeal(0.26, 620, 1080, 78), 0.01, 0.04)
    s["slide_down"] = edges(sine(curve(0.55, [(0, 1250), (1, 190)])) * 0.7 + 0.35 * squeal(0.55, 1000, 420, 60), 0.01, 0.08)
    s["thud_far"] = room(mix(0.7, (0, 1.0, thump(100, 42, 0.4, 9)), (0.12, 0.35, crackle[:int(0.4 * SR)]), (0.2, 0.3, metal(1500, 0.4, ((1, 1, 12), (2.7, 0.4, 18))))), 0.4, 1.0)
    s["turn"] = edges(whoosh(0.14, 500, 2500))
    s["fall"] = edges(sine(curve(0.78, [(0, 1500), (1, 420)])) * curve(0.78, [(0, 0.2), (0.4, 0.8), (1, 1)]), 0.02, 0.02)
    s["flood"] = room(mix(1.7, (0, 1.0, pour(1.6, 0.7, [(0, 0), (0.2, 1), (0.7, 0.9), (1, 0.2)])), (0, 0.8, thump(80, 36, 0.9, 4)), (0.2, 0.5, bubbles(1.2, 30, 90, 320, 8))), 0.12)
    # The handle is pulled: a roar that climbs, a gurgle that speeds up, a last gulp.
    d = 2.2
    t = T(d)
    gurgle = flt(noise(d), [200, 1500], "band") * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(4 + 11 * (t / d) ** 2) / SR)) * curve(d, [(0, 0), (0.35, 0.8), (0.85, 1.2), (1, 0)])
    s["flush"] = room(np.tanh(1.3 * mix(2.3, (0, 1.0, pour(d, 0.85, [(0, 0), (0.1, 1), (0.55, 1), (0.9, 0.35), (1, 0)])), (0, 1.3, gurgle), (1.1, 0.8, bubbles(0.95, 34, 90, 420, 9)))), 0.12)
    s["glorp"] = room(mix(0.75, (0, 1.0, bubble(120, 0.20, 0.55)), (0.15, 1.2, bubble(75, 0.26, 3.0)), (0.40, 0.8, bubble(210, 0.10, 2.4)), (0.1, 0.4, flt(noise(0.3), [200, 900], "band") * np.exp(-T(0.3) * 9))), 0.35, 0.9)
    s["surface"] = room(mix(0.9, (0, 1.0, pour(0.8, 1.0, [(0, 0.3), (0.08, 1), (0.4, 0.4), (1, 0)])), (0, 0.8, bubbles(0.35, 12, 120, 420, 11)), (0, 0.6, thump(110, 50, 0.3, 12))), 0.15)
    s["squirt"] = edges(flt(noise(0.72), [1300, 6500], "band") * curve(0.72, [(0, 0.2), (0.08, 1), (0.8, 0.7), (1, 0)]) + 0.35 * sine(curve(0.72, [(0, 700), (0.2, 980), (1, 620)])) * curve(0.72, [(0, 0), (0.1, 0.5), (1, 0)]), 0.01, 0.06)
    # The end of a try, and the album.
    s["lose"] = room(mix(1.6, *[(i * 0.24, 0.8, horn(note(m), d_)) for i, (m, d_) in enumerate(((58, 0.24), (57, 0.24), (56, 0.24), (55, 0.72)))]), 0.2)
    s["stamp"] = room(mix(0.5, (0, 1.2, thump(190, 60, 0.25, 16)), (0, 1.0, wood), (0.0, 0.4, click(0.05, (300, 1800)))), 0.15)
    s["photo"] = mix(0.3, (0, 1.0, click(0.03, (1500, 7000))), (0.06, 0.7, click(0.03, (900, 4500))), (0.0, 0.25, whoosh(0.12, 800, 4000, False)))
    s["found"] = room(mix(1.2, *[(i * 0.075, 0.6, bell(note(m), 0.8)) for i, m in enumerate((67, 71, 74, 79))]), 0.2)
    s["all_found"] = room(mix(2.2, *([(i * 0.11, 0.5, bell(note(m), 1.0)) for i, m in enumerate((62, 66, 69, 74, 78, 81))] + [(0.70, 0.35, chord((74, 78, 81, 86), 1.4)), (0.70, 0.7, horn(note(62), 0.9, 0.7)), (0.70, 0.5, horn(note(66), 0.9, 0.7))])), 0.25)
    s["coins"] = room(coin_rain(), 0.12)
    s["win"] = room(mix(2.4, *([(at, 0.55, horn(note(m), d_, 0.9, 0.006)) for at, d_, m in ((0, 0.16, 62), (0.16, 0.16, 66), (0.32, 0.16, 69), (0.48, 1.0, 74), (0.48, 1.0, 69), (0.48, 1.0, 66))] + [(0.48 + i * 0.07, 0.30, bell(note(m), 1.2)) for i, m in enumerate((74, 78, 81, 86, 90))])), 0.2)
    s["bridge_set"] = room(mix(1.0, (0, 0.8, crackle), (0.3, 0.9, thump(110, 50, 0.5, 8))), 0.18)
    s["phew"] = voice(0.5, [(0, 330), (0.3, 300), (1, 170)], [(0, "u"), (0.4, "i"), (1, "u")], [(0, 0), (0.15, 1), (1, 0)], HE, 0.5)
    # The room that comes down, see scripts/disasters/collapse.gd.
    s["ah"] = voice(0.42, [(0, 120), (1, 205)], [(0, "a")], [(0, 0), (0.3, 0.6), (1, 1)], CROC, 0.5, 0.15) + 0.5 * edges(flt(noise(0.42), [700, 2600], "band") * curve(0.42, [(0, 0), (1, 1)]), 0.02, 0.03)
    s["aah"] = voice(0.62, [(0, 150), (0.6, 250), (1, 330)], [(0, "a"), (1, "ae")], [(0, 0), (0.3, 0.6), (1, 1)], CROC, 0.6, 0.15) + 0.6 * edges(flt(noise(0.62), [700, 3200], "band") * curve(0.62, [(0, 0), (1, 1)]), 0.02, 0.03)
    burst = flt(noise(0.75), [500, 7000], "band") * curve(0.75, [(0, 0), (0.02, 1), (0.25, 0.5), (1, 0)])
    s["sneeze"] = room(mix(1.0, (0, 0.5, flt(noise(0.06), 3500, "high")), (0.05, 1.3, burst), (0.05, 1.0, voice(0.5, [(0, 380), (0.2, 300), (1, 110)], [(0, "u"), (0.3, "u"), (1, "o")], [(0, 1), (0.5, 0.8), (1, 0)], CROC, 0.4, 0.4)), (0.05, 1.0, thump(150, 45, 0.4, 9))), 0.25)
    s["ting"] = room(mix(0.9, (0, 1.0, metal(1240, 0.9, RING)), (0, 0.5, click())), 0.2)
    s["rumble"] = flt(noise(1.1), 130) * curve(1.1, [(0, 0), (0.3, 1), (0.8, 0.9), (1, 0)]) * 4 + 0.5 * mix(1.1, (0.1, 0.6, crackle), (0.5, 0.5, crackle[:int(0.5 * SR)]))
    hits = [(0.0, 1.0), (0.17, 0.7), (0.31, 0.9), (0.46, 0.6), (0.58, 1.0), (0.74, 0.7), (0.86, 1.0), (1.05, 0.8), (1.22, 0.5), (1.45, 0.4)]
    fall = [(at, g, thump(118 - 30 * g, 40, 0.5, 9)) for at, g in hits] + [(at + 0.02, 0.9 * g, crackle[int((k % 4) * 0.1 * SR):int((k % 4) * 0.1 * SR) + int(0.42 * SR)]) for k, (at, g) in enumerate(hits)]
    s["collapse"] = room(mix(2.3, *fall, (0, 0.7, flt(noise(2.0), [90, 700], "band") * curve(2.0, [(0, 0.4), (0.3, 1), (0.6, 0.8), (1, 0)]))), 0.3, 1.2)
    s["pebble"] = room(mix(0.6, (0, 1.0, click(0.04, (900, 3800))), (0.15, 0.6, click(0.04, (1100, 4200))), (0.25, 0.35, click(0.03, (1200, 4600)))), 0.35)
    s["trousers"] = mix(0.4, (0, 0.8, sine(curve(0.26, [(0, 1150), (1, 240)])) * curve(0.26, [(0, 0.4), (0.8, 1), (1, 0)])), (0.24, 0.9, flt(noise(0.09), [200, 1500], "band") * np.exp(-T(0.09) * 40)), (0.24, 0.6, thump(170, 80, 0.12, 28)))
    return s


# --- The music ----------------------------------------------------------------
# Tiptoe music for a cave: plucked bass and strings, a bassoon that thinks it is
# clever, a clarinet that answers, brushes and finger snaps. D minor, 24 bars.

BPM = 104.0


def pizz(m, d=0.5, soft=1.0):
    """A plucked string (Karplus and Strong), rounder than a guitar."""
    f = note(m)
    n = int(d * SR)
    p = SR / f
    size = int(p)
    ex = flt(rng.uniform(-1, 1, size), min(5200 * soft, SR * 0.45), o=1)
    out = np.zeros(n)
    buf = ex - ex.mean()
    last = 0.0
    frac = p - size
    keep = 0.985 if m < 50 else 0.972
    for i in range(0, n, size):
        seg = buf[:min(size, n - i)]
        out[i:i + len(seg)] = seg
        shifted = np.concatenate([[last], buf[:-1]])
        last = buf[-1]
        buf = keep * ((0.5 + 0.5 * (1 - frac)) * buf + (0.5 * frac) * 0 + (0.5 - 0.5 * (1 - frac)) * shifted + 0) if frac > 0 else keep * 0.5 * (buf + shifted)
        buf = 0.5 * buf + 0.5 * np.concatenate([[buf[-1]], buf[:-1]])
    t = T(d)[:n]
    body = np.sin(2 * np.pi * f * t) * np.exp(-t * 9) * 0.5
    return edges((out * 0.8 + body) * np.exp(-t * (5 if m < 50 else 8)), 0.002, 0.04)


def reed(m, d, kind="bassoon", bend=0.0):
    t = T(d)
    f = note(m) * (1 + 0.007 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t * 4 - 0.6, 0, 1)) * 2 ** (bend * np.exp(-t * 22) / 12)
    if kind == "bassoon":
        x = saw(f)
        x = flt(x, [380, 620], "band", 1) * 1.5 + flt(x, [1000, 1350], "band", 1) * 0.5 + flt(x, 420) * 0.5
    else:
        x = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) * a for k, a in ((1, 1), (3, 0.42), (5, 0.20), (7, 0.10), (2, 0.05), (9, 0.05)))
        x = x * 0.55
    x = x + 0.012 * flt(noise(d)[:len(t)], [900, 3500], "band")
    return edges(x * np.minimum(1, t * 34) * (0.82 + 0.18 * np.exp(-t * 7)), 0.01, 0.05)


def snap():
    t = T(0.16)
    return flt(noise(0.16), [1500, 5200], "band") * np.exp(-t * 60) + 0.6 * np.sin(2 * np.pi * 1250 * t) * np.exp(-t * 90)


def brush(d=0.10, g=1.0):
    t = T(d)
    return flt(noise(d), [3200, 9500], "band") * np.exp(-t * 32) * g


def music():
    beat = 60.0 / BPM
    bars = 24
    n = int(round(bars * 4 * beat * SR))
    left, right = np.zeros(n + 3 * SR), np.zeros(n + 3 * SR)

    def put(at, s, g, pan=0.0):
        """at in beats, off-beats lean back a little."""
        half = at * 2 % 2
        late = 0.075 if abs(half - 1) < 0.01 else 0.0
        i = int((at + late) * beat * SR)
        left[i:i + len(s)] += s * g * np.cos((pan + 1) * np.pi / 4)
        right[i:i + len(s)] += s * g * np.sin((pan + 1) * np.pi / 4)

    # Harmony: one chord a bar. Low note, and the notes on top.
    dm, gm, a7, bb, em = (38, (62, 65, 69)), (43, (62, 67, 70)), (45, (61, 64, 67)), (46, (62, 65, 70)), (40, (64, 67, 70))
    form = [dm, dm, gm, dm, bb, em, a7, dm] * 2 + [gm, gm, dm, dm, em, em, a7, a7]
    for b, (low, top) in enumerate(form):
        at = b * 4
        second = b >= 16
        nxt = form[(b + 1) % bars][0]
        steps = [low, low + 7, low + 12 if not second else low + 3, low + 7 if b % 2 == 0 else (nxt + 1 if nxt >= low else nxt - 1 + 0)]
        for k, m in enumerate(steps):
            put(at + k, pizz(m, 0.55), 0.62 if k == 0 else 0.48, -0.12)
        for k in (0.5, 1.5, 2.5, 3.5):
            if second and k in (0.5, 2.5):
                continue
            for j, m in enumerate(top):
                put(at + k, pizz(m, 0.30, 0.7), 0.15, 0.45 - 0.25 * j)
        put(at + 1, snap(), 0.17, 0.3)
        put(at + 3, snap(), 0.19, 0.3)
        for k in range(8):
            put(at + k * 0.5, brush(), 0.055 if k % 2 == 0 else 0.10, -0.4)
        if b % 4 == 3:
            put(at + 3.5, brush(0.16, 1.4), 0.12, -0.4)

    # The tune. (beat, length, note), 0.5 is a quaver.
    call = [(0, .5, 50), (.5, .5, 53), (1, .5, 57), (1.5, 1, 56), (3, .5, 57), (4, .5, 53), (4.5, .5, 50), (5, 1.4, 45),
            (8, .5, 55), (8.5, .5, 58), (9, .5, 62), (9.5, 1, 61), (11, .5, 62), (12, .5, 57), (12.5, .5, 53), (13, 1.4, 50)]
    answer = [(16, .5, 74), (16.5, .5, 72), (17, .5, 70), (17.5, .5, 69), (18, 1.4, 70), (20, .5, 67), (20.5, .5, 70), (21, .5, 69), (21.5, .5, 67), (22, 1.4, 64),
              (24, .5, 69), (24.5, .5, 68), (25, .5, 69), (25.5, .5, 73), (26, .5, 76), (26.5, 1, 73), (28, .5, 74), (28.5, .5, 69), (29, .5, 65), (29.5, 1.4, 62)]
    for at, d, m in call:
        put(at, reed(m, d * beat * 0.9, "bassoon", -0.8), 0.40, 0.12)
    for at, d, m in answer:
        put(at, reed(m, d * beat * 0.88, "clarinet", -0.6), 0.23, -0.25)
    # Second time both, a third voice sneaks along behind.
    for at, d, m in call:
        put(32 + at, reed(m, d * beat * 0.9, "bassoon", -0.8), 0.38, 0.12)
        put(32 + at, reed(m + 24, d * beat * 0.7, "clarinet", -0.4), 0.10, -0.35)
    for at, d, m in answer:
        put(32 + at, reed(m, d * beat * 0.88, "clarinet", -0.6), 0.22, -0.25)
        put(32 + at + 0.0, reed(m - 24, d * beat * 0.7, "bassoon", -0.4), 0.20, 0.25)
    # The middle: tiptoes, long holes, one that slips.
    middle = [(64, .5, 70), (64.5, .5, 69), (65, .5, 70), (67, .5, 67), (67.5, .5, 70), (68, 1, 74), (70, 1, 73), (72, .5, 69), (72.5, .5, 68), (73, .5, 69), (75, .5, 65), (75.5, .5, 69), (76, 1.6, 74),
              (80, .5, 67), (81, .5, 70), (82, .5, 67), (83, .5, 64), (84, .5, 70), (85, .5, 67), (86, .5, 64), (87, .5, 61),
              (88, .5, 57), (88.5, .5, 58), (89, .5, 59), (89.5, .5, 60), (90, .5, 61), (90.5, .5, 62), (91, .5, 63), (91.5, .5, 64), (92, 2.4, 69)]
    for at, d, m in middle:
        put(at, reed(m, d * beat * 0.85, "clarinet", -0.8), 0.22, -0.2)
    for at, d, m in [(66, .5, 43), (66.5, .5, 46), (70, .5, 38), (74, .5, 38), (74.5, .5, 41), (78, .5, 45), (78.5, 1, 44), (94.5, .5, 45), (95, .5, 49), (95.5, .5, 52)]:
        put(at, reed(m, d * beat * 0.9, "bassoon", -1.0), 0.40, 0.2)

    x = np.stack([left, right], 1)
    # What rings on after the last bar belongs to the first one, so the loop has no seam.
    x[:3 * SR] += x[n:n + 3 * SR]
    x = x[:n]
    ir = np.stack([flt(noise(1.0), [250, 4500], "band") * np.exp(-T(1.0) * 6) for _ in range(2)], 1)
    ir /= np.sqrt((ir ** 2).sum(0))
    twice = np.concatenate([x, x])
    wet = np.stack([fftconvolve(twice[:, c], ir[:, c])[n:2 * n] for c in range(2)], 1)
    x = x + 0.16 * wet
    spectrum = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    spectrum *= (1 / np.sqrt(1 + (45 / np.maximum(f, 1)) ** 4))[:, None]
    x = np.fft.irfft(spectrum, len(x), axis=0)
    x *= 0.13 / np.sqrt((x ** 2).mean())
    return np.tanh(x * 1.1) / 1.1


# --- Writing ------------------------------------------------------------------

def loudest(x):
    """Level of the loudest tenth of a second, in dB below full scale."""
    x = x if x.ndim == 1 else x.mean(1)
    n = int(0.1 * SR)
    p = np.convolve(x ** 2, np.ones(n) / n, "same") if len(x) > n else np.array([(x ** 2).mean()])
    return 10 * np.log10(p.max() + 1e-12)


def write(name, x, quality=4):
    os.makedirs(OUT, exist_ok=True)
    tmp = "/tmp/owp_%s.wav" % name
    wavfile.write(tmp, SR, (np.clip(x, -0.99, 0.99) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", str(quality), os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)


def main():
    only = sys.argv[1:]
    if not only or "music" in only:
        x = music()
        write("music", x, 3)
        print("music     %5.2f s  peak %.2f  rms %.1f dB  seam %.4f" % (len(x) / SR, np.abs(x).max(), 20 * np.log10(np.sqrt((x ** 2).mean())), np.abs(x[0] - x[-1]).max()))
    for name, x in sounds().items():
        if only and name not in only:
            continue
        x = flt(x, 38, "high")
        # All equally loud at their loudest, then limited. Sound.gd sets the balance.
        x = x * 10 ** ((-13.0 - loudest(x)) / 20)
        x = np.tanh(x * 1.05)
        quiet = np.flatnonzero(np.abs(x) > 0.0015)
        x = x[:min(len(x), quiet[-1] + int(0.02 * SR))]
        x[-200:] *= np.linspace(1, 0, 200)
        assert np.isfinite(x).all() and np.abs(x).max() > 0.05, name
        write(name, x)
        s = np.abs(np.fft.rfft(x)) ** 2
        f = np.fft.rfftfreq(len(x), 1 / SR)
        print("%-13s %5.2f s  peak %.2f  loudest %.1f dB  centre %5.0f Hz" % (name, len(x) / SR, np.abs(x).max(), loudest(x), (s * f).sum() / s.sum()))


main()
