#!/usr/bin/env python3
"""Zargonya ses efektleri ve müziği: hepsi koddan sentezlenir (telif derdi yok).

Kullanım: python3 tools/ses_uret.py   →  assets/audio/*.ogg

Kağıt teması: hışırtı, katlama, sayfa çevirme, mühür, kağıt uçak vınlaması, bozuk para,
kalimba/müzik kutusu tınısında başarı ezgisi ve sakin, döngülü bir ana müzik.
"""
import os
import subprocess
import tempfile
import wave

import numpy as np
from scipy import signal

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(1923)


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env_exp(n, tau, attack=0.002):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t / tau)


def band(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lowpass(x, f, order=2):
    sos = signal.butter(order, f, btype="low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def highpass(x, f, order=2):
    sos = signal.butter(order, f, btype="high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def noise(n):
    return rng.standard_normal(n)


def norm(x, peak=0.7):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def fade(x, ms_in=2, ms_out=20):
    n_in = int(SR * ms_in / 1000)
    n_out = int(SR * ms_out / 1000)
    y = x.copy()
    if n_in:
        y[:n_in] *= np.linspace(0, 1, n_in)
    if n_out:
        y[-n_out:] *= np.linspace(1, 0, n_out)
    return y


def save(name, x, stereo_width=0.0, quality=5):
    os.makedirs(OUT, exist_ok=True)
    x = np.clip(x, -1, 1)
    if stereo_width > 0:
        d = int(SR * 0.0007 * stereo_width)
        left = x
        right = np.concatenate([np.zeros(d), x[: len(x) - d]])
        data = np.stack([left, right], axis=1)
        ch = 2
    else:
        data = x[:, None]
        ch = 1
    pcm = (data * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    with wave.open(path, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    out = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", str(quality), out], check=True)
    os.remove(path)
    print("yazıldı", out, "%.2f sn" % (len(x) / SR))


# --- Efektler -----------------------------------------------------------------

def kagit():
    """Kağıt hışırtısı: çatırtılı, bant geçiren gürültü."""
    n = int(SR * 0.28)
    crackle = np.abs(noise(n)) ** 3
    crackle = lowpass(crackle, 60)
    crackle = crackle / crackle.max()
    x = band(noise(n), 1800, 7000) * (0.25 + crackle)
    x *= env_exp(n, 0.12, 0.01)
    return fade(norm(x, 0.55))


def kat():
    """Katlama: keskin bir kâğıt 'çıt' ve parmakla bastırılan yumuşak tok ses."""
    n = int(SR * 0.2)
    t = np.arange(n) / SR
    snap = highpass(noise(n), 3000) * env_exp(n, 0.012)
    thock = np.sin(2 * np.pi * (180 - 60 * t / 0.2) * t) * env_exp(n, 0.04, 0.003)
    rub = band(noise(n), 1500, 5000) * env_exp(n, 0.07, 0.02) * 0.3
    return fade(norm(snap * 0.8 + thock * 0.6 + rub, 0.6))


def sayfa():
    """Sayfa çevirme: kesim frekansı kayan hışırtı."""
    n = int(SR * 0.38)
    x = noise(n)
    out = np.zeros(n)
    hop = 512
    for i in range(0, n, hop):
        k = i / n
        lo = 900 + 2500 * k
        seg = band(x[max(0, i - 2048): i + hop], lo, min(lo * 2.4, 16000))[-hop:]
        out[i: i + len(seg)] = seg[: n - i]
    e = np.sin(np.pi * np.linspace(0, 1, n)) ** 1.5
    return fade(norm(out * e, 0.5), 3, 40)


def tik():
    """Düğme: minik kağıt tıkı."""
    n = int(SR * 0.06)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * 1900 * t) * env_exp(n, 0.008) + highpass(noise(n), 4000) * env_exp(n, 0.004) * 0.6
    return fade(norm(x, 0.45), 0, 8)


def muhur():
    """Mühür: tok bir gümleme ve kâğıda çarpan şaplak."""
    n = int(SR * 0.4)
    t = np.arange(n) / SR
    f = 110 * np.exp(-t * 9) + 45
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * env_exp(n, 0.09, 0.002)
    slap = band(noise(n), 800, 4000) * env_exp(n, 0.02)
    return fade(norm(thump + slap * 0.7, 0.75))


def vuss():
    """Kağıt uçak: merkezi kayan rüzgâr vınlaması."""
    n = int(SR * 0.75)
    x = noise(n)
    out = np.zeros(n)
    hop = 512
    for i in range(0, n, hop):
        k = i / n
        c = 450 + 1300 * np.sin(np.pi * k) ** 1.2
        seg = band(x[max(0, i - 2048): i + hop], c * 0.7, c * 1.4)[-hop:]
        out[i: i + len(seg)] = seg[: n - i]
    e = np.sin(np.pi * np.linspace(0, 1, n) ** 0.7) ** 2
    return fade(norm(out * e, 0.55), 5, 60)


def para():
    """Bozuk para: iki inharmonik metal tını, iki kez."""
    n = int(SR * 0.45)
    x = np.zeros(n)
    for start, amp in [(0, 1.0), (0.09, 0.7)]:
        s = int(SR * start)
        m = n - s
        t = np.arange(m) / SR
        tone = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(2650, 1), (3980, 0.6), (5300, 0.3)])
        x[s:] += tone * env_exp(m, 0.08) * amp
    return fade(norm(x, 0.45))


def kalimba_note(freq, dur, amp=1.0, tau=0.9, tine_amp=0.35):
    n = int(SR * dur)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * freq * t) + 0.25 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / (tau * 0.3))
    tine = tine_amp * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t / 0.03)
    return (body + tine) * env_exp(n, tau, 0.003) * amp


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def basari():
    """Başarı: kalimbada yükselen arpej."""
    notes = [72, 76, 79, 84]
    n = int(SR * 1.2)
    x = np.zeros(n)
    for i, m in enumerate(notes):
        s = int(SR * i * 0.085)
        note = kalimba_note(midi(m), 1.2 - i * 0.085, 0.9 - i * 0.1, 0.5)
        x[s: s + len(note)] += note[: n - s]
    return fade(norm(x, 0.6), 0, 80)


