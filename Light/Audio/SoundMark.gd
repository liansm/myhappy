extends Control

var kind = 0
var ink = Color("ffdf9d")

func _draw():
	var s = size.x / 48.0
	draw_set_transform(size * .5, 0, Vector2(s, s))
	match kind:
		0:
			for row in range(-1, 2):
				var points = PackedVector2Array()
				for x in range(-20, 21):
					points.append(Vector2(x, row * 9 + 2.5 * sin(.29 * x)))
				draw_polyline(points, ink, 2.2, true)
		1:
			draw_polyline(PackedVector2Array([Vector2(0,19),Vector2(-9,17),Vector2(-15,10),Vector2(-16,3),Vector2(-11,-8),Vector2(-8,0),Vector2(-3,-9),Vector2(-3,-20),Vector2(5,-13),Vector2(10,-2),Vector2(13,-7),Vector2(16,3),Vector2(14,12),Vector2(8,17),Vector2(0,19)]), ink, 2.1, true)
			draw_colored_polygon(PackedVector2Array([Vector2(0,16),Vector2(-6,12),Vector2(0,1),Vector2(6,10),Vector2(4,15)]),ink)
		2:
			draw_arc(Vector2(-12,-2),7,PI*.5,PI*1.5,25,ink,2,true)
			draw_arc(Vector2(-1,-7),11,PI*1.05,PI*1.96,32,ink,2,true)
			draw_arc(Vector2(12,-2),7,-PI*.62,PI*.5,24,ink,2,true)
			draw_line(Vector2(-12,5),Vector2(12,5),ink,2,true)
			for x in [-9,1,11]:
				draw_line(Vector2(x,10),Vector2(x-3,17),ink,2,true)
		3:
			draw_circle(Vector2.ZERO,15,ink,false,2,true)
			draw_line(Vector2(-14,14),Vector2(14,-14),ink,2,true)
		4:
			for x in [-9,10]:
				var p = Vector2(x,10-x*.23)
				draw_circle(p,5.6,ink,true,-1,true)
				draw_line(p+Vector2(4,0),p+Vector2(4,-24),ink,2.5,true)
			draw_line(Vector2(-5,-12),Vector2(14,-16),ink,4,true)
