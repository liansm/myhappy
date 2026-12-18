"""Render fixed bilingual prompts locally. No model or text-to-speech service at runtime.
Requires sherpa-onnx, soundfile, scipy and the extracted Kokoro model(s) under .engine/audio/.
"""
import json
import re
import sys
import numpy as np
import soundfile as sf
import sherpa_onnx as so
from pathlib import Path

base = Path('.engine/audio')
lines = [json.loads(a) for a in re.findall(r'^\s*(\[".*?\])', Path("Light/Audio/Guidance.gd").read_text(encoding="utf8"),re.M)]
assert len(lines) == 36


def engine(lang):
    d = base / ('kokoro-multi-lang-v1_1' if lang == 'zh' else 'kokoro-multi-lang-v1_0')
    model = so.OfflineTtsKokoroModelConfig(
        model=str(d/'model.onnx'), voices=str(d/'voices.bin'), tokens=str(d/'tokens.txt'),
        lexicon=','.join(str(d/f'lexicon-{l}.txt') for l in ('zh','us-en')),
        data_dir=str(d/'espeak-ng-data'))
    cfg = so.OfflineTtsModelConfig(kokoro=model, num_threads=4, provider='cpu')
    return so.OfflineTts(so.OfflineTtsConfig(model=cfg))


def generate(lang, speakers):
    tts = engine(lang)
    out = base / "speech"
    out.mkdir(exist_ok=True)
    for variant, (sid, speed) in enumerate(speakers):
        for i, pair in enumerate(lines):
            path = out / f"{lang}{variant}_{i:02}.wav"
            text = pair[int(lang == "en")].replace('\n', '' if lang=='zh' else ' ')
            text = re.sub('[「」“”]', '', text)
            audio = tts.generate(text, sid=sid, speed=speed)
            sf.write(str(path), audio.samples, audio.sample_rate, subtype='FLOAT')
            print(path.name, round(len(audio.samples)/audio.sample_rate,2), flush=True)


if __name__ == "__main__":
    if "en" not in sys.argv:
        generate("zh", [(29,.84), (88,.91)])
    if "zh" not in sys.argv:
        generate("en", [(3,.81), (17,.86)])
