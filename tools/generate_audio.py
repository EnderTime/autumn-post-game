"""Generate cozy autumn BGM and procedural SFX for Autumn Post (秋风邮路).

Pure Python stdlib (wave/math) + numpy. All audio is 100% self-made.
"""
import math
import os
import wave
import numpy as np

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
os.makedirs(OUT_DIR, exist_ok=True)
SR = 22050


def save_wav(path: str, samples: np.ndarray, sr: int = SR) -> None:
    peak = float(np.max(np.abs(samples))) if len(samples) else 0.0
    if peak > 0.96:
        samples = samples / peak * 0.92
    pcm = np.clip(samples * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def midi_to_hz(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))


def add_note(buf: np.ndarray, start_s: float, freq: float, dur_s: float, vol: float = 0.2, kind: str = "kalimba"):
    i0 = int(start_s * SR)
    n = int(dur_s * SR)
    if i0 >= len(buf) or n <= 0:
        return
    i1 = min(len(buf), i0 + n)
    t = np.arange(i1 - i0, dtype=np.float32) / SR
    if kind == "kalimba":
        env = np.minimum(1.0, t / 0.008) * np.exp(-t * 3.8)
        sig = (
            np.sin(2 * math.pi * freq * t)
            + 0.22 * np.sin(2 * math.pi * freq * 2.0 * t) * np.exp(-t * 9.0)
            + 0.07 * np.sin(2 * math.pi * freq * 3.0 * t) * np.exp(-t * 16.0)
        )
    elif kind == "guitar":
        env = np.minimum(1.0, t / 0.006) * np.exp(-t * 2.9)
        sig = (
            0.78 * np.sin(2 * math.pi * freq * t)
            + 0.34 * np.sin(2 * math.pi * freq * 2.0 * t) * np.exp(-t * 4.5)
            + 0.16 * np.sin(2 * math.pi * freq * 3.0 * t) * np.exp(-t * 7.0)
            + 0.08 * np.sin(2 * math.pi * freq * 4.0 * t) * np.exp(-t * 10.0)
        )
    elif kind == "pad":
        env = np.minimum(1.0, t / 0.35) * np.minimum(1.0, (dur_s - t) / 0.45)
        env = np.clip(env, 0.0, 1.0)
        vibrato = 1.0 + 0.002 * np.sin(2 * math.pi * 4.2 * t)
        sig = (
            0.7 * np.sin(2 * math.pi * freq * vibrato * t)
            + 0.22 * np.sin(2 * math.pi * freq * 2.0 * t)
        )
    elif kind == "bass":
        env = np.minimum(1.0, t / 0.015) * np.exp(-t * 2.2)
        sig = np.sin(2 * math.pi * freq * t) + 0.25 * np.sin(2 * math.pi * freq * 2.0 * t) * np.exp(-t * 5.0)
    else:
        env = np.exp(-t * 4.0)
        sig = np.sin(2 * math.pi * freq * t)
    buf[i0:i1] += (sig * env * vol).astype(np.float32)


