extends RefCounted

# Each line is an independent invitation. Long sessions leave room for listening.
const LISTEN = [
	["找个舒服的姿势。\n眼睛可以睁开，也可以闭上。", "Settle in a way that feels comfortable.\nYou can keep your eyes open."],
	["听听身边，有什么声音离你很近？", "Notice a sound close to you."],
	["再听一听，远处有什么声音？", "Can you hear something farther away?"],
	["如果周围很安静，\n也可以看看身边的一种颜色。", "If it is quiet, you can look for\na color nearby."],
	["选一个你愿意多听一会儿的声音。", "Pick a sound you would like to stay with."],
	["它在慢慢变轻，还是一直都在？", "Does it fade or stay steady?"],
	["走神了也没关系。\n想回来的时候，再听一听。", "It is fine to drift away.\nListen again when you like."],
	["听一听，两个声音之间有什么？", "Notice the space between two sounds."],
	["留意一下声音从哪个方向传来。", "Where does that sound come from?"],
	["你可以换个姿势，再听一会儿。", "Feel free to shift and listen a little longer."],
	["让不同的声音一起留在背景里。", "Let the sounds blend into the background."],
	["慢慢看看四周，准备好再继续。", "Look around. Move on when you are ready."]
]
const BREATHE = [
	["坐着或站着都好。\n让呼吸保持平常的样子。", "Sit or stand as you like.\nLet your breath find its own rhythm."],
	["如果愿意，留意一次自然的吸气。", "If you like, notice one breath coming in."],
	["呼气的时候，不用刻意放慢。", "Let the air out without slowing it down."],
	["下一次呼吸会自己到来。", "Let the next breath come on its own."],
	["不必计数，也不用跟着声音呼吸。", "No need to count or match the sounds."],
	["如果不太舒服，\n可以改看眼前的一件东西。", "If this feels uncomfortable,\nlook at something nearby instead."],
	["走神很自然。\n可以再留意一次平常的呼吸。", "Minds wander. You can come back\nto an ordinary breath."],
	["如果愿意，感受一下空气的温度。", "Notice the temperature of the air if you like."],
	["每一次呼吸的长短都可以不同。", "Each breath can be a different length."],
	["想动一动的话，就动一动吧。", "Move around if you feel like it."],
	["现在可以把注意力放回周围的声音。", "You can turn back to the sounds around you."],
	["看看身边熟悉的东西，慢慢回来。", "Find something familiar nearby.\nTake your time coming back."]
]
const KIND = [
	["这会儿，允许自己歇一歇。", "Give yourself a little time to rest."],
	["如果今天有点难，\n不必急着让自己开心起来。", "If today feels hard,\nyou do not have to cheer up right away."],
	["可以试着说一句，\n「我注意到自己有点累了。」", "You might say to yourself,\n“I notice I am feeling tired.”"],
	["换一句更适合你的话也好。", "Choose different words if they fit better."],
	["如果朋友也有这样的一天，\n你想对朋友说什么？", "If a friend had a day like this,\nwhat would you say to them?"],
	["愿意的话，把这句话也送给自己。", "If you like, offer yourself those words too."],
	["没想到合适的话也没关系。\n我们可以安静地坐一会儿。", "No words coming to mind?\nWe can sit quietly for a while."],
	["留意身边一个让你觉得自在的细节。", "Notice one small thing that feels comfortable."],
	["也许是衣袖的触感，或窗边的光。", "Maybe it is a soft sleeve or the window light."],
	["接下来，你想为自己做件什么小事？", "What small kindness might you like next?"],
	["喝口水，伸个懒腰，或再休息一下。", "A sip of water, a stretch, or a little more rest."],
	["按自己的步子来。\n这一刻，先到这里就好。", "Go at your own pace.\nThis is enough for now."]
]
const TEXTS = [[], LISTEN, BREATHE, KIND]
const SHORT = [0, 1, 5, 6, 10, 11]

static func cue(guide, lang, elapsed, duration):
	if guide == 0:
		return ""
	return TEXTS[guide][cue_index(elapsed, duration)][lang]

static func cue_index(elapsed, duration):
	var count = SHORT.size() if duration == 60 else LISTEN.size()
	# Keep the opening and closing cues near the edges, even at ten minutes.
	var interval = (duration - 20.0) / (count - 2)
	var index = 0 if elapsed < 10 else mini(count - 1, 1 + floori((elapsed - 10) / interval))
	return SHORT[index] if duration == 60 else index

static func clip_path(guide, lang, voice, index):
	var number = (guide - 1) * LISTEN.size() + index
	return "res://Assets/Audio/Voices/%s%d_%02d.ogg" % [["zh","en"][lang], voice - 1, number]
