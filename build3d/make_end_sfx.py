#!/usr/bin/env python3
"""The two sounds that were missing at the end of a fight: the boss coming
down, and the player losing. Same synthesis style and levels as make_sfx.py so
they sit in the same sound world as the hits and spells.
"""
import wave, os
import numpy as np

RATE = 22050
OUT = "/workspace/harb3d-2/godot/assets/audio"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)


def write(name, x, peak):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * peak
    f = int(RATE * 0.015)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    data = (np.clip(x, -1, 1) * 32000).astype('<i2')
    w = wave.open(os.path.join(OUT, name), 'w')
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(data.tobytes())
    w.close()
    rms = float(np.sqrt(np.mean(x ** 2)))
    print(f"{name}: {len(x)/RATE:.2f}s peak={peak} rms={rms:.3f}")


def lowpass(x, k):
    a = np.exp(-2 * np.pi * k / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


# --- boss falls: a crack, then the whole body coming down --------------
n = int(RATE * 2.2)
t = np.arange(n) / RATE
noise = rng.normal(0, 1, n)
# the crack: bright, over in a fifth of a second
crack = noise * np.exp(-26.0 * t) * 0.55
crack += np.sin(2 * np.pi * 1450 * t) * np.exp(-30.0 * t) * 0.18
# the body: a low rumble that swells as it lands and then dies away
swell = np.minimum(1.0, t / 0.35) * np.exp(-1.5 * np.maximum(0.0, t - 0.35))
rumble = lowpass(noise, 150.0) * swell * 2.4
# the sub drop underneath: 62 Hz sliding to 26 Hz
sub = np.sin(2 * np.pi * (62.0 - 36.0 * np.minimum(1.0, t / 1.4)) * t) * np.exp(-1.7 * t) * 0.75
# a couple of stones settling late
late = np.zeros(n)
for at in (0.75, 1.15, 1.55):
    i0 = int(at * RATE)
    seg = int(0.12 * RATE)
    idx = np.arange(seg)
    late[i0:i0 + seg] += (rng.normal(0, 1, seg) * np.exp(-22.0 * idx / RATE) * 0.30)
late = lowpass(late, 900.0)
# phone speakers lose everything under ~200 Hz, so the fall needs grit in the
# middle too: rubble grinding down as the body slides
grind = lowpass(rng.normal(0, 1, n), 1500.0) - lowpass(rng.normal(0, 1, n), 420.0)
grind *= np.minimum(1.0, t / 0.25) * np.exp(-1.9 * np.maximum(0.0, t - 0.25)) * 0.55
boss_fall = crack + rumble + sub + late + grind
write("boss_fall.wav", boss_fall, 0.72)

# --- defeat: two low tones stepping down, nothing sharp ----------------
n = int(RATE * 2.4)
t = np.arange(n) / RATE
# G3 falling to D3 over the first 1.6 s, then holding and dying away
f0, f1 = 196.0, 147.0
slide = np.minimum(1.0, t / 1.6)
freq = f0 + (f1 - f0) * slide
phase = 2 * np.pi * np.cumsum(freq) / RATE
# the upper partials carry the note on a phone speaker, the low ones give it
# weight on anything bigger
tone = (np.sin(phase) * 0.62 + np.sin(phase * 2.0) * 0.26
        + np.sin(phase * 3.0) * 0.10
        + np.sin(phase * 0.5) * 0.34 + np.sin(phase * 1.005) * 0.10)
env_tone = np.minimum(1.0, t / 0.06) * np.exp(-1.35 * t)
# a soft drum under the first beat, no click
thud = np.sin(2 * np.pi * (86.0 - 26.0 * np.minimum(1.0, t / 0.25)) * t) * np.exp(-9.0 * t) * 0.45
# a soft wooden knock so the start is felt on a small speaker
thud += lowpass(rng.normal(0, 1, n), 2200.0) * np.exp(-30.0 * t) * 0.22
# a breath of low noise so it is not a bare sine
air = lowpass(rng.normal(0, 1, n), 400.0) * np.exp(-2.2 * t) * 0.10
defeat = tone * env_tone + thud + air
write("defeat.wav", defeat, 0.58)
