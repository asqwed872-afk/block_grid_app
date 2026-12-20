"""Generate the game's SFX and looping music with the Python standard library.

Run from the project root:  python tool/generate_audio.py
Deterministic: every sample is computed from fixed frequencies and seeds.
"""

import math
import os
import struct
import wave
from pathlib import Path

SR = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"


def clamp(x, lo=-1.0, hi=1.0):
    return lo if x < lo else hi if x > hi else x


def smoothstep(x):
    x = clamp(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


def write_wav(name, samples):
    path = OUT / name
    frames = bytearray()
    for s in samples:
        frames += struct.pack("<h", int(round(clamp(s) * 32767)))
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(frames))
    return path


def env(i, n, attack_s, tau):
    """Smooth attack, exponential decay, 10 ms release to exactly zero."""
    t = i / SR
    a = smoothstep(t / attack_s) if attack_s > 0 else 1.0
    d = math.exp(-t / tau)
    rel = min(1.0, (n - 1 - i) / (0.010 * SR))
    return a * d * smoothstep(rel)


def tone(freq, dur_s, attack_s, tau, partials=((1.0, 1.0),), peak=0.5):
    n = int(round(dur_s * SR))
    norm = sum(a for _, a in partials)
    out = []
    for i in range(n):
        t = i / SR
        s = sum(a * math.sin(2.0 * math.pi * freq * h * t) for h, a in partials)
        out.append(peak * s / norm * env(i, n, attack_s, tau))
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for tr in tracks:
        for i, v in enumerate(tr):
            out[i] += v
    return out


def scale_to(samples, peak):
    m = max(abs(s) for s in samples) or 1.0
    return [s * peak / m for s in samples]


# ---------------------------------------------------------------- one-shots
def place():
    # 90 ms soft pop: gentle sine, quick smooth attack, exponential decay.
    return scale_to(tone(560.0, 0.090, 0.004, 0.022,
                         ((1.0, 1.0), (2.0, 0.08))), 0.35)


def clear():
    # 500 ms bell: fundamental plus two quiet upper partials with shorter tails.
    n = int(round(0.500 * SR))
    f = 880.0
    out = []
    for i in range(n):
        t = i / SR
        s = (math.sin(2 * math.pi * f * t)
             + 0.32 * math.sin(2 * math.pi * 2.0 * f * t) * math.exp(-t / 0.14)
             + 0.12 * math.sin(2 * math.pi * 3.0 * f * t) * math.exp(-t / 0.09))
        out.append(0.5 * s / 1.44 * env(i, n, 0.006, 0.22))
    return scale_to(out, 0.5)


def combo():
    # 600 ms ascending run: C5 E5 G5 C6, overlapping tails, no clicks.
    notes = [523.25, 659.25, 783.99, 1046.50]
    step = 0.150
    parts = []
    for k, f in enumerate(notes):
        tr = tone(f, 0.190, 0.005, 0.075, ((1.0, 1.0), (2.0, 0.15)), peak=0.5)
        parts.append([0.0] * int(round(k * step * SR)) + tr)
    return scale_to(mix(*parts), 0.5)


def lose():
    # 500 ms descending: G4, E4, C4, each with a soft envelope.
    notes = [392.00, 329.63, 261.63]
    step = 0.1667
    parts = []
    for k, f in enumerate(notes):
        tr = tone(f, 0.200, 0.006, 0.080, ((1.0, 1.0), (2.0, 0.12)), peak=0.45)
        parts.append([0.0] * int(round(k * step * SR)) + tr)
    return scale_to(mix(*parts), 0.45)


def click():
    # 40 ms very quiet tick.
    return scale_to(tone(1500.0, 0.040, 0.002, 0.010, ((1.0, 1.0),)), 0.15)


