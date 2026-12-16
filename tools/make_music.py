#!/usr/bin/env python3
"""Writes Mossback's music and background sound.

Nothing here is recorded or downloaded. Every sound is worked out from numbers,
so the music belongs to the project and there is nobody to credit.

To change the music, edit the notes below and run (from the project folder):

    python3 tools/make_music.py

It needs Python with numpy, and ffmpeg. It writes the files in audio/music.
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "music")
rng = np.random.default_rng(11)

NOTE_STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def freq(name):
    """'A4' -> 440.0, 'Bb3', 'F#5' and so on."""
    step = NOTE_STEPS[name[0]]
    rest = name[1:]
    if rest[0] == "#":
        step += 1
        rest = rest[1:]
    elif rest[0] == "b":
        step -= 1
        rest = rest[1:]
    midi = 12 * (int(rest) + 1) + step
    return 440.0 * 2 ** ((midi - 69) / 12)


# ---------------------------------------------------------------- instruments

def ramp(n, attack, release):
    """A volume shape that fades in over `attack` seconds and out over `release`."""
    env = np.ones(n)
    a = min(n, int(attack * SR))
    r = min(n, int(release * SR))
    if a > 0:
        env[:a] = 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    if r > 0:
        env[n - r:] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(r) / r)
    return env


def kalimba(f, beats_long, beat):
    """A thumb piano: a soft pluck that rings and fades."""
    ring = 0.95 * (440.0 / f) ** 0.35
    n = int(min(beats_long * beat + 2.5 * ring, 4.0 * ring) * SR)
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * f * t) * np.exp(-t / ring)
    tone += 0.32 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t / (ring * 0.45))
    tone += 0.10 * np.sin(2 * np.pi * 3 * f * t) * np.exp(-t / (ring * 0.25))
    tone += 0.07 * np.sin(2 * np.pi * 5.43 * f * t) * np.exp(-t / 0.05)   # the little "tink"
    return tone * ramp(n, 0.004, 0.08)


def whistle(f, beats_long, beat):
    """A clay whistle (an ocarina): a round, breathy note with a slow wobble."""
    n = int((beats_long * beat + 0.12) * SR)
    t = np.arange(n) / SR
    wobble = 1.0 + 0.0035 * np.sin(2 * np.pi * 5.0 * t) * np.clip((t - 0.25) / 0.3, 0.0, 1.0)
    phase = 2 * np.pi * np.cumsum(f * wobble) / SR
    tone = np.sin(phase) + 0.16 * np.sin(2 * phase) + 0.05 * np.sin(3 * phase)
    breath = rng.standard_normal(n) * 0.012
    return (tone + breath) * ramp(n, 0.07, 0.16)


def soft_keys(f, beats_long, beat):
    """A soft electric piano for quiet chords."""
    n = int((beats_long * beat + 0.9) * SR)
    t = np.arange(n) / SR
    bite = 1.3 * np.exp(-t / 0.25) + 0.25
    tone = np.sin(2 * np.pi * f * t + bite * np.sin(2 * np.pi * f * t))
    return tone * np.exp(-t / 1.4) * ramp(n, 0.006, 0.5)


def bass(f, beats_long, beat):
    n = int((beats_long * beat + 0.4) * SR)
    t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) + 0.1 * np.sin(2 * np.pi * 3 * f * t)
    return tone * np.exp(-t / 1.1) * ramp(n, 0.012, 0.35)


def pad(f, beats_long, beat, side):
    """A warm, slow chord note. `side` (0 or 1) shifts it a little for left and right."""
    n = int((beats_long * beat + 1.4) * SR)
    t = np.arange(n) / SR
    tone = np.zeros(n)
    for cents in (-5.0, 0.0, 6.0):
        ff = f * 2 ** ((cents + (2.0 if side else -2.0)) / 1200)
        for k in range(1, 6):
            tone += np.sin(2 * np.pi * k * ff * t + k * (1.3 + side)) / k ** 2.0
    swell = 1.0 + 0.08 * np.sin(2 * np.pi * 0.21 * t + side)
    return tone / 3.0 * swell * ramp(n, 0.9, 1.3)


def shaker(beat):
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    hiss = np.diff(rng.standard_normal(n + 1))      # taking differences keeps only the "sss"
    return hiss * np.exp(-t / 0.022)


# ------------------------------------------------------------------- mixing

class Song:
    def __init__(self, bars, beats_per_bar, bpm, tail=6.0):
        self.beat = 60.0 / bpm
        self.beats_per_bar = beats_per_bar
        self.length = int((bars * beats_per_bar * self.beat + tail) * SR)
        self.dry = np.zeros((2, self.length))
        self.wet = np.zeros((2, self.length))    # what is sent to the echoey "room"

    def add(self, sound, bar, beat_in_bar, volume, pan=0.0, room=0.3, loose=0.006):
        """Puts a sound at a bar and beat. pan: -1 is left, 1 is right."""
        when = (bar * self.beats_per_bar + beat_in_bar) * self.beat + rng.normal(0.0, loose)
        start = max(0, int(when * SR))
        end = min(self.length, start + sound.shape[-1])
        if end <= start:
            return
        volume *= rng.uniform(0.9, 1.05)             # no two notes exactly alike
        left = volume * np.cos((pan + 1) * np.pi / 4)
        right = volume * np.sin((pan + 1) * np.pi / 4)
        piece = sound[..., :end - start]
        if piece.ndim == 1:
            piece = np.stack([piece, piece])
        self.dry[0, start:end] += piece[0] * left
        self.dry[1, start:end] += piece[1] * right
        self.wet[0, start:end] += piece[0] * left * room
        self.wet[1, start:end] += piece[1] * right * room

    def finish(self, loudness=0.11):
        mix = self.dry + 0.9 * room_echo(self.wet)
        # Fade the very end out, then set the overall loudness.
        fade = int(2.5 * SR)
        mix[:, -fade:] *= np.linspace(1.0, 0.0, fade) ** 2
        mix *= loudness / np.sqrt(np.mean(mix ** 2))
        return np.tanh(mix * 1.4) / 1.4              # rounds off any loud peaks gently


def comb(x, delay, feedback):
    y = x.copy()
    for start in range(delay, len(x), delay):
        end = min(len(x), start + delay)
        y[start:end] += feedback * y[start - delay:start - delay + (end - start)]
    return y


def allpass(x, delay, g):
    y = np.zeros_like(x)
    y[:delay] = -g * x[:delay]
    for start in range(delay, len(x), delay):
        end = min(len(x), start + delay)
        size = end - start
        y[start:end] = -g * x[start:end] + x[start - delay:start - delay + size] + g * y[start - delay:start - delay + size]
    return y


def room_echo(wet):
    """A simple reverb: the sound of a soft, roomy space."""
    soften = np.hanning(25)
    soften /= soften.sum()
    out = np.zeros_like(wet)
    for side in range(2):
        x = np.convolve(wet[side], soften, mode="same")
        total = np.zeros_like(x)
        for delay in (1557, 1617, 1491, 1422, 1277, 1356):
            total += comb(x, delay + 23 * side, 0.83)
        total /= 6.0
        total = allpass(total, 225 + 7 * side, 0.6)
        total = allpass(total, 556 + 11 * side, 0.6)
        out[side] = total
    return out


def save(name, stereo):
    os.makedirs(OUT, exist_ok=True)
    data = (np.clip(stereo.T, -1.0, 1.0) * 32767).astype("<i2")
    with tempfile.TemporaryDirectory() as folder:
        wav_path = os.path.join(folder, name + ".wav")
        with wave.open(wav_path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(data.tobytes())
        ogg_path = os.path.join(OUT, name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis",
                        "-q:a", "4", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", ogg_path], check=True)
    peak = np.abs(stereo).max()
    loud = 20 * np.log10(np.sqrt(np.mean(stereo ** 2)))
    print("%-10s %6.1f s   peak %.2f   loudness %.1f dB" % (name, stereo.shape[1] / SR, peak, loud))


# ------------------------------------------------------- song 1: the garden

CHORDS = {
    "Fadd9": ["F3", "A3", "C4", "G4"], "Am7": ["A3", "C4", "E4", "G4"],
    "Bbmaj7": ["Bb3", "D4", "F4", "A4"], "C": ["G3", "C4", "E4", "G4"],
    "Csus": ["G3", "C4", "F4", "G4"], "Dm7": ["D3", "A3", "C4", "F4"],
    "Gm7": ["G3", "Bb3", "D4", "F4"], "F/A": ["A3", "C4", "F4", "A4"],
    "C7": ["G3", "Bb3", "C4", "E4"], "F": ["F3", "A3", "C4", "F4"],
    "G": ["G3", "B3", "D4", "G4"], "Em": ["G3", "B3", "E4", "G4"], "Cmaj": ["G3", "C4", "E4", "G4"],
    "D": ["F#3", "A3", "D4", "F#4"], "D7": ["F#3", "A3", "C4", "D4"], "G/B": ["B3", "D4", "G4", "B4"],
    "Am": ["A3", "C4", "E4", "A4"],
}
BASS = {
    "Fadd9": "F2", "Am7": "A2", "Bbmaj7": "Bb2", "C": "C3", "Csus": "C3", "Dm7": "D3", "Gm7": "G2",
    "F/A": "A2", "C7": "C3", "F": "F2", "G": "G2", "Em": "E2", "Cmaj": "C3", "D": "D3", "D7": "D3",
    "G/B": "B2", "Am": "A2",
}


def garden():
    """A sunny, unhurried tune on a thumb piano. Key of F, four beats in a bar."""
    part_a = ["Fadd9", "Am7", "Bbmaj7", "C", "Fadd9", "Dm7", "Bbmaj7", "Csus"]
    part_b = ["Dm7", "Bbmaj7", "F/A", "C", "Dm7", "Gm7", "Bbmaj7", "C7"]
    chords = part_a + part_a[:7] + ["C"] + part_b + part_a[:6] + ["Bbmaj7", "F"]
    # The tune: one list per bar of (beat, how many beats long, note).
    a = [
        [(0, 1, "A4"), (1, 1, "C5"), (2, 2, "F5")],
        [(0, 1.5, "E5"), (1.5, 0.5, "D5"), (2, 2, "C5")],
        [(0, 1, "D5"), (1, 1, "F5"), (2, 1.5, "A5"), (3.5, 0.5, "G5")],
        [(0, 2, "G5"), (2.5, 0.5, "E5"), (3, 1, "C5")],
        [(0, 1, "A4"), (1, 1, "C5"), (2, 1.5, "F5"), (3.5, 0.5, "G5")],
        [(0, 1.5, "A5"), (1.5, 0.5, "G5"), (2, 2, "F5")],
    ]
    tune = a + [
        [(0, 1, "D5"), (1, 1, "F5"), (2, 1, "D5"), (3, 1, "C5")],
        [(0, 2, "F5"), (2, 2, "G5")],
    ] + a + [
        [(0, 1, "D5"), (1, 1, "F5"), (2, 1, "G5"), (3, 1, "A5")],
        [(0, 2, "G5"), (2, 1, "E5"), (3, 1, "C5")],
    ] + [
        [(0, 2, "F5"), (2, 1, "E5"), (3, 1, "D5")],
        [(0, 3, "D5"), (3, 1, "F5")],
        [(0, 2, "A5"), (2, 1, "G5"), (3, 1, "F5")],
        [(0, 3, "E5"), (3, 0.5, "C5"), (3.5, 0.5, "D5")],
        [(0, 2, "F5"), (2, 1, "A5"), (3, 1, "D6")],
        [(0, 1.5, "Bb5"), (1.5, 0.5, "A5"), (2, 2, "G5")],
        [(0, 1, "F5"), (1, 1, "D5"), (2, 1, "F5"), (3, 1, "A5")],
        [(0, 2, "G5"), (2, 2, "E5")],
    ] + a + [
        [(0, 1, "D5"), (1, 1, "F5"), (2, 1, "E5"), (3, 1, "G5")],
        [(0, 4, "F5"), (0.05, 4, "A4"), (0.1, 4, "C5")],
    ]
    song = Song(len(chords), 4, 80)
    b = song.beat
    for bar, chord in enumerate(chords):
        notes = CHORDS[chord]
        section = bar // 8
        # Warm chords underneath, all the way through.
        for i, name in enumerate(notes):
            both = np.stack([pad(freq(name), 4, b, 0), pad(freq(name), 4, b, 1)])
            song.add(both, bar, 0, 0.075, pan=(i - 1.5) * 0.3, room=0.5, loose=0.0)
        # Bass: the chord's home note, then a softer one half way through the bar.
        if bar >= 2:
            song.add(bass(freq(BASS[chord]), 2, b), bar, 0, 0.24, room=0.1)
            song.add(bass(freq(BASS[chord]), 1.5, b), bar, 2.5, 0.14, room=0.1)
        # Quiet rippling notes from the second part on.
        if section >= 1:
            for step, index in enumerate([0, 2, 1, 3, 2, 1, 2, 3]):
                if step in (0, 4) and section != 3:
                    continue                      # leave a little air
                high = freq(notes[index]) * 2
                song.add(kalimba(high, 0.5, b), bar, step * 0.5, 0.085 if section != 2 else 0.065,
                         pan=-0.45, room=0.45)
        # A soft shaker in the last part.
        if section == 3:
            for step in (1, 2.5, 3):
                song.add(shaker(b), bar, step, 0.02, pan=0.5, room=0.2)
        # The tune itself.
        for beat_at, long, name in tune[bar]:
            song.add(kalimba(freq(name), long, b), bar, beat_at, 0.3, pan=0.2, room=0.5)
            if section == 3:
                song.add(kalimba(freq(name) / 2, long, b), bar, beat_at, 0.1, pan=0.0, room=0.5)
    return song.finish()


# -------------------------------------------- song 2: a lullaby for a giant

def lullaby():
    """A slow waltz on a clay whistle. Key of G, three beats in a bar."""
    a1 = ["G", "G", "Em", "Em", "Cmaj", "Cmaj", "D", "D7"]
    a2 = ["G", "G", "Em", "Em", "Cmaj", "D", "G", "G"]
    b_part = ["Cmaj", "Cmaj", "G/B", "G/B", "Am", "Am", "D", "D7"]
    c_part = ["Em", "Em", "Cmaj", "Cmaj", "G", "G", "D", "D"]
    chords = a1 + a2 + b_part + a2 + c_part + a2
    t_a1 = [
        [(0, 2, "B4"), (2, 1, "D5")], [(0, 3, "G5")], [(0, 2, "G5"), (2, 1, "F#5")], [(0, 3, "E5")],
        [(0, 2, "E5"), (2, 1, "G5")], [(0, 2, "E5"), (2, 1, "C5")], [(0, 3, "D5")], [(0, 2, "D5"), (2, 1, "C5")],
    ]
    t_a2 = [
        [(0, 2, "B4"), (2, 1, "D5")], [(0, 3, "G5")], [(0, 2, "G5"), (2, 1, "F#5")], [(0, 3, "E5")],
        [(0, 1, "E5"), (1, 1, "G5"), (2, 1, "C6")], [(0, 2, "B5"), (2, 1, "A5")], [(0, 3, "G5")], [],
    ]
    t_b = [
        [(0, 2, "E5"), (2, 1, "G5")], [(0, 3, "C6")], [(0, 2, "B5"), (2, 1, "G5")], [(0, 3, "D5")],
        [(0, 2, "C5"), (2, 1, "E5")], [(0, 3, "A5")], [(0, 2, "A5"), (2, 1, "F#5")], [(0, 2, "D5"), (2, 1, "C5")],
    ]
    t_c = [
        [(0, 1, "B4"), (1, 1, "E5"), (2, 1, "G5")], [(0, 3, "B5")], [(0, 2, "C6"), (2, 1, "G5")], [(0, 3, "E5")],
        [(0, 1, "D5"), (1, 1, "G5"), (2, 1, "B5")], [(0, 3, "D6")], [(0, 1, "D6"), (1, 1, "C6"), (2, 1, "A5")],
        [(0, 3, "F#5")],
    ]
    tune = t_a1 + t_a2 + t_b + t_a2 + t_c + t_a2
    song = Song(len(chords), 3, 92)
    b = song.beat
    for bar, chord in enumerate(chords):
        notes = CHORDS[chord]
        section = bar // 8
        for i, name in enumerate(notes[:3]):
            both = np.stack([pad(freq(name), 3, b, 0), pad(freq(name), 3, b, 1)])
            song.add(both, bar, 0, 0.06, pan=(i - 1) * 0.4, room=0.5, loose=0.0)
        # Oom-pah-pah, very gently: a low note, then two soft chords.
        song.add(bass(freq(BASS[chord]), 2.5, b), bar, 0, 0.2, room=0.1)
        if section >= 1:
            for beat_at in (1, 2):
                for name in notes[1:]:
                    song.add(soft_keys(freq(name), 0.8, b), bar, beat_at, 0.035, pan=-0.3, room=0.4)
        # A thumb piano answers in the middle and at the end.
        if section in (2, 4, 5):
            song.add(kalimba(freq(notes[2]) * 2, 1, b), bar, 1.5, 0.08, pan=0.5, room=0.5)
            song.add(kalimba(freq(notes[3]) * 2, 1, b), bar, 2.5, 0.07, pan=0.5, room=0.5)
        for beat_at, long, name in tune[bar]:
            song.add(whistle(freq(name), long * 0.96, b), bar, beat_at, 0.2, pan=0.1, room=0.55, loose=0.004)
    return song.finish(loudness=0.1)


# ------------------------------------------------------- background sounds

def shaped_noise(seconds, shape):
    """Noise with a chosen tone, made so that it joins up with itself when it repeats.
    `shape` is given each pitch (in Hz) and says how loud that pitch should be."""
    n = int(seconds * SR)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    pitches = np.fft.rfftfreq(n, 1.0 / SR)
    return np.fft.irfft(spectrum * shape(np.maximum(pitches, 1.0)), n)


def meadow(seconds=48.0):
    """A breeze and the odd bird. Repeats without a join."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    out = np.zeros((2, n))
    for side in range(2):
        breeze = shaped_noise(seconds, lambda f: np.exp(-(np.log(f / 520.0)) ** 2 / 1.1))
        breeze /= np.abs(breeze).max()
        gust = 0.55 + 0.3 * np.sin(2 * np.pi * 3 * t / seconds + side) + 0.15 * np.sin(2 * np.pi * 5 * t / seconds + 2 * side)
        out[side] = breeze * gust * 0.5
    # Birds: little rising and falling whistles, here and there.
    at = 1.5
    while at < seconds - 1.0:
        pan = rng.uniform(-0.8, 0.8)
        pitch = rng.uniform(2600.0, 4800.0)
        loud = rng.uniform(0.05, 0.14)
        for chirp in range(rng.integers(2, 6)):
            long = rng.uniform(0.05, 0.1)
            m = int(long * SR)
            tt = np.arange(m) / m
            bend = rng.choice([-1.0, 1.0]) * rng.uniform(0.1, 0.3)
            f = pitch * (1.0 + bend * tt + rng.uniform(-0.05, 0.05))
            note = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt) ** 2 * loud
            start = int((at + chirp * rng.uniform(0.11, 0.16)) * SR) % n
            index = (start + np.arange(m)) % n
            out[0, index] += note * np.cos((pan + 1) * np.pi / 4)
            out[1, index] += note * np.sin((pan + 1) * np.pi / 4)
        at += rng.uniform(2.5, 6.5)
    return out * (0.05 / np.sqrt(np.mean(out ** 2)))


def rain(seconds=24.0):
    """Steady soft rain. Repeats without a join."""
    n = int(seconds * SR)
    out = np.zeros((2, n))
    for side in range(2):
        hiss = shaped_noise(seconds, lambda f: np.exp(-((np.log(f / 2000.0)) ** 2) / 2.0) * np.exp(-f / 7000.0))
        rumble = shaped_noise(seconds, lambda f: np.exp(-(np.log(f / 260.0)) ** 2 / 0.8))
        out[side] = hiss / np.abs(hiss).max() + 0.25 * rumble / np.abs(rumble).max()
    return out * (0.06 / np.sqrt(np.mean(out ** 2)))


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["garden", "lullaby", "meadow", "rain"]
    makers = {"garden": garden, "lullaby": lullaby, "meadow": meadow, "rain": rain}
    for name in wanted:
        save(name, makers[name]())
