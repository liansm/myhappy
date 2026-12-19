extends RefCounted

# No scene, file or system clock dependencies. Time is in Unix seconds.
const CATALOG = preload("res://Data/garden.json")
const LETTERS = preload("res://Data/letters.json")
const STAGES = ["幼苗", "生长", "开花", "成熟"]
var data: Dictionary
var kinds: Dictionary = {}

static func starter_bag() -> Dictionary:
	var bag = {}
	for plant in CATALOG.data.plants:
		bag[plant.seed_id] = int(CATALOG.data.crops.starting_seeds)
	return bag

static func valid_items(garden: Dictionary) -> bool:
	if not garden.get("bag") is Dictionary or not garden.get("window_item") is String:
		return false
	var known = []
	var displayable = [""]
	var ids = []
	for plant in CATALOG.data.plants:
		known.append_array([plant.seed_id, plant.item_id])
		displayable.append(plant.item_id)
		ids.append(plant.id)
	for key in garden.bag:
		var n = garden.bag[key]
		if key not in known or typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(n) or n < 0 or n != floor(n):
			return false
	for plot in garden.plants:
		var crop = garden.plants[plot]
		if plot not in CATALOG.data.plots or not crop is Dictionary or crop.get("id") not in ids:
			return false
		if typeof(crop.get("planted_at")) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(crop.planted_at) or crop.planted_at < 0:
			return false
		if not crop.get("watered", false) is bool:
			return false
	# v0.8.1 records have no letters. A receipt is both the unlock and the reward claim.
	var letters = garden.get("letters", {})
	if not letters is Dictionary: return false
	for home in letters:
		if not LETTERS.data.has(home) or not letters[home] is Dictionary or garden.lamps.get(home) != true:
			return false
		for item in letters[home]:
			if not LETTERS.data[home].replies.has(item) or item not in displayable or letters[home][item] != true:
				return false
	return garden.window_item in displayable

func _init(saved: Dictionary = {}):
	data = saved
	for key in ["plants", "lamps"]:
		if not data.get(key) is Dictionary:
			data[key] = {}
	if not data.has("letters"):
		data.letters = {}
	if not data.has("bag"):
		data.bag = starter_bag()
	if not data.has("window_item"):
		data.window_item = ""
	for plant in CATALOG.data.plants:
		kinds[plant.id] = plant

func visit(now: float) -> bool:
	if data.get("started_at", 0) > 0:
		return false
	data.started_at = now
	return true

func count(item: String) -> int:
	return int(data.bag.get(item, 0))

func displayed() -> Dictionary:
	for plant in kinds.values():
		if plant.item_id == data.window_item:
			return plant
	return {}

func decorate(item: String) -> bool:
	if item == data.window_item:
		return false
	if not item.is_empty():
		if count(item) <= 0 or not kinds.values().any(func(p): return p.item_id == item):
			return false
		data.bag[item] = count(item) - 1
	var old = data.window_item
	if not old.is_empty():
		data.bag[old] = count(old) + 1
	data.window_item = item
	return true

func sow(plot: String, plant_id: String, now: float) -> bool:
	if plot not in CATALOG.data.plots or not kinds.has(plant_id) or data.plants.has(plot):
		return false
	var seed_id = kinds[plant_id].seed_id
	if count(seed_id) <= 0:
		return false
	data.bag[seed_id] = count(seed_id) - 1
	data.plants[plot] = {"id": plant_id, "planted_at": now, "watered": false}
	return true

func light_gate(home: String) -> bool:
	if is_lit(home) or not CATALOG.data.neighbors.any(func(h): return h.id == home):
		return false
	data.lamps[home] = true
	return true

func is_lit(home: String) -> bool:
	return data.lamps.get(home, false) == true

func received(home: String, item: String) -> bool:
	return data.letters.get(home, {}).has(item)

func letter_count(home: String = "") -> int:
	if not home.is_empty():
		return data.letters.get(home, {}).size()
	var total = 0
	for receipts in data.letters.values(): total += receipts.size()
	return total

func give(home: String, item: String) -> bool:
	if not is_lit(home) or not LETTERS.data.has(home) or received(home, item):
		return false
	var neighbor = LETTERS.data[home]
	if not neighbor.replies.has(item) or count(item) <= 0 or not kinds.has(neighbor.return_plant):
		return false
	var seed_id = kinds[neighbor.return_plant].seed_id
	data.bag[item] = count(item) - 1
	data.bag[seed_id] = count(seed_id) + 1
	if not data.letters.has(home): data.letters[home] = {}
	data.letters[home][item] = true
	return true

func water():
	data.care = data.get("care", 0.0) + CATALOG.data.tree.watering_bonus

func age(now: float) -> float:
	var start = data.get("started_at", 0.0)
	return maxf(0.0, now - start) + data.get("care", 0.0) if start > 0 else 0.0

func remaining(plot: String, now: float) -> float:
	var crop = data.plants.get(plot, {})
	if not kinds.has(crop.get("id")):
		return 0.0
	var bonus = CATALOG.data.crops.water_seconds if crop.get("watered", false) else 0.0
	return maxf(0.0, kinds[crop.id].growth_seconds - maxf(0.0, now - crop.planted_at) - bonus)

func growth(plot: String, now: float) -> float:
	if not data.plants.has(plot):
		return 0.0
	var duration = kinds[data.plants[plot].id].growth_seconds
	return 1.0 - remaining(plot, now) / duration

func stage(plot: String, now: float) -> int:
	var t = growth(plot, now)
	if t >= 1.0: return 3
	if t >= 0.65: return 2
	return 1 if t >= 0.25 else 0

func water_crop(plot: String, now: float) -> bool:
	if remaining(plot, now) <= 0.0 or data.plants[plot].get("watered", false):
		return false
	data.plants[plot].watered = true
	return true

func harvest(plot: String, now: float) -> bool:
	if not data.plants.has(plot) or remaining(plot, now) > 0.0:
		return false
	var plant = kinds[data.plants[plot].id]
	data.bag[plant.item_id] = count(plant.item_id) + 1
	data.bag[plant.seed_id] = count(plant.seed_id) + int(CATALOG.data.crops.seeds_per_harvest)
	data.plants.erase(plot)
	return true
