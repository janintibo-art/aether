#!/usr/bin/env python3
"""Génère tous les sons d'AETHER (bruitages + musiques) par synthèse : aucun fichier externe.
Usage : python3 tools/gen_audio.py  -> écrit assets/audio/*.wav"""
import os, wave
import numpy as np
from scipy import signal

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
SR = 32000      # bruitages (mono)
MSR = 22050     # musiques (stéréo)
rng = np.random.default_rng(2478)


LOOPS = ("tk_hold", "spinner", "drone_hum")


def write(name, x, sr=SR, peak=0.9):
    x = np.asarray(x, dtype=np.float64)
    if x.ndim == 1 and name not in LOOPS:
        k = min(len(x) // 4, int(0.03 * sr))
        x = x.copy(); x[-k:] *= np.linspace(1, 0, k)
    m = np.max(np.abs(x)) + 1e-9
    x = x / m * peak
    os.makedirs(OUT, exist_ok=True)
    if x.ndim == 1:
        ch, data = 1, x
    else:
        ch, data = 2, x.T.reshape(-1)
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(ch); w.setsampwidth(2); w.setframerate(sr); w.writeframes(pcm.tobytes())


def t_(d, sr=SR):
    return np.arange(int(d * sr)) / sr


def env(n, a, d, sr=SR, curve=4.0):
    t = np.arange(n) / sr
    e = np.minimum(1.0, t / max(a, 1e-4))
    rel = np.clip((t - a) / max(d, 1e-4), 0, 1)
    return e * np.exp(-curve * rel) * (1 - rel) ** 0.5


def sweep(f0, f1, d, sr=SR, kind="exp"):
    n = int(d * sr)
    if kind == "exp":
        f = f0 * (f1 / f0) ** (np.arange(n) / n)
    else:
        f = np.linspace(f0, f1, n)
    return 2 * np.pi * np.cumsum(f) / sr


def noise(n):
    return rng.standard_normal(n)


def lp(x, fc, sr=SR, order=4):
    return signal.sosfilt(signal.butter(order, min(fc, sr * 0.45), "low", fs=sr, output="sos"), x)


def hp(x, fc, sr=SR, order=2):
    return signal.sosfilt(signal.butter(order, fc, "high", fs=sr, output="sos"), x)


def bp(x, lo, hi, sr=SR, order=2):
    return signal.sosfilt(signal.butter(order, [lo, min(hi, sr * 0.45)], "band", fs=sr, output="sos"), x)


def moving_bp(x, centers, q=1.5, sr=SR, block=256):
    """Filtre passe-bande dont la fréquence centrale suit 'centers' (par bloc)."""
    out = np.zeros_like(x)
    for i in range(0, len(x), block):
        c = float(centers[min(i, len(centers) - 1)])
        lo, hi = max(30.0, c / (1 + 1 / q)), min(sr * 0.45, c * (1 + 1 / q))
        sos = signal.butter(2, [lo, hi], "band", fs=sr, output="sos")
        seg = x[max(0, i - 512):i + block]
        y = signal.sosfilt(sos, seg)
        out[i:i + block] = y[-len(x[i:i + block]):]
    return out


def reverb(x, sr=SR, length=1.6, mix=0.3, seed=1):
    r = np.random.default_rng(seed)
    n = int(length * sr)
    ir = r.standard_normal(n) * np.exp(-np.arange(n) / sr * 6.0 / length)
    ir = lp(ir, 6000, sr)
    ir[0] = 0
    dry = np.concatenate([x, np.zeros(n)])
    wet = np.zeros(len(dry))
    w = signal.fftconvolve(x, ir)
    wet[:min(len(w), len(dry))] = w[:len(dry)]
    wet = wet / (np.max(np.abs(wet)) + 1e-9) * np.max(np.abs(x))
    return dry * (1 - mix) + wet * mix


def pad(x, d, sr=SR):
    return np.concatenate([x, np.zeros(int(d * sr))])


def bell(f, d, sr=SR, ratio=(1, 2.76, 5.4, 8.93), amps=(1, 0.5, 0.25, 0.12)):
    t = t_(d, sr)
    s = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * (2.0 + r * 1.5)) for r, a in zip(ratio, amps))
    return s * np.minimum(1, t / 0.003)


# ============================================================ Bruitages

