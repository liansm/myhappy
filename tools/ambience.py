"""Regenerate the optional piano track from the project root. No samples needed."""
from pathlib import Path
import subprocess
import imageio_ffmpeg
import numpy as np

rng = np.random.default_rng(3721)
sr = 32000
seconds = 48
n = seconds * sr
tau = np.pi * 2


def put(track, x, start, pan):
    idx = (np.arange(len(x)) + int(start * sr)) % n
    track[:, idx] += np.array([[1-pan], [1+pan]]) * x


def save(name, track):
    track -= track.mean(axis=1, keepdims=True)
    track = 0.83 * np.tanh(track * (0.101 / track.std()))
    path = Path("Light/Assets/Audio") / (name + ".ogg")
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-loglevel", "error", "-y",
                    "-f", "f32le", "-ar", str(sr), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", str(path)],
                   input=track.T.astype("<f4").tobytes(), check=True)
    print(name, "RMS", track.std(), "peak", abs(track).max())


def keys():
    track = np.zeros((2, n))
    chords = [(50,57,61,66), (47,54,62,69), (43,50,59,66), (45,52,59,64),
              (42,49,57,64), (47,54,62,66), (43,50,59,62), (45,52,57,64)]
    for i, chord in enumerate(chords):
        melody = [(73,69), (66,), (69,71), (64,), (66,69), (73,76), (71,), (69,64)][i]
        for j, note in enumerate(chord + melody):
            t = np.arange(sr * 9) / sr
            f = 440 * 2**((note-69)/12)
            x = np.zeros_like(t)
            for k, amp in enumerate([1,.32,.14,.06,.018], 1):
                x += amp * np.sin(tau*t*f*k*(1+.00011*k*k)) * np.exp(-t*(.46+.27*k))
            x *= (1 - np.exp(-t*42)) * np.minimum(1, (9-t)*3)
            start = i*6 + [0,.48,1.26,1.82,2.85,4.4][j]
            put(track, x * [.74,.52,.49,.54,.76,.63][j], start, (note-58)/66)
    wet = np.zeros_like(track)
    for k in range(70):
        wet += np.roll(track if k%2==0 else track[::-1], int(sr*(.08+.022*k)), axis=1) * rng.uniform(.02,.10) * np.exp(-k/25)
    save("moon", track + wet)


if __name__ == "__main__":
    keys()
