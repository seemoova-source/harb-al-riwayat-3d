import wave, struct, math, random, os

RATE = 22050
OUT = "/tmp/rawi-godot/assets/audio"
os.makedirs(OUT, exist_ok=True)
random.seed(7)


def write(name, samples):
    path = os.path.join(OUT, name)
    w = wave.open(path, "w")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    frames = bytearray()
    for s in samples:
        v = int(max(-1.0, min(1.0, s)) * 32000)
        frames += struct.pack("<h", v)
    w.writeframes(bytes(frames))
    w.close()
    print("wrote", path, len(samples) / RATE, "s")


def env(i, n, attack=0.01, decay=3.0):
    a = int(n * attack) if attack > 0 else 1
    if i < a:
        return i / a
    t = (i - a) / max(1, (n - a))
    return math.exp(-decay * t)


def lowpass(buf, k):
    out = []
    acc = 0.0
    for s in buf:
        acc += (s - acc) * k
        out.append(acc)
    return out


# --- fire: whoosh + low boom -------------------------------------------
n = int(RATE * 1.1)
noise = [random.uniform(-1, 1) for _ in range(n)]
body = lowpass(noise, 0.12)
fire = []
for i in range(n):
    t = i / RATE
    sweep = 110 - 55 * min(1.0, t / 0.6)
    boom = math.sin(2 * math.pi * sweep * t) * math.exp(-4.5 * t)
    crackle = random.uniform(-1, 1) * math.exp(-18 * t) * 0.35
    fire.append((body[i] * 0.75 * env(i, n, 0.02, 4.0)) + boom * 0.55 + crackle)
write("spell_fire.wav", fire)

# --- frost: glassy chime + shard hiss ----------------------------------
n = int(RATE * 1.2)
frost = []
partials = [(1760, 0.5), (2340, 0.32), (3120, 0.22), (4210, 0.14)]
for i in range(n):
    t = i / RATE
    v = 0.0
    for f, a in partials:
        v += math.sin(2 * math.pi * f * t + math.sin(2 * math.pi * 3 * t) * 0.3) * a
    hiss = random.uniform(-1, 1) * 0.12 * math.exp(-6 * t)
    frost.append((v * 0.5 * env(i, n, 0.005, 3.2)) + hiss)
write("spell_frost.wav", frost)

# --- lightning: crack + rumble ----------------------------------------
n = int(RATE * 1.4)
rumble = lowpass([random.uniform(-1, 1) for _ in range(n)], 0.05)
bolt = []
for i in range(n):
    t = i / RATE
    crack = random.uniform(-1, 1) * math.exp(-45 * t) * 1.0
    snap = math.sin(2 * math.pi * 1800 * t) * math.exp(-25 * t) * 0.35
    low = rumble[i] * 1.6 * math.exp(-2.2 * t)
    bolt.append(crack + snap + low)
write("spell_bolt.wav", bolt)

# --- hit: dull thud ----------------------------------------------------
n = int(RATE * 0.35)
hit = []
for i in range(n):
    t = i / RATE
    thud = math.sin(2 * math.pi * (95 - 40 * min(1.0, t / 0.2)) * t) * math.exp(-16 * t)
    click = random.uniform(-1, 1) * math.exp(-70 * t) * 0.5
    hit.append(thud * 0.9 + click)
write("hit.wav", hit)

# --- sword swing: air whoosh ------------------------------------------
n = int(RATE * 0.4)
sw = lowpass([random.uniform(-1, 1) for _ in range(n)], 0.35)
swing = []
for i in range(n):
    t = i / RATE
    e = math.sin(math.pi * min(1.0, t / 0.4)) ** 1.5
    swing.append(sw[i] * e * 1.2)
write("sword_swing.wav", swing)
