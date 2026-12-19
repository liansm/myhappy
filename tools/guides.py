"""Render the fixed meditation cues locally. See docs/Audio.md for the model and environment."""
import json
import re
import argparse
import os
import time
import soundfile as sf
from pathlib import Path

base = Path('.engine/audio')
lines = [json.loads(a) for a in re.findall(r'^\s*(\[".*?\])', Path("Light/Audio/Guidance.gd").read_text(encoding="utf8"),re.M)]
assert len(lines) == 36


def engine(lang):
    # The separate chant arrangement still imports this older Kokoro renderer.
    import sherpa_onnx as so
    d = base / ('kokoro-multi-lang-v1_1' if lang == 'zh' else 'kokoro-multi-lang-v1_0')
    model = so.OfflineTtsKokoroModelConfig(
        model=str(d/'model.onnx'), voices=str(d/'voices.bin'), tokens=str(d/'tokens.txt'),
        lexicon=','.join(str(d/f'lexicon-{l}.txt') for l in ('zh','us-en')),
        data_dir=str(d/'espeak-ng-data'))
    cfg = so.OfflineTtsModelConfig(kokoro=model, num_threads=4, provider='cpu')
    return so.OfflineTts(so.OfflineTtsConfig(model=cfg))


# In each language these are stable asset IDs, alternating female and male.
# Each entry uses one stock speaker, one instruction and one synthesized prefix.
VOICES = {
    "zh0": ("vivian", "用温暖柔和的女中音，轻声引导冥想，语调平稳，自然连贯。"),
    "zh1": ("uncle_fu", "用低沉的男中音，轻声引导冥想，声音温暖柔和，语调低而平稳。"),
    "zh2": ("serena", "用清澈的年轻女声，温柔地轻声引导冥想，自然平静地说话。"),
    "zh3": ("ryan", "用温暖醇厚的男声，柔和地轻声引导冥想，语调自然平缓。"),
    "zh4": ("ono_anna", "用细腻柔和的女声，轻声引导冥想，语调轻柔，安静缓和。"),
    "zh5": ("dylan", "用温厚的男声，轻声引导冥想，语调低而平稳，自然连贯。"),
    "en0": ("vivian", "warm and gentle"),
    "en1": ("uncle_fu", "deep and low"),
    "en2": ("serena", "light and clear"),
    "en3": ("ryan", "warm and smooth"),
    "en4": ("ono_anna", "gentle and quiet"),
    "en5": ("aiden", "clear and calm"),
}
REFERENCE = {"zh": "给自己一点时间，慢慢放松下来。", "en": "Take a little time to settle in."}
RECORDINGS = base / "guided_fixed"


def instruction(key):
    style = VOICES[key][1]
    if key.startswith("zh"):
        return style + "用标准普通话，像和朋友轻声聊天一样自然连贯，不刻意放慢。"
    return ("Gently guide a friend through a meditation in natural American English. "
            f"Use a {style} voice. Speak softly and calmly, with fluid phrasing and short pauses.")


def text_for(lang, index):
    text = lines[index][int(lang == "en")].replace("\n", "" if lang == "zh" else " ")
    return re.sub("[「」“”]", "", text)


def load_model():
    os.environ["HF_HUB_OFFLINE"] = "1"
    os.environ["TOKENIZERS_PARALLELISM"] = "false"
    import torch
    from qwen_tts import Qwen3TTSModel
    torch.set_num_threads(4)
    return Qwen3TTSModel.from_pretrained(
        str((base / "qwen3-custom").resolve()), device_map="cuda:0",
        dtype=torch.bfloat16, attn_implementation="sdpa", local_files_only=True)


def render(model, key, indices, out, seed):
    """Continue the same reference for every line, even across different batches."""
    import numpy as np
    import torch
    start = time.monotonic()
    torch.manual_seed(seed)
    lang = key[:2]
    count = len(indices)
    net = model.model
    speaker_id = net.config.talker_config.spk_id[VOICES[key][0]]
    device = net.talker.device
    # CustomVoice has a learned embedding for each stock speaker. Keep it and
    # supply matching acoustic context via the qwen-tts 0.1.1 in-context API.
    embedding = net.talker.get_input_embeddings()(torch.tensor(speaker_id, device=device))
    with np.load(Path(__file__).with_name("guide_references.npz")) as bank:
        prefix = torch.tensor(bank[key], dtype=torch.long, device=device)
    context = dict(ref_code=[prefix]*count, ref_spk_embedding=[embedding]*count,
                   icl_mode=[True]*count, x_vector_only_mode=[False]*count)
    texts = [model._build_assistant_text(text_for(lang, i)) for i in indices]
    codes, _ = net.generate(
        input_ids=model._tokenize_texts(texts),
        instruct_ids=model._tokenize_texts([model._build_instruct_text(instruction(key))])*count,
        ref_ids=model._tokenize_texts([model._build_ref_text(REFERENCE[lang])])*count,
        voice_clone_prompt=context, non_streaming_mode=True,
        languages=["Chinese" if lang == "zh" else "English"]*count,
        **model._merge_generate_kwargs(temperature=.52, top_p=.85, top_k=20,
                                       subtalker_temperature=.65, repetition_penalty=1.05,
                                       max_new_tokens=168))
    out.mkdir(exist_ok=True, parents=True)
    # Decoding long prompts for the whole batch at once can exhaust GPU memory.
    for offset in range(0, count, 4):
        batch = [torch.cat([prefix, c]) for c in codes[offset:offset+4]]
        waves, rate = net.speech_tokenizer.decode([{"audio_codes": c} for c in batch])
        assert rate == 24000 and len(waves) == len(batch)
        for i, wave, tokens in zip(indices[offset:], waves, batch):
            audio = wave[len(wave)*len(prefix)//len(tokens):]
            name = f"{key}_{i:02}.wav"
            sf.write(out / name, audio, rate, subtype="FLOAT")
            print(name, round(len(audio)/rate, 2), flush=True)
    print("Batch time", round(time.monotonic()-start, 1), flush=True)


def main():
    import torch
    parser = argparse.ArgumentParser()
    parser.add_argument("--samples", action="store_true")
    parser.add_argument("--voices", nargs="+", choices=VOICES, default=list(VOICES))
    parser.add_argument("--indices", type=int, nargs="+", choices=range(len(lines)), default=list(range(len(lines))))
    parser.add_argument("--seed", type=int, default=828)
    parser.add_argument("--batch", type=int, default=36)
    args = parser.parse_args()
    if args.batch < 1:
        parser.error("--batch must be positive")
    model = load_model()
    indices = [12, 13] if args.samples else args.indices
    out = base / "audition" if args.samples else RECORDINGS
    with torch.inference_mode():
        for key in args.voices:
            for start in range(0, len(indices), args.batch):
                render(model, key, indices[start:start+args.batch], out, args.seed + int(key[-1]) + start)


if __name__ == "__main__":
    main()
