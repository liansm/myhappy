extends RefCounted

# A saved look contains only scalar values. The story and its poses stay independent.
const SLIDERS=["width","jaw","chin","size","distance","tilt","brow","smile","length"]
const SKINS=["ffe1d2","ffebdc","f7c4a1","d99873","ae7058","824f40"]
const HAIR=["414576","553b3b","a56748","ae779b","497077","b6a2bd","ffffff"]
const IRIS=["76bddd","9ad4b2","ebac5d","c8a6f3","ea869e","8194e4"]
static var OPTIONS={"skin":SKINS.size(),"hair":HAIR.size(),"iris":IRIS.size(),"bangs":3,"cheek":3}
const SEEDS=[
	{},
	{"jaw":77,"width":62,"chin":27,"size":72,"distance":44,"tilt":33,"brow":70,"smile":62,"skin":2,"hair":2,"iris":1,"bangs":1,"cheek":1,"length":28},
	{"jaw":22,"width":40,"chin":76,"size":39,"distance":59,"tilt":65,"brow":30,"smile":41,"skin":1,"hair":5,"iris":3,"bangs":2,"cheek":2,"length":90}
]

static func read(raw):
	var d={}
	if not raw is Dictionary:raw={}
	for key in SLIDERS+OPTIONS.keys():
		var v=raw.get(key,null)
		var stepped=OPTIONS.has(key)
		if typeof(v)!=TYPE_INT and typeof(v)!=TYPE_FLOAT:v=0 if stepped else 50
		d[key]=clampi(int(v),0,OPTIONS[key]-1 if stepped else 100)
	return d

static func randomize_look(current):
	var rng=RandomNumberGenerator.new()
	var d={}
	for key in SLIDERS:d[key]=rng.randi_range(7,93)
	for key in OPTIONS:d[key]=rng.randi_range(0,OPTIONS[key]-1)
	# Make the new result obvious even when the silhouette hardly changes.
	d.hair=(current.hair+rng.randi_range(1,HAIR.size()-1))%HAIR.size()
	return d