def olmadi():
    """Olmadı: boğuk, inen iki nota."""
    n = int(SR * 0.7)
    x = np.zeros(n)
    for i, m in enumerate([64, 59]):
        s = int(SR * i * 0.16)
        note = kalimba_note(midi(m), 0.6, 0.8, 0.25)
        x[s: s + len(note)] += note[: n - s]
    return fade(norm(lowpass(x, 1800), 0.5), 0, 60)


def zar():
    """Zar: masada yuvarlanan küçük tok vuruşlar."""
    n = int(SR * 0.55)
    x = np.zeros(n)
    times = [0.0, 0.07, 0.15, 0.22, 0.31, 0.37, 0.44]
    for i, tt in enumerate(times):
        s = int(SR * tt)
        m = int(SR * 0.05)
        t = np.arange(m) / SR
        hit = np.sin(2 * np.pi * (900 + 300 * rng.random()) * t) * env_exp(m, 0.01) + highpass(noise(m), 2500) * env_exp(m, 0.004) * 0.5
        x[s: s + m] += hit * (1 - i * 0.1)
    return fade(norm(x, 0.5))


def konfeti():
    """Konfeti: rastgele, yüksek pırıltı tıngırtıları."""
    n = int(SR * 0.8)
    x = np.zeros(n)
    scale = [84, 86, 88, 91, 93, 96]
    for i in range(9):
        s = int(SR * rng.uniform(0, 0.45))
        note = kalimba_note(midi(scale[rng.integers(len(scale))]), 0.35, rng.uniform(0.3, 0.7), 0.12)
        x[s: s + len(note)] += note[: n - s]
    return fade(norm(x, 0.4), 0, 60)


def hafta():
    """Haftayı geç: kısa kâğıt kaydırma."""
    n = int(SR * 0.22)
    x = band(noise(n), 1200, 4500) * np.sin(np.pi * np.linspace(0, 1, n)) ** 2
    return fade(norm(x, 0.35))


def son():
    """Hayatın sonu: yavaş, sıcak bir kapanış ezgisi."""
    n = int(SR * 3.5)
    x = np.zeros(n)
    seq = [(0.0, 67), (0.45, 64), (0.9, 60), (1.5, 62), (2.1, 60)]
    for st, m in seq:
        s = int(SR * st)
        note = kalimba_note(midi(m), 2.0, 0.8, 1.1)
        x[s: s + len(note)] += note[: n - s]
    pad = sum(np.sin(2 * np.pi * midi(m) * t_axis(3.5)) for m in [48, 55, 64]) * 0.12
    pad *= np.sin(np.pi * np.linspace(0, 1, n)) ** 2
    return fade(norm(x + lowpass(pad, 900), 0.55), 5, 400)