def make_bgm_autumn():
    """Compose a gentle, looping 16-bar autumn morning acoustic/kalimba theme in F major (92 BPM)."""
    bpm = 92.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    total_bars = 16
    total_len = int(total_bars * bar * SR)
    buf = np.zeros(total_len, dtype=np.float32)

    # Cozy warm autumn chord progression (Fmaj7 - Dm7 - Bbmaj7 - C9 etc.)
    chords = [
        [53, 57, 60, 64],  # Fmaj7
        [50, 53, 57, 60],  # Dm7
        [46, 50, 53, 57],  # Bbmaj7
        [48, 52, 55, 58],  # C7
        [53, 57, 60, 64],  # Fmaj7
        [52, 55, 59, 62],  # Em7 (gentle lift)
        [50, 53, 57, 60],  # Dm7
        [48, 52, 55, 62],  # C9
        [46, 50, 53, 57],  # Bbmaj7
        [48, 52, 55, 60],  # C
        [53, 57, 60, 64],  # Fmaj7
        [50, 53, 57, 62],  # Dm9
        [46, 50, 53, 57],  # Bbmaj7
        [45, 48, 52, 55],  # Am7
        [50, 53, 57, 60],  # Dm7
        [48, 52, 55, 58],  # C7sus/resolve
    ]

    # Fingerpicked acoustic guitar arpeggio + soft warm pad + bass
    pattern = [0, 1, 2, 3, 2, 1, 3, 2]
    for b_idx, ch in enumerate(chords):
        t0 = b_idx * bar
        # bass
        add_note(buf, t0, midi_to_hz(ch[0] - 12), bar * 0.85, vol=0.14, kind="bass")
        add_note(buf, t0 + beat * 2.0, midi_to_hz(ch[2] - 12), beat * 1.8, vol=0.09, kind="bass")
        # arpeggio
        for s_idx, p in enumerate(pattern):
            note = ch[p] + (12 if s_idx in (3, 6) else 0)
            add_note(buf, t0 + s_idx * (beat * 0.5), midi_to_hz(note), beat * 1.4, vol=0.095, kind="guitar")
        # airy pad on bars 0, 4, 8, 12
        if b_idx % 2 == 0:
            for n in ch[1:]:
                add_note(buf, t0, midi_to_hz(n), bar * 2.05, vol=0.028, kind="pad")

    # Sweet, memorable autumn bicycle melody (kalimba / music-box feel)
    melody = [
        # (bar, beat_offset, midi, dur_beats)
        (0, 0.5, 72, 1.0), (0, 1.5, 74, 0.5), (0, 2.0, 76, 1.5), (0, 3.5, 72, 0.5),
        (1, 0.0, 69, 1.5), (1, 1.5, 72, 0.5), (1, 2.0, 69, 1.0), (1, 3.0, 67, 1.0),
        (2, 0.0, 70, 1.0), (2, 1.0, 69, 0.5), (2, 1.5, 65, 1.5), (2, 3.0, 67, 1.0),
        (3, 0.0, 67, 2.0), (3, 2.5, 69, 0.5), (3, 3.0, 70, 0.5), (3, 3.5, 72, 0.5),

        (4, 0.0, 76, 1.0), (4, 1.0, 77, 0.5), (4, 1.5, 76, 1.0), (4, 2.5, 72, 1.5),
        (5, 0.0, 74, 1.5), (5, 1.5, 72, 0.5), (5, 2.0, 71, 1.5), (5, 3.5, 67, 0.5),
        (6, 0.0, 69, 1.0), (6, 1.0, 72, 0.5), (6, 1.5, 74, 1.5), (6, 3.0, 72, 1.0),
        (7, 0.0, 72, 2.5),

        (8, 0.0, 74, 1.0), (8, 1.0, 77, 1.0), (8, 2.0, 76, 0.5), (8, 2.5, 74, 1.5),
        (9, 0.0, 72, 1.0), (9, 1.0, 70, 0.5), (9, 1.5, 67, 1.5), (9, 3.0, 69, 1.0),
        (10, 0.0, 72, 1.0), (10, 1.0, 76, 1.0), (10, 2.0, 79, 1.0), (10, 3.0, 77, 1.0),
        (11, 0.0, 76, 1.5), (11, 1.5, 74, 0.5), (11, 2.0, 72, 2.0),

        (12, 0.0, 70, 1.0), (12, 1.0, 74, 1.0), (12, 2.0, 72, 0.5), (12, 2.5, 69, 1.5),
        (13, 0.0, 67, 1.5), (13, 1.5, 69, 0.5), (13, 2.0, 72, 1.5),
        (14, 0.0, 69, 1.0), (14, 1.0, 67, 0.5), (14, 1.5, 65, 1.5), (14, 3.0, 67, 1.0),
        (15, 0.0, 65, 2.0), (15, 2.5, 69, 0.5), (15, 3.0, 70, 1.0),
    ]
    for b_idx, boff, note, dur in melody:
        add_note(buf, b_idx * bar + boff * beat, midi_to_hz(note), dur * beat * 1.45, vol=0.145, kind="kalimba")

    # Gentle loop crossfade (0.8s tail wrapped to head)
    fade_n = int(0.45 * SR)
    tail = buf[-fade_n:].copy()
    buf[:fade_n] *= np.linspace(0.0, 1.0, fade_n)
    buf[:fade_n] += tail * np.linspace(1.0, 0.0, fade_n)

    # Subtle gentle warm low-pass feel (3-tap moving average)
    buf = np.convolve(buf, np.array([0.22, 0.56, 0.22], dtype=np.float32), mode="same")
    save_wav(os.path.join(OUT_DIR, "bgm_autumn.wav"), buf * 0.85)


def make_ambient_wind():
    """Soft, looping autumn breeze & distant faint rustling."""
    dur = 8.0
    n = int(dur * SR)
    rng = np.random.default_rng(7)
    noise = rng.standard_normal(n).astype(np.float32)
    # Smooth strongly for gentle breeze
    k = np.hanning(65).astype(np.float32)
    k /= np.sum(k)
    wind = np.convolve(noise, k, mode="same")
    t = np.linspace(0, dur, n, dtype=np.float32)
    lfo = 0.55 + 0.45 * np.sin(2 * math.pi * t / dur)
    wind = wind * lfo * 0.42
    save_wav(os.path.join(OUT_DIR, "amb_autumn_breeze.wav"), wind)


