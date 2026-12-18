"""Build the offline listening room tracks. See docs/Music.md for inputs."""
from pathlib import Path
import subprocess
import sys

import imageio_ffmpeg
import numpy as np
import parselmouth as pm
from parselmouth.praat import call
import pyloudnorm as loudness
from scipy import signal
import soundfile as sf

WORK = Path(".engine/lotus")
OUT = Path("Light/Assets/Audio/Lotus")
RATE = 32000


def master(title, x, sr=RATE):
    # Matched loudness across speech, chant and choir. Leave peak headroom
    # for the game's ambience and for the Vorbis decoder.
    x *= 10 ** ((-19.5 - loudness.Meter(sr).integrated_loudness(x)) / 20)
    x = (.84 * np.tanh(x / .84)).astype("<f4")
    print(title, round(len(x) / sr, 1), round(loudness.Meter(sr).integrated_loudness(x), 2), flush=True)
    OUT.mkdir(exist_ok=True)
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-loglevel", "error", "-y",
                    "-f", "f32le", "-ar", str(sr), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", str(OUT / (title + ".ogg"))],
                   input=x.tobytes(), check=True)


def room(x, wet):
    # Soft, diffuse reflections with a short pre-delay.
    rng = np.random.default_rng(51)
    stereo = []
    t = np.arange(RATE * 3) / RATE
    for side in (-1, 1):
        ir = rng.standard_normal(len(t)) * np.exp(-t * 2.5) * np.minimum(1, t * 14)
        ir[:int(RATE * .038)] = 0
        ir = signal.sosfilt(signal.butter(2, [105, 5200], "band", fs=RATE, output="sos"), ir)
        ir /= np.linalg.norm(ir)
        ir[int(RATE * (.062 + side * .008))] += .32
        ir[int(RATE * (.106 - side * .013))] += .24
        stereo.append(x + wet * signal.fftconvolve(x, ir)[:len(x)])
    return np.column_stack(stereo)


def bell(x, at, hz, level):
    start = round(at * RATE)
    block = x[start:start + RATE * 9]
    t = np.arange(len(block)) / RATE
    for ratio, decay, gain in [(1, .54, .84), (1.004, .6, .44), (2.73, .99, .2),
                               (4.83, 1.6, .077), (7.71, 2.6, .023)]:
        block += (level * gain * np.sin(2 * np.pi * hz * ratio * t)
                  * np.exp(-t * decay) * (1 - np.exp(-t * 160)))


def heart():
    x, sr = sf.read(next(WORK.glob("Bore*layperson.ogg")))
    # Remove the two microphone handling noises before and after the recitation.
    x = x[round(sr * 1.35):round(sr * 131.24)]
    x = signal.resample_poly(x, RATE, sr)
    x = signal.sosfilt(signal.butter(2, 69, "highpass", fs=RATE, output="sos"), x)
    x[:4000] *= np.linspace(0, 1, 4000)
    x[-4000:] *= np.linspace(1, 0, 4000)
    x = np.pad(x, (round(1.86 * RATE), 6 * RATE))
    bell(x, .20, 293.66, .083)
    bell(x, len(x) / RATE - 6.05, 220, .064)
    master("heart", room(x, .15))


def vocal(i):
    # Edits in seconds for the v1.1-zh renders. Some short prompts have
    # a release after the final vowel. Fade it before fitting the melody.
    trim = {1: 1.99, 7: 2.03, 13: 1.31, 18: 2.29, 19: 1.32, 20: 2.23,
            27: 1.55, 29: 2.36, 30: 1.58, 34: 2.25, 36: 1.56, 37: 2.24,
            38: 2.38, 39: 1.53, 48: 2.28, 57: 1.99, 58: 2.78}
    x, sr = sf.read(WORK / f"line{i:02}.wav")
    if i in trim:
        x = x[:round(trim[i] * sr)]
        fade = round(.09 * sr)
        x[-fade:] *= np.linspace(1, 0, fade)
        x = np.pad(x, (0, round(.27 * sr)))
    # Use the clean refrain from the longer phrases for the repeated ending.
    refrain = {43: 2.4, 45: 0, 49: 0, 51: 0, 52: 2.87, 53: 2.88,
               54: 3.26, 55: 2.88, 59: 0}
    if i in refrain:
        reference, start = (41, 1.56) if i % 2 else (42, 1.39)
        take, _ = sf.read(WORK / f"line{reference:02}.wav", start=round(sr * start))
        take[:240] *= np.linspace(0, 1, 240)
        x = np.concatenate((x[:round(sr * refrain[i])], np.zeros(round(sr * .13)), take))
    return pm.Sound(x, sr)


