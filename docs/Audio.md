# 窗边冥想 · 录音来源与配音制作

## 现场录音

以下三个 Freesound 作品均由上传者标注为 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。括号内为原素材在本地制作目录中的文件名。游戏使用经剪辑与混音处理的 Ogg Vorbis 版本。

| 声音 | 作者与原始作品 | 在游戏中的处理 |
| --- | --- | --- |
| 海浪 | SamsterBirdies · [Calm ocean waves](https://freesound.org/people/SamsterBirdies/sounds/578524/)（578524.mp3） | 轻微放慢波浪，收敛低频和浪尖的高频，约 180 秒 |
| 炉火 | moxobna · [crackling_fire_021012.wav](https://freesound.org/people/moxobna/sounds/145774/)（145774.mp3） | 减少低频轰鸣，对较响的爆裂声做短时增益控制，163 秒 |
| 窗雨 | AderuMoro · [Stereo Interior Rain on Window](https://freesound.org/people/AderuMoro/sounds/845591/)（845591.mp3） | 保留室内立体声空间，减轻雨点敲击玻璃的突出频段，184 秒 |

各轨使用 6 秒等功率交叉淡化形成循环。在同一音量设置下，三段实录的综合响度接近 −23.4 LUFS。钢琴由本项目的 [ambience.py](../tools/ambience.py) 合成。初始故事的雨声仍是 [score.py](../tools/score.py) 生成的独立音轨。

## 引导配音

[引导词](../Light/Audio/Guidance.gd)包含 3 组，每组 12 句。中文使用 [Kokoro v1.1-zh](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh)，英文使用 [Kokoro v1.0](https://huggingface.co/hexgrad/Kokoro-82M)。通过 [sherpa-onnx](https://k2-fsa.github.io/sherpa/onnx/tts/pretrained_models/kokoro.html) 在制作阶段离线合成两套音色。发布包仅需配音文件。播放不依赖设备语音、联网或模型推理。

配音保存在 [Voices](../Light/Assets/Audio/Voices/) 中。资源命名如 `zh0_12.ogg`。前两位表示语言，接下来 0 为女声、1 为男声。末尾两位是按引导词原顺序从 00 开始的编号。短版由同一组序号取样。若改动文字或顺序，需要重新生成相应语音并校对。

单条人声做去齿音、动态控制、响度匹配与首尾淡化。预留 0.31 秒供背景声降低。播放时环境声与钢琴最多降低 7.5 dB，恢复的时间常数为 0.85 秒。人声控件的 85 表示游戏内的默认相对音量，设备系统音量不变。

## 重新制作

仓库已包含可直接播放的音频，正常导出无需执行下列操作。若需要重新制作，在项目根目录使用 Python，安装 `numpy scipy soundfile pyloudnorm imageio-ffmpeg sherpa-onnx`。本次制作使用 sherpa-onnx 2.0.4。

1. 将上表三个作品的高质量 MP3 预览按编号存入 `.engine/audio/`，运行 `python tools/master_audio.py field`。
2. 从 sherpa-onnx 的 [中文模型包](https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/kokoro-multi-lang-v1_1.tar.bz2) 和 [英文模型包](https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/kokoro-multi-lang-v1_0.tar.bz2) 解压到同一目录，保留各模型顶层文件夹。运行 `python tools/guides.py`，再运行 `python tools/master_audio.py voice`。
3. 用 Godot 重新导入声音。运行 [.qa/meditation.gd](../.qa/meditation.gd) 检查全部配音、试听、静音、自动降低背景音量、暂停和返回。试听新内容并确认文字与语音一致。
