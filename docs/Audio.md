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

[引导词](../Light/Audio/Guidance.gd)分为「聆听周围」「自然呼吸」「善待自己」三组，每组 12 句。v0.8.6 在本机使用 [Qwen3-TTS 12Hz 1.7B CustomVoice](https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice) 合成中英文各六种音色。每种音色使用固定的预设说话人、语气指令和一段由该预设合成的参考音频。参考音频的编码随制作工具保存在 [guide_references.npz](../tools/guide_references.npz) 中。游戏仅播放离线 Ogg 文件，无需语音模型，也不录制玩家的声音。

| 选择页 | 中文音色 | 英文音色 | 文件前缀 | 预设说话人 |
| --- | --- | --- | --- | --- |
| 女声 1 | 轻柔 | Gentle | `zh0`、`en0` | Vivian |
| 女声 2 | 清亮 | Bright | `zh2`、`en2` | Serena |
| 女声 3 | 舒缓 | Soft | `zh4`、`en4` | Ono_Anna |
| 男声 1 | 低沉 | Deep | `zh1`、`en1` | Uncle_Fu |
| 男声 2 | 温厚 | Warm | `zh3`、`en3` | Ryan |
| 男声 3 | 清朗 | Clear | `zh5`、`en5` | Dylan（中）、Aiden（英） |

[Voices](../Light/Assets/Audio/Voices/) 中共有 432 条配音。文件末尾两位为从 00 开始的引导词编号。例如 `zh0_12.ogg` 是「轻柔」的「自然呼吸」第一句。试听用当前引导的前两句。确认后，同一语言下更换引导、暂停、继续或开启「专注」都会保留所选音色。`voice_zh` 和 `voice_en` 分别保存选择，0 表示仅文字，1 至 6 对应文件编号加一。切换语言时按对应语言的偏好播放。

1 分钟练习使用每组的第 1、2、6、7、11、12 句，其他时长使用全部 12 句。练习越长，中间各句的间隔越长，最后一句在结束前 10 秒开始。改动文字或顺序后，需同步更新相应语音。

每句修整首尾和过长的停顿，减弱齿音并控制动态，目标响度约为 −21 LUFS。开头留 0.31 秒供背景声降低，环境声与音乐最多降低 7.5 dB，恢复的时间常数为 0.85 秒。中途切换引导时，若剩余时间不足以读完整句，会从下一句开始播放。

## 重新制作

仓库已包含可直接播放的音频，正常运行和导出无需执行这些步骤。

1. **生成引导**　在独立的 Python 环境中安装 `qwen-tts==0.1.1`、`soundfile` 和适配本机 CUDA 的 PyTorch。本次使用 Python 3.12、PyTorch 2.8.0。将上述模型含语音分词器下载至 `.engine/audio/qwen3-custom/`。从仓库根目录运行 `python tools/guides.py`，原始录音写入 `.engine/audio/guided_fixed/`。加 `--samples` 仅生成「自然呼吸」前两句，写入 `.engine/audio/audition/`。可用 `--voices zh0 zh1 --indices 12 --seed 1285` 单独重做。显存紧张时可调小 `--batch`。
2. **处理声音**　在安装了 `numpy scipy soundfile pyloudnorm imageio-ffmpeg` 的环境中运行 `python tools/master_audio.py voice`。脚本先检查整套原始录音再写入游戏。模型仍有随机性，需检查句首残音、漏读、读音和停顿，异常时保留同一参考音色并换种子重做。
3. **检查音色**　另装 `sherpa-onnx`，将 [3D-Speaker CAMPPlus 模型](https://github.com/k2-fsa/sherpa-onnx/releases/download/speaker-recongition-models/3dspeaker_speech_campplus_sv_zh-cn_16k-common.onnx) 放到本地。运行 `python tools/check_voices.py 模型文件路径`。每句与同音色其余 35 句的平均声纹及同语言另五种音色比较。分数用于筛查混入的声音，仍应连续试听整组的语气和节奏。
4. **检查播放**　用 Godot 重新导入声音。运行 [.qa/meditation.gd](../.qa/meditation.gd) 和 [.qa/dark_screen.gd](../.qa/dark_screen.gd)，检查两句试听、确认与取消、跨句播放、字幕宽度和「专注」的唤醒操作。
5. **单独更新环境声**　需要更换环境声时，将上表三个作品的高质量 MP3 预览按编号存入 `.engine/audio/`，运行 `python tools/master_audio.py field`。