def sfx():
    # Télékinésie
    d = 0.55; t = t_(d)
    s = np.sin(sweep(380, 1250, d)) * 0.6 + np.sin(sweep(760, 2500, d)) * 0.25
    s += moving_bp(noise(len(t)), np.geomspace(500, 4000, len(t)), 2.0) * 0.5
    write("tk_grab", reverb(s * env(len(t), 0.05, 0.5), mix=0.35))

    d = 2.0; t = t_(d)
    trem = 0.75 + 0.25 * np.sin(2 * np.pi * 6 * t)
    s = (np.sin(2 * np.pi * 110 * t) + 0.5 * np.sin(2 * np.pi * 220 * t) + 0.2 * np.sin(2 * np.pi * 331 * t)) * trem
    nz = np.fft.irfft(np.fft.rfft(noise(len(t))) * (np.abs(np.fft.rfftfreq(len(t), 1 / SR) - 900) < 300))
    write("tk_hold", s + nz * 3.0, peak=0.6)

    d = 0.45; t = t_(d)
    s = moving_bp(noise(len(t)), np.geomspace(2200, 300, len(t)), 1.5)
    write("tk_release", reverb(s * env(len(t), 0.02, 0.4), mix=0.25))

    # Lame
    d = 0.32; t = t_(d)
    c = 700 + 2200 * np.sin(np.pi * np.arange(len(t)) / len(t))
    s = moving_bp(noise(len(t)), c, 2.5) + 0.15 * np.sin(sweep(900, 600, d))
    write("blade_swing", s * env(len(t), 0.06, 0.26, curve=2.0))

    d = 0.45; t = t_(d)
    ph = sweep(260, 70, d)
    saw = 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    s = lp(saw, 3000) * 0.7 + hp(noise(len(t)), 1500) * np.exp(-t * 30) * 0.8
    crack = (rng.random(len(t)) > 0.995) * rng.standard_normal(len(t)) * 3
    write("blade_hit", reverb((s + lp(crack, 8000)) * env(len(t), 0.002, 0.4), mix=0.2))

    d = 1.4; n = int(d * SR); s = np.zeros(n)
    for _ in range(55):
        st = int(rng.random() ** 2 * 0.5 * SR)
        b = bell(rng.uniform(2000, 7500), 0.5) * rng.uniform(0.2, 1.0)
        s[st:st + len(b)] += b[:n - st]
    s += hp(noise(n), 2500) * np.exp(-t_(d) * 14) * 1.2
    write("barrier_cut", reverb(s, mix=0.3))

    # Bouclier
    d = 0.5; t = t_(d)
    ph = sweep(70, 150, d)
    s = np.sin(ph) + 0.5 * np.sign(np.sin(ph * 2)) * 0.3 + bp(noise(len(t)), 300, 900) * 0.6
    write("shield_on", lp(s, 2500) * env(len(t), 0.08, 0.42, curve=1.5), peak=0.7)
    d = 0.3; t = t_(d)
    s = np.sin(sweep(150, 60, d)) + bp(noise(len(t)), 200, 700) * 0.4
    write("shield_off", s * env(len(t), 0.01, 0.28), peak=0.5)
    d = 0.7; t = t_(d)
    s = bell(720, d, ratio=(1, 2.32, 4.25, 6.63), amps=(1, 0.7, 0.4, 0.2)) + hp(noise(len(t)), 3000) * np.exp(-t * 60)
    write("shield_block", reverb(s, mix=0.3))

    # Tirs, impacts, explosions
    d = 0.38; t = t_(d)
    s = np.sin(sweep(1600, 260, d)) + 0.4 * np.sin(sweep(3200, 520, d)) + 0.2 * np.sin(sweep(800, 130, d))
    write("orb_fire", reverb(s * env(len(t), 0.003, 0.35), mix=0.2))

    d = 0.6; t = t_(d)
    s = np.sin(sweep(110, 40, d)) * 1.2 + np.tanh(lp(noise(len(t)), 1800) * 3) * 0.6
    write("hurt", s * env(len(t), 0.003, 0.55))

    d = 1.8; t = t_(d)
    s = lp(noise(len(t)), 900) * np.exp(-t * 3.0) * 2.0 + np.sin(sweep(90, 30, d)) * np.exp(-t * 4.0) * 1.5
    crack = (rng.random(len(t)) > 0.985) * rng.standard_normal(len(t)) * np.exp(-t * 3)
    s += hp(crack, 1500) * 2.0
    write("explosion", reverb(np.tanh(s * 1.5), mix=0.25, length=2.0))

    d = 2.2; t = t_(d)
    s = sum(np.sin(sweep(f, f * 0.25, d)) for f in (440, 554, 659)) * np.exp(-t * 1.2)
    s += moving_bp(noise(len(t)), np.geomspace(4000, 200, len(t)), 2.0) * 0.6
    write("die", reverb(s * env(len(t), 0.01, 2.1, curve=1.5), mix=0.45, length=2.5))

    # Socle, portails, gravité, temps
    d = 2.4; n = int(d * SR); s = np.zeros(n)
    for i, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        b = bell(f, 1.8, ratio=(1, 2.0, 3.01, 4.2), amps=(1, 0.35, 0.18, 0.08))
        st = int(i * 0.09 * SR)
        s[st:st + len(b)] += b[:n - st]
    write("chime", reverb(s, mix=0.4, length=2.2))

    d = 2.8; t = t_(d)
    s = sum(np.sin(2 * np.pi * f * t * (1 + 0.3 * t / d)) for f in (220, 277.2, 329.6, 440)) * (t / d) ** 2
    s += moving_bp(noise(len(t)), np.geomspace(300, 6000, len(t)), 2.0) * (t / d) ** 1.5 * 0.8
    write("portal_open", reverb(s * env(len(t), 2.4, 0.4), mix=0.4, length=2.5))

    d = 2.0; t = t_(d)
    c = 400 + 3000 * np.exp(-t * 1.5) * (1 + 0.5 * np.sin(2 * np.pi * 5 * t))
    s = moving_bp(noise(len(t)), c, 3.0) + 0.5 * np.sin(sweep(900, 120, d))
    write("portal_enter", reverb(s * env(len(t), 0.15, 1.8, curve=2.0), mix=0.45, length=2.5))

    d = 1.3; t = t_(d)
    s = lp(noise(len(t)), 500) * 2 + np.sin(sweep(35, 110, d)) * 1.2 + np.sin(sweep(70, 220, d)) * 0.4
    write("gravity", reverb(s * env(len(t), 0.5, 0.8, curve=2.0), mix=0.35))

    d = 0.9; t = t_(d)
    s = sum(np.sin(sweep(f, f / 2, d)) for f in (330, 440, 554)) + lp(noise(len(t)), 600) * 0.6
    s = moving_bp(s, np.geomspace(4000, 300, len(t)), 0.6)
    write("slow_start", reverb(s * env(len(t), 0.02, 0.85, curve=1.5), mix=0.3))
    d = 0.7; t = t_(d)
    s = sum(np.sin(sweep(f / 2, f, d)) for f in (330, 440, 554))
    write("slow_end", reverb(s * env(len(t), 0.25, 0.45), mix=0.3), peak=0.7)

    d = 1.0; t = t_(d)
    s = sum(np.sin(sweep(f, f * 3, d)) * 0.4 for f in (600, 900, 1350)) + moving_bp(noise(len(t)), np.geomspace(500, 5000, len(t)), 2.0)
    write("warp", reverb(s * env(len(t), 0.05, 0.9, curve=2.5), mix=0.35))

    d = 1.1; t = t_(d)
    s = np.sin(sweep(130, 45, d)) * np.exp(-t * 7) * 1.5 + lp(noise(len(t)), 2000) * np.exp(-t * 40)
    for f in (880, 1318.5):
        s += bell(f, d, ratio=(1, 2.0, 3.0), amps=(0.4, 0.15, 0.06))
    write("snap", reverb(s, mix=0.3))

    d = 0.12; t = t_(d)
    s = np.sin(sweep(1150, 1500, d)) * env(len(t), 0.004, 0.11)
    write("blip", s, peak=0.35)

    # Boucles 3D (nombre entier de cycles pour boucler sans clic)
    d = 1.0; t = t_(d)
    whirl = 0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 4 * t))
    nz = np.fft.irfft(np.fft.rfft(noise(len(t))) * np.exp(-((np.fft.rfftfreq(len(t), 1 / SR) - 1400) / 700) ** 2))
    s = nz * 25 * whirl + np.sin(2 * np.pi * 70 * t) * 0.5 + np.sin(2 * np.pi * 140 * t) * 0.2
    write("spinner", s, peak=0.7)

    d = 1.0; t = t_(d)
    ph = 2 * np.pi * 140 * t
    saw = 2 * ((140 * t) % 1.0) - 1 + 2 * ((141 * t) % 1.0) - 1
    spec = np.fft.rfft(saw) * (np.fft.rfftfreq(len(t), 1 / SR) < 900)
    s = np.fft.irfft(spec) * (0.8 + 0.2 * np.sin(2 * np.pi * 3 * t))
    write("drone_hum", s, peak=0.5)

    # Fin du jeu
    d = 7.0; t = t_(d)
    s = np.zeros(len(t))
    for f in (110, 164.8, 220, 277.2, 329.6, 440, 554.4, 659.3):
        detune = 1 + rng.uniform(-0.003, 0.003)
        s += np.sin(2 * np.pi * f * detune * t + np.sin(2 * np.pi * 0.2 * t))
    s *= np.minimum(1, t / 3.0) * np.minimum(1, (d - t) / 2.5)
    write("ending", reverb(s, mix=0.5, length=3.0))