# ------------------------------------------------------------------- music
def music():
    """22 s warm major-key pad with a soft bell arpeggio that loops seamlessly.

    Every partial is quantised to an integer number of cycles over the loop,
    and the crossfade/breathing LFOs use whole periods, so sample N == sample 0.
    """
    T = 22.0
    n = int(round(T * SR))

    def q(f):
        return round(f * T) / T

    # Gentle C major -> F major (add9 colour) pads; no low minor drone.
    chords = [
        [(q(261.63), 1.00), (q(329.63), 0.75), (q(392.00), 0.65), (q(523.25), 0.35)],
        [(q(349.23), 1.00), (q(440.00), 0.80), (q(523.25), 0.65), (q(587.33), 0.25)],
    ]
    tables = []
    for chord in chords:
        total = sum(a for _, a in chord)
        tab = []
        for f, a in chord:
            tab.append((2.0 * math.pi * f / SR, a / total))
            tab.append((2.0 * math.pi * 2.0 * f / SR, 0.12 * a / total))
        tables.append(tab)

    two_pi = 2.0 * math.pi
    pad = []
    for i in range(n):
        phase = two_pi * i / n  # one loop period in radians
        w = 0.5 + 0.5 * math.cos(2.0 * phase)      # two full cycles: C <-> F
        breathe = 0.90 + 0.10 * math.cos(phase)    # one full cycle
        a_sum = 0.0
        b_sum = 0.0
        for om, amp in tables[0]:
            a_sum += amp * math.sin(om * i)
        for om, amp in tables[1]:
            b_sum += amp * math.sin(om * i)
        pad.append(breathe * (w * a_sum + (1.0 - w) * b_sum))
    pad = scale_to(pad, 0.20)

    # Soft music-box style arpeggio in C major pentatonic, fully faded before
    # the loop boundary so the seam stays continuous.
    arp_notes = [523.25, 659.25, 783.99, 659.25, 440.00, 523.25, 659.25, 587.33]
    space = T / len(arp_notes)
    bells = [0.0] * n
    bell_len = int(round(1.8 * SR))
    for k, freq in enumerate(arp_notes):
        start = int(round(k * space * SR))
        qf = q(freq)
        for j in range(bell_len):
            idx = start + j
            if idx >= n:
                break
            t = j / SR
            env = smoothstep(t / 0.025) * math.exp(-t / 0.55)
            env *= smoothstep((bell_len - 1 - j) / (0.12 * SR))
            s = (math.sin(2.0 * math.pi * qf * t)
                 + 0.16 * math.sin(2.0 * math.pi * 2.0 * qf * t)
                 + 0.05 * math.sin(2.0 * math.pi * 3.0 * qf * t))
            bells[idx] += 0.095 * s * env

    out = [pad[i] + bells[i] for i in range(n)]
    return scale_to(out, 0.28)


# -------------------------------------------------------------- verification
def verify():
    expected = {
        "place.wav": ((0.080, 0.100), 0.35),
        "clear.wav": ((0.450, 0.550), 0.50),
        "combo.wav": ((0.550, 0.650), 0.50),
        "lose.wav": ((0.450, 0.550), 0.45),
        "click.wav": ((0.035, 0.050), 0.15),
        "music.wav": ((20.0, 24.0), 0.35),
    }
    print("\nfile          duration   peak    size")
    for name, ((lo, hi), limit) in expected.items():
        path = OUT / name
        assert path.exists(), f"missing {path}"
        with wave.open(str(path), "rb") as w:
            assert w.getnchannels() == 1 and w.getsampwidth() == 2
            assert w.getframerate() == SR
            raw = w.readframes(w.getnframes())
            frames = w.getnframes()
        vals = struct.unpack("<%dh" % frames, raw)
        peak = max(abs(v) for v in vals) / 32767.0
        dur = frames / SR
        assert lo <= dur <= hi, f"{name}: duration {dur:.3f}"
        assert peak <= limit + 0.01, f"{name}: peak {peak:.3f} > {limit}"
        print(f"{name:<13} {dur:8.3f}s  {peak:6.3f}  {path.stat().st_size:>8} B")

    with wave.open(str(OUT / "music.wav"), "rb") as w:
        raw = w.readframes(w.getnframes())
    vals = struct.unpack("<%dh" % (len(raw) // 2), raw)
    seam = abs(vals[-1] - vals[0]) / 32767.0
    step = max(abs(vals[i + 1] - vals[i]) for i in range(len(vals) - 1)) / 32767.0
    print(f"\nmusic loop seam |last-first| = {seam:.6f} "
          f"(max neighbour step {step:.6f})")
    assert seam < 0.05, f"audible seam: {seam}"
    assert seam <= step, "seam jumps more than a normal sample step"


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, samples in (
        ("place.wav", place()),
        ("clear.wav", clear()),
        ("combo.wav", combo()),
        ("lose.wav", lose()),
        ("click.wav", click()),
        ("music.wav", music()),
    ):
        write_wav(name, samples)
    verify()


if __name__ == "__main__":
    main()
