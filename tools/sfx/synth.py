#!/usr/bin/env python3
"""Synthesize PartyPlay UI sound effects (stdlib only).

Output: packages/ui_kit/assets/sfx/<name>.wav
Format: 44.1 kHz, 16-bit, mono PCM. Every clip is < 600 ms (SFX policy, see
docs/design/DESIGN_SYSTEM.md). Peaks are normalized to -6 dBFS.

Usage:
    python3 tools/sfx/synth.py            # writes into packages/ui_kit/assets/sfx/
    python3 tools/sfx/synth.py /some/dir  # custom output directory

Deterministic: the noise generator is seeded per clip, so re-running yields identical bytes.
"""

import math
import os
import random
import struct
import sys
import wave

SR = 44100
PEAK = 0.5  # -6 dBFS

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DEFAULT_OUT = os.path.join(ROOT, "packages", "ui_kit", "assets", "sfx")


def note(name):
    """Frequency in Hz for a note name like 'C5', 'A#4'."""
    names = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6,
             "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
    octave = int(name[-1])
    semis = names[name[:-1]] + (octave - 4) * 12 - 9  # A4 = 0
    return 440.0 * (2.0 ** (semis / 12.0))


def n_samples(seconds):
    return int(round(seconds * SR))


def osc(kind, phase):
    if kind == "sine":
        return math.sin(phase)
    if kind == "tri":
        # Triangle from phase in radians.
        x = (phase / (2 * math.pi)) % 1.0
        return 4.0 * abs(x - 0.5) - 1.0
    raise ValueError(kind)


def envelope(i, total, attack, release):
    """Linear attack, exponential-ish release, both in samples."""
    if i < attack:
        return i / max(1, attack)
    rest = total - i
    if rest < release:
        return max(0.0, rest / max(1, release)) ** 1.5
    return 1.0


class Buffer:
    def __init__(self, seconds):
        self.data = [0.0] * n_samples(seconds)

    def add(self, start_s, samples):
        off = n_samples(start_s)
        for i, s in enumerate(samples):
            j = off + i
            if 0 <= j < len(self.data):
                self.data[j] += s


def tone(freq, seconds, kind="sine", vol=1.0, attack=0.004, release=0.6, glide_to=None,
         vibrato_hz=0.0, vibrato_depth=0.0):
    total = n_samples(seconds)
    a = n_samples(attack)
    out = []
    phase = 0.0
    for i in range(total):
        t = i / total
        f = freq if glide_to is None else freq + (glide_to - freq) * t
        if vibrato_hz:
            f *= 1.0 + vibrato_depth * math.sin(2 * math.pi * vibrato_hz * (i / SR))
        phase += 2 * math.pi * f / SR
        out.append(vol * osc(kind, phase) * envelope(i, total, a, int(total * release)))
    return out


def chime(freq, seconds=0.5, vol=1.0):
    """Bell-like tone: fundamental + soft inharmonic partial that decays faster."""
    base = tone(freq, seconds, "sine", vol, attack=0.002, release=0.85)
    top = tone(freq * 2.76, seconds * 0.45, "sine", vol * 0.18, attack=0.002, release=0.9)
    return [a + b for a, b in zip(base, top + [0.0] * (len(base) - len(top)))]


def noise_sweep(seconds, f_start, f_end, vol=1.0, q_gain=1.0, seed=1):
    """Band-passed white noise whose centre sweeps f_start -> f_end (state-variable filter)."""
    rnd = random.Random(seed)
    total = n_samples(seconds)
    a = n_samples(0.02)
    low = band = 0.0
    out = []
    for i in range(total):
        t = i / total
        # exponential sweep for natural feel
        f = f_start * (f_end / f_start) ** t
        g = 2 * math.sin(math.pi * f / SR)
        damp = 1.0 / (0.9 * q_gain)
        x = rnd.uniform(-1.0, 1.0)
        high = x - low - damp * band
        band += g * high
        low += g * band
        out.append(vol * band * envelope(i, total, a, int(total * 0.7)))
    return out


def lowpass_mix(samples, alpha):
    y = 0.0
    out = []
    for s in samples:
        y += alpha * (s - y)
        out.append(y)
    return out


def normalize(samples, peak=PEAK):
    m = max((abs(s) for s in samples), default=0.0)
    if m == 0.0:
        return samples
    k = peak / m
    return [s * k for s in samples]


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    return out


