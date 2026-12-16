"""Offline input to the vocal arrangements, never needed by the game.
The phonetic prompts use common Mandarin characters as sound-alikes so the
speech model pronounces the traditional dharani instead of guessing rare glyphs.
They are not a transcription for display or study.
"""
from pathlib import Path

import soundfile as sf
from guides import engine

WORK = Path(".engine/lotus")
PHRASES = """那摩合拉达那多拉夜耶
那摩阿利耶
婆卢杰帝烁波拉耶
菩提萨朵婆耶
摩诃萨朵婆耶
摩诃迦卢尼迦耶
嗡，萨婆拉罚意
数达那达夏
那摩西吉利朵伊蒙阿利耶
婆卢吉帝世仏拉楞陀婆
那摩那拉锦池
西利摩诃婆多沙咩
萨婆阿他豆舒朋
阿世韵
萨婆萨多那摩婆
萨多那摩婆癿
摩罚特豆达直他
嗡，阿婆卢西
卢迦帝，迦罗帝
伊西利
摩诃菩提萨朵
萨婆萨婆，摩拉摩拉
摩西摩西利陀韵
俱卢俱卢杰蒙
度卢度卢罚舍耶帝
摩诃罚舍耶帝
陀拉陀拉帝利尼
世仏拉耶
遮拉遮拉，摩摩罚摩拉
穆帝利，伊西伊西
世那世那
阿拉申仏拉舍利
罚沙罚申，仏拉舍耶
呼卢呼卢摩拉
呼卢呼卢西利
梭拉梭拉，西利西利
苏卢苏卢
菩提夜菩提夜
菩陀夜菩陀夜
弥帝利夜
那拉锦池，帝利瑟尼那
婆夜摩那，梭婆呵
西陀夜，梭婆呵
摩诃西陀夜，梭婆呵
西陀玉意，世婆拉耶
梭婆呵
那拉锦池，梭婆呵
摩拉那拉，梭婆呵
西拉僧阿穆癿耶
梭婆呵
梭婆摩诃阿西陀夜
梭婆呵
者吉拉阿西陀夜，梭婆呵
波陀摩杰西陀夜，梭婆呵
那拉锦池婆癿拉耶，梭婆呵
摩婆利胜杰拉夜，梭婆呵
那摩合拉达那多拉夜耶
那摩阿利耶
婆卢吉帝，烁婆拉夜
梭婆呵
嗡，西殿督，曼多拉
跋陀耶，梭婆呵""".splitlines()


def record():
    WORK.mkdir(exist_ok=True)
    tts = engine("zh")
    for i, text in enumerate(PHRASES):
        path = WORK / ("line%02d.wav" % i)
        result = tts.generate(text+"。", sid=29, speed=.74)
        sf.write(path, result.samples, result.sample_rate)
        print(i, round(len(result.samples)/result.sample_rate, 2), flush=True)


if __name__=="__main__":
    record()