# ============================================================ Musiques (rendu circulaire : boucle parfaite)

class Loop:
    def __init__(self, seconds):
        self.n = int(round(seconds * MSR))
        self.buf = np.zeros((2, self.n))

    def place(self, sig, start, pan=0.0, gain=1.0):
        st = int(round(start * MSR)) % self.n
        l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        idx = (st + np.arange(len(sig))) % self.n
        np.add.at(self.buf[0], idx, sig * l * gain)
        np.add.at(self.buf[1], idx, sig * r * gain)

    def reverb(self, length=3.5, mix=0.4):
        out = np.zeros_like(self.buf)
        for ch in range(2):
            r = np.random.default_rng(100 + ch)
            m = int(length * MSR)
            ir = r.standard_normal(m) * np.exp(-np.arange(m) / MSR * 6.0 / length)
            ir = lp(ir, 5000, MSR)
            ir_full = np.zeros(self.n); ir_full[:m] = ir
            wet = np.fft.irfft(np.fft.rfft(self.buf[ch]) * np.fft.rfft(ir_full), self.n)
            wet *= np.max(np.abs(self.buf[ch])) / (np.max(np.abs(wet)) + 1e-9)
            out[ch] = self.buf[ch] * (1 - mix) + wet * mix
        self.buf = out

    def add_noise_bed(self, lo, hi, gain, lfo_cycles=3, seed=7):
        r = np.random.default_rng(seed)
        f = np.fft.rfftfreq(self.n, 1 / MSR)
        shape = ((f > lo) & (f < hi)).astype(float)
        t = np.arange(self.n) / self.n
        for ch in range(2):
            nz = np.fft.irfft(np.fft.rfft(r.standard_normal(self.n)) * shape, self.n)
            nz /= np.max(np.abs(nz)) + 1e-9
            lfo = 0.55 + 0.45 * np.sin(2 * np.pi * lfo_cycles * t + ch * 1.3)
            self.buf[ch] += nz * lfo * gain

    def write(self, name):
        write(name, self.buf, sr=MSR, peak=0.55)


