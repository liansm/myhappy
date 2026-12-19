# 莲音 · 人声唱诵

在游戏右上角选择「音乐」试听。每次启动时使用游戏原声。玩家选曲后，播放器暂时接管背景音乐并降低雨声和鸟鸣。收起面板后仍可听歌。切换到窗边冥想时会记下原曲、位置和暂停状态，退出练习时恢复。声音只在本机播放。

## 曲目与来源

| 收录曲目 | 来源 | 本版处理 |
| --- | --- | --- |
| 般若心经 | Nyarlathotep1001 发布的[普通话居士独诵](https://commons.wikimedia.org/wiki/File:Bore_Xinjing_般若心经_%28Heart_Sutra%29_in_Mandarin_recited_by_a_Chinese_Buddhist_layperson.ogg)，文件页标注 CC0 1.0 | 去除开头结尾的设备碰触声，保留诵读，加入轻钟声和少量混响 |
| 大悲咒 | 唐代伽梵达摩译《千手千眼观世音菩萨广大圆满无碍大悲心陀罗尼经》中的咒文。可对照[经文](https://cbetaonline.dila.edu.tw/zh/T1060)、[八十四句](https://buddhists.cc/zh/texts/dabeizhou/)与[汉语读音](https://sutramoments.com/zh-CN/sutras/great-compassion-mantra) | 用 [Kokoro v1.1-zh](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh) 离线合成女声，调整音高、句尾和速度，加入轻钟与持续音。各地念法有差别，本版为游戏编配，发音可能有出入 |
| 三皈依 | [Buddham Saranam Gacchami](https://commons.wikimedia.org/wiki/File:Buddham_Saranam_Gacchami_-_Male_Voice,_with_Female_Chorus.oga)，文件页署名 Hariharan，标注 CC0 1.0，另见 [Internet Archive 的条目](https://archive.org/details/BuddhamSaranamGacchami) | 巴利语，男声领唱与女声合诵。保留全曲，调整起音和响度 |

以上录音授权信息以来源页面为准，见 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。其中《三皈依》由第三方上传。公开发行前应复核录音的权利来源，尤其是上传者对该录音的授权权限。唱诵仅供自愿聆听，不承诺治疗效果。

## 离线制作与复测

游戏直接读取 [三个 Ogg Vorbis 文件](../Light/Assets/Audio/Lotus/)，不需要语音引擎。重新制作时在仓库根目录运行以下命令。

1. 把两个真人录音的原始文件放入 `.engine/lotus/`，保留 Commons 文件名并将空格换成下划线。《心经》使用第一个版本，文件名以 `layperson.ogg` 结尾。
2. 《大悲咒》仍使用 [Kokoro 中文模型](https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/kokoro-multi-lang-v1_1.tar.bz2)。解压至 `.engine/audio/kokoro-multi-lang-v1_1/`，在 Python 环境安装 `sherpa-onnx numpy scipy soundfile praat-parselmouth pyloudnorm imageio-ffmpeg`。
3. 运行 `python tools/chant.py` 生成中文短句，再运行 `python tools/lotus_mix.py`。也可以给后一个脚本传入 `heart`、`compassion` 或 `refuge` 单独制作。三首综合响度约为 −19.6 LUFS。换模型或语速后应重新校听并调整剪辑时间。
4. 用 Godot 4.8 导入工程。用 `--path Light --script` 加 [.qa/music.gd](../.qa/music.gd) 的绝对路径可复测播放器和冥想联动，需要图形环境与音频设备。
