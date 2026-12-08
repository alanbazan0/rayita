"""Genera la música del video (18 s, 120 BPM, Do mayor) con síntesis propia: sin licencias de terceros.
Uso: python3 make_music.py public/music.wav"""
import sys
import wave
import numpy as np

SR = 44100
BPM = 120
BEAT = 60 / BPM
DUR = 29.0
N = int(SR * DUR)
out = np.zeros(N)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def add(sig, t0):
    i = int(t0 * SR)
    if i >= N:
        return
    seg = sig[: N - i]
    out[i:i + len(seg)] += seg


def pluck(freq, dur=0.5, vol=0.22):
    t = np.arange(int(SR * dur)) / SR
    env = np.exp(-t * 7.0)
    wave_ = (np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * 2 * freq * t) * np.exp(-t * 12)
             + 0.12 * np.sin(2 * np.pi * 3 * freq * t) * np.exp(-t * 18))
    env[:150] *= np.linspace(0, 1, 150)
    return vol * wave_ * env


def pad(freqs, dur, vol=0.05):
    t = np.arange(int(SR * dur)) / SR
    env = np.minimum(1, t / 0.15) * np.minimum(1, (dur - t) / 0.3)
    s = sum(np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 1.004 * t) for f in freqs)
    return vol * s / len(freqs) * env


def kick(vol=0.45):
    t = np.arange(int(SR * 0.25)) / SR
    f = 120 * np.exp(-t * 18) + 45
    return vol * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 11)


def hat(vol=0.05):
    rng = np.random.default_rng(1)
    t = np.arange(int(SR * 0.05)) / SR
    return vol * rng.standard_normal(len(t)) * np.exp(-t * 80)


# Do - Sol - La menor - Fa  (cada acorde dura un compás de 4 tiempos)
chords = [
    ([48, 55, 64, 67, 72], [60, 64, 67, 72]),   # C
    ([43, 55, 62, 67, 71], [59, 62, 67, 71]),   # G
    ([45, 57, 64, 69, 72], [57, 60, 64, 69]),   # Am
    ([41, 53, 60, 65, 69], [57, 60, 65, 69]),   # F
]
bars = int(DUR / (4 * BEAT))
for bar in range(bars):
    bass_and_pad, arp = chords[bar % 4]
    t_bar = bar * 4 * BEAT
    add(pad([midi(n) for n in bass_and_pad[1:4]], 4 * BEAT, 0.06), t_bar)
    add(pluck(midi(bass_and_pad[0] - 12), 0.9, 0.30), t_bar)
    add(pluck(midi(bass_and_pad[0] - 12), 0.6, 0.22), t_bar + 2 * BEAT)
    for step in range(8):                    # arpegio en corcheas
        note = arp[[0, 1, 2, 3, 2, 1, 2, 3][step]]
        add(pluck(midi(note), 0.45, 0.20), t_bar + step * BEAT / 2)
    for beat in range(4):
        add(kick(), t_bar + beat * BEAT)
        add(hat(), t_bar + beat * BEAT + BEAT / 2)

# Fade de entrada y de salida
fade_in, fade_out = int(SR * 0.4), int(SR * 1.8)
out[:fade_in] *= np.linspace(0, 1, fade_in)
out[-fade_out:] *= np.linspace(1, 0, fade_out)
out = np.tanh(out * 1.4) * 0.85
pcm = (out * 32767).astype(np.int16)
with wave.open(sys.argv[1], 'wb') as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(pcm.tobytes())
print('listo', sys.argv[1], f'{DUR}s')
