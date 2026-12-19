extends RefCounted

# Each line is an independent invitation. Long sessions leave room for listening.
const LISTEN = [
	["找个舒服的姿势，慢慢安顿下来。\n想闭上眼睛也可以。", "Take a moment to get comfortable.\nYou can close your eyes if you like."],
	["听一听，离你最近的是什么声音？", "What's the closest sound you can hear?"],
	["再听听远处，能听见什么呢？", "Can you hear anything further away?"],
	["四周很安静的话，\n也可以看看身边有什么颜色。", "If it's quiet, take a look around.\nWhat colors do you see?"],
	["挑一种你喜欢的声音，\n陪它待一会儿。", "Choose a sound you like.\nStay with it for a little while."],
	["这声音一直都在，\n还是慢慢地消失了？", "Does the sound linger,\nor does it slowly fade away?"],
	["走神了也没关系。\n想起来了，就再听一听。", "It's okay if your mind wanders.\nJust listen again when you're ready."],
	["两种声音之间，\n有没有片刻的安静？", "Is there a little quiet\nbetween one sound and the next?"],
	["留意一下，这声音是从哪儿传来的？", "Where is that sound coming from?"],
	["想换个姿势的话，\n就动一动，再接着听。", "Feel free to shift a little\nas you listen."],
	["现在，让这些声音慢慢融在一起。", "Now let all those sounds blend together."],
	["慢慢看看四周。\n等你准备好了，我们再继续。", "Take a look around.\nThere's no hurry."]
]
const BREATHE = [
	["坐着或站着，都可以。\n像平常那样呼吸就好。", "Make yourself comfortable.\nJust breathe as you normally would."],
	["吸气的时候，\n留意一下空气经过鼻尖的感觉。", "As you breathe in, feel the air\nat the tip of your nose."],
	["呼气的时候，让气息自然地流出去。", "As you breathe out,\nlet the air leave on its own."],
	["等一等，下一口气自然会来。", "Give the next breath time to come."],
	["不用数拍子，\n也不用跟着我的声音呼吸。", "There's no need to count,\nor to keep time with my voice."],
	["如果不太舒服，\n也可以看看眼前熟悉的东西。", "If this feels uncomfortable,\nlook at something familiar instead."],
	["走神了，很正常。\n我们再听听自己的呼吸。", "It's natural for your mind to drift.\nCome back to the sound of your breath."],
	["也许你能感觉到，\n吸进来的空气有一点凉。", "You might notice a little coolness\nas you breathe in."],
	["有时候呼吸长一点，\n有时候短一点，都没关系。", "Some breaths are long, some are short.\nEither is fine."],
	["想动一动，就动一动吧。", "Go ahead and move if you'd like to."],
	["现在，听听身边的声音。", "Now listen to the sounds around you."],
	["慢慢看看周围。\n按自己的节奏，回到这里。", "Look around the room.\nTake your time coming back."]
]
const KIND = [
	["忙了这么久，\n现在，给自己一点时间歇一歇。", "Let's take a moment to rest."],
	["如果今天过得有点难，\n不用急着让自己开心起来。", "If today's been hard,\nyou don't have to cheer up right away."],
	["你可以轻轻地对自己说，\n我好像有点累了。", "You might say to yourself,\n“I think I'm a little tired.”"],
	["也可以换一句，\n听起来更像你平时说的话。", "Or use words that sound more like you."],
	["如果是朋友遇上了这样的一天，\n你会对他说些什么呢？", "If a friend had a day like this,\nwhat would you say to them?"],
	["愿意的话，\n把这句话也送给自己吧。", "If you'd like, say those same words\nto yourself."],
	["一时想不到，也没关系。\n我们就安静地待一会儿。", "It's okay if nothing comes to mind.\nWe can sit quietly for a while."],
	["看看身边，有什么让你觉得自在？", "What's one small thing around you\nthat brings you comfort?"],
	["也许是柔软的衣袖，\n也许是窗边的一缕光。", "Maybe it's the softness of your sleeve,\nor the light by the window."],
	["待会儿，你想为自己做点什么呢？", "What's one kind thing you could do\nfor yourself after this?"],
	["喝口水，伸个懒腰，\n或者，再歇一会儿。", "Maybe a sip of water, a stretch,\nor a little more rest."],
	["今天就先到这儿吧。\n慢慢来，不着急。", "Let's leave it here for today.\nTake all the time you need."]
]
const TEXTS = [[], LISTEN, BREATHE, KIND]
const SHORT = [0, 1, 5, 6, 10, 11]

static func cue(guide, lang, elapsed, duration):
	if guide == 0:
		return ""
	return TEXTS[guide][cue_index(elapsed, duration)][lang]

static func cue_index(elapsed, duration):
	var count = SHORT.size() if duration == 60 else LISTEN.size()
	# Keep the opening and closing cues near the edges, even at an hour.
	var interval = (duration - 20.0) / (count - 2)
	var index = 0 if elapsed < 10 else mini(count - 1, 1 + floori((elapsed - 10) / interval))
	return SHORT[index] if duration == 60 else index

static func clip_path(guide, lang, voice, index):
	var number = (guide - 1) * LISTEN.size() + index
	return "res://Assets/Audio/Voices/%s%d_%02d.ogg" % [["zh","en"][lang], voice - 1, number]
