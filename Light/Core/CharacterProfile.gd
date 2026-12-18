extends RefCounted

# Public display names may change. These stable keys identify the template and clothing.
const AVATARS = ["star", "hazel", "lilac"]
const OUTFITS = ["tide", "grove", "berry"]
const CLOTHES = ["海盐蓝", "松林绿", "莓果红"]
const MAX_NAME = 12

static func name_error(raw: String) -> String:
	var value = raw.strip_edges()
	if value.is_empty(): return "请先写下名字"
	if value.length() > MAX_NAME: return "名字最多 12 个字"
	for i in value.length():
		var c = value.unicode_at(i)
		if (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122): continue
		# Limit accepted ideographs to those present in the bundled font on both platforms.
		if (c >= 0x3400 and c <= 0x4db5) or (c >= 0x4e00 and c <= 0x9fef): continue
		return "请使用汉字、英文字母或数字"
	return ""

static func valid(data) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true # Waiting for confirmation on first launch.
	var id = data.get("character_id")
	var label = data.get("name")
	return id is String and id.length() == 32 and id.is_valid_hex_number() \
		and label is String and label == label.strip_edges() and name_error(label).is_empty() \
		and data.get("avatar_id") in AVATARS and data.get("outfit_id") in OUTFITS

static func create(previous: Dictionary, label: String, slot: int, outfit: int) -> Dictionary:
	var id = previous.get("character_id", "")
	if id.is_empty():
		id = Crypto.new().generate_random_bytes(16).hex_encode()
	return {"character_id": id, "name": label.strip_edges(), "avatar_id": AVATARS[slot], "outfit_id": OUTFITS[outfit]}

static func outfit_index(data: Dictionary) -> int:
	return maxi(0, OUTFITS.find(data.get("outfit_id", "")))
