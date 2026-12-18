extends RefCounted

# No scene, file or system clock dependencies. Time is in Unix seconds.
const CATALOG = preload("res://Data/garden.json")
var data: Dictionary
var kinds: Dictionary = {}

func _init(saved: Dictionary = {}):
	data = saved
	for key in ["plants", "lamps"]:
		if not data.get(key) is Dictionary:
			data[key] = {}
	for plant in CATALOG.data.plants:
		kinds[plant.id] = plant

func visit(now: float) -> bool:
	if data.get("started_at", 0) > 0:
		return false
	data.started_at = now
	return true

func sow(plot: String, plant_id: String, now: float) -> bool:
	if plot not in CATALOG.data.plots or not kinds.has(plant_id) or data.plants.has(plot):
		return false
	data.plants[plot] = {"id": plant_id, "planted_at": now}
	return true

func light_gate(home: String) -> bool:
	if is_lit(home) or not CATALOG.data.neighbors.any(func(h): return h.id == home):
		return false
	data.lamps[home] = true
	return true

func is_lit(home: String) -> bool:
	return data.lamps.get(home, false) == true

func water():
	data.care = data.get("care", 0.0) + CATALOG.data.tree.watering_bonus

func age(now: float) -> float:
	var start = data.get("started_at", 0.0)
	return maxf(0.0, now - start) + data.get("care", 0.0) if start > 0 else 0.0

func growth(plot: String, now: float) -> float:
	var crop = data.plants.get(plot, {})
	if not kinds.has(crop.get("id")):
		return 0.0
	return smoothstep(0.0, kinds[crop.id].growth_seconds, now - crop.planted_at)
