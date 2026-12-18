"""Offline audio mastering for Light. Run from the project root with numpy, scipy,
soundfile and pyloudnorm. See docs/Audio.md for sources and build steps.
"""
from pathlib import Path
import sys
import subprocess
import imageio_ffmpeg

import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from scipy import signal, ndimage

ROOT = Path(".engine/audio")
DEST = Path("Light/Assets/Audio")
RATE = 44100


def filtered(x, rate, freq, mode, order=2):
    sos = signal.butter(order, freq, mode, fs=rate, output="sos")
    return signal.sosfilt(sos, x, axis=0).astype("float32")


def level(x, rate, target):
    loudness = pyln.Meter(rate).integrated_loudness(x)
    return x * np.float32(10 ** ((target - loudness) / 20))


def smooth_peaks(x, rate, threshold, attack, release, exponent):
    # Shared lookahead gain preserves the stereo image even on one-sided pops.
    peak = np.max(abs(x), axis=1) if x.ndim > 1 else abs(x)
    envelope = ndimage.maximum_filter1d(peak, int(rate * attack), mode="nearest")
    reduction = (threshold / np.maximum(envelope, threshold)) ** exponent
    reduction = ndimage.uniform_filter1d(reduction, int(rate * release), mode="nearest")
    return x * (reduction[:, None] if x.ndim > 1 else reduction)


def soften_drops(x):
    # Reduce loud, narrow resonances on glass. Preserve the stereo phase and patter.
    _, _, z = signal.stft(x.T, RATE, nperseg=2048, noverlap=1536)
    power = np.mean(abs(z)**2, axis=0)
    ref = np.median(power[:, ::8], axis=1, keepdims=True)
    z *= (1 + power / (3 * ref + 1e-14)) ** -.37
    _, y = signal.istft(z, RATE, nperseg=2048, noverlap=1536)
    return y.T[:len(x)].copy()


def ambience(name, sound_id, offset, length):
    source = ROOT / f"{sound_id}.mp3"
    sr = sf.info(source).samplerate
    x, sr = sf.read(source, start=offset * sr, frames=length * sr, dtype="float32")
    assert len(x) == sr * length and x.shape[1] == 2
    if name == "shore":
        # Slow the surf just a little, keeping the water's natural dynamics.
        x = signal.resample_poly(x, RATE, round(sr * .92), axis=0)
        x = filtered(x, RATE, 57, "highpass")
        x -= .19 * filtered(x, RATE, 3300, "highpass", 1)
        x = smooth_peaks(x, RATE, .19, .26, .25, .49)
    elif name == "hearth":
        x = filtered(x, RATE, 78, "highpass")
        x -= .31 * filtered(x, RATE, 2800, "highpass", 1)
        x = smooth_peaks(x, RATE, .022, .035, .022, .85)
        x = filtered(x, RATE, 10300, "lowpass")
    else:
        x = signal.resample_poly(x, RATE, sr, axis=0)
        x = filtered(x, RATE, 125, "highpass")
        x = soften_drops(x)
        x = filtered(x, RATE, 11900, "lowpass")
    # Fold the head over the tail. Both ends of the resulting file meet on
    # adjacent samples in the same take, not on a fade to silence.
    n = 6 * RATE
    a = np.linspace(0, np.pi / 2, n, dtype="float32")[:, None]
    x[-n:] = np.cos(a) * x[-n:] + np.sin(a) * x[:n]
    x = level(x[n:], RATE, -23.)
    x = .41 * np.tanh(x / .41)
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-loglevel", "error", "-y",
                    "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", str(DEST / f"{name}.ogg")],
                   input=x.astype("<f4").tobytes(), check=True)
    print(name, round(len(x)/RATE, 2), "seconds", flush=True)


def speech():
    dst = DEST / "Voices"
    dst.mkdir(exist_ok=True)
    files = sorted((ROOT / "speech").glob("*.wav"))
    assert len(files) == 144
    for path in files:
        x, sr = sf.read(path, dtype="float32")
        assert sr == 24000 and 1.2 < len(x)/sr < 8
        x = filtered(x, sr, 74, "highpass")
        # Soften sibilants without muffling vowels.
        air = filtered(x, sr, 5200, "highpass", 1)
        s = ndimage.uniform_filter1d(air ** 2, int(.023 * sr))
        x -= air * (.13 + .33 * np.clip(s / .0025, 0., 1.))
        x = level(x, sr, -20.5)
        x = smooth_peaks(x, sr, .31, .045, .033, .66)
        x = level(x, sr, -20.)
        x = .6 * np.tanh(x/.6)
        x[:240] *= np.linspace(0., 1., 240)
        x[-720:] *= np.linspace(1., 0., 720)
        # A short lead-in allows room for the ambience to recede.
        x = np.pad(x, (int(sr*.31), int(sr*.08)))
        sf.write(dst / (path.stem + ".ogg"), x, sr, compression_level=.62)
    print("Mastered", len(files), "voice clips", flush=True)


if __name__ == "__main__":
    if "field" not in sys.argv:
        speech()
    if "voice" not in sys.argv:
        ambience("shore", 578524, 4, 171)
        ambience("hearth", 145774, 6, 169)
        ambience("window", 845591, 15, 190)
