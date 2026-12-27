"""Small mixing kit for the sound rework: load slices of source recordings, filter, pitch, reverb,
layer, match loudness to the sound it replaces, and save 44.1 kHz mono 16-bit WAV."""
import subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly

FF = r"C:\Users\marti\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.1-full_build\bin\ffmpeg.exe"
R = 44100
ROOT = r"C:\Users\marti\Documents\MartinQuest4Ever_work\sfx_rework"
GAME = r"C:\Users\marti\Documents\MartinQuest4Ever"
_cache = {}


def load(path, start=0.0, dur=None):
    if path not in _cache:
        raw = subprocess.run([FF, "-v", "error", "-i", path, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"],
                             capture_output=True, check=True).stdout
        _cache[path] = np.frombuffer(raw, np.float32).astype(np.float64)
    x = _cache[path]
    a = int(start * R)
    b = len(x) if dur is None else a + int(dur * R)
    return x[a:b].copy()


def src(rel, start=0.0, dur=None):
    return load(ROOT + "\\dl\\" + rel, start, dur)


def zeros(sec):
    return np.zeros(int(sec * R))


def fade(x, fin=0.005, fout=0.05):
    x = x.copy()
    a, b = int(fin * R), int(fout * R)
    if a: x[:a] *= np.linspace(0, 1, a) ** 2
    if b: x[-b:] *= np.linspace(1, 0, b) ** 2
    return x


def hp(x, f, order=4):
    return sosfilt(butter(order, f, "highpass", fs=R, output="sos"), x)


def lp(x, f, order=4):
    return sosfilt(butter(order, f, "lowpass", fs=R, output="sos"), x)


def bp(x, lo, hi, order=4):
    return sosfilt(butter(order, [lo, hi], "bandpass", fs=R, output="sos"), x)


def pitch(x, ratio):
    """Resample so it plays `ratio` times higher (and shorter). ratio 0.5 = an octave down."""
    from fractions import Fraction
    fr = Fraction(ratio).limit_denominator(200)
    return resample_poly(x, fr.denominator, fr.numerator)


def place(buf, s, at, g=1.0):
    i = int(at * R)
    if i >= len(buf): return buf
    n = min(len(s), len(buf) - i)
    buf[i:i + n] += g * s[:n]
    return buf


def reverb(x, rt=1.5, wet=0.3, pre=0.02, dark=4000, seed=1, tail=True):
    """Big-room reverb: exponentially decaying filtered noise IR."""
    rng = np.random.default_rng(seed)
    n = int(rt * 1.2 * R)
    t = np.arange(n) / R
    ir = rng.standard_normal(n) * np.exp(-6.9 * t / rt)
    ir = lp(ir, dark, 2)
    ir = np.r_[np.zeros(int(pre * R)), ir]
    ir /= np.sqrt((ir ** 2).sum())
    y = fftconvolve(x, ir)
    if not tail: y = y[:len(x)]
    out = np.zeros(len(y)); out[:len(x)] += x * (1 - wet)
    return out + y * wet * 1.0


def peak_rms(x, win=0.3):
    w = max(1, int(win * R))
    if len(x) <= w: return np.sqrt((x ** 2).mean())
    c = np.cumsum(np.r_[0, x ** 2])
    return np.sqrt((c[w:] - c[:-w]).max() / w)


def match(x, ref, mode="peak", win=0.3, db=0.0):
    """Scale x so its loudness (loudest `win` window, or whole-file RMS) equals ref's, plus db."""
    f = peak_rms if mode == "peak" else (lambda y, win=None: np.sqrt((y ** 2).mean()))
    g = f(ref, win) / max(1e-9, f(x, win)) * 10 ** (db / 20)
    return x * g


def limit(x, ceil=0.95):
    """Soft safety limiter so nothing clips."""
    p = np.abs(x).max()
    if p <= ceil: return x
    return np.tanh(x / ceil * 1.0) * ceil if p < ceil * 1.6 else x / p * ceil


def old(name):
    return load(GAME + "\\assets\\sfx\\" + name)


def save(path, x, peak_ceiling=0.97):
    x = np.asarray(x, np.float64)
    p = np.abs(x).max()
    if p > peak_ceiling: x = x / p * peak_ceiling
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())


def loop_xfade(x, sec, xf=1.5):
    """Make a seamless `sec`-second loop from x (needs sec + xf seconds): the tail crossfades into the head."""
    n, k = int(sec * R), int(xf * R)
    y = x[:n].copy()
    ramp = np.sin(np.linspace(0, np.pi / 2, k)) ** 2
    y[:k] = y[:k] * ramp + x[n:n + k] * (1 - ramp)
    return y


def drive(x, amt=2.0):
    """Gentle saturation: brings up the body of a peaky recording (like a compressor)."""
    p = np.abs(x).max() + 1e-9
    return np.tanh(amt * x / p) / np.tanh(amt) * p
