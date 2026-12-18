#!/usr/bin/env python3
"""Generate original OGG audio for Lab Detectives (no samples, pure synthesis).

Run: ~/.local/bin/uv run --with soundfile --with numpy python tools/gen_audio.py
Outputs: sounds/title_theme.ogg, investigation.ogg, solved_jingle.ogg,
         card_pickup.ogg, fizz.ogg, objection.ogg, bell.ogg, wrong.ogg,
         dialogue_blip.ogg, unlock.ogg, click_soft.ogg
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "sounds"
SR = 22050
OUT.mkdir(exist_ok=True)


def midi(n: float) -> float:
    return 440.0 * (2.0 ** ((n - 69) / 12.0))


def env_adsr(n: int, a: float = 0.01, d: float = 0.08, s: float = 0.6, r: float = 0.12) -> np.ndarray:
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    s_n = max(0, n - a_n - d_n - r_n)
    e = np.concatenate([
        np.linspace(0, 1, max(1, a_n), endpoint=False),
        np.linspace(1, s, max(1, d_n), endpoint=False),
        np.full(s_n, s),
        np.linspace(s, 0, max(1, r_n)),
    ])
    return e[:n] if len(e) >= n else np.pad(e, (0, n - len(e)))


def osc(freq: float, dur: float, wave: str = "sine", vol: float = 0.3, detune: float = 0.0, vib: float = 0.0) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = freq * (1.0 + vib * np.sin(2 * np.pi * 5.0 * t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    if wave == "sine":
        s = np.sin(phase)
    elif wave == "triangle":
        s = 2 / np.pi * np.arcsin(np.sin(phase))
    elif wave == "square":
        s = np.tanh(np.sin(phase) * 3.0) * 0.6
    elif wave == "saw":
        s = (2 * ((phase / (2 * np.pi)) % 1.0) - 1) * 0.7
    elif wave == "bell":
        s = np.sin(phase) + 0.5 * np.sin(phase * 2.76) * np.exp(-t * 5) + 0.25 * np.sin(phase * 5.4) * np.exp(-t * 9)
    else:
        s = np.sin(phase)
    if detune:
        s = 0.6 * s + 0.4 * np.sin(phase * (1 + detune))
    return s * vol


def add(buf: np.ndarray, start: float, sig: np.ndarray) -> None:
    i = int(start * SR)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[: j - i]


def note(buf: np.ndarray, start: float, midi_note: float, dur: float, wave: str = "sine", vol: float = 0.3,
         a: float = 0.01, d: float = 0.1, s: float = 0.6, r: float = 0.15, detune: float = 0.0, vib: float = 0.0) -> None:
    sig = osc(midi(midi_note), dur, wave, vol, detune, vib)
    sig *= env_adsr(len(sig), a, d, s, r)
    add(buf, start, sig)


def normalize(buf: np.ndarray, peak: float = 0.86) -> np.ndarray:
    m = float(np.max(np.abs(buf))) if len(buf) else 0.0
    if m > 0:
        buf = buf * (peak / m)
    return buf


def fade_edges(buf: np.ndarray, ms: float = 12.0) -> np.ndarray:
    n = int(SR * ms / 1000.0)
    if len(buf) < 2 * n:
        return buf
    buf[:n] *= np.linspace(0, 1, n)
    buf[-n:] *= np.linspace(1, 0, n)
    return buf


def save(name: str, buf: np.ndarray, peak: float = 0.86) -> None:
    buf = normalize(buf.astype(np.float32), peak)
    path = OUT / name
    sf.write(path, buf, SR, format="OGG", subtype="VORBIS")
    print(f"wrote {name}: {len(buf) / SR:.2f}s, {path.stat().st_size / 1024:.1f} KB")


def make_title_theme() -> None:
    bpm = 84.0
    beat = 60.0 / bpm
    bars = 4
    total = beat * 4 * bars + 1.2
    buf = np.zeros(int(total * SR), dtype=np.float64)
    prog = [[50, 53, 57], [46, 50, 53], [41, 45, 48], [48, 52, 55]]  # Dm, Bb, F, C
    for b, chord in enumerate(prog):
        t0 = b * 4 * beat
        for n in chord:
            note(buf, t0, n, 4 * beat, "triangle", 0.16, a=0.35, d=0.4, s=0.7, r=0.6, detune=0.004)
        note(buf, t0, chord[0] - 12, 2 * beat, "sine", 0.28, a=0.02, d=0.3, s=0.55, r=0.35)
        note(buf, t0 + 2 * beat, chord[0] - 12, 2 * beat, "sine", 0.22, a=0.02, d=0.3, s=0.5, r=0.35)
        arp = [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[1] + 12]
        for k, n in enumerate(arp):
            note(buf, t0 + k * beat, n, beat * 0.95, "sine", 0.15, a=0.01, d=0.18, s=0.35, r=0.25)
    melody = [(0.5, 74, 1.4), (2.0, 77, 1.0), (3.0, 76, 1.0), (4.5, 74, 1.2), (6.0, 70, 1.2), (7.5, 72, 0.9),
              (8.5, 77, 1.4), (10.0, 81, 1.0), (11.0, 79, 1.0), (12.5, 76, 1.2), (14.0, 72, 1.0), (15.0, 74, 1.4)]
    for st, n, ln in melody:
        note(buf, st * beat, n, ln * beat, "bell", 0.13, a=0.01, d=0.2, s=0.35, r=0.5)
    save("title_theme.ogg", buf, 0.84)


def make_investigation() -> None:
    bpm = 96.0
    beat = 60.0 / bpm
    bars = 5
    total = beat * 4 * bars + 1.0
    buf = np.zeros(int(total * SR), dtype=np.float64)
    prog = [[45, 48, 52], [41, 45, 48], [48, 52, 55], [43, 47, 50], [45, 48, 52]]  # Am F C G Am
    for b, chord in enumerate(prog):
        t0 = b * 4 * beat
        for n in chord:
            note(buf, t0, n, 4 * beat, "sine", 0.14, a=0.25, d=0.3, s=0.65, r=0.5, detune=0.003)
        # plucky eighths
        pat = [chord[0] + 12, chord[2] + 12, chord[1] + 12, chord[2] + 12, chord[0] + 12, chord[2] + 12, chord[1] + 12, chord[0] + 24]
        for k, n in enumerate(pat):
            note(buf, t0 + k * beat * 0.5, n, beat * 0.42, "triangle", 0.085, a=0.005, d=0.07, s=0.18, r=0.16)
        for k in range(4):
            note(buf, t0 + k * beat, chord[0] - 12, beat * 0.8, "sine", 0.24, a=0.01, d=0.16, s=0.35, r=0.25)
        # soft tick on offbeats
        for k in (1, 3):
            add(buf, t0 + k * beat, osc(1200, 0.03, "sine", 0.05) * env_adsr(int(0.03 * SR), 0.001, 0.02, 0.0, 0.008))
    lead = [(0.0, 76, 1.0), (1.0, 72, 0.8), (2.0, 74, 1.2), (4.0, 77, 1.0), (5.0, 76, 0.8), (6.0, 72, 1.4),
            (8.0, 79, 1.0), (9.0, 76, 0.8), (10.0, 74, 1.2), (12.0, 74, 1.0), (13.0, 71, 0.8), (14.0, 74, 1.4),
            (16.0, 76, 1.0), (17.0, 79, 0.8), (18.0, 81, 1.2)]
    for st, n, ln in lead:
        note(buf, st * beat, n, ln * beat, "bell", 0.085, a=0.01, d=0.12, s=0.25, r=0.35)
    save("investigation.ogg", buf, 0.8)


def make_solved_jingle() -> None:
    buf = np.zeros(int(4.0 * SR), dtype=np.float64)
    seq = [(0.0, 72, 0.22), (0.22, 76, 0.22), (0.44, 79, 0.22), (0.66, 84, 0.9), (1.1, 79, 0.25), (1.35, 84, 1.2)]
    for st, n, d in seq:
        note(buf, st, n, d, "triangle", 0.3, a=0.005, d=0.08, s=0.5, r=0.25)
        note(buf, st, n + 12, d, "sine", 0.12, a=0.005, d=0.08, s=0.4, r=0.25)
    note(buf, 0.0, 60, 1.6, "triangle", 0.16, a=0.02, d=0.2, s=0.6, r=0.4)
    note(buf, 1.1, 67, 1.4, "triangle", 0.16, a=0.02, d=0.2, s=0.6, r=0.4)
    for i in range(6):
        note(buf, 1.4 + i * 0.09, 88 + (i % 3) * 4, 0.25, "bell", 0.1, a=0.004, d=0.05, s=0.2, r=0.2)
    save("solved_jingle.ogg", fade_edges(buf, 20), 0.85)


def make_sfx() -> None:
    # card_pickup
    b = np.zeros(int(0.5 * SR))
    note(b, 0.0, 76, 0.18, "triangle", 0.5, a=0.004, d=0.05, s=0.3, r=0.12)
    note(b, 0.07, 83, 0.3, "bell", 0.45, a=0.004, d=0.06, s=0.25, r=0.22)
    save("card_pickup.ogg", b, 0.8)

    # fizz: bubbles + noise
    dur = 1.0
    n = int(dur * SR)
    rng = np.random.default_rng(1218)
    t = np.arange(n) / SR
    noise = rng.normal(0, 1, n)
    # simple highpass via diff
    noise = np.concatenate([[0], np.diff(noise)])
    env = np.sin(np.clip(t / 0.08, 0, 1) * np.pi / 2) * np.exp(-t * 2.2)
    b = noise * env * 0.25
    for i in range(26):
        st = rng.uniform(0.02, 0.75)
        f = rng.uniform(420, 1100)
        d = rng.uniform(0.03, 0.07)
        m = int(d * SR)
        tt = np.arange(m) / SR
        chirp = np.sin(2 * np.pi * (f + 900 * tt) * tt) * np.exp(-tt * 45) * rng.uniform(0.15, 0.35)
        add(b, st, chirp)
    save("fizz.ogg", b, 0.75)

    # objection: dramatic hit
    b = np.zeros(int(1.0 * SR))
    n_hit = int(0.5 * SR)
    tt = np.arange(n_hit) / SR
    low = np.sin(2 * np.pi * (70 - 30 * tt) * tt) * np.exp(-tt * 6) * 0.9
    b[:n_hit] += low
    sweep = osc(300, 0.18, "saw", 0.35)
    sweep *= np.linspace(0.3, 1.0, len(sweep))
    add(b, 0.0, sweep * np.exp(-np.arange(len(sweep)) / SR * 8))
    add(b, 0.05, osc(1400, 0.5, "bell", 0.35) * env_adsr(int(0.5 * SR), 0.002, 0.1, 0.2, 0.3))
    add(b, 0.1, osc(1760, 0.4, "sine", 0.22) * env_adsr(int(0.4 * SR), 0.002, 0.08, 0.15, 0.28))
    save("objection.ogg", b, 0.9)

    # bell
    b = np.zeros(int(1.6 * SR))
    for n, v in ((84, 0.5), (91, 0.28), (96, 0.18), (79, 0.2)):
        add(b, 0.0, osc(midi(n), 1.5, "bell", v) * env_adsr(int(1.5 * SR), 0.002, 0.25, 0.25, 0.9))
    save("bell.ogg", b, 0.82)

    # wrong
    b = np.zeros(int(0.42 * SR))
    note(b, 0.0, 57, 0.16, "square", 0.4, a=0.004, d=0.05, s=0.5, r=0.08)
    note(b, 0.14, 52, 0.24, "square", 0.4, a=0.004, d=0.06, s=0.4, r=0.14)
    save("wrong.ogg", b, 0.7)

    # dialogue blip
    b = np.zeros(int(0.045 * SR))
    tt = np.arange(len(b)) / SR
    b += np.sin(2 * np.pi * 820 * tt) * np.exp(-tt * 95) * 0.8
    b += np.sin(2 * np.pi * 1640 * tt) * np.exp(-tt * 160) * 0.25
    save("dialogue_blip.ogg", fade_edges(b, 2), 0.55)

    # unlock
    b = np.zeros(int(1.0 * SR))
    for i, n in enumerate((72, 76, 79, 84)):
        note(b, i * 0.085, n, 0.5, "bell", 0.4, a=0.004, d=0.08, s=0.3, r=0.3)
    save("unlock.ogg", b, 0.82)

    # click_soft
    b = np.zeros(int(0.05 * SR))
    tt = np.arange(len(b)) / SR
    b += np.sin(2 * np.pi * 1500 * tt) * np.exp(-tt * 140)
    b += np.sin(2 * np.pi * 700 * tt) * np.exp(-tt * 100) * 0.4
    save("click_soft.ogg", b, 0.5)


def main() -> None:
    make_title_theme()
    make_investigation()
    make_solved_jingle()
    make_sfx()


if __name__ == "__main__":
    main()