def melody(i):
    sound = vocal(i)
    pitch = sound.to_pitch(.01, 88, 400)
    f = pitch.selected_array["frequency"]
    voiced = f > 0
    times = pitch.xs()[voiced]
    notes = [(0, 2, 0, -3), (0, 0, 2, 0), (2, 5, 2, 0), (0, -3, -5, -5)]
    move = notes[i % 4] if i != 61 else (0, -3, -5, -5)
    manip = call(sound, "To Manipulation", .01, 88, 400)
    tier = call("Create PitchTier", "melody", 0, sound.duration)
    for t in np.arange(.005, sound.duration, .015):
        progress = (t - times[0]) / (times[-1] - times[0])
        semitone = np.interp(progress, [0, .24, .32, .51, .60, .80, .90, 1], np.repeat(move, 2))
        hz = 196 * 2 ** ((semitone + .08 * np.sin(t * 30)) / 12)
        hz *= (np.interp(t, times, f[voiced]) / 177) ** .14
        call(tier, "Add point", t, hz)
    call([tier, manip], "Replace pitch tier")
    duration = call("Create DurationTier", "length", 0, sound.duration)
    for t, factor in [(0, 1.08), (times[-1] - .24, 1.12), (times[-1], 1.5)]:
        call(duration, "Add point", t, factor)
    call([duration, manip], "Replace duration tier")
    y = call(manip, "Get resynthesis (overlap-add)").values[0]
    y = signal.resample_poly(y, RATE, int(sound.sampling_frequency))
    y = signal.sosfilt(signal.butter(2, 112, "highpass", fs=RATE, output="sos"), y)
    y *= .092 / np.sqrt(np.mean(y ** 2))
    y[:480] *= np.linspace(0, 1, 480)
    y[-480:] *= np.linspace(1, 0, 480)
    return y


def compassion():
    from chant import PHRASES
    parts = [np.zeros(RATE * 2)]
    accents = []
    for i in range(len(PHRASES)):
        if i in (17, 40, 56):
            parts.append(np.zeros(RATE))
            accents.append(sum(map(len, parts)) / RATE - .86)
        parts.extend((melody(i), np.zeros(round(RATE * (.32 if i % 4 == 3 else .10)))))
    x = np.concatenate(parts + [np.zeros(RATE * 7)])
    t = np.arange(len(x)) / RATE
    # Low open fifth below the voice, slow swells, a bell at stanza boundaries.
    envelope = np.minimum(1, t / 3) * np.minimum(1, (t[-1] - t) / 6)
    for freq, gain in [(98, .013), (146.83, .009), (196, .004), (293.66, .003)]:
        x += gain * envelope * (1 + .23 * np.cos(t * .65 + freq)) * np.sin(
            2 * np.pi * freq * t + .53 * np.sin(t * 2 + freq))
    bell(x, .18, 293.66, .082)
    for at in accents:
        bell(x, at, 392, .032)
    bell(x, t[-1] - 6.5, 293.66, .069)
    master("compassion", room(x, .26))


def refuge():
    x, sr = sf.read(next(WORK.glob("Buddham*.oga")), dtype="float32")
    x[:sr // 4] *= np.linspace(0, 1, sr // 4)[:, None]
    master("refuge", x, sr)


if __name__ == "__main__":
    tracks = {"compassion": compassion, "heart": heart, "refuge": refuge}
    for name in sys.argv[1:] or tracks:
        tracks[name]()