# --- Müzik ----------------------------------------------------------------------

def muzik():
    """Ana müzik: 76 BPM, Do majör pentatonik kalimba ezgisi, yumuşak pad ve bas.
    Dört akorluk döngü (C - Am - F - G) üç kez, ezgi her turda biraz değişir. Kuyruklar başa
    sarılır, böylece döngü kesintisiz dönüyor."""
    bpm = 76
    beat = 60 / bpm
    bar = beat * 4
    chords = [[48, 52, 55], [45, 48, 52], [41, 45, 48], [43, 47, 50]]
    rounds = 3
    bars_per_chord = 2
    total_bars = len(chords) * bars_per_chord * rounds
    n = int(SR * bar * total_bars)
    x = np.zeros(n + SR * 4)
    penta = [60, 62, 64, 67, 69, 72, 74, 76, 79]
    melody_rng = np.random.default_rng(76)
    last = 4
    for b in range(total_bars):
        chord = chords[(b // bars_per_chord) % len(chords)]
        rnd = b // (len(chords) * bars_per_chord)
        t0 = b * bar
        # Pad: yavaş açılan akor
        if b % bars_per_chord == 0:
            dur = bar * bars_per_chord
            m = int(SR * (dur + 1.5))
            tt = np.arange(m) / SR
            att = np.clip(tt / 0.8, 0, 1)
            rel = np.clip((dur + 1.5 - tt) / 1.5, 0, 1)
            pad = sum(np.sin(2 * np.pi * midi(c + 12) * tt) * (1 + 0.003 * np.sin(2 * np.pi * 0.3 * tt)) for c in chord)
            pad = lowpass(pad, 1100) * att * rel * 0.055
            s = int(SR * t0)
            x[s: s + m] += pad
            # Bas: kök nota, iki kez
            for k in range(2):
                bn = kalimba_note(midi(chord[0] - 12) * 1.0, 1.6, 0.35, 0.8)
                s2 = int(SR * (t0 + k * bar))
                x[s2: s2 + len(bn)] += lowpass(bn, 500)
        # Ezgi: sekizlikler, güçlü vuruşlarda akor notası, arada boşluklar
        steps = 8
        for st in range(steps):
            strong = st % 4 == 0
            density = [0.55, 0.7, 0.62][rnd]
            if not strong and melody_rng.random() > density:
                continue
            if strong:
                cands = [i for i, p in enumerate(penta) if (p % 12) in [c % 12 for c in chord]]
                last = min(cands, key=lambda i: abs(i - last) + melody_rng.random() * 2)
            else:
                last = int(np.clip(last + melody_rng.choice([-2, -1, -1, 1, 1, 2]), 0, len(penta) - 1))
            amp = (0.5 if strong else 0.33) * (0.9 + 0.2 * melody_rng.random())
            note = kalimba_note(midi(penta[last]), 1.4, amp, 0.7, tine_amp=0.12)
            s = int(SR * (t0 + st * beat / 2 + melody_rng.normal(0, 0.006)))
            x[s: s + len(note)] += note
        # Hafif kâğıt hışırtısı ritmi (2. ve 4. vuruş)
        for k in [1, 3]:
            m = int(SR * 0.09)
            sh = band(noise(m), 4000, 9000) * env_exp(m, 0.03, 0.005) * 0.035
            s = int(SR * (t0 + k * beat))
            x[s: s + m] += sh
    # Kuyruğu başa sar: döngü kesintisiz
    tail = x[n:]
    x = x[:n]
    x[: len(tail)] += tail
    # Biraz oda yankısı
    ir_n = int(SR * 1.2)
    ir = noise(ir_n) * np.exp(-np.arange(ir_n) / SR / 0.35) * 0.02
    wet = signal.fftconvolve(x, ir)[: n]
    wrap = signal.fftconvolve(x[-ir_n:], ir)[ir_n:]
    wet[: len(wrap)] += wrap
    y = x + wet * 0.6
    return norm(y, 0.45)


def main():
    for name, fn in [("kagit", kagit), ("kat", kat), ("sayfa", sayfa), ("tik", tik), ("muhur", muhur),
                     ("vuss", vuss), ("para", para), ("basari", basari), ("olmadi", olmadi), ("zar", zar),
                     ("konfeti", konfeti), ("hafta", hafta), ("son", son)]:
        save(name, fn(), stereo_width=0.0)
    save("muzik_ana", muzik(), stereo_width=1.0, quality=4)


if __name__ == "__main__":
    main()
