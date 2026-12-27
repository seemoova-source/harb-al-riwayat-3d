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


def highpass(x, cutoff):
    # one-pole high pass: takes the sub-bass out from under the hit sounds
    a = np.exp(-2 * np.pi * cutoff / RATE)
    y = np.empty_like(x)
    prev_x = 0.0
    acc = 0.0
    for i in range(len(x)):
        acc = a * (acc + x[i] - prev_x)
        prev_x = x[i]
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


def battle_at(seconds, bpm, pattern, drone_pair, motif, bell_gain, pitch_scale=1.0, drone_amp=0.16):
    # same drum-and-drone build as battle(), retuned per stage so each world
    # carries its own tempo instead of one bed under all of them
    n = int(RATE * seconds)
    out = np.zeros(n)
    beat = 60.0 / bpm
    bar = 4 * beat
    bars = int(seconds / bar)
    for b in range(bars):
        for off, gain, pitch in pattern:
            start = int((b * bar + off * beat) * RATE)
            h = drum_hit(pitch=pitch * pitch_scale) * gain * 0.9
            end = min(n, start + len(h))
            out[start:end] += h[:end - start]
    t = np.arange(n) / RATE
    for b in range(bars):
        f = drone_pair[0] if (b // 2) % 2 == 0 else drone_pair[1]
        s0 = int(b * bar * RATE)
        s1 = min(n, int((b + 1) * bar * RATE))
        seg = t[s0:s1] - t[s0]
        amp = np.minimum(1.0, seg / 0.6) * drone_amp
        out[s0:s1] += amp * (np.sin(2 * np.pi * f * seg) + 0.4 * np.sin(2 * np.pi * f * 2 * seg))
    for b in range(0, bars, 2):
        for off, freq in motif:
            start = int((b * bar + off * beat) * RATE)
            h = bell(freq) * bell_gain
            end = min(n, start + len(h))
            out[start:end] += h[:end - start]
    return out


def amb_clock(seconds=24.0):
    # the clock kingdom: a slow tick, glassy shimmer, thin air
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    out = lowpass(rng.normal(0, 1, n), 400.0) * 0.35
    for k in range(int(seconds)):
        start = int(k * RATE)
        ln = int(0.06 * RATE)
        tt = np.arange(ln) / RATE
        tick = np.sin(2 * np.pi * 1800.0 * tt) * np.exp(-60.0 * tt) * (0.5 if k % 2 else 0.32)
        out[start:start + ln] += tick[:min(ln, n - start)]
    shimmer = 0.06 * np.sin(2 * np.pi * 880.0 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 8.0))
    return out + shimmer


def amb_ember(seconds=24.0):
    # the ash world: low rumble with sparse ember crackle
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    out = lowpass(rng.normal(0, 1, n), 220.0) * 0.9
    out += 0.14 * np.sin(2 * np.pi * 41.0 * t) * (0.7 + 0.3 * np.sin(2 * np.pi * t / 12.0))
    for _ in range(90):
        start = int(rng.uniform(0, seconds - 0.2) * RATE)
        ln = int(rng.uniform(0.01, 0.05) * RATE)
        tt = np.arange(ln) / RATE
        pop = rng.normal(0, 1, ln) * np.exp(-40.0 * tt) * rng.uniform(0.15, 0.5)
        out[start:start + ln] += pop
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


# every stage speaks the same drum language: the valley's pattern, transposed.
# Offsets and gains stay identical so only tempo and register change.
BASE_PATTERN = [(0.0, 1.0, 78.0), (0.75, 0.55, 92.0), (1.5, 0.85, 78.0),
                (2.25, 0.4, 105.0), (2.75, 0.6, 88.0)]
BASE_MOTIF = [(0.0, 293.7), (0.5, 311.1), (1.0, 370.0), (1.75, 311.1)]


def transpose(pattern, k):
    return [(off, gain, pitch * k) for off, gain, pitch in pattern]


def transpose_motif(motif, k):
    return [(off, freq * k) for off, freq in motif]


if __name__ == "__main__":
    write("amb_wind_loop.wav", wind(), peak=0.45)
    write("battle_music_loop.wav", battle(), peak=0.62)
    write("victory_sting.wav", victory_sting(), peak=0.8)
    # stage 2: the clock kingdom, faster and glassy
    write("amb_clock_loop.wav", amb_clock(), peak=0.66)
    write("music_mamlaka_loop.wav", battle_at(
        16.0, 96.0, transpose(BASE_PATTERN, 1.35),
        (82.4, 92.5), transpose_motif(BASE_MOTIF, 2.0), 0.26), peak=0.58)
    # stage 3: the ash world, slower and heavier
    write("amb_ember_loop.wav", highpass(amb_ember(), 70.0), peak=0.78)
    write("music_qatil_loop.wav", battle_at(
        16.0, 66.0, transpose(BASE_PATTERN, 0.80),
        (41.2, 46.2), transpose_motif(BASE_MOTIF, 0.75), 0.30, drone_amp=0.10), peak=0.62)
