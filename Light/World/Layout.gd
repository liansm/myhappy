@tool
extends Node3D

# Author positions once, in Light.tscn. The preview, game and exporter consume the same layout.
const Valley = preload("res://World/Valley.gd")
const Catalog = preload("res://Data/garden.json")
@export var show_preview := true
@export_range(0.5, 1.5, 0.05) var windmill_scale := 1.0
@export_range(0.1, 2.0, 0.1) var grass_density := 1.0
@export var sun_angles := Vector3(-40, 137, 0)
var preview
var _last_layout := {}
var _wait := 0.0

func _ready():
	set_process(Engine.is_editor_hint())

func _point(path: String) -> Vector3:
	return to_local(get_node(path).global_position)

func snapshot() -> Dictionary:
	var info = {
		"spawn": _point("Yard/Start"), "tree": _point("Yard/WishTree"),
		"mill": _point("Windmill"), "mill_scale": windmill_scale,
		"sun_angles": sun_angles, "density": grass_density,
		"plots": [], "plot_stops": [], "homes": [], "lamps": [], "roads": [], "trees": [],
		"stops": [_point("Yard/Arrival"), _point("Yard/WishTree/Arrival")]
	}
	for id in Catalog.data.plots:
		info.plots.append(_point("Yard/" + id))
		info.plot_stops.append(_point("Yard/" + id + "/Arrival"))
	info.stops.append(info.plot_stops[0])
	for home in Catalog.data.neighbors:
		var path = "Homes/" + home.id
		info.homes.append(_point(path))
		info.lamps.append(_point(path + "/Lamp"))
		info.stops.append(_point(path + "/Arrival"))
	info.stops.append(_point("Windmill/Arrival"))
	for road in $Roads.get_children():
		var points = []
		for marker in road.get_children():
			points.append(to_local(marker.global_position))
		var destination = "Windmill" if road.name == &"Windmill" else "Homes/" + str(road.name)
		points.append(_point(destination + "/RoadEnd"))
		info.roads.append(points)
	for tree in $Trees.get_children():
		info.trees.append({"at": to_local(tree.global_position),
			"height": clampf(tree.get_meta("height", 6.0), 1.0, 16.0),
			"palette": clampi(tree.get_meta("palette", 0), 0, 3)})
	return info

func _process(dt):
	# Debounce drag operations. Preview nodes are internal and never saved to the scene.
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = 0.2
	var layout = snapshot() if show_preview else {}
	if layout != _last_layout:
		_last_layout = layout
		_wait = 0.4
		return
	if is_instance_valid(preview) and preview.layout != layout:
		preview.queue_free()
		preview = null
	if show_preview and not is_instance_valid(preview):
		make_preview(layout)

func make_preview(layout):
	preview = Valley.new()
	preview.layout = layout
	preview.preview_only = true
	preview.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(preview, false, Node.INTERNAL_MODE_BACK)
