"""Every sound in the game. Nothing here beeps: sounds are built from struck wood, stone and metal,
bubbles, leaves, breath and plucked strings, the way the real things make noise.
Run with a group name (magic, body, place, day, night, village, fight) so groups can be made side by side."""
import numpy as np, wave, os, sys, zlib
R = 32000
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "sfx")
rng = np.random.default_rng(1)
TAU = 2 * np.pi
T = lambda d: np.arange(int(d * R)) / R
Z = lambda d: np.zeros(int(d * R))


def filt(x, lo=None, hi=None, order=4):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / R)
    if hi: X = X / (1 + (f / hi) ** order)
    if lo: X = X * (1 - 1 / (1 + (f / lo) ** order))
    return np.fft.irfft(X, len(x))


def noise(d, lo=None, hi=None, order=4):
    return filt(rng.normal(size=int(d * R)), lo, hi, order)


def unit(x):
    return x / (np.abs(x).max() + 1e-9)


def drift(d, rate, lo=0., hi=1.):
    """a slow, wandering value: nothing in nature holds still"""
    n = max(4, int(d * rate) + 3)
    k = rng.random(n)
    t = np.linspace(0, n - 1.001, int(d * R))
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    return lo + (hi - lo) * (k[i] * (1 - f) + k[np.minimum(i + 1, n - 1)] * f)


def bump(d, a, p=1.):
    """rise to the peak at a, then fall away"""
    t = T(d)
    return np.where(t < a, (t / a) ** p, np.maximum(0, 1 - (t - a) / (d - a)) ** 2)


