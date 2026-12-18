extends Control

# Small botanical illustrations drawn at the UI scale, also used in the sowing dialog.
var model: String

func oval(center: Vector2, radii: Vector2, color: String, angle := 0.0):
	var points = PackedVector2Array()
	for i in 32:
		points.append(center + (Vector2.from_angle(i * TAU / 32) * radii).rotated(angle))
	draw_colored_polygon(points, Color(color))
	points.append(points[0])
	draw_polyline(points, Color(color), 1.0, true)

func _draw():
	var c = Vector2(48, 48)
	draw_circle(c, 47, Color("112946"), true, -1, true)
	draw_arc(c, 46, 0, TAU, 64, Color("a6e2cd55"), 1.3, true)
	if model == "pumpkin":
		draw_line(Vector2(44, 39), Vector2(54, 17), Color("d4d971"), 6, true)
		oval(Vector2(37, 22), Vector2(13, 6), "77b572", 0.51)
		for i in [-2, 2, -1, 1, 0]:
			oval(Vector2(48 + i * 10, 55), Vector2(13, 24 - abs(i)), ["ffc554", "ff9b3d", "e77336"][abs(i)], 0.08 * i)
		oval(Vector2(45, 46), Vector2(3, 8), "ffea93", 0.12)
		return
	draw_line(Vector2(47, 36), Vector2(47, 82), Color("9ecb74"), 3.6, true)
	oval(Vector2(34, 68), Vector2(15, 6), "6dbf8b", 0.55)
	oval(Vector2(60, 72), Vector2(15, 6), "a2d27c", -0.54)
	if model == "sunflower":
		var center = Vector2(48, 37)
		for i in 12:
			var angle = i * TAU / 12
			oval(center + Vector2.from_angle(angle) * 18, Vector2(11, 5), "ffdf64" if i % 2 else "ffac3e", angle)
		draw_circle(center, 13, Color("864134"), true, -1, true)
		for i in 8:
			draw_circle(center + Vector2.from_angle(i * TAU / 8) * 8, 1.6, Color("ee9945"), true, -1, true)
	else:
		draw_line(Vector2(48, 44), Vector2(42, 19), Color("a0d484"), 3, true)
		for i in 3:
			var at = [Vector2(31, 28), Vector2(60, 35), Vector2(36, 48)][i]
			draw_line(at, Vector2(46, at.y - 9), Color("99cf79"), 2.6, true)
			oval(at, Vector2(10, 12), "8983f2" if i != 1 else "6da5f6")
			oval(at + Vector2(0, 8), Vector2(13, 5), "b9cdff")
			oval(at + Vector2(0, 12), Vector2(3, 4), "fff2aa")
			oval(at + Vector2(-4, -4), Vector2(2, 4), "dfd6ff", .3)
