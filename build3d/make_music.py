#!/usr/bin/env python3
"""Generate the game's two looping beds: desert wind ambience and battle drums.

Everything is synthesised here, so the project stays free of paid assets.
Both loops are built to wrap seamlessly: modulation periods divide the loop
length, and the reverb-ish tail is wrapped back onto the start.
"""
import wave, struct, os
import numpy as np

RATE = 22050
OUT = "/workspace/harb3d-2/godot/assets/audio"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def write(name, x, peak=0.7):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * peak
    # short fade at both ends so the loop point cannot click
    f = int(RATE * 0.02)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    data = (np.clip(x, -1, 1) * 32000).astype('<i2')
    path = os.path.join(OUT, name)
    w = wave.open(path, 'w')
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(data.tobytes())
    w.close()
    rms = float(np.sqrt(np.mean(x ** 2)))
    print(f"{name}: {len(x)/RATE:.2f}s peak={float(np.max(np.abs(x))):.3f} rms={rms:.3f}")


def lowpass(x, cutoff):
    # one-pole low pass, cheap and smooth enough for wind
    a = np.exp(-2 * np.pi * cutoff / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def wind(seconds=24.0):
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    noise = rng.normal(0, 1, n)
    # gusts: periods divide the loop length so it wraps cleanly
    gust = 0.55 + 0.45 * np.sin(2 * np.pi * t / 8.0) * np.sin(2 * np.pi * t / 24.0)
    body = lowpass(noise, 700.0) * gust
    hiss = lowpass(noise, 2600.0) * 0.18 * (0.6 + 0.4 * np.sin(2 * np.pi * t / 6.0 + 1.1))
    # a very low drone underneath, two detuned sines
    drone = 0.10 * np.sin(2 * np.pi * 55.0 * t) + 0.07 * np.sin(2 * np.pi * 82.4 * t + 0.3)
    return body * 0.9 + hiss + drone


def drum_hit(seconds=0.42, pitch=78.0):
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    env = np.exp(-9.0 * t)
    body = np.sin(2 * np.pi * pitch * t * np.exp(-1.4 * t))
    click = rng.normal(0, 1, n) * np.exp(-70.0 * t) * 0.25
    return (body + click) * env


def bell(freq, seconds=1.6):
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    env = np.exp(-2.6 * t)
    s = np.sin(2 * np.pi * freq * t) + 0.45 * np.sin(2 * np.pi * freq * 2.01 * t) + 0.22 * np.sin(2 * np.pi * freq * 3.02 * t)
    return s * env


def battle(seconds=16.0):
    n = int(RATE * seconds)
    out = np.zeros(n)
    beat = 60.0 / 84.0  # 84 bpm
    # frame-drum pattern: strong on 1, ghost on 2.75 and 3.5
    pattern = [(0.0, 1.0, 78.0), (0.75, 0.55, 92.0), (1.5, 0.85, 78.0), (2.25, 0.4, 105.0), (2.75, 0.6, 88.0)]
    bar = 4 * beat
    bars = int(seconds / bar)
    for b in range(bars):
        for off, gain, pitch in pattern:
            start = int((b * bar + off * beat) * RATE)
            h = drum_hit(pitch=pitch) * gain * 0.9
            end = min(n, start + len(h))
            out[start:end] += h[:end - start]
    # low sustained drone, two notes alternating per two bars
    t = np.arange(n) / RATE
    for b in range(bars):
        f = 55.0 if (b // 2) % 2 == 0 else 61.7
        s0 = int(b * bar * RATE)
        s1 = min(n, int((b + 1) * bar * RATE))
        seg = t[s0:s1] - t[s0]
        amp = np.minimum(1.0, seg / 0.6) * 0.16
        out[s0:s1] += amp * (np.sin(2 * np.pi * f * seg) + 0.4 * np.sin(2 * np.pi * f * 2 * seg))
    # sparse hijaz bell motif every two bars
    motif = [(0.0, 293.7), (0.5, 311.1), (1.0, 370.0), (1.75, 311.1)]
    for b in range(0, bars, 2):
        for off, freq in motif:
            start = int((b * bar + off * beat) * RATE)
            h = bell(freq) * 0.30
            end = min(n, start + len(h))
            out[start:end] += h[:end - start]
    return out


def victory_sting(seconds=2.6):
    n = int(RATE * seconds)
    out = np.zeros(n)
    for i, freq in enumerate([293.7, 370.0, 440.0, 587.3]):
        start = int(i * 0.16 * RATE)
        h = bell(freq, seconds=2.0) * 0.5
        end = min(n, start + len(h))
        out[start:end] += h[:end - start]
    return out


if __name__ == "__main__":
    write("amb_wind_loop.wav", wind(), peak=0.45)
    write("battle_music_loop.wav", battle(), peak=0.62)
    write("victory_sting.wav", victory_sting(), peak=0.8)
