"""Offline speaker consistency check. Pass the 3D-Speaker CAMPPlus ONNX path."""
import argparse
from pathlib import Path

import numpy as np
import sherpa_onnx as so
import soundfile as sf
from scipy.signal import resample_poly

from guides import VOICES, lines


def embedding(extractor, path):
    audio, rate = sf.read(path, dtype="float32")
    if audio.ndim != 1 or not 1 < len(audio) / rate < 9 or not np.isfinite(audio).all():
        raise ValueError(f"Invalid clip: {path}")
    stream = extractor.create_stream()
    stream.accept_waveform(16000, resample_poly(audio, 16000, rate))
    stream.input_finished()
    vector = np.array(extractor.compute(stream))
    return vector / np.linalg.norm(vector)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model")
    parser.add_argument("--folder", type=Path, default=Path("Light/Assets/Audio/Voices"))
    args = parser.parse_args()
    extractor = so.SpeakerEmbeddingExtractor(
        so.SpeakerEmbeddingExtractorConfig(model=args.model, num_threads=4))
    failed = []
    for lang in ("zh", "en"):
        keys = [k for k in VOICES if k.startswith(lang)]
        voices = np.array([[embedding(extractor, args.folder / f"{k}_{i:02}.ogg")
                            for i in range(len(lines))] for k in keys])
        sums = voices.sum(axis=1)
        centers = sums / np.linalg.norm(sums, axis=1, keepdims=True)
        for i, clips in enumerate(voices):
            # Leave the test sentence out of its own voice's reference.
            rest = sums[i] - clips
            own = (clips * rest).sum(axis=1) / np.linalg.norm(rest, axis=1)
            other = (clips @ np.delete(centers, i, axis=0).T).max(axis=1)
            pairs = (clips @ clips.T)[np.triu_indices(len(lines), 1)]
            print(f"{keys[i]}  mean pair {pairs.mean():.3f}  minimum {own.min():.3f}  "
                  f"closest margin {(own-other).min():.3f}", flush=True)
            # Empirical review thresholds for this model and these short lines.
            for j in np.flatnonzero(~((own > .75) & (own - other > .08))):
                failed.append(f"{keys[i]}_{j:02}.ogg")
    if failed:
        raise SystemExit("Review speaker matches: " + ", ".join(failed))


if __name__ == "__main__":
    main()