def note(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def pad_note(f, d, cutoff=1400, detune=0.004, att=2.0, rel=2.5, wave="saw"):
    t = np.arange(int((d + rel) * MSR)) / MSR
    s = np.zeros(len(t))
    for k in (-1, 0, 1):
        ff = f * (1 + k * detune)
        ph = (ff * t + rng.random()) % 1.0
        s += (2 * ph - 1) if wave == "saw" else np.sin(2 * np.pi * ph)
    s = lp(s, cutoff, MSR, order=2)
    e = np.minimum(1, t / att) * np.clip((d + rel - t) / rel, 0, 1)
    return s * e


def pluck(f, d=1.6, bright=0.5):
    n = int(d * MSR); p = max(2, int(MSR / f))
    buf = rng.uniform(-1, 1, p)
    out = np.zeros(n)
    for i in range(n):
        v = buf[i % p]
        out[i] = v
        buf[i % p] = (v + buf[(i + 1) % p]) * 0.5 * (0.994 + 0.005 * bright)
    return lp(out, 4000, MSR)


def soft_bell(f, d=2.5):
    t = np.arange(int(d * MSR)) / MSR
    return (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2.01 * t) + 0.1 * np.sin(2 * np.pi * f * 3.0 * t)) * np.exp(-t * 2.2) * np.minimum(1, t / 0.005)