def make_bicycle_bell():
    """Classic cozy double-ring bike bell (ding-ding!)."""
    dur = 0.95
    n = int(dur * SR)
    buf = np.zeros(n, dtype=np.float32)
    for start in (0.0, 0.16):
        i0 = int(start * SR)
        t = np.arange(n - i0, dtype=np.float32) / SR
        env = np.minimum(1.0, t / 0.002) * np.exp(-t * 5.8)
        sig = (
            0.55 * np.sin(2 * math.pi * 2093.0 * t)
            + 0.32 * np.sin(2 * math.pi * 4186.0 * t) * np.exp(-t * 8.0)
            + 0.25 * np.sin(2 * math.pi * 3140.0 * t) * np.exp(-t * 10.0)
            + 0.12 * np.sin(2 * math.pi * 6270.0 * t) * np.exp(-t * 18.0)
        )
        buf[i0:] += sig * env * 0.45
    save_wav(os.path.join(OUT_DIR, "sfx_bell.wav"), buf)


def make_deliver_chime():
    dur = 1.05
    buf = np.zeros(int(dur * SR), dtype=np.float32)
    notes = [(0.0, 65), (0.08, 69), (0.16, 72), (0.24, 77)]
    for t0, note in notes:
        add_note(buf, t0, midi_to_hz(note), 0.72, vol=0.28, kind="kalimba")
    save_wav(os.path.join(OUT_DIR, "sfx_deliver.wav"), buf)


def make_pickup_chime():
    dur = 0.45
    buf = np.zeros(int(dur * SR), dtype=np.float32)
    add_note(buf, 0.0, midi_to_hz(72), 0.22, vol=0.26, kind="kalimba")
    add_note(buf, 0.07, midi_to_hz(79), 0.34, vol=0.28, kind="kalimba")
    save_wav(os.path.join(OUT_DIR, "sfx_pickup.wav"), buf)


def make_paper_rustle():
    dur = 0.32
    n = int(dur * SR)
    rng = np.random.default_rng(19)
    noise = rng.standard_normal(n).astype(np.float32)
    t = np.linspace(0, 1, n, dtype=np.float32)
    env = (np.maximum(0.0, np.sin(math.pi * t)) ** 1.4) * (0.65 + 0.35 * np.sin(2 * math.pi * 12.0 * t))
    # high-pass-ish crispness
    hp = noise - np.convolve(noise, np.ones(5) / 5.0, mode="same")
    save_wav(os.path.join(OUT_DIR, "sfx_paper.wav"), hp * env * 0.28)


def make_hop_sfx():
    dur = 0.22
    t = np.linspace(0, dur, int(dur * SR), dtype=np.float32)
    freq = 240.0 + 380.0 * (t / dur) ** 0.7
    phase = 2 * math.pi * np.cumsum(freq) / SR
    env = np.sin(math.pi * t / dur)
    save_wav(os.path.join(OUT_DIR, "sfx_hop.wav"), np.sin(phase) * env * 0.26)


def make_talk_blip(filename: str, base_hz: float, wobble: float = 0.14):
    dur = 0.11
    t = np.linspace(0, dur, int(dur * SR), dtype=np.float32)
    freq = base_hz * (1.0 + wobble * np.sin(2 * math.pi * 9.0 * t) + 0.12 * (t / dur))
    phase = 2 * math.pi * np.cumsum(freq) / SR
    env = np.minimum(1.0, t / 0.008) * np.exp(-t * 22.0)
    sig = 0.75 * np.sin(phase) + 0.22 * np.sin(phase * 2.0)
    save_wav(os.path.join(OUT_DIR, filename), sig * env * 0.32)


def main():
    print("Generating cozy autumn BGM and procedural SFX...")
    make_bgm_autumn()
    make_ambient_wind()
    make_bicycle_bell()
    make_deliver_chime()
    make_pickup_chime()
    make_paper_rustle()
    make_hop_sfx()
    make_talk_blip("sfx_talk_cat.wav", 620.0, 0.18)
    make_talk_blip("sfx_talk_bear.wav", 210.0, 0.08)
    make_talk_blip("sfx_talk_rabbit.wav", 520.0, 0.16)
    make_talk_blip("sfx_talk_dog.wav", 380.0, 0.15)
    make_talk_blip("sfx_talk_squirrel.wav", 700.0, 0.20)
    make_talk_blip("sfx_talk_fox.wav", 310.0, 0.12)
    print(f"Saved 13 audio files to {OUT_DIR}")


if __name__ == "__main__":
    main()
