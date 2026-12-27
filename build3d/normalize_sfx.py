#!/usr/bin/env python3
"""Level the one-shot sounds to a single loudness target.

The generated effects came out at very different levels (the shadow spell sat
around -10 dBFS RMS while the fire spell sat at -18), so some hits were much
louder than others on a phone speaker. This applies gain only - no shaping, no
compression - so each one-shot lands at TARGET_RMS with a peak ceiling.

Usage: normalize_sfx.py [--dry] [files...]
"""
import wave, struct, math, sys, os, glob

TARGET_RMS = -18.0   # dBFS
PEAK_CEIL = -1.0     # dBFS, never let the gain push a peak into clipping
LOOPS = {"amb_wind_loop.wav", "battle_music_loop.wav"}  # beds keep their mix

def analyse(path):
    w = wave.open(path, 'rb')
    n, ch, sw, fr = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
    raw = w.readframes(n)
    w.close()
    if sw != 2:
        return None
    s = struct.unpack('<%dh' % (len(raw) // 2), raw)
    mono = s[0::ch]
    peak = max(abs(x) for x in mono) / 32768.0
    rms = math.sqrt(sum(x * x for x in mono) / len(mono)) / 32768.0
    return s, ch, fr, peak, rms

def db(x):
    return 20 * math.log10(x) if x > 0 else -99.0

def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    dry = '--dry' in sys.argv
    files = args or sorted(glob.glob('godot/assets/audio/*.wav'))
    for p in files:
        if os.path.basename(p) in LOOPS:
            print('%-40s bed, left alone' % os.path.basename(p))
            continue
        a = analyse(p)
        if a is None:
            print('%-40s unsupported' % p)
            continue
        s, ch, fr, peak, rms = a
        gain_db = TARGET_RMS - db(rms)
        headroom_db = PEAK_CEIL - db(peak)
        gain_db = min(gain_db, headroom_db)
        g = 10 ** (gain_db / 20.0)
        out = [max(-32768, min(32767, int(round(x * g)))) for x in s]
        new_peak = max(abs(x) for x in out) / 32768.0
        new_rms = math.sqrt(sum(x * x for x in out) / len(out)) / 32768.0
        print('%-22s %6.1f -> %6.1f dB rms  (gain %+5.1f dB, peak %5.1f dB)' %
              (os.path.basename(p), db(rms), db(new_rms), gain_db, db(new_peak)))
        if dry:
            continue
        w = wave.open(p, 'wb')
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(fr)
        w.writeframes(struct.pack('<%dh' % len(out), *out))
        w.close()

if __name__ == '__main__':
    main()