def music():
    saved = rng.bit_generator.state
    # Menu titre : thème lent et ample (la majeur), cloches et chœur doux
    L = Loop(32.0)
    chords = [[45, 52, 57, 61, 64], [41, 48, 53, 57, 64], [38, 50, 54, 57, 62], [40, 52, 56, 59, 64]]
    for i, ch in enumerate(chords):
        for m in ch:
            L.place(pad_note(note(m), 8.0, cutoff=1300, att=3.0, rel=3.5), i * 8.0, pan=rng.uniform(-0.6, 0.6), gain=0.15)
            L.place(pad_note(note(m + 12), 8.0, cutoff=2200, att=3.5, rel=3.0, wave="sine"), i * 8.0 + 0.5, pan=rng.uniform(-0.8, 0.8), gain=0.05)
    theme = [76, 73, 69, 71, 72, 69, 74, 76]
    for k, m in enumerate(theme):
        L.place(soft_bell(note(m), 3.5), 2.0 + k * 4.0, pan=0.3 * np.sin(k), gain=0.2)
        L.place(soft_bell(note(m + 12), 2.5), 2.0 + k * 4.0 + 1.5, pan=-0.3 * np.sin(k), gain=0.06)
    L.reverb(4.5, 0.5)
    L.add_noise_bed(250, 1400, 0.035, 2, seed=3)
    L.write("music_0")
    rng.bit_generator.state = saved  # les musiques des mondes restent identiques

    # Monde 1 — Jardins célestes : ré lydien, nappes lumineuses, carillons, vent
    L = Loop(32.0)
    chords = [[50, 57, 61, 64, 66], [47, 54, 57, 61, 64], [43, 50, 54, 57, 61], [45, 52, 57, 59, 64]]
    for i, ch in enumerate(chords):
        for m in ch:
            L.place(pad_note(note(m), 8.0, cutoff=1600, att=2.5, rel=3.0), i * 8.0, pan=rng.uniform(-0.5, 0.5), gain=0.16)
    scale = [62, 64, 66, 68, 69, 71, 73, 74, 76, 78, 81]
    for k in range(26):
        L.place(soft_bell(note(scale[rng.integers(len(scale))] + 12)), rng.uniform(0, 32), pan=rng.uniform(-0.8, 0.8), gain=0.12)
    L.reverb(4.0, 0.45)
    L.add_noise_bed(200, 1200, 0.05, 2)
    L.write("music_1")

    # Monde 2 — Cité silencieuse : do mineur, basse pulsée, tintements métalliques
    L = Loop(32.0)
    bpm = 90; beat = 60 / bpm
    prog = [[36, 48, 51, 55], [32, 44, 48, 51], [29, 41, 44, 48], [31, 43, 47, 50]]
    bar = 32.0 / 4
    for i, ch in enumerate(prog):
        for m in ch[1:]:
            L.place(pad_note(note(m), bar, cutoff=900, att=1.5, rel=2.0), i * bar, pan=rng.uniform(-0.6, 0.6), gain=0.16)
        nb = int(bar / (beat / 2))
        for k in range(nb):
            tt = np.arange(int(0.3 * MSR)) / MSR
            b = np.sin(2 * np.pi * note(ch[0]) * tt) * np.exp(-tt * 9) + 0.3 * np.sin(2 * np.pi * note(ch[0]) * 2 * tt) * np.exp(-tt * 14)
            L.place(b, i * bar + k * beat / 2, gain=0.22 if k % 2 == 0 else 0.12)
    for k in range(14):
        tt = np.arange(int(2.0 * MSR)) / MSR
        f = rng.choice([note(75), note(79), note(84), note(87)])
        s = (np.sin(2 * np.pi * f * tt) + 0.6 * np.sin(2 * np.pi * f * 2.76 * tt)) * np.exp(-tt * 3)
        L.place(s, rng.uniform(0, 32), pan=rng.uniform(-0.9, 0.9), gain=0.05)
    L.reverb(3.0, 0.4)
    L.add_noise_bed(60, 300, 0.04, 1)
    L.write("music_2")

    # Monde 3 — Profondeurs de cristal : bourdon grave, éclats de cristal, gouttes
    L = Loop(32.0)
    for m, g in ((40, 0.2), (47, 0.14), (52, 0.08)):
        L.place(pad_note(note(m), 32.0, cutoff=500, att=4.0, rel=4.0, wave="sine"), 0, gain=g)
    for i, ch in enumerate([[64, 66, 71], [60, 64, 67, 71]]):
        for m in ch:
            L.place(pad_note(note(m), 16.0, cutoff=1100, att=4.0, rel=4.0), i * 16.0, pan=rng.uniform(-0.7, 0.7), gain=0.08)
    for k in range(30):
        f = note(rng.choice([76, 78, 83, 85, 88, 90, 95]))
        L.place(soft_bell(f, 3.0), rng.uniform(0, 32), pan=rng.uniform(-1, 1), gain=0.07)
    for k in range(18):
        tt = np.arange(int(0.12 * MSR)) / MSR
        f0 = rng.uniform(900, 1700)
        drip = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2.5 * tt / 0.12)) / MSR) * np.exp(-tt * 40)
        L.place(drip, rng.uniform(0, 32), pan=rng.uniform(-1, 1), gain=0.1)
    L.reverb(5.0, 0.55)
    L.write("music_3")

    # Monde 4 — Désert inversé : ré phrygien, cordes pincées, vent, tambour sourd
    L = Loop(32.0)
    L.place(pad_note(note(38), 32.0, cutoff=400, att=3.0, rel=3.0), 0, gain=0.18)
    L.place(pad_note(note(45), 32.0, cutoff=600, att=3.0, rel=3.0), 0, gain=0.1)
    phry = [62, 63, 65, 67, 69, 70, 72, 74, 75, 77]
    bpm = 75; beat = 60 / bpm
    nbeats = int(32.0 / beat)
    pos = 4
    for k in range(nbeats * 2):
        if rng.random() < 0.42:
            pos = int(np.clip(pos + rng.integers(-2, 3), 0, len(phry) - 1))
            L.place(pluck(note(phry[pos])), k * beat / 2, pan=rng.uniform(-0.5, 0.5), gain=0.16)
    for k in range(nbeats):
        if k % 2 == 0 or rng.random() < 0.25:
            tt = np.arange(int(0.5 * MSR)) / MSR
            drum = np.sin(2 * np.pi * np.cumsum(90 * np.exp(-tt * 6) + 45) / MSR) * np.exp(-tt * 7)
            L.place(drum, k * beat, gain=0.3 if k % 4 == 0 else 0.18)
    L.reverb(3.0, 0.35)
    L.add_noise_bed(300, 2500, 0.07, 3, seed=11)
    L.write("music_4")

    # Monde 5 — Cœur de l'Aether : la mineur, arpèges électriques, nappe chorale
    bpm = 100; beat = 60 / bpm
    secs = beat * 4 * 12
    L = Loop(secs)
    prog = [[57, 60, 64, 69], [53, 57, 60, 65], [48, 52, 55, 60], [55, 59, 62, 67]]
    bar = beat * 4
    for b in range(12):
        ch = prog[b % 4]
        if b % 1 == 0:
            for m in ch:
                L.place(pad_note(note(m - 12), bar, cutoff=1200, att=0.8, rel=1.5), b * bar, pan=rng.uniform(-0.6, 0.6), gain=0.09)
        for s16 in range(16):
            m = ch[(s16 * 3) % 4] + (12 if s16 % 8 >= 4 else 0)
            tt = np.arange(int(beat / 4 * 1.8 * MSR)) / MSR
            ph = (note(m) * tt) % 1.0
            sq = np.where(ph < 0.5, 1.0, -1.0)
            arp = lp(sq, 1800 + 1400 * np.sin(np.pi * (b % 4 + s16 / 16) / 4), MSR, order=2) * np.exp(-tt * 14)
            L.place(arp, b * bar + s16 * beat / 4, pan=0.5 * np.sin(s16), gain=0.08 if b >= 4 else 0.04)
        for q in range(4):
            tt = np.arange(int(0.4 * MSR)) / MSR
            sub = np.sin(2 * np.pi * note(ch[0] - 24) * tt) * np.exp(-tt * 6)
            L.place(sub, b * bar + q * beat, gain=0.25)
    L.reverb(3.5, 0.4)
    L.add_noise_bed(3000, 9000, 0.012, 6, seed=21)
    L.write("music_5")


if __name__ == "__main__":
    sfx()
    music()
    print("ok :", sorted(os.listdir(OUT)))