def seq(*parts):
    """Concatenate clips (each part is (start_seconds, samples)) into one buffer list."""
    end = max(start + len(samples) / SR for start, samples in parts)
    buf = Buffer(end + 0.01)
    for start, samples in parts:
        buf.add(start, samples)
    return buf.data


def write_wav(path, samples):
    samples = normalize(samples)
    frames = bytearray()
    for s in samples:
        s = max(-1.0, min(1.0, s))
        frames += struct.pack("<h", int(round(s * 32767)))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(frames))


# ---------------------------------------------------------------- sound designs

def s_tap():
    # Soft, very short rounded blip.
    return normalize(tone(note("E6"), 0.07, "sine", 1.0, attack=0.002, release=0.9))


def s_join():
    # Two ascending chimes: welcoming "pop-in".
    return seq((0.0, chime(note("C6"), 0.26, 0.8)), (0.09, chime(note("G6"), 0.34, 0.9)))


def s_card_flip():
    # Paper-like whoosh: rising band-passed noise with a tiny tick at the end.
    whoosh = noise_sweep(0.22, 900, 3800, vol=0.9, q_gain=1.4, seed=11)
    tick = tone(note("A6"), 0.03, "tri", 0.25, attack=0.001, release=0.9)
    return seq((0.0, whoosh), (0.17, tick))


def s_card_draw():
    # Shorter, softer slide sound.
    return noise_sweep(0.16, 600, 2400, vol=0.7, q_gain=1.2, seed=23)


def s_card_lost():
    # Downward soft blip: "you lost the card".
    return tone(note("A5"), 0.22, "tri", 0.8, attack=0.003, release=0.8, glide_to=note("E5"))


def s_pair_removed():
    # Pop + bright chime: pair discarded.
    pop = tone(note("C6"), 0.05, "sine", 0.6, attack=0.001, release=0.9)
    return seq((0.0, pop), (0.04, chime(note("G6"), 0.3, 0.7)))


def s_turn_start():
    # Gentle single bell ding.
    return chime(note("E6"), 0.42, 0.85)


def s_finished():
    # Soft three-note arpeggio, ends in calm chord.
    return seq(
        (0.0, chime(note("C5"), 0.26, 0.7)),
        (0.08, chime(note("E5"), 0.26, 0.7)),
        (0.16, chime(note("G5"), 0.34, 0.8)),
    )


def s_win():
    # Tiny victory jingle: C5 E5 G5 C6, then a held major chord.
    notes = [("C5", 0.0), ("E5", 0.065), ("G5", 0.13), ("C6", 0.195)]
    parts = [(t, chime(note(n), 0.16, 0.6)) for n, t in notes]
    chord = mix(
        chime(note("C6"), 0.36, 0.45),
        chime(note("E6"), 0.36, 0.35),
        chime(note("G6"), 0.36, 0.3),
    )
    parts.append((0.2, chord))
    return seq(*parts)


def s_lose():
    # Gentle "womp": descending glide with slight vibrato, low-passed for warmth.
    glide = tone(note("F4"), 0.55, "sine", 0.9, attack=0.01, release=0.9,
                 glide_to=note("C4"), vibrato_hz=5.0, vibrato_depth=0.02)
    return lowpass_mix(glide, 0.35)


def s_error():
    # Two soft low triangle blips, no harsh buzz.
    return seq(
        (0.0, tone(note("A4"), 0.12, "tri", 0.7, attack=0.003, release=0.8)),
        (0.16, tone(note("F4"), 0.14, "tri", 0.7, attack=0.003, release=0.8)),
    )


def s_countdown():
    # Crisp but soft metronome tick.
    return tone(note("A5"), 0.06, "sine", 0.8, attack=0.001, release=0.9)


CLIPS = {
    "tap": s_tap,
    "join": s_join,
    "card_flip": s_card_flip,
    "card_draw": s_card_draw,
    "card_lost": s_card_lost,
    "pair_removed": s_pair_removed,
    "turn_start": s_turn_start,
    "finished": s_finished,
    "win": s_win,
    "lose": s_lose,
    "error": s_error,
    "countdown": s_countdown,
}


def main(argv):
    out_dir = argv[1] if len(argv) > 1 else DEFAULT_OUT
    os.makedirs(out_dir, exist_ok=True)
    for name, fn in CLIPS.items():
        path = os.path.join(out_dir, name + ".wav")
        samples = fn()
        write_wav(path, samples)
        print(f"{name:14s} {len(samples) / SR * 1000:7.1f} ms  {os.path.getsize(path):7d} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