def air(d, f0, f1, q=.5, wander=.25):
    """moving air: band-passed noise whose pitch wanders"""
    x = rng.normal(size=int(d * R) + 2048)
    n, B = len(x), 2048
    out = np.zeros(n + B)
    w = np.hanning(B)
    f = np.maximum(np.fft.rfftfreq(B, 1 / R), 1)
    dr = drift(d + .1, 5, -wander, wander)
    for i in range(0, n - B, B // 4):
        c = f0 * (f1 / f0) ** (i / n) * np.exp(dr[min(i, len(dr) - 1)])
        out[i:i + B] += np.fft.irfft(np.fft.rfft(x[i:i + B] * w) * np.exp(-(np.log(f / c) / q) ** 2), B) * w
    return unit(out[:int(d * R)])


def add(o, x, at, v=1.):
    s = int(at * R)
    if s < len(o):
        k = min(len(x), len(o) - s)
        o[s:s + k] += x[:k] * v
    return o


def struck(fs, am, dec, d, soft=.0008):
    """anything solid being hit: a handful of unrelated frequencies dying at their own pace"""
    t = T(d)
    x = sum(a * np.sin(TAU * f * t + p) * np.exp(-t / k) for f, a, k, p in zip(fs, am, dec, rng.random(len(fs)) * TAU))
    return x * np.minimum(1, t / soft)


def rock(size=1., d=.12):
    n = 7
    fs = rng.uniform(260, 2300, n) / size
    x = struck(fs, rng.uniform(.3, 1, n), rng.uniform(.006, .022, n) * size, d)
    return x + noise(d, 300 / size, 2600 / size) * np.exp(-T(d) * 130 / size) * 1.6


def wood(f=300., d=.16, q=1.):
    r = np.array([1, 1.53, 2.31, 3.4, 4.7, 6.2]) * rng.uniform(.96, 1.04, 6)
    x = struck(f * r, [1, .7, .5, .32, .2, .12], np.array([.030, .024, .017, .012, .008, .006]) * q, d)
    return x + noise(d, 200, 2500) * np.exp(-T(d) * 160) * .7


def drop(f, k):
    """one bubble"""
    t = T(k * 6)
    return np.sin(TAU * f * (t + t * t * rng.uniform(1.5, 7))) * np.exp(-t / k) * np.minimum(1, t / .0012)


def bubbles(d, n, lo, hi, when=None, k=(.006, .03)):
    o = Z(d)
    for i in range(n):
        at = (when() if when else rng.random() ** 1.2) * d * .92
        f = np.exp(rng.uniform(np.log(lo), np.log(hi)))
        add(o, drop(f, rng.uniform(*k) * (900 / f) ** .4), at, rng.lognormal(-1.1, .8))
    return o


def crackle(d, n, lo=900, hi=6000, when=None):
    o = Z(d)
    for i in range(n):
        g = noise(.016, lo * rng.uniform(.6, 1.6), hi * rng.uniform(.5, 1.2)) * np.exp(-T(.016) * rng.uniform(250, 900))
        add(o, unit(g), (when() if when else rng.random()) * (d - .02), rng.lognormal(-1.6, .9))
    return o


def leaves(d, n=90, shape=None):
    o = Z(d)
    for i in range(n):
        k = rng.uniform(.008, .04)
        add(o, unit(noise(k, rng.uniform(1500, 4200), rng.uniform(5000, 11000)) * np.hanning(int(k * R))), rng.random() * (d - .05), rng.lognormal(-1.5, .6))
    return o * (shape if shape is not None else np.sin(np.pi * T(d)[:len(o)] / d) ** .8)


def blast(d, size=1.):
    """an explosion is air: the high end goes first, the low end rolls on"""
    t = T(d)
    x = np.sin(TAU * np.cumsum(30 / size + 58 * np.exp(-t * 11)) / R) * np.exp(-t * 4.2 / size) * 1.5
    for lo, hi, v, k in ((None, 110, 7.5, 1.7), (90, 420, 4.0, 3.2), (350, 1500, 1.8, 7.5), (1300, 6000, 1.0, 20)):
        x += noise(d, lo, hi) * v * np.exp(-t * k / size) * (1 + .6 * drift(d, 11, -1, 1))
    x = np.tanh(x * .8) * np.minimum(1, t / .002)
    for i in range(int(9 * size)):
        add(x, rock(rng.uniform(.6, 1.5)), .12 + rng.random() ** 1.5 * d * .7, .10 * rng.random())
    return x


def creak(d, f0, f1):
    """wood under strain: tiny slips, faster and faster"""
    o = Z(d)
    at = 0.
    while at < d - .06:
        k = at / d
        add(o, wood(rng.uniform(380, 460), .05, .5), at, .5 + .5 * rng.random())
        at += 1 / (f0 * (f1 / f0) ** k) * rng.uniform(.75, 1.3)
    return filt(o, 250, 2600)


def room(x, s=1.2, mix=.22, hi=4200, stereo=False):
    n = int(s * R * 1.3)
    t = np.arange(n) / R
    out = []
    for c in range(2 if stereo else 1):
        w = rng.normal(size=n)
        ir = filt(w, 120, 700) * np.exp(-t * 4.6 / s) * 1.7 + filt(w, 700, 2400) * np.exp(-t * 6 / s) + filt(w, 2400, hi) * np.exp(-t * 9.5 / s) * .8
        ir = np.concatenate([np.zeros(int(.018 * R) + c * 90), ir, np.zeros(90 - c * 90)])
        src = x[c] if x.ndim == 2 else x
        L = len(src) + len(ir)
        y = np.fft.irfft(np.fft.rfft(src, L) * np.fft.rfft(ir, L), L)
        d = np.zeros(L)
        d[:len(src)] = src
        out.append((d, y))
    ref = max(np.abs(q[0]).max() for q in out) + 1e-9
    wet = max(np.abs(q[1]).max() for q in out) + 1e-9
    res = [q[0] / ref * (1 - mix) + q[1] / wet * mix for q in out]
    return np.array(res) if stereo else res[0]


def save(name, x, vol=.6, fade=.03, loop=False):
    x = np.atleast_2d(x)
    x = x / (np.abs(x).max() + 1e-9) * vol
    if not loop:
        k = int(fade * R)
        x[:, -k:] *= np.linspace(1, 0, k) ** 2
        x[:, :16] *= np.linspace(0, 1, 16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((np.clip(x.T, -1, 1) * 32000).astype("<i2").tobytes())


def vary(name, n, fn, vol=.6, **k):
    """several takes of the same thing; the game never plays the same one twice running"""
    for i in range(n):
        save(name if i == 0 else f"{name}@{i}", fn(), vol, **k)


def looped(x, d):
    n = int(d * R)
    o = x[..., :n].copy()
    m = x.shape[-1] - n
    w = np.linspace(0, 1, m)
    o[..., :m] = o[..., :m] * np.sqrt(w) + x[..., n:] * np.sqrt(1 - w)
    return o


# ------------------------------------------------------------ instruments
def midi(n):
    return 440 * 2 ** ((n - 69) / 12)


def string(f, d=2., bright=.5, sus=1., pos=.21):
    """harp or guitar string, plucked with a fingertip"""
    t = T(d)
    x = np.zeros(len(t))
    for k in range(1, int(min(26, 9000 / f)) + 1):
        a = abs(np.sin(np.pi * k * pos)) / k ** (1.75 - .7 * bright)
        x += a * np.sin(TAU * f * k * np.sqrt(1 + .00009 * k * k) * t + .3 * k) * np.exp(-t * (1.1 + .45 * k ** 1.15) * (f / 220) ** .35 / sus)
    x += noise(d, 300, 2200) * np.exp(-t * 170) * .10
    return x * np.minimum(1, t / .0025)


def piano(f, v=.4, d=4.):
    t = T(d)
    x = np.zeros(len(t))
    B = .00035 * (f / 261) ** 1.4
    k0 = .95 * (f / 261) ** .55
    for k in range(1, int(min(22, 8500 / f)) + 1):
        a = k ** -(1.05 + .9 * (1 - v)) * np.exp(-k * f / (900 + 5200 * v)) * (.55 + .45 * abs(np.sin(np.pi * k * .12)) * 1.6)
        fk = f * k * np.sqrt(1 + B * k * k)
        e = .72 * np.exp(-t * k0 * (2.2 + .28 * k)) + .28 * np.exp(-t * k0 * (.55 + .10 * k))
        for dt in (-.00022, .00026):
            x += .5 * a * np.sin(TAU * fk * (1 + dt) * t + k * .7) * e
    x += filt(rng.normal(size=len(t)) * np.exp(-t * 95), 90, 850) * .55 * v
    return x * np.minimum(1, t / (.0045 - .0025 * v)) * np.minimum(1, (d - t) / .35) * v


def flute(f, d, v=.5):
    t = T(d)
    vib = 1 + .0045 * np.sin(TAU * 5.0 * t + rng.random() * 6) * np.minimum(1, t / .5)
    p = TAU * np.cumsum(f * vib * (1 - .012 * np.exp(-t * 28))) / R
    e = np.minimum(1, t / .085) ** 1.4 * np.minimum(1, (d - t) / .14) * (.92 + .08 * drift(d, 3, -1, 1))
    x = np.sin(p) + .20 * np.sin(2 * p + .4) + .085 * np.sin(3 * p) + .02 * np.sin(4 * p)
    br = filt(rng.normal(size=len(t)), f * .8, f * 2.6) * (.10 + .30 * np.exp(-t * 16))
    return (x + br) * e * v


def bows(f, d, v=.4, a=.9, hi=1700):
    """a small string section"""
    t = T(d)
    x = np.zeros(len(t))
    for q in range(4):
        vib = 1 + (.0026 * np.sin(TAU * rng.uniform(4.6, 5.8) * t + rng.random() * 6) + rng.uniform(-.0024, .0024))
        p = TAU * np.cumsum(f * vib) / R + rng.random() * 6
        for k in range(1, int(min(14, 5000 / f)) + 1):
            x += np.sin(k * p) / k ** 1.15 / (1 + (k * f / hi) ** 2)
    x += filt(rng.normal(size=len(t)), 900, 3500) * .10
    return x / 4 * np.minimum(1, t / a) ** 1.3 * np.minimum(1, (d - t) / min(1.1, d * .45)) * v


def drum(f=62, d=.9, v=1., hard=.5):
    t = T(d)
    x = np.sin(TAU * np.cumsum(f * (1 + .75 * np.exp(-t * 34))) / R) * np.exp(-t * 6.5) + .35 * np.sin(TAU * f * 1.59 * t) * np.exp(-t * 11) + .2 * np.sin(TAU * f * 2.14 * t) * np.exp(-t * 15)
    return (x + noise(d, 60, 480) * np.exp(-t * 20) * 1.6 + noise(d, 900, 4500) * np.exp(-t * 95) * hard) * v


def glottal(d, f, forms, breath=.12):
    """a throat: pulses through a mouth. f may move; forms = [(freq, width, gain)]"""
    f = f * (1 + .02 * drift(d, 30, -1, 1))
    p = np.cumsum(np.broadcast_to(f, int(d * R))) / R
    x = np.maximum(0, np.sin(TAU * p)) ** 6 - .15
    x = np.diff(x, prepend=0) * 6 + rng.normal(size=len(p)) * breath
    X = np.fft.rfft(x)
    w = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(X * sum(g / (1 + ((w - c) / b) ** 2) for c, b, g in forms), len(x))


# ------------------------------------------------------------ groups
def magic():
    def fire():
        d = .95
        return air(d, 170, 520, .8) * bump(d, .10) * 1.2 + noise(d, None, 200) * bump(d, .06) * 2.2 + crackle(d, 42, when=lambda: .06 + rng.random() ** 1.4 * .9) * .55
    vary("fire", 3, fire, .62)
    x = noise(5.0, 40, 260) * drift(5., 5, .5, 1.1) * 3 + air(5., 260, 300, .8) * drift(5., 4, .1, .5) + crackle(5., 150) * .95
    save("fire_loop", looped(x, 4.4), .5, loop=True)
    def water():
        d = 1.0
        return air(d, 1500, 480, .7) * bump(d, .09) * .75 + bubbles(d, 150, 350, 2600) * .5
    vary("water", 3, water, .55)
    def splash():
        d = .9
        return noise(d, 250, 3800) * bump(d, .012) ** 2 * .8 + air(d, 2600, 900, .8) * bump(d, .05) * .5 + bubbles(d, 80, 400, 2400, lambda: .08 + rng.random() * .8) * .5
    vary("splash", 3, splash, .55)
    def ice():
        d = .9
        o = noise(d, 1800, 7000) * np.exp(-T(d) * 30) * .5
        for i in range(17):
            f = rng.uniform(1700, 5200)
            add(o, struck(f * np.array([1, 1.71, 2.42, 3.9]), [1, .5, .35, .15], rng.uniform(.012, .055, 4), .3), rng.random() ** 1.8 * .5, rng.lognormal(-1.5, .6))
        return room(add(o, rock(.8), 0, .5), .7, .2, 7000)
    vary("ice", 3, ice, .42)
    def storm():
        d = 2.6
        o = Z(d)
        for i in range(7):
            k = rng.uniform(.02, .07)
            add(o, noise(k, 500, 9000) * np.exp(-T(k) * 70), rng.random() ** 2 * .16, rng.uniform(.4, 1.) * 1.6)
        t = T(d)
        o += noise(d, None, 170) * 6 * np.exp(-t * 1.5) * drift(d, 9, .15, 1.2) + noise(d, 140, 800) * 1.3 * np.exp(-t * 3.4) * drift(d, 14, .2, 1.2)
        return room(np.tanh(o * .8), 2., .25)
    vary("storm", 3, storm, .72)
    def earth():
        d = .8
        o = noise(d, None, 130) * np.exp(-T(d) * 9) * 6
        for i in range(12): add(o, rock(rng.uniform(.8, 2.0)), rng.random() ** 2 * .4, rng.uniform(.25, .9))
        return o
    vary("earth", 3, earth, .68)
    vary("wind", 3, lambda: air(1.1, 330, 900, .55, .5) * bump(1.1, .38, 1.4), .5)
    def nature():
        d = 1.0
        o = leaves(d, 130) * .9
        add(o, creak(.45, 22, 60), .05, .45)
        for i, n in enumerate(rng.permutation([55, 62, 67])[:2]): add(o, string(midi(n), .9, .3), .05 + i * .11, .22)
        return room(o, .8, .15)
    vary("nature", 3, nature, .45)
    def bowl(fs, d, a):
        t = T(d)
        return sum(np.sin(TAU * f * m * t + rng.random() * 6) * g * np.exp(-t * k) for f in fs for m, g, k in ((1, 1, 1.6), (1.004, .6, 1.5), (2.76, .20, 3.4), (5.4, .05, 7))) * np.minimum(1, t / a) ** 1.5
    vary("light", 2, lambda: room(bowl([349, 523], 1.8, .09) + air(1.8, 1500, 3000, .5) * bump(1.8, .3) * .35, 1.8, .4), .42)
    def shadow():
        d = 1.4
        return room((air(d, 480, 170, .45, .5) * 1.1 + noise(d, None, 110) * 1.8) * np.sin(np.pi * T(d) / d) ** 1.4, 1.6, .4, 2200)
    vary("shadow", 2, shadow, .55)
    def arcane():
        d = 1.2
        o = air(d, 700, 1500, .5) * bump(d, .16) * .38
        for i in range(5):
            f = midi(rng.choice([74, 76, 79, 81, 83, 86, 88]))
            add(o, struck(f * np.array([1, 2.756, 5.40]), [1, .35, .08], [.24, .10, .035], .9, .003), .02 + i * .055 + rng.random() * .03, .16 * rng.uniform(.5, 1))
        return room(o, 1.2, .35)
    vary("arcane", 4, arcane, .36)
    vary("poison", 3, lambda: bubbles(.9, 34, 110, 420, None, (.018, .05)) + noise(.9, 100, 700) * bump(.9, .1) * .35, .55)
    def metal():
        d = 1.1
        n = 15
        o = struck(np.sort(rng.uniform(620, 7200, n)), 1 / np.linspace(1, 3.4, n), rng.uniform(.05, .30, n), d, .001) * .5
        return room(o + noise(d, 2000, 8000) * np.exp(-T(d) * 60) * 1.1 + air(d, 2600, 4200, .3) * bump(d, .06) * .4, .8, .2, 7000)
    vary("metal", 3, metal, .42)
    vary("blood", 2, lambda: noise(.5, 90, 900) * bump(.5, .03) + bubbles(.5, 26, 160, 700) * .8, .55)
    def void():
        d = 1.6
        t = T(d)
        x = (noise(d, None, 90) * 5 + air(d, 900, 130, .4) * 1.4) * (t / d) ** 1.6
        return x * np.minimum(1, (d - t) / .12) + add(Z(d), noise(.25, None, 160) * np.exp(-T(.25) * 16) * 4, 1.32)
    save("void", void(), .68)
    def clock():
        o = Z(1.5)
        for i in range(5): add(o, wood([1050, 820][i % 2], .10, .45), i * .22, 1 - i * .13)
        return room(o, 1.1, .3)
    save("time", clock(), .42)
    save("beam", looped((air(2.2, 420, 420, .7, .4) * .9 + noise(2.2, 50, 190) * 2.2 + air(2.2, 2400, 2400, .35) * .35) * drift(2.2, 9, .75, 1.0), 1.8), .42, loop=True)
    vary("whoosh_big", 2, lambda: (air(1.7, 130, 620, .6, .4) + noise(1.7, None, 150) * 1.2) * np.sin(np.pi * T(1.7) / 1.7) ** 2, .62)
    vary("boom_s", 3, lambda: blast(1.0, .8), .66)
    vary("boom_m", 2, lambda: blast(1.9, 1.25), .8)
    save("boom_l", room(blast(3.4, 2.0), 2.4, .25, 2600), .92)
    d = 7.5; t = T(d)
    x = add(Z(d), blast(5, 2.6), 0) + noise(d, None, 85) * 7 * np.minimum(1, t * 1.5) * np.exp(-t * .5) * drift(d, 6, .4, 1.2) + noise(d, 80, 420) * 1.5 * np.minimum(1, t) * np.exp(-t * .7) * drift(d, 9, .3, 1.2)
    save("nuke", room(np.tanh(x * .7), 3.2, .3, 2000), .97, 1.5)


def body():
    vary("hit", 4, lambda: noise(.25, 60, 420) * np.exp(-T(.25) * 26) * 2.4 + noise(.25, 500, 2600) * np.exp(-T(.25) * 75) + wood(170, .25, .6) * .35, .5)
    vary("crit", 3, lambda: noise(.45, 40, 300) * np.exp(-T(.45) * 14) * 3.4 + noise(.45, 700, 5000) * np.exp(-T(.45) * 48) * 1.2 + add(Z(.45), rock(1.6), .012, .8), .66)
    def rubble():
        o = noise(1.1, None, 160) * np.exp(-T(1.1) * 7) * 2.5
        for i in range(26): add(o, rock(rng.uniform(.5, 1.8)), rng.random() ** 1.5 * .9, rng.uniform(.08, .7))
        return o
    vary("rubble", 3, rubble, .58)
    def fall():
        d = 2.3
        o = add(Z(d), creak(.95, 12, 85), 0, .8)
        for i in range(8): add(o, wood(rng.uniform(170, 420), .16), .8 + rng.random() * .3, rng.uniform(.4, .9))
        add(o, leaves(1.1, 210), .75, .8)
        return add(o, noise(.7, None, 150) * np.exp(-T(.7) * 9) * 5 + leaves(.7, 70), 1.38)
    vary("treefall", 2, fall, .66)
    vary("slash", 3, lambda: air(.34, 900, 2600, .5) * bump(.34, .10, 1.6), .45)
    def growl(d, f, v):
        t = T(d)
        fr = f * (1 + .35 * np.sin(np.pi * t / d)) * (1 + .12 * drift(d, 25, -1, 1))
        x = glottal(d, fr, [(330, 120, 1), (780, 170, .6), (1500, 300, .22), (120, 60, .7)], .55)
        return np.tanh(unit(x) * 2.6) * np.sin(np.pi * np.minimum(1, t / d)) ** .7 * drift(d, 38, .45, 1.1) * v
    save("roar", room(growl(2.0, 46, 1) + noise(2.0, None, 130) * 1.2 * np.sin(np.pi * T(2.0) / 2) ** .8, 2.2, .3, 3000), .9)
    vary("growl", 3, lambda: growl(rng.uniform(.6, .85), rng.uniform(58, 72), 1), .45)
    def squish(): return bubbles(.32, 15, 170, 650, None, (.012, .03)) + noise(.32, 120, 1100) * bump(.32, .03) * .6
    vary("squish", 3, squish, .5)
    def bones():
        o = Z(.55)
        for i in range(rng.integers(5, 8)): add(o, wood(rng.uniform(620, 1250), .08, .55), rng.random() * .4, rng.uniform(.35, 1))
        return o
    vary("bones", 3, bones, .4)
    vary("hurt", 3, lambda: noise(.4, 60, 380) * np.exp(-T(.4) * 20) * 2 + add(Z(.4), air(.3, 650, 420, .4) * bump(.3, .04), .02, .8), .55)
    save("gulp", sum(add(Z(.95), drop(f, .045) + np.pad(noise(.1, 150, 700) * np.exp(-T(.1) * 50) * .5, (0, int(.27 * R) - int(.1 * R))), a, v) for f, a, v in ((230, .02, 1), (260, .25, .9), (215, .48, .8))), .55)
    # feet
    vary("step", 5, lambda: crackle(.17, 26, 900, 5200, lambda: rng.random() ** 1.4 * .8) * .7 + noise(.17, 50, 300) * np.exp(-T(.17) * 48) * .8, .20)
    vary("step_stone", 4, lambda: rock(1.3, .13) * .6 + noise(.13, 1500, 6000) * np.exp(-T(.13) * 60) * .25, .22)
    vary("step_wood", 4, lambda: wood(rng.uniform(150, 190), .2, 1.3) + noise(.2, 60, 250) * np.exp(-T(.2) * 40), .24)
    vary("step_sand", 4, lambda: noise(.20, 700, 4200) * bump(.20, .035) + noise(.20, 60, 220) * np.exp(-T(.20) * 45), .17)
    vary("step_snow", 4, lambda: crackle(.24, 60, 500, 2600, lambda: rng.random() * .75) + noise(.24, 300, 1700) * bump(.24, .06) * .35, .24)
    vary("step_water", 4, lambda: noise(.34, 300, 2600) * bump(.34, .03) * .6 + bubbles(.34, 16, 400, 1800) * .7, .28)
    vary("jump", 3, lambda: air(.28, 500, 1000, .6) * bump(.28, .08) + crackle(.28, 16, 900, 4000, lambda: rng.random() * .3) * .5, .22)
    # hands
    def pluck():
        o = add(Z(.42), unit(noise(.02, 900, 5000) * np.exp(-T(.02) * 260)), .035, .9)
        add(o, wood(520, .08, .5), .038, .45)
        return o + add(Z(.42), leaves(.34, 40), .02, .6)
    vary("pluck", 4, pluck, .42)
    def marimba(n, d=.7): return struck(midi(n) * np.array([1, 3.93, 9.2]), [1, .16, .03], [.19, .05, .015], d, .002) + noise(d, 300, 1800) * np.exp(-T(d) * 190) * .15
    vary("pickup", 3, lambda: room(add(add(Z(.8), marimba(rng.choice([67, 69, 71])), 0), marimba(rng.choice([74, 76])), .085, .75), .7, .22), .26)
    save("pickup_rare", room(sum(add(Z(2.2), string(midi(n), 1.7, .5), i * .075, .8 + i * .06) for i, n in enumerate((62, 67, 69, 74, 78))), 1.6, .35), .36)
    save("xp", room(marimba(79, .4), .5, .2), .10)
    vary("click", 3, lambda: wood(rng.uniform(560, 640), .09, .5), .26)
    vary("hover", 3, lambda: filt(wood(rng.uniform(760, 860), .06, .35), None, 2200), .12)
    save("deny", add(add(Z(.4), wood(190, .2, 1.1), 0), wood(160, .22, 1.1), .13), .34)
    def page():
        d = .38
        return leaves(d, 55) + air(d, 1500, 3400, .6) * bump(d, .16) * .7
    vary("page", 3, page, .24)
    def coins():
        o = Z(.7)
        for i in range(3):
            f = rng.uniform(2700, 3900)
            add(o, struck(f * np.array([1, 1.48, 2.13, 2.9]), [1, .7, .4, .2], [.09, .06, .035, .02], .4), i * .055 + rng.random() * .03, .9 - i * .2)
        return room(o, .5, .15, 7000)
    vary("coin", 3, coins, .20)
    def chest():
        o = add(Z(1.9), wood(240, .2), .0, .8)
        add(o, struck([820, 1540, 2600], [1, .6, .3], [.03, .02, .015], .2), .06, .5)
        add(o, creak(.75, 26, 46), .18, .6)
        add(o, wood(130, .3, 1.5), .95, 1)
        for i, n in enumerate((62, 69, 74, 81)): add(o, string(midi(n), .9, .4), .90 + i * .06, .26)
        return room(o, 1., .25)
    save("chest", chest(), .48)
    save("brew", bubbles(2.2, 120, 90, 520, lambda: rng.random(), (.015, .05)) + noise(2.2, 60, 400) * bump(2.2, .5) * .8 + crackle(2.2, 30) * .15, .55)
    # small rewards, played on real strings
    def phrase(notes, d, fn, wet=.35):
        o = Z(d)
        for at, n, v in notes: add(o, fn(n, v), at)
        return room(o, 2., wet)
    P = lambda n, v: piano(midi(n), v, 3.2)
    H = lambda n, v: string(midi(n), 2.4, .45, 1.2) * v
    save("discover", phrase([(0, 62, .32), (.13, 69, .36), (.26, 74, .42), (.62, 76, .40), (.62, 57, .25)], 4., P), .42)
    save("quest", phrase([(0, 67, .6), (.16, 71, .6), (.32, 74, .7), (.62, 79, .8), (.62, 55, .6), (.62, 62, .5), (1.0, 78, .5), (1.25, 79, .6)], 4., H), .46)
    o = phrase([(i * .055, n, .38 + i * .03) for i, n in enumerate((50, 57, 62, 66, 69, 74, 78, 81, 86))], 4., H, .3)
    save("levelup", unit(o) + add(np.zeros(len(o)), sum(bows(midi(n), 2.6, .3, .5) for n in (50, 57, 62, 66)), .2, .22), .48)
    d = 5.
    o = Z(d) + sum(add(Z(d), bows(midi(n), 4.4, .32, 1.1, 2200), 0) for n in (38, 45, 50, 57, 62, 65)) * .35
    for i in range(11): add(o, drum(55, .5, .25 + .06 * i, .1), i * .085, .5)
    add(o, drum(48, 1.4, 1.3), .98)
    for n in (38, 50, 57, 62, 69, 74): add(o, piano(midi(n), .75, 3.6), .98, .8)
    save("legend", room(o, 2.6, .35), .62)
    def horn():
        t = T(2.3)
        x = 0
        for f, v in ((98, 1.), (147, .5)):
            p = TAU * np.cumsum(f * (1 + .002 * np.sin(TAU * 4.6 * t)) * (1 - .03 * np.exp(-t * 12))) / R
            x = x + v * sum(np.sin(k * p) / k ** 1.1 / (1 + (k * f / (380 + 900 * np.minimum(1, t / .5))) ** 2) for k in range(1, 12))
        return x * np.minimum(1, t / .22) * np.minimum(1, (2.3 - t) / .8)
    save("horn", room(horn(), 2.6, .4, 2400), .5)
    # creatures
    def cluck():
        o = Z(.62)
        for at, d, f, v in ((0, .07, 420, .5), (.13, .08, 440, .55), (.27, .22, 540, 1)):
            t = T(d)
            fr = f * (1 + .55 * np.sin(np.pi * np.minimum(1, t / d * 1.1)) ** 2)
            add(o, unit(glottal(d, fr, [(1150, 200, 1), (2300, 350, .5), (560, 160, .5)], .10)) * np.sin(np.pi * t / d) ** .6, at + rng.random() * .02, v)
        return o
    vary("cluck", 4, cluck, .32)
    def chirp():
        o = Z(1.1)
        base = rng.uniform(2700, 3900)
        kind = rng.integers(3)
        for i in range(rng.integers(2, 6)):
            d = rng.uniform(.05, .13)
            t = T(d)
            f = base * (1 + [.35 * (t / d), .35 * (1 - t / d), .12 * np.sin(TAU * 26 * t)][kind] + rng.uniform(-.05, .05))
            add(o, np.sin(TAU * np.cumsum(f) / R) * np.sin(np.pi * t / d) ** 1.3, i * rng.uniform(.10, .15), rng.uniform(.5, 1))
        return room(o, 1.1, .3, 6000)
    vary("chirp", 6, chirp, .20)
    def croak():
        d = rng.uniform(.28, .4); t = T(d)
        x = glottal(d, 62 * (1 + .5 * t / d), [(720, 110, 1), (1500, 200, .4), (260, 90, .5)], .05)
        return unit(x) * np.sin(np.pi * t / d) ** .5
    vary("croak", 3, croak, .32)
    vary("squeak", 3, lambda: glottal(.12, 900 * (1 + .3 * np.sin(np.pi * T(.12) / .12)), [(2600, 500, 1), (4200, 700, .4)], .25) * np.sin(np.pi * T(.12) / .12), .16)
    vary("hoof", 3, lambda: sum(add(Z(.6), noise(.12, 60, 420) * np.exp(-T(.12) * 45) * 2 + rock(1.6, .12) * .25, a * rng.uniform(.95, 1.05), v) for a, v in ((0, .8), (.13, 1), (.31, .7), (.43, .9))), .38)
    def voice():
        o = Z(1.2)
        at = 0.
        vow = [[(620, 90, 1), (1150, 110, .5), (2500, 200, .16)], [(430, 80, 1), (1850, 140, .35), (2500, 200, .2)], [(380, 70, 1), (850, 100, .45), (2300, 200, .1)], [(300, 60, 1), (900, 200, .15)]]
        for i in range(rng.integers(2, 5)):
            d = rng.uniform(.12, .24); t = T(d)
            f = 165 * (1 + .14 * np.sin(np.pi * t / d + rng.random() * 2) + rng.uniform(-.08, .08))
            add(o, unit(glottal(d, f, vow[rng.integers(4)], .06)) * np.sin(np.pi * t / d) ** .55, at, rng.uniform(.6, 1))
            at += d * rng.uniform(.9, 1.15)
        return room(filt(o, 120, 3600), .5, .14)
    vary("voice", 6, voice, .36)


def place():
    """the sound of simply being somewhere: seamless beds that fade into each other"""
    def birdsong(d, n, lo=2400, hi=4300, far=.5):
        o = np.zeros((2, int(d * R)))
        for i in range(n):
            base, kind, at, pan = rng.uniform(lo, hi), rng.integers(4), rng.random() * (d - 2), rng.random()
            v = rng.uniform(.15, 1) ** 1.6
            for k in range(rng.integers(2, 7)):
                q = rng.uniform(.05, .17); t = T(q)
                f = base * (1 + [.28 * t / q, .28 * (1 - t / q), .10 * np.sin(TAU * 21 * t), .2 * np.sin(np.pi * t / q)][kind] + rng.uniform(-.03, .03))
                x = np.sin(TAU * np.cumsum(f) / R) * np.sin(np.pi * t / q) ** 1.3 * v
                add(o[0], x, at, 1 - pan * .8); add(o[1], x, at, .2 + pan * .8)
                at += rng.uniform(.09, .22)
        return room(o, 2.4, far, 5200, True)[:, :int(d * R)]
    D = 38.
    d = D + 3
    breeze = lambda v, lo=220, hi=520: np.array([air(d, lo, hi, .75, .6) * drift(d, .35, .15, 1) * v + leaves(d, 700, 1.) * drift(d, .35, .0, .5) * .22 for _ in (0, 1)])
    save("amb_day", looped(breeze(.35) + birdsong(d, 26) * .55, D), .34, loop=True)
    owl = np.zeros((2, int(d * R)))
    for at, p in ((7, .2), (7.9, .2), (23, .8), (23.9, .8), (24.5, .8)):
        t = T(.55); x = np.sin(TAU * np.cumsum(390 * (1 + .06 * np.sin(np.pi * t / .55))) / R) * np.sin(np.pi * t / .55) ** 1.5
        add(owl[0], x, at, 1 - p); add(owl[1], x, at, p)
    save("amb_night", looped(breeze(.22, 160, 320) + room(owl, 2.6, .6, 2500, True)[:, :int(d * R)] * .22, D), .26, loop=True)
    def shore():
        out = []
        for c in (0, 1):
            x = noise(d, 60, 500) * .5
            at = -2.
            while at < d:
                k = rng.uniform(5.5, 7.5)
                w = air(k, 1300, 420, .9) * bump(k, k * .35, 1.6) + bubbles(k, 90, 500, 2600, lambda: .35 + rng.random() * .6) * .12
                if at > 0: add(x, w, at, rng.uniform(.7, 1))
                at += rng.uniform(3.6, 5.2)
            out.append(x)
        return np.array(out)
    save("amb_shore", looped(shore() + birdsong(d, 7, 1500, 2100, .7) * .16, D), .34, loop=True)
    save("amb_jungle", looped(breeze(.25) + birdsong(d, 34, 1300, 3600, .55) * .5 + np.array([bubbles(d, 160, 700, 2200) * .12 for _ in (0, 1)]), D), .34, loop=True)


def beds():
    """one quiet soundscape for each kind of country. Wind is only ever a soft, low hush that comes and goes"""
    D = 44.
    d = D + 3
    hush = lambda v, hi=240, rate=.09: np.array([noise(d, 60, hi, 3) * drift(d, rate, .0, 1) ** 1.6 * v for _ in (0, 1)])
    def place_(calls, wet=.6, size=2.8, hi=3600):
        o = np.zeros((2, int(d * R)))
        for x, at, pan, v in calls:
            add(o[0], x, at, v * (1 - pan * .8)); add(o[1], x, at, v * (.2 + pan * .8))
        return room(o, size, wet, hi, True)[:, :int(d * R)]
    def hawk():
        k = rng.uniform(.7, 1.0); t = T(k)
        f = 2350 * (1 - .34 * (t / k) ** .8) * (1 + .012 * np.sin(TAU * 31 * t))
        return (np.sin(TAU * np.cumsum(f) / R) + .35 * np.sin(TAU * np.cumsum(f * 2) / R) + noise(k, 1800, 3200) * .12) * np.minimum(1, t / .05) * (1 - t / k) ** .7
    def raven():
        k = .26; t = T(k)
        return unit(glottal(k, 210 * (1 - .15 * t / k), [(1150, 260, 1), (2100, 400, .5), (700, 160, .5)], .3)) * np.sin(np.pi * t / k) ** .6
    def cuckoo():
        o = Z(.95)
        for at, f in ((0, 660), (.42, 525)):
            t = T(.3); add(o, np.sin(TAU * f * t) * np.sin(np.pi * t / .3) ** 1.4, at)
        return o
    def peck():
        o = Z(.9)
        for i in range(11): add(o, wood(520, .05, .5), i * .055, .4 + .5 * np.sin(np.pi * i / 11))
        return o
    def frog():
        k = rng.uniform(.18, .32); t = T(k)
        return unit(glottal(k, rng.uniform(70, 110) * (1 + .3 * t / k), [(rng.uniform(600, 900), 110, 1), (1500, 200, .3)], .04)) * np.sin(np.pi * t / k) ** .6
    def chirps(n, lo, hi):
        l = []
        for i in range(n):
            at, pan, v, base = rng.random() * (d - 3), rng.random(), rng.uniform(.15, .8), rng.uniform(lo, hi)
            for k in range(rng.integers(2, 6)):
                q = rng.uniform(.06, .16); t = T(q)
                l.append((np.sin(TAU * np.cumsum(base * (1 + rng.uniform(-.05, .05) + .2 * np.sin(np.pi * t / q))) / R) * np.sin(np.pi * t / q) ** 1.4, at, pan, v))
                at += rng.uniform(.1, .22)
        return l
    def insects(v, lo, hi, n=4):
        o = np.zeros((2, int(d * R))); t = T(d)
        for i in range(n):
            p = rng.random()
            x = filt(np.sin(TAU * rng.uniform(lo, hi) * t) * (.5 + .5 * np.sin(TAU * rng.uniform(26, 41) * t)), 800) * drift(d, .16, 0, 1) ** 2.5 * v
            o += np.array([x * (1 - p * .8), x * (.2 + p * .8)])
        return o
    sc = lambda fn, n, lo=.2, hi=.8: [(fn(), rng.uniform(1, d - 4), rng.random(), rng.uniform(lo, hi)) for _ in range(n)]
    save("amb_wind", looped(hush(1.) + place_(sc(raven, 3, .02, .05), .85, 4.), D), .15, loop=True)
    save("amb_canyon", looped(hush(.5) + place_(sc(hawk, 3, .10, .2) + chirps(7, 1800, 2700), .8, 3.8) + insects(.05, 3000, 3800), D), .17, loop=True)
    save("amb_desert", looped(hush(.5, 200) + insects(.09, 3400, 4300, 5) + place_(chirps(4, 1500, 2100), .8, 3.4) * .35, D), .13, loop=True)
    boil = np.array([bubbles(d, 150, 90, 300, k=(.02, .06)) * .5 + noise(d, 24, 85, 3) * drift(d, .15, .3, 1) * 1.6 + crackle(d, 60) * .10 for _ in (0, 1)])
    save("amb_volcano", looped(boil, D), .22, loop=True)
    save("amb_swamp", looped(hush(.25) + place_(sc(frog, 34, .1, .6), .35, 1.6) * .6 + insects(.07, 2600, 3900, 6) + np.array([bubbles(d, 50, 160, 520, k=(.01, .04)) * .28 for _ in (0, 1)]), D), .22, loop=True)
    save("amb_forest", looped(hush(.35) + place_(chirps(20, 2100, 3900) + sc(cuckoo, 3, .3, .5) + sc(peck, 3, .15, .35), .6, 2.8) * .6 + np.array([leaves(d, 420, 1.) * drift(d, .16, 0, .5) * .2 for _ in (0, 1)]), D), .26, loop=True)
    fall = np.array([noise(16., 180, 2600, 2) * drift(16., 3, .75, 1) + bubbles(16., 900, 300, 1800) * .3 for _ in (0,)])
    save("falls", looped(fall, 14.)[0], .4, loop=True)

# ------------------------------------------------------------ music: a few notes, and room around them
class Song:
    def __init__(s, d):
        s.d = d
        s.o = np.zeros((2, int((d + 7) * R)))

    def put(s, x, at, v=1., pan=.5):
        add(s.o[0], x, at, v * np.cos(pan * np.pi / 2) * 1.35)
        add(s.o[1], x, at, v * np.sin(pan * np.pi / 2) * 1.35)

    def done(s, name, wet=.4, size=3., vol=.62):
        n = int(s.d * R)
        o = room(s.o, size, wet, 4200, True)
        k = o.shape[1] - n
        y = o[:, :n].copy()
        while k > 0:   # let the last echoes ring over the start
            m = min(k, n)
            y[:, :m] += o[:, n:n + m]
            o = o[:, n:]
            k -= n
        save(name, y, vol, loop=True)

    def keys(s, notes, at, v=1.):
        for t, n, q in notes:
            s.put(piano(midi(n), min(.8, q * v), 5.), at + t + rng.uniform(0, .012), 1., .36 + (n - 48) / 110)


def day():
    A = [(0, 67, .30), (.13, 74, .34), (.26, 79, .44), (.95, 81, .38), (1.6, 78, .32), (2.7, 62, .30), (2.72, 55, .30), (2.75, 69, .22)]
    B = [(0, 83, .36), (.38, 81, .32), (.76, 79, .32), (1.5, 74, .40), (1.52, 60, .28), (1.55, 67, .24), (2.7, 76, .28)]
    C = [(0, 86, .27), (.02, 79, .25), (.55, 88, .32), (1.3, 83, .28), (2.4, 81, .24), (2.42, 57, .28), (2.44, 64, .24)]
    E = [(0, 43, .34), (.17, 50, .28), (.34, 59, .28), (.51, 62, .28), (.68, 69, .34), (1.8, 71, .38), (2.35, 74, .32), (3.4, 66, .22)]
    F = [(0, 74, .36), (.09, 76, .36), (.18, 74, .30), (.55, 71, .32), (1.15, 67, .32), (2.0, 69, .28), (2.02, 52, .30), (2.05, 59, .24)]
    H = [(0, 64, .28), (0.02, 71, .28), (.04, 79, .38), (1.1, 78, .32), (2.2, 76, .28), (3.3, 74, .28), (3.32, 48, .30), (3.35, 55, .24)]
    s = Song(112)
    for at, p, v in ((1, A, 1), (8, C, .9), (13.5, B, 1), (23, E, 1), (30, F, .95), (34.5, C, .7), (45, H, 1), (52, A, .8), (56.5, F, .8), (68, E, .9), (75, B, 1), (80, H, .8), (92, C, .9), (97, A, 1), (103, F, .7)):
        s.keys(p, at, v)
    for at, ch in ((22, (43, 50, 59, 62)), (29.5, (48, 55, 64, 67)), (44, (45, 52, 60, 67)), (51, (43, 50, 59, 66)), (74, (48, 55, 62, 71)), (81, (50, 57, 62, 66))):
        for i, n in enumerate(ch): s.put(bows(midi(n), 8., .11, 2.6, 1300), at, 1, .25 + i * .17)
    for at, ns in ((58, ((0, 74, .9), (.9, 76, .5), (1.4, 79, 1.9))), (85, ((0, 81, .8), (.8, 79, .8), (1.6, 74, 2.)))):
        for t, n, d in ns: s.put(flute(midi(n), d + .1, .10), at + t, 1, .62)
    s.done("music_day", .42, 3.4, .55)


def night():
    s = Song(104)
    for at, p in ((1, [(0, 45, .28), (.05, 52, .22), (1.2, 71, .28), (2.6, 72, .24), (4.4, 64, .20)]), (13, [(0, 76, .26), (1.0, 71, .24), (2.0, 69, .22), (3.4, 53, .26), (3.45, 60, .2)]),
                  (26, [(0, 50, .28), (.06, 57, .22), (.9, 77, .26), (1.9, 76, .24), (3.3, 72, .22)]), (39, [(0, 83, .18), (.4, 79, .18), (.8, 76, .2), (2.4, 52, .26), (2.45, 59, .2), (3.8, 71, .2)]),
                  (53, [(0, 45, .28), (.05, 52, .22), (1.4, 76, .28), (2.2, 79, .24), (3.6, 71, .22)]), (67, [(0, 72, .24), (1.3, 71, .24), (2.6, 67, .22), (4.0, 48, .26), (4.05, 55, .2)]), (82, [(0, 41, .26), (.05, 53, .2), (1.2, 69, .26), (2.4, 72, .22), (3.9, 76, .2)])):
        s.keys(p, at)
    for i, ch in enumerate(((45, 52, 59), (41, 48, 57), (38, 45, 53), (40, 47, 55), (45, 52, 60), (48, 55, 62), (41, 48, 55))):
        for k, n in enumerate(ch): s.put(bows(midi(n), 13.5, .10, 4.5, 800), i * 14.4, 1, .25 + k * .25)
    s.done("music_night", .5, 4.2, .46)


def village():
    q = 60 / 104
    s = Song(48 * q * 2)
    CH = [(48, 64, 67), (45, 60, 64), (41, 60, 65), (43, 59, 62), (48, 64, 67), (40, 59, 64), (41, 60, 65), (43, 59, 62), (45, 60, 64), (41, 60, 65), (48, 64, 67), (43, 59, 62), (41, 60, 65), (43, 59, 65), (48, 64, 67), (48, 60, 64)]
    M = [((0, 76, 1.5), (1.5, 74, .5), (2, 72, 1)), ((0, 69, 2), (2, 72, 1)), ((0, 77, 1.5), (1.5, 76, .5), (2, 74, 1)), ((0, 74, 2.6),), ((0, 76, 1), (1, 79, 1), (2, 84, 1)), ((0, 83, 2), (2, 79, 1)), ((0, 81, 1.5), (1.5, 79, .5), (2, 77, 1)), ((0, 79, 2.6),),
         ((0, 84, 1.5), (1.5, 83, .5), (2, 81, 1)), ((0, 81, 2), (2, 77, 1)), ((0, 79, 1), (1, 76, 1), (2, 72, 1)), ((0, 74, 2.6),), ((0, 72, 1), (1, 77, 1), (2, 81, 1)), ((0, 79, 1.5), (1.5, 77, .5), (2, 74, 1)), ((0, 72, 2.8),), ()]
    for r in range(2):
        for b in range(16):
            at = (r * 48 + b * 3) * q
            c = CH[b]
            s.put(string(midi(c[0]), 2., .25, 1.3), at, .55, .40)
            for k in (1, 2):
                for j, n in enumerate(c[1:]): s.put(string(midi(n), 1.1, .35), at + k * q + j * .012 + rng.uniform(0, .01), .26, .45)
            if b % 2: s.put(string(midi(c[2] + 5 if b % 4 == 3 else c[2]), .9, .4), at + 2.5 * q, .16, .5)
            for t, n, d in M[b]:
                if r == 0: s.put(flute(midi(n), d * q + .06, .26), at + t * q, 1, .60)
                else: s.put(string(midi(n), 1.8, .5, 1.2), at + t * q, .55, .62); s.put(flute(midi(n - 12), d * q + .06, .09), at + t * q, 1, .35)
    s.done("music_village", .28, 1.8, .46)


def fight():
    q = 60 / 132
    s = Song(64 * q * 2)
    CH = [38, 38, 34, 36, 38, 38, 43, 45] * 2
    for r in range(2):
        for b in range(16):
            at = (r * 64 + b * 4) * q
            c = CH[b]
            for k in (0, 1.5, 3) if b % 4 != 3 else (0, .75, 1.5, 2.25, 3, 3.5): s.put(drum(54, .8, .9, .35), at + k * q, .8, .5)
            for k in (.5, 1, 2, 2.5, 3.5): s.put(drum(96, .4, .4, .7), at + k * q, .5, .62)
            for k in range(8):
                n = c + 12 + (0, 0, 7, 0, 12, 0, 7, 3 if c == 38 else 4)[k]
                s.put(bows(midi(n), q * .46, .55, .02, 1500), at + k * q * .5, .8, .32)
            if b % 2 == 0:
                for j, n in enumerate((c + 24, c + 31, c + 36)): s.put(bows(midi(n), 8 * q, .13, .8, 1900), at, 1, .3 + j * .2)
            if b % 4 == 0: s.keys([(0, c, .6), (0, c + 12, .5)], at)
            if r == 1 or b >= 8:
                for t, n, d in ([(0, 74, 1.5), (1.5, 77, .5), (2, 76, 2)], [(0, 74, 1), (1, 69, 3)], [(0, 70, 1.5), (1.5, 74, .5), (2, 77, 2)], [(0, 76, 1), (1, 72, 1), (2, 73, 2)])[b % 4]:
                    s.put(bows(midi(n), d * q, .30, .06, 2600), at + t * q, 1, .58)
    s.done("music_fight", .24, 1.6, .6)


def beams():
    """what a big spell does while it gathers, and when it goes: that one dies away by itself"""
    d = 3.0; t = T(d)
    wob = 1 + .35 * np.sin(TAU * 7 * t)
    x = sum(a * np.sin(TAU * f * t + .8 * np.sin(TAU * f * .5 * t + p)) for f, a, p in ((110, 1., 0), (165, .55, 1), (220.7, .45, 2), (331, .22, 3), (442, .14, 4)))
    x = x * wob * .5 + air(d, 1500, 1500, .4, .3) * (.35 + .25 * np.sin(TAU * 14 * t)) + noise(d, 40, 160) * 1.6
    save("charge", looped(x, 2.4), .46, loop=True)
    d = 4.2; t = T(d)
    hold = np.exp(-np.maximum(t - .35, 0) * 1.5)
    x = air(d, 700, 190, .7, .3) * 1.5 * hold + noise(d, None, 130) * 5.0 * hold * drift(d, 10, .6, 1.1) + noise(d, 900, 5200) * 1.1 * np.exp(-t * 6)
    x += np.sin(TAU * np.cumsum(150 + 1500 * np.exp(-t * 8)) / R) * np.exp(-t * 3.6) * .8 + add(Z(d), blast(1.6, 1.1), 0, .7)
    save("ray", room(np.tanh(x * .8) * np.minimum(1, t / .003), 2.6, .3, 3000), .8, 1.6)
    vary("whoosh", 3, lambda: (air(.55, 260, 1300 * rng.uniform(.8, 1.2), .6, .3) + noise(.55, None, 200) * .5) * np.sin(np.pi * T(.55) / .55) ** 1.6, .5, fade=.08)
    def bells():
        o = Z(2.6)
        for k, (f, at) in enumerate(((1046.5, 0), (1568, .07), (2093, .15))):
            add(o, struck(f * np.array([1, 2.01, 2.76, 4.07, 5.43]), [1, .35, .3, .12, .06], [.9, .5, .35, .2, .1], 2.4, .002), at, .8 - .15 * k)
        return room(o, 1.8, .3)
    vary("chime", 2, bells, .42, fade=.5)
    def shards():
        o = Z(1.3)
        add(o, noise(.12, 2500, 9000) * np.exp(-T(.12) * 40) * 2.2, 0)
        for i in range(26):
            f = rng.uniform(2300, 7600)
            add(o, struck(f * np.array([1, 1.71, 2.4]), [1, .5, .3], [.07, .05, .03], .4), rng.random() ** 2 * .75, rng.uniform(.15, .6))
        return room(o, .9, .2)
    vary("glass", 2, shards, .5, fade=.2)


def shows():
    """moves everybody knows by ear. All of it made here from scratch, after the way they sound"""
    def zip_():      # two fingers, a flutter, and gone
        d = .55; t = T(d)
        f = 620 + 4600 * np.exp(-t * 17)
        x = sum(np.sin(TAU * np.cumsum(f * m) / R + p) * v for m, v, p in ((1, 1, 0), (1.503, .5, 1), (2.02, .3, 2)))
        x = x * np.exp(-t * 9) * (.55 + .45 * np.sin(TAU * 46 * t))
        y = x + air(d, 5200, 900, .5, .2) * np.exp(-t * 13) * 1.3
        add(y, y[::-1][-int(.10 * R):] * 0 + air(.10, 900, 4200, .5) * (T(.10) / .10) ** 2, 0, .8)
        return room(y * np.minimum(1, t / .004), .7, .2, 5200)
    save("zip", zip_(), .56, .10)
    d = 3.0; t = T(d)
    beat = .55 + .45 * np.abs(np.sin(np.pi * 8.5 * t)) ** .7
    x = (air(d, 330, 330, .8, .35) * 1.2 + noise(d, 50, 210) * 2.4 + air(d, 2600, 2600, .4, .3) * .30) * beat + crackle(d, 24, 1500, 7000) * .25
    save("aura", looped(x, 2.4), .42, loop=True)
    def burst():     # it all comes up at once
        d = 2.6; t = T(d)
        up = air(d, 260, 2100, .7, .2) * bump(d, .32, 2.2) * 1.6 + noise(d, 40, 180) * 3.2 * bump(d, .34, 1.5)
        add(up, blast(1.9, 1.3), .30, .9)
        tone = sum(np.sin(TAU * np.cumsum((170 + 620 * np.minimum(1, t / .34)) * m) / R) * v for m, v in ((1, .5), (1.5, .35), (2.01, .2)))
        return room(np.tanh((up + tone * bump(d, .34, 2)) * .8), 1.8, .25)
    save("burst", burst(), .8, .4)
    d = 1.6; t = T(d)
    x = sum(np.sin(TAU * f * t + p) * v for f, v, p in ((1180, 1, 0), (1763, .6, 1), (2411, .45, 2), (3307, .3, 3), (4290, .15, 4)))
    x = x * (.35 + .65 * np.abs(np.sin(np.pi * 24 * t))) * .5 + air(d, 4200, 4200, .35, .1) * (.5 + .5 * np.sin(TAU * 24 * t))
    save("disc", looped(x, 1.25), .34, loop=True)
    d = 1.9; t = T(d)
    x = air(d, 640, 640, .45, .15) * (.45 + .55 * np.sin(TAU * 11 * t) ** 2) * 1.3 + air(d, 1700, 1700, .3, .2) * (.4 + .6 * np.sin(TAU * 11 * t + 1) ** 2) * .8 + noise(d, 70, 260) * 1.4
    save("swirl", looped(x, 1.454), .42, loop=True)
    d = 1.9; t = T(d)
    vib = np.cumsum(1 + .012 * np.sin(TAU * 13 * t)) / R
    x = sum(np.sin(TAU * f * vib + p) * v for f, v, p in ((1420, .9, 0), (2131, .8, 1), (2840, .5, 4), (3555, .45, 2), (4890, .25, 3))) * (.7 + .3 * np.sin(TAU * 22 * t)) * .34
    x = x + air(d, 3100, 3100, .4, .2) * .9 + air(d, 520, 520, .5, .3) * .8 * (.5 + .5 * np.sin(TAU * 13 * t))
    save("screech", looped(x, 1.5), .34, loop=True)
    def birds():     # a thousand of them, all electric
        d = 1.9
        o = crackle(d, 300, 1800, 9000) * 1.3
        for i in range(150):
            k = rng.uniform(.018, .045); t = T(k)
            f0 = rng.uniform(2300, 5200)
            add(o, np.sin(TAU * np.cumsum(f0 * (1 + rng.uniform(-.35, .6) * t / k)) / R) * np.sin(np.pi * t / k) ** 1.5, rng.random() * (d - k - .01), rng.uniform(.12, .5))
        return o + noise(d, 90, 240) * drift(d, 30, 0, 1) * 1.5
    save("birds", looped(birds(), 1.5), .42, loop=True)
    def pop():       # a puff of smoke, and somebody is standing in it
        d = .7; t = T(d)
        x = noise(d, 140, 1500) * np.exp(-t * 11) * 3 + noise(d, 1500, 6000) * np.exp(-t * 26) * 1.4 + np.sin(TAU * np.cumsum(90 + 210 * np.exp(-t * 30)) / R) * np.exp(-t * 17) * 1.4
        return room(np.tanh(x) * np.minimum(1, t / .002), .6, .18)
    vary("pop", 3, pop, .6, fade=.1)
    def stretch():   # rubber, pulled hard and let go
        d = .62; t = T(d)
        f = 92 + 330 * (t / d) ** 1.4 + 9 * np.sin(TAU * 31 * t)
        p = np.cumsum(f) / R
        x = sum(np.sin(TAU * p * k) / k ** 1.1 for k in range(1, 9)) * (.6 + .4 * np.sin(TAU * 57 * t)) * bump(d, .30)
        x = filt(x, 160, 2100, 2) + air(d, 380, 1300, .6) * bump(d, .34) * .9
        return add(x, noise(.06, 500, 5000) * np.exp(-T(.06) * 90) * 2, .50)
    vary("stretch", 3, stretch, .5, fade=.06)
    def slap():      # one clap, in a very large hall
        x = Z(.5)
        for at, v in ((0, 1), (.007, .7), (.013, .5)): add(x, noise(.12, 650, 3600) * np.exp(-T(.12) * 62) * 3, at, v)
        add(x, noise(.2, 120, 500) * np.exp(-T(.2) * 30) * 1.6, 0)
        return room(np.concatenate([x, Z(1.2)]), 2.0, .34, 5000)
    save("slap", slap(), .8, .3)
    def shing():     # a blade that rings after it has passed
        d = 1.9; t = T(d)
        x = air(d, 1300, 6500, .5, .1) * bump(d, .07, 2) * 1.8
        for f, a, k in ((2870, .5, .42), (4121, .42, .34), (5333, .32, .26), (6907, .2, .18), (8210, .1, .1)):
            x += np.sin(TAU * f * t + 2.2 * np.exp(-t * 20)) * a * np.exp(-t / k) * np.minimum(1, t / .02)
        return room(x, 1.5, .25, 6000)
    vary("shing", 2, shing, .5, fade=.3)
    def haki():      # nobody touched them
        d = 2.8; t = T(d)
        x = np.sin(TAU * np.cumsum(34 + 60 * np.exp(-t * 6)) / R) * np.exp(-t * 1.7) * 1.6 * (1 + .5 * np.sin(TAU * 12 * t))
        x += noise(d, 45, 230) * np.exp(-t * 2) * 3 + crackle(d, 90, 1200, 7000, when=lambda: rng.random() ** 2 * .7) * .9 * np.exp(-t * 1.2)
        x += air(d, 2600, 140, .5, .2) * np.exp(-t * 4) * 1.2
        return room(np.tanh(x) * np.minimum(1, t / .004), 2.4, .3, 3000)
    save("haki", haki(), .8, .5)
    def crackle_hit():   # space itself, for a moment, does not hold
        d = 2.0; t = T(d)
        x = np.sin(TAU * np.cumsum(48 + 260 * np.exp(-t * 16)) / R) * np.exp(-t * 3.2) * 2
        x = np.tanh(x * 2.2) + noise(d, 900, 9000) * np.exp(-t * 30) * 2.4 + noise(d, 60, 380) * np.exp(-t * 5) * 3
        return room(np.tanh(x + crackle(d, 130, 1500, 9000, when=lambda: rng.random() ** 2.5) * 2.0) * np.minimum(1, t / .001), 1.6, .25, 5000)
    save("blackcrack", crackle_hit(), .85, .4)
    def suck():      # everything goes to one point
        x = room(np.concatenate([blast(1.5, 1.0), Z(.1)]), 1.4, .4)
        x = np.atleast_2d(x)[0][:int(1.6 * R)][::-1].copy()
        t = T(1.6)[:len(x)]
        x = x + air(1.6, 240, 2600, .5, .1)[:len(x)] * (t / 1.6) ** 3 * .8
        return x * np.minimum(1, t / .08)
    save("suck", suck(), .62, .05)
    AAH = [(700, 110, 1.), (1150, 130, .6), (2700, 200, .22)]
    def choir(notes, d):
        t = T(d)
        o = Z(d)
        for n in notes:
            for q in range(3):
                o += unit(glottal(d, midi(n) * (1 + .004 * np.sin(TAU * rng.uniform(4.5, 5.6) * t + rng.random() * 6) + rng.uniform(-.004, .004)), AAH, .10)) * .5
        return o * np.minimum(1, t / .55) * np.minimum(1, (d - t) / 1.3) ** 1.5
    save("choir", room(choir((50, 57, 62, 66, 69), 3.6), 2.8, .4, 3600), .5, .6)
    def domain():    # a bell under the floor, and voices that should not be there
        d = 4.0; t = T(d)
        x = struck([55, 82.7, 131, 187, 263, 402], [1.4, .9, .8, .5, .3, .15], [2.0, 1.6, 1.2, .8, .5, .3], d, .01) * 1.5
        x += choir((38, 39, 45), d) * .55 + noise(d, None, 95) * 3.4 * np.exp(-t * 1.0)
        return room(np.tanh(x * .8), 3.2, .4, 2600)
    save("domain", domain(), .75, .8)
    def flap():
        o = Z(1.5)
        for i, at in enumerate((0, .42, .86)): add(o, (air(.42, 520, 150, .7, .2) + noise(.42, None, 170) * 1.6) * bump(.42, .10, 1.4), at, 1 - .2 * i)
        return o
    vary("wings", 2, flap, .6, fade=.1)
    def howl():
        d = 2.2; t = T(d)
        f = 250 + 260 * np.minimum(1, t / .38) ** .7 - 150 * np.maximum(0, (t - 1.25) / .95) ** 1.4 + 5 * np.sin(TAU * 5.5 * t)
        x = unit(glottal(d, f, [(520, 120, 1.), (980, 160, .45), (2300, 260, .10)], .10)) * np.minimum(1, t / .12) * np.minimum(1, (d - t) / .7)
        return room(x, 2.6, .42, 3000)
    vary("howl", 2, howl, .55, fade=.4)
    def inflate():   # cheeks full, blowing into a thumb
        d = .5; t = T(d)
        f = 130 + 170 * t / d
        x = filt(sum(np.sin(TAU * np.cumsum(f) / R * k) / k for k in range(1, 8)) * (.5 + .5 * np.sin(TAU * 38 * t)), 200, 1500, 2) * .7 + air(d, 900, 2300, .5, .1) * 1.2
        return x * bump(d, .34, .8)
    vary("inflate", 2, inflate, .45, fade=.05)


def tales():
    """an eye opening, crows, a very large frog, a very large snake, a very large slug, and a desert on the move"""
    def eye():
        d = 1.3; t = T(d)
        x = struck([1560, 2340, 3130, 4270, 5410], [1., .7, .55, .3, .2], [.5, .36, .28, .2, .12], d, .004) * .35
        x += air(d, 300, 2600, .8, .1) * bump(d, .10, 1.6) * .8 + np.sin(TAU * 58 * t) * np.exp(-t * 3.2) * .9
        return room(np.tanh(x), 1.8, .35, 5200)
    save("eye", eye(), .55, .5)
    def caw(f, d):
        t = T(d)
        g = glottal(d, f * (1 + .10 * np.sin(np.pi * t / d)) , [(1100, 260, 1.), (1750, 320, .9), (3100, 500, .4)], .5)
        return unit(g * (.6 + .4 * np.sign(np.sin(TAU * 74 * t)))) * np.minimum(1, t / .015) * np.minimum(1, (d - t) / .08)
    def crows():
        o = Z(2.3)
        for i in range(9): add(o, caw(rng.uniform(300, 430), rng.uniform(.14, .30)), rng.uniform(0, 1.6), rng.uniform(.25, .8))
        for i in range(26): add(o, air(.10, 900, 400, .8, .3) * bump(.10, .3, 1.), rng.uniform(0, 1.9), rng.uniform(.3, .8))
        return room(filt(o, 260, 5200, 2), 1.6, .3, 4200)
    vary("crows", 2, crows, .55, fade=.3)
    def croak():
        d = 1.5; t = T(d)
        rate = 24 + 16 * t / d
        ph = np.cumsum(rate) / R
        x = np.sin(TAU * 78 * t) + .7 * np.sin(TAU * 131 * t) + .5 * np.sin(TAU * 203 * t) + noise(d, 90, 700) * .8
        x = x * np.exp(-((ph % 1.) * 5.5)) * bump(d, .35, .7)
        return room(np.tanh(x * 1.4), 1.8, .28, 1900)
    vary("croak", 2, croak, .8, fade=.2)
    def hiss():
        d = 1.7; t = T(d)
        x = noise(d, 2600, 9500) * bump(d, .22, .8) * (.75 + .25 * np.sin(TAU * 31 * t)) + noise(d, 120, 420) * bump(d, .3, 1.) * .35
        return room(x, 1.2, .2, 9000)
    vary("hiss", 2, hiss, .5, fade=.2)
    def squelch():
        d = .9; t = T(d)
        x = bubbles(d, 26, 110, 420) * 1.2 + air(d, 180, 620, .8, .4) * bump(d, .18, 1.2) * 1.3
        return room(np.tanh(x), 1.0, .2, 2200)
    vary("squelch", 3, squelch, .6, fade=.1)
    def sand():
        d = 3.4
        x = noise(d, 700, 5200) * drift(d, 5, .55, 1.) + noise(d, 90, 320) * drift(d, 3, .5, 1.) * 1.5 + air(d, 380, 520, .6, .4) * .6
        return looped(x, 3.0)
    save("sand", sand(), .45, 0., loop=True)


def bolts():
    """lightning in the hand, and sand that comes up and lies down again"""
    def arc(d, rate, dec, lo=1300, hi=11000):      # the ragged buzz of a spark that keeps jumping the same gap
        o = Z(d)
        at = 0.
        while at < d - .02:
            k = rng.uniform(.0015, .006)
            add(o, unit(noise(k + .004, lo * rng.uniform(.6, 1.5), hi * rng.uniform(.5, 1.), 2)) * np.exp(-T(k + .004) / k * 2), at, np.exp(-at / dec) * rng.lognormal(-.2, .55))
            at += rng.exponential(1 / rate) * (1 + 1.5 * at / d)
        return o
    def snap(v=1.):      # the first instant of it, and the air falling back in
        x = noise(.09, 900, 14000, 2) * np.exp(-T(.09) * 95) * 2.6
        x[:60] += rng.normal(size=60) * 5 * np.linspace(1, 0, 60)
        return np.tanh(x * 1.3) * v
    def zap():           # cutting the air
        d = .95
        t = T(d)
        x = arc(d, 210, .17) * 1.5 + add(Z(d), snap(.8), .012)
        x += air(d, 900, 5200, .5, .2) * bump(d, .06, 1.6) * .8 * np.exp(-t * 4)
        for i in range(4): add(x, snap(rng.uniform(.25, .5)), rng.uniform(.05, .32))
        return room(np.tanh(x) * np.minimum(1, t / .002), 1.1, .16, 7000)
    vary("zap", 3, zap, .62, fade=.35)
    def zaphit():        # and finding somebody
        d = 1.7
        t = T(d)
        x = add(Z(d), snap(1.6), .0) + add(Z(d), snap(1.1), .028) + add(Z(d), snap(.8), .071)
        x += arc(d, 260, .30, 900) * 1.5 * (.6 + .4 * np.sign(np.sin(TAU * 58 * t + 3 * np.sin(TAU * 7 * t))))
        x += np.sin(TAU * np.cumsum(52 + 120 * np.exp(-t * 26)) / R) * np.exp(-t * 7) * 2.2
        x += noise(d, 60, 420) * np.exp(-t * 4.2) * drift(d, 16, .2, 1.2) * 2.4
        for i in range(7): add(x, snap(rng.uniform(.2, .7)), .1 + rng.random() ** 1.6 * .8)
        return room(np.tanh(x * .9), 2., .22, 6500)
    vary("zaphit", 3, zaphit, .8, fade=.6)
    def ignite():        # the hand fills up with it
        d = 1.5
        t = T(d)
        x = crackle(d, 260, 1800, 9000, when=lambda: rng.random() ** .8) * 1.2 + arc(d, 120, 9.) * .6 + noise(d, 90, 260) * 1.4
        return room(x * bump(d, .42, 1.5), 1., .15, 7000)
    save("ignite", ignite(), .5, .4)
    def sandrush():
        d = 2.6
        x = noise(d, 420, 3000, 2) * drift(d, 6, .6, 1.) + noise(d, 80, 300) * drift(d, 4, .5, 1.) * 1.5 + air(d, 300, 520, .6, .4) * .7
        t = T(d)
        return filt(x * np.sin(np.pi * np.minimum(1, t / d) ** .62) ** 1.6, None, 4200, 2)
    vary("sandrush", 2, sandrush, .38, fade=.5)


def barn():
    """the animals of farms and wild places"""
    def swell(d, k=.6): return np.sin(np.pi * np.minimum(1, T(d) / d)) ** k
    def moo():
        d = rng.uniform(1.1, 1.5); t = T(d) / d
        x = glottal(d, 118 * (1 + .28 * np.sin(np.pi * t ** .7)) * rng.uniform(.92, 1.08), [(330, 90, 1), (700, 140, .55 ), (240, 70, .6), (2100, 400, .08)], .03)
        return room(unit(x) * swell(d, .5), 1.2, .18, 3000)
    vary("moo", 3, moo, .42)
    def neigh():
        d = rng.uniform(1.2, 1.5); t = T(d) / d
        f = (980 - 520 * t) * (1 + .10 * np.sin(TAU * 9.5 * T(d)) * np.minimum(1, t * 5))
        x = glottal(d, f, [(1300, 350, 1), (2600, 500, .6), (800, 200, .5)], .22)
        o = np.concatenate([unit(x) * swell(d, .45) * (.72 + .28 * np.sin(TAU * 9.5 * T(d))), Z(.5)])
        return room(add(o, noise(.4, 200, 1500) * np.sin(np.pi * T(.4) / .4) * (.5 + .5 * np.sin(TAU * 24 * T(.4))), d - .05, .35), 1.2, .2, 5000)
    vary("neigh", 3, neigh, .36)
    def oink():
        o = Z(.8)
        for i in range(rng.integers(2, 4)):
            d = rng.uniform(.13, .22); t = T(d) / d
            add(o, unit(glottal(d, 95 * (1 + .5 * t), [(480, 130, 1), (1250, 250, .7), (2300, 400, .3)], .5)) * np.sin(np.pi * t) ** .7, i * rng.uniform(.19, .25), rng.uniform(.6, 1))
        return o
    vary("oink", 3, oink, .32)
    def bleat():
        d = rng.uniform(.6, .85); t = T(d) / d
        x = glottal(d, 360 * (1 - .12 * t) * (1 + .05 * np.sin(TAU * 13 * T(d))), [(850, 150, 1), (1700, 250, .7), (2700, 400, .3)], .12)
        return room(unit(x) * swell(d, .5) * (.6 + .4 * np.sin(TAU * 13 * T(d))), 1., .15, 5000)
    vary("bleat", 3, bleat, .32)
    def ook():
        o = Z(1.0)
        for i in range(rng.integers(3, 6)):
            d = .11; t = T(d) / d
            add(o, unit(glottal(d, (420 + 60 * i) * (1 + .5 * np.sin(np.pi * t)), [(620, 160, 1), (1200, 250, .5)], .16)) * np.sin(np.pi * t), i * .155, .5 + i * .1)
        return room(o, .9, .2, 5000)
    vary("ook", 3, ook, .30)
    def trumpet():
        d = rng.uniform(1.2, 1.6); t = T(d) / d
        x = glottal(d, 330 * (1 + .55 * np.minimum(1, t * 5) - .25 * t ** 3) * (1 + .02 * np.sin(TAU * 21 * T(d))), [(900, 220, 1), (1750, 300, .9), (3000, 500, .5)], .2)
        return room(np.tanh(unit(x) * 2.2) * swell(d, .35), 1.6, .3, 6000)
    vary("trumpet", 2, trumpet, .42)


def taiko():
    """a drum you can play: the skin, the rim, the very big one, and what else it can be talked into"""
    def skin(f=92, d=.75, hard=.9):
        t = T(d)
        f = f * rng.uniform(.985, 1.015)
        x = np.sin(TAU * np.cumsum(f * (1 + .55 * np.exp(-t * 42))) / R) * np.exp(-t * 8.0)
        for r, a, k in ((1.59, .42, 13), (2.14, .30, 17), (2.65, .20, 22), (3.5, .12, 30)):
            x += a * np.sin(TAU * f * r * t + rng.random() * 6) * np.exp(-t * k)
        x += filt(rng.normal(size=len(t)), 120, 700) * np.exp(-t * 46) * 1.1 + filt(rng.normal(size=len(t)), 900, 5200) * np.exp(-t * 150) * hard
        return np.tanh(x * 1.25) * np.minimum(1, t / .0008)
    vary("taiko_don", 3, lambda: room(skin(), .7, .10, 3000), .82)
    def rim():
        d = .22; t = T(d)
        x = struck(np.array([612, 987, 1540, 2310, 3370]) * rng.uniform(.985, 1.015), [1, .85, .6, .38, .2], [.030, .022, .015, .010, .006], d, .0005)
        x += noise(d, 1200, 7000) * np.exp(-t * 240) * 1.3 + .35 * np.sin(TAU * 205 * t) * np.exp(-t * 38)
        return room(np.tanh(x * 1.1), .5, .09, 5000)
    vary("taiko_ka", 3, rim, .62)
    def big():
        d = 2.2; t = T(d)
        x = np.sin(TAU * np.cumsum(47 * (1 + .9 * np.exp(-t * 26))) / R) * np.exp(-t * 2.6) * 1.2
        for f, a, k in ((75, .5, 4.0), (101, .34, 5.5), (126, .24, 7), (166, .16, 9)):
            x += a * np.sin(TAU * f * t + rng.random() * 6) * np.exp(-t * k)
        x += noise(d, 60, 420) * np.exp(-t * 15) * 1.7 + noise(d, 700, 4200) * np.exp(-t * 85) * .9
        return room(np.tanh(x * 1.3) * np.minimum(1, t / .001), 2.4, .22, 2600)
    vary("taiko_big", 2, big, .95)
    vary("block_lo", 2, lambda: room(wood(430, .20, 1.7), .5, .10, 5000), .6)
    vary("block_hi", 2, lambda: room(wood(690, .18, 1.5), .5, .10, 6000), .55)
    save("koto", room(string(440, 1.9, .75, .85, .13), .9, .12, 6000), .6)


def wolf():
    """a chest full of wolf: opens the mouth, lets it go, closes it again"""
    def roar():
        d = rng.uniform(1.05, 1.2); t = T(d); u = t / d
        env = np.minimum(1, t / .07) * np.minimum(1, (1 - u) / .55) ** 1.3
        f = rng.uniform(88, 100) * (.80 + .42 * np.sin(np.pi * np.minimum(1, u * 1.25)) ** .8) * (1 + .05 * drift(d, 18, -1, 1))
        shut = glottal(d, f, [(300, 110, 1.), (620, 150, .5), (2300, 300, .05)], .30)
        open_ = glottal(d, f, [(560, 150, 1.), (1050, 190, .75), (2500, 380, .22)], .42)
        m = np.sin(np.pi * np.minimum(1, u * 1.15)) ** .7
        x = unit(shut) * (1 - m) + unit(open_) * m
        x = np.tanh(x * (1.6 + 1.4 * m)) * (.72 + .28 * np.sin(TAU * np.cumsum(f * .5) / R)) * drift(d, 30, .7, 1.05)
        x += unit(glottal(d, f * .5, [(130, 60, 1.), (260, 80, .5)], .1)) * .55 + noise(d, 700, 3200) * .22 * m
        return room(filt(x * env, 60, 3600, 2), 1.3, .20, 2800)
    vary("wolfroar", 3, roar, .50, fade=.2)


def ring():
    """the voices of whoever comes out of the gates"""
    def crow():
        # cock-a-doodle-doo: four notes, the third one held far too long
        d = 2.5; t = T(d)
        k = np.array([0, .10, .16, .20, .30, .36, .42, .60, 1.35, 2.0, 2.4, 2.5])
        f = np.array([430, 560, 500, 560, 690, 610, 640, 800, 830, 640, 400, 380.])
        a = np.array([0, 1, .25, .1, 1, .2, .4, 1, 1, .8, .15, 0])
        f = np.interp(t, k, f) * .62 * (1 + .012 * np.sin(TAU * 26 * t) + drift(d, 30, -.02, .02))
        ph = TAU * np.cumsum(f) / R
        x = sum(np.sin(n * ph + n) / n ** .75 for n in range(1, 15))
        x = filt(x, 500, 3400) + .35 * filt(x, 1700, 2600) + noise(d, 900, 4200) * .25
        x *= 1 + .35 * np.sin(TAU * np.cumsum(drift(d, 20, 55, 95)) / R)
        return room(np.tanh(x * np.interp(t, k, a) * .8), 1.6, .20, 4200)
    vary("crow_big", 2, crow, .62, fade=.1)
    def toll():
        d = 3.4
        f = 132 * rng.uniform(.995, 1.005)
        x = struck(f * np.array([.5, 1, 1.19, 1.56, 2.0, 2.66, 3.01, 4.1, 5.4]), [.5, 1, .55, .4, .5, .3, .22, .12, .08], np.array([2.2, 1.5, 1.2, .9, .8, .5, .4, .25, .15]), d, .002)
        x[:int(.2 * R)] += wood(180, .2, 1.4)[:int(.2 * R)] * .5
        return room(x, 2.6, .24, 3200)
    vary("toll", 2, toll, .72, fade=.4)
    def tick():
        return room(wood(780, .10, 1.2) + .5 * np.pad(wood(1400, .05, .8), (0, int(.10 * R) - int(.05 * R))), .3, .08, 6000)
    vary("tick", 3, tick, .5)
    def boil():
        d = 1.5; o = Z(d)
        for i in range(46):
            add(o, drop(rng.uniform(110, 420), rng.uniform(.018, .06)), rng.uniform(0, 1.2), rng.uniform(.3, 1))
        return room(np.tanh((o + noise(d, 80, 500) * bump(d, .5) * .8) * 1.1), .9, .16, 2600)
    vary("boil", 2, boil, .66, fade=.2)
    def rattle():
        d = .9; o = Z(d)
        for i in range(13):
            add(o, wood(rng.uniform(520, 1250), .10, .9), i * .045 + rng.uniform(0, .025), rng.uniform(.4, 1) * (1 - i / 17))
        return room(o, .7, .14, 5200)
    vary("rattle", 3, rattle, .5)
    def flutter():
        d = 1.0; o = Z(d); at = 0.
        for i in range(8):
            w = noise(.11, 90, 900) * bump(.11, .03) + noise(.11, 900, 3200) * bump(.11, .02) * .25
            add(o, w, at, .6 + .4 * np.sin(i)); at += .105 * rng.uniform(.9, 1.1)
        return room(o, .6, .12, 3600)
    vary("flutter", 2, flutter, .5)
    def cannon():
        d = 1.5; t = T(d)
        x = np.sin(TAU * np.cumsum(58 * (1 + 1.2 * np.exp(-t * 34))) / R) * np.exp(-t * 6) + noise(d, 50, 900) * np.exp(-t * 11) * 1.5 + noise(d, 900, 5000) * np.exp(-t * 60)
        return room(np.tanh(x * 1.5), 1.8, .22, 3000)
    vary("cannon", 2, cannon, .85)
    def snip():
        d = .34
        x = Z(d); add(x, noise(.14, 700, 4200) * bump(.14, .10) * .4, 0); add(x, wood(330, .18, 1.6) + np.pad(rock(1.2, .12), (0, int(.18 * R) - int(.12 * R))), .11, 1.2)
        return room(x, .5, .10, 5200)
    vary("snip", 2, snip, .66)


def hooks():
    """wire and gas: a valve pops, a thin wire runs out, steel bites, and gas breathes. Small sounds: they come several times a second"""
    def spool(d, r0, r1, q=1.):      # a little wheel running over its catch
        o = Z(d); at = .004
        while at < d - .012:
            u = at / d
            add(o, struck(np.array([2650, 3900, 5350.]) * rng.uniform(.97, 1.03), [.7, .5, .3], [.0022, .0018, .0012], .012), at, rng.uniform(.6, 1.) * q)
            at += 1. / (r0 * (r1 / r0) ** u) * rng.uniform(.94, 1.06)
        return o
    def shot():
        d = .50; t = T(d)
        pop = noise(d, 260, 1500, 2) * np.exp(-t * 60) * 1.5 + noise(d, 1500, 5200, 2) * np.exp(-t * 30) * .55      # the valve
        click = struck(np.array([1480, 2230, 3120.]) * rng.uniform(.97, 1.03), [.5, .4, .25], [.012, .009, .006], d) * .35
        w = np.minimum(1, t / .03) * np.exp(-t * 7.5)
        wire = air(d, 3600, 1700, .10, .05) * w * .34 + air(d, 5200, 3000, .3, .1) * w * .16      # it whistles as it goes, and lower the further it is
        return room(np.tanh(pop) * .8 + click + wire + spool(d, 150, 70) * w * .30, .35, .08, 5200)
    vary("hook_shot", 4, shot, .5)
    def bite():
        d = .22; t = T(d)
        x = struck(np.array([1120, 1790, 2640, 3480.]) * rng.uniform(.94, 1.06), [.8, .6, .4, .2], [.016, .012, .008, .005], d) * .6
        add(x, noise(.05, 180, 1100, 2) * np.exp(-T(.05) * 90) * 1.6, .0)
        add(x, struck(np.array([2100, 3300.]), [.4, .2], [.006, .004], .05), .036, .5)      # the claws open
        return room(x, .3, .08, 4600)
    vary("hook_bite", 4, bite, .5)
    def gas():
        d = .60; t = T(d)
        x = noise(d, 900, 4800, 2) * np.minimum(1, t / .02) * (np.exp(-t * 7) + .25 * np.exp(-t * 3.2)) + noise(d, 160, 620, 2) * np.minimum(1, t / .015) * np.exp(-t * 14) * .8
        return room(x * (1 + .15 * drift(d, 22, -1, 1)), .4, .10, 5200)
    vary("gas", 3, gas, .5)
    L = 3.
    def jet():      # as long as the valve is open
        d = L + .5
        return noise(d, 1100, 4300, 2) * (1 + .16 * drift(d, 14, -1, 1)) + noise(d, 200, 700, 2) * .45 * (1 + .3 * drift(d, 6, -1, 1)) + air(d, 2500, 2500, .22, .12) * .5
    save("gear_jet", looped(jet(), L), .42, loop=True)
    def whir():
        d = L + .5; t = T(d)
        return filt(spool(d, 62, 62), None, 5200, 2) * 1.2 + air(d, 780, 780, .14, .05) * .22 + air(d, 1560, 1560, .10, .05) * .10
    save("gear_whir", looped(whir(), L), .42, loop=True)
    def reel():
        d = .22
        return spool(d, 80, 130) * bump(d, .05, .6)
    vary("reel", 2, reel, .35)


def cellar():
    def handbell():
        d = 1.9
        return room(struck(1046.5 * np.array([.5, 1, 2.01, 2.99, 4.2]), [.25, 1, .32, .16, .07], [1.0, .8, .4, .2, .09], d, .0015), 1.4, .22)
    vary("handbell", 1, handbell, .5, fade=.4)
    def cork():
        d = 1.0; t = T(d)
        x = np.sin(TAU * np.cumsum(170 + 620 * np.exp(-t * 26)) / R) * np.exp(-t * 17) * 1.5
        x[:int(.12 * R)] += noise(.12, 200, 2600) * np.exp(-T(.12) * 46) * 1.3
        x += noise(d, 1200, 7000) * bump(d, .06) * .16
        return room(np.tanh(x * 1.4), 1.2, .22, 5200)
    vary("cork", 2, cork, .8, fade=.2)
    def kettle():
        d = 3.0; t = T(d)
        g = np.minimum(1, t / .7) ** 1.6 * np.minimum(1, (d - t) / .8)
        f = 1150 + 620 * np.minimum(1, t / 1.0) ** .6 + 22 * np.sin(TAU * 6.3 * t)
        ph = TAU * np.cumsum(f) / R
        x = np.sin(ph) + .38 * np.sin(ph * 1.503) + .16 * np.sin(ph * 2.0)
        return room(x * g * .5 + noise(d, 1800, 8000) * g * .5 + noise(d, 200, 900) * bump(d, .3) * .3, 1.8, .24, 6000)
    vary("kettle", 1, kettle, .5, fade=.3)


def weather():
    D = 26.
    d = D + 3
    def rain():
        out = []
        for c in (0, 1):
            x = noise(d, 900, 9000, 2) * (.55 + .25 * drift(d, .4)) * .30 + noise(d, 250, 900, 2) * .16
            for n, lo, hi, v in ((2600, 1800, 7000, .30), (420, 700, 2400, .55)):
                y = Z(d)
                for i in range(n):
                    k = rng.uniform(.004, .014)
                    add(y, unit(noise(k, lo * rng.uniform(.7, 1.4), hi)) * np.exp(-T(k) * 260), rng.random() * (d - .05), rng.lognormal(-1.2, .7))
                x += y * v
            x += bubbles(d, 260, 500, 2100, lambda: rng.random()) * .22
            out.append(x)
        return room(np.array(out), .9, .15, 7000, True)[:, :int(d * R)]
    save("amb_rain", looped(rain(), D), .42, loop=True)
    def gale():
        out = []
        for c in (0, 1):
            x = air(d, 260, 420, .55, .55)[:int(d * R)] * drift(d, .55, .12, 1.) ** 1.5
            x = x + noise(d, 45, 230, 3) * drift(d, .4, .25, 1.) * 1.1
            x += air(d, 620, 760, .22, .4)[:int(d * R)] * drift(d, .8, 0., 1.) ** 3 * .5
            out.append(x)
        return np.array(out)
    save("amb_gale", looped(gale(), D), .46, loop=True)
    def sandy():
        return np.array([noise(d, 1600, 7500, 2) * drift(d, .9, .12, 1.) ** 1.6 * .5 + crackle(d, 1500, 2600, 8000) * .35 + noise(d, 120, 420, 2) * drift(d, .5, .2, 1.) * .55 for _ in (0, 1)])
    save("amb_sand", looped(sandy(), D), .40, loop=True)
    def thunder(far, k, soft):
        # a crooked channel, kilometres long. Every few metres of it goes off at the same moment; what is further away arrives later, weaker and duller,
        # and a stretch that lies square to you arrives all at once: that is a clap. The rest is one long roll
        P = []
        for br in range(1 + rng.integers(2, 4)):
            if br == 0:
                p, way, n, v = np.array([far, 0., 0.]), np.array([0., 0., 1.]), 420, 1.
            else:
                p, way, n, v = P[rng.integers(120, 380)][0].copy(), unit3(rng.normal(size=3) * (1, 1, .25)), rng.integers(120, 260), .45
            for i in range(n):
                if i % 14 == 0:
                    bend = unit3(way + rng.normal(size=3) * .75)
                if br == 0 and i > 190:      # and along under the cloud
                    way = unit3(way * .985 + np.array([rng.normal() * .1, rng.normal() * .25, 0.]) + np.array([.02, .05, -.02]))
                P.append((p.copy(), bend, v))
                p = p + bend * 7.
                p[2] = max(p[2], 0.)
        r = np.array([np.linalg.norm(q[0]) for q in P]); t0 = r.min() / 340.
        side = np.array([1. - abs(np.dot(q[1], q[0] / max(np.linalg.norm(q[0]), 1.))) for q in P])
        w = np.array([q[2] for q in P]) * (.12 + side ** 2.5) / r ** .8
        n = int(k * R); out = np.zeros(n)
        edge = np.quantile(r, [0, .02, .08, .2, .4, .7, 1.])
        for g in range(6):      # near ones first: they still have their edges
            on = (r >= edge[g]) & (r <= edge[g + 1])
            x = np.zeros(n)
            for ri, wi in zip(r[on], w[on]):
                i = int((ri / 340. - t0 + rng.uniform(0, .004)) * R)
                if i < n: x[i] += wi * rng.uniform(.5, 1.2)
            mid = r[on].mean()
            T_ = .0035 + .007 * min(1., mid / 1500.) + .010 * min(1., mid / 4000.)      # the wave of one stretch: up, down, up. Longer from further off
            q = np.linspace(-1, 1, max(8, int(T_ * R)))
            x = np.convolve(x, -q * (1 - q ** 8))[:n]
            out += filt(x, 18, float(np.clip(9.0e5 / mid, 160, 9000)), 1)
        lo, hi, much = (350, 8000, 2.6) if far < 200 else (170, 1300, 1.5) if far < 1200 else (95, 520, 1.3)      # the ear lives up here, and so do small loudspeakers
        out = unit(unit(out) + unit(filt(out, lo, hi, 2)) * much * .5)
        # the hills give it back, again and again
        m = int(2.8 * R); tail = rng.normal(size=m) * np.exp(-np.arange(m) / R * 1.5) * np.minimum(1, np.arange(m) / (.05 * R))
        echo = np.fft.irfft(np.fft.rfft(filt(out, 25, 420, 1), n + m) * np.fft.rfft(filt(tail, 25, 500, 1), n + m), n + m)[:n]
        x = out + unit(echo) * soft
        x = np.tanh(x * 2.4) / 2.4      # (what is loud is loud, but the roll after it is heard too)
        return x * np.minimum(1, np.arange(n) / R / .0015)
    unit3 = lambda q: q / max(np.linalg.norm(q), 1e-6)
    vary("thunder", 3, lambda: thunder(rng.uniform(45, 90), 6.5, .28), .95, fade=1.5)
    vary("thunder_mid", 3, lambda: thunder(rng.uniform(500, 850), 7.5, .55), .80, fade=2.0)
    vary("thunder_far", 3, lambda: thunder(rng.uniform(1900, 2700), 8.5, .9), .65, fade=2.5)
    def cricket(f, pul, rest):
        L = 9.; n = int(L * R); t = np.arange(n) / R
        o = np.zeros(n); at = .2
        while at < L - 1.6:
            for i in range(rng.integers(3, 6)):      # a phrase of short trills
                q = T(.022 * pul)
                tr = np.clip(np.sin(TAU * 1 / .022 * q - 1.2), 0, 1) ** 1.5 * np.sin(np.pi * q / q[-1]) ** .5
                add(o, (np.sin(TAU * f * (1 + .006 * np.sin(TAU * 3 * q)) * q) + .18 * np.sin(TAU * 2 * f * q)) * tr, at, rng.uniform(.75, 1))
                at += .022 * pul + rng.uniform(.10, .16)
            at += rng.uniform(*rest)
        return room(o, .7, .16, 6500)[:n]
    for i, q in enumerate(((3950, 5, (.5, 1.3)), (4350, 8, (.9, 2.0)), (3550, 3, (.3, .9)))):
        save("cricket" + ("@%d" % i if i else ""), cricket(*q), .5, loop=True)


def flare():
    # what is left of your hearing after a very loud light: a bang, then one thin high note that will not go away
    L = 6.5; n = int(L * R); t = np.arange(n) / R
    x = np.zeros(n)
    for f, a, w in ((4310, 1., .13), (4333, .7, .21), (6480, .28, .09), (2155, .16, .17)):
        x += a * np.sin(TAU * f * t + .5 * np.sin(TAU * w * t)) * (.86 + .14 * np.sin(TAU * w * 3 * t))
    x *= np.minimum(1, t / .05) * np.exp(-t * .42) * np.clip((L - t) / 1.6, 0, 1)
    b = noise(.6, 300, 9000) * np.exp(-np.arange(int(.6 * R)) / R * 11)
    x = unit(x) * .55
    add(x, unit(b), 0., .9)
    save("earring", room(x, .8, .12, 9000)[:n], .42, fade=.6)


def horse():
    # one hoof at a time; who rides decides when the next one comes down (creature.gd: beats)
    def turf():      # a weight on earth: a short deep thump, a hollow cup on top of it, a little grit
        d = .26; t = T(d)
        f = rng.uniform(72, 84)
        x = np.sin(TAU * (f * t + 1.9 * (1 - np.exp(-t * 46)))) * np.exp(-t * 21) * 1.0
        x += struck([rng.uniform(205, 240), rng.uniform(330, 380), rng.uniform(560, 640)], [.50, .34, .12], [.030, .020, .010], d, .0015)
        x += noise(d, 140, 900) * np.exp(-t * 62) * 1.5
        x += noise(d, 900, 3200) * np.exp(-np.abs(t - .028) * 75) * .16
        return room(x, .35, .07, 2600)

    def clop():      # the same on stone: two halves of a coconut, as everybody knows
        d = .24; t = T(d)
        k = rng.uniform(.95, 1.06)
        x = struck([520 * k, 865 * k, 1310 * k, 2120 * k], [1., .72, .30, .12], [.030, .022, .013, .006], d, .0009)
        x += np.sin(TAU * 105 * t) * np.exp(-t * 32) * .45
        x += noise(d, 700, 4200) * np.exp(-t * 190) * .9
        return room(x, .5, .13, 5200)
    vary("hoofbeat", 5, turf, .62)
    vary("clop", 5, clop, .46)


for name in sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["magic", "body", "place", "day", "night", "village", "fight", "beds", "beams", "shows", "tales", "bolts", "barn", "taiko", "wolf", "ring", "hooks", "cellar", "weather", "flare", "horse"]:
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    globals()[name]()
    print("made", name)