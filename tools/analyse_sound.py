"""Analyses a recording of a match's sound (v2, 11 Dec), in plain Python (no numpy).
Record one with:  godot --path game --audio-driver Dummy res://scenes/match.tscn -- --smoke=1500 --record-audio=<file.wav>
Then:             python tools/analyse_sound.py <file.wav> [start s] [d [end s]]
Prints the energy in each band, steady tones (peaks in the average spectrum and in how many
half-second windows they show), how the loudness repeats (a looped sample shows as a strong
correlation at its length), and with "d" the loudness second by second and any clipping.
"""
import wave, struct, sys, math, cmath

def load(path):
    w = wave.open(path)
    n = w.getnframes(); ch = w.getnchannels(); rate = w.getframerate()
    raw = w.readframes(n)
    vals = struct.unpack('<%dh' % (n * ch), raw)
    mono = [(vals[i] + vals[i + 1]) / 65536.0 for i in range(0, len(vals), 2)]
    return mono, rate

def fft(x):
    n = len(x)
    if n == 1: return x
    even = fft(x[0::2]); odd = fft(x[1::2])
    t = [cmath.exp(-2j * math.pi * k / n) * odd[k] for k in range(n // 2)]
    return [even[k] + t[k] for k in range(n // 2)] + [even[k] - t[k] for k in range(n // 2)]

def main(path, start=2.0):
    x, rate = load(path)
    N = 4096
    win = [0.5 - 0.5 * math.cos(2 * math.pi * i / (N - 1)) for i in range(N)]
    hop = rate // 2
    spectra = []
    rms = []
    pos = int(start * rate)
    while pos + N < len(x):
        seg = [x[pos + i] * win[i] for i in range(N)]
        X = fft(seg)
        spectra.append([abs(v) for v in X[:N // 2]])
        pos += hop
    # envelope (10 ms RMS)
    step = rate // 100
    for i in range(int(start * rate), len(x) - step, step):
        s = x[i:i + step]
        rms.append(math.sqrt(sum(v * v for v in s) / step))
    print("duration %.1f s, overall RMS %.4f, peak %.3f" % (len(x) / rate, math.sqrt(sum(v*v for v in x[int(start*rate):]) / (len(x) - int(start*rate))), max(abs(v) for v in x)))
    avg = [sum(s[k] for s in spectra) / len(spectra) for k in range(N // 2)]
    # persistence: fraction of windows where bin is a local peak 6 dB over its neighbourhood median
    def db(v): return 20 * math.log10(v + 1e-9)
    bands = [(0, 250), (250, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000), (8000, 16000), (16000, 22050)]
    tot = sum(v * v for v in avg)
    print("energy by band:")
    for lo, hi in bands:
        e = sum(avg[k] ** 2 for k in range(N // 2) if lo <= k * rate / N < hi)
        print("  %5d-%5d Hz %5.1f%%" % (lo, hi, 100 * e / tot))
    peaks = []
    for k in range(8, N // 2 - 8):
        nb = sorted(avg[k - 8:k - 2] + avg[k + 3:k + 9])
        med = nb[len(nb) // 2]
        if avg[k] == max(avg[k - 2:k + 3]) and db(avg[k]) - db(med) > 8:
            peaks.append((db(avg[k]) - db(med), k * rate / N, db(avg[k])))
    peaks.sort(reverse=True)
    print("tonal peaks in the average spectrum (prominence dB, Hz, level dB):")
    for p in peaks[:15]:
        # how many windows show it
        k = int(round(p[1] * N / rate))
        hits = sum(1 for s in spectra if s[k] > 3 * sorted(s[k-8:k+9])[8])
        print("  %5.1f dB  %7.1f Hz  %6.1f dB  in %d/%d windows" % (p[0], p[1], p[2], hits, len(spectra)))
    # envelope autocorrelation for loop lengths 0.1-4 s
    m = sum(rms) / len(rms)
    e = [v - m for v in rms]
    var = sum(v * v for v in e)
    print("envelope periodicity (lag s: correlation), best:")
    res = []
    for lag in range(10, 400):
        c = sum(e[i] * e[i + lag] for i in range(len(e) - lag)) / var
        res.append((c, lag / 100.0))
    loc = [r for i, r in enumerate(res) if 0 < i < len(res) - 1 and r[0] >= res[i-1][0] and r[0] >= res[i+1][0]]
    loc.sort(reverse=True)
    for c, lag in loc[:6]:
        print("  %.2f s: %.2f" % (lag, c))

if __name__ == '__main__':
    main(sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 2.0)

def detail(path, start=2.0, end=1e9):
    x, rate = load(path)
    step = rate // 100
    rms = []
    for i in range(int(start * rate), min(len(x), int(end * rate)) - step, step):
        s = x[i:i + step]
        rms.append(math.sqrt(sum(v * v for v in s) / step))
    m = []
    for i in range(len(rms)):
        a = rms[max(0, i - 50):i + 50]
        m.append(sum(a) / len(a))
    e = [rms[i] - m[i] for i in range(len(rms))]
    var = sum(v * v for v in e) or 1.0
    res = []
    for lag in range(10, 300):
        c = sum(e[i] * e[i + lag] for i in range(len(e) - lag)) / var
        res.append((c, lag / 100.0))
    loc = [r for i, r in enumerate(res) if 0 < i < len(res) - 1 and r[0] >= res[i-1][0] and r[0] >= res[i+1][0]]
    loc.sort(reverse=True)
    print("detrended envelope periodicity:", ", ".join("%.2fs %.2f" % (l, c) for c, l in loc[:5]))
    print("RMS by second:", " ".join("%.2f" % (sum(rms[i:i+100]) / 100) for i in range(0, len(rms) - 100, 100)))
    clip = [i / rate for i in range(len(x)) if abs(x[i]) > 0.98]
    secs = sorted(set(int(t) for t in clip))
    print("samples over 0.98: %d, in seconds %s" % (len(clip), secs[:30]))

if __name__ == '__main__' and len(sys.argv) > 3:
    detail(sys.argv[1], float(sys.argv[2]), float(sys.argv[4]) if len(sys.argv) > 4 else 1e9)
