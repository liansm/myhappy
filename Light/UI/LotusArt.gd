extends Control

# Painted at the UI's logical resolution. Each track has a different dusk palette.
var song = 0
const SKY = [
	["112449","337480","ffdfaa","feab97"],
	["242152","996389","ffe6b3","ebb4dc"],
	["182b54","507eac","fff2be","96d8e2"]
]

func _draw():
	var colors = SKY[song]
	var sky = Color(colors[0])
	var shore = Color(colors[1])
	var gold = Color(colors[2])
	var pink = Color(colors[3])
	var rng = RandomNumberGenerator.new()
	rng.seed = 729 + song
	var sun = Vector2(178,100)
	for y in 310:
		var v = smoothstep(5,193,y)
		var col = sky.lerp(shore,v).lerp(Color("101e39"),smoothstep(170,270,y))
		draw_rect(Rect2(0,y,356,1.1),col)
	for i in 65:
		var p = Vector2(rng.randf_range(0,356),rng.randf_range(0,160))
		draw_circle(p,rng.randf_range(.4,1.55),Color(gold,rng.randf_range(.18,.76)),true,-1,true)
	for i in 34:
		draw_circle(sun,138-i*2.55,Color(gold,.011),true,-1,true)
	for r in [73,79,105]:
		draw_circle(sun,r,Color(gold,.38 if r!=105 else .18),false,1,true)
	draw_circle(sun,55,Color(gold,.92),true,-1,true)
	for layer in 3:
		var ridge = PackedVector2Array([Vector2(0,187)])
		for i in 90:
			var x = i * 4.
			var y = 134 + layer*16 + 10*sin(x*.047+layer) + 4*sin(x*.075-layer)
			y -= abs(x-178)*.24 + rng.randf_range(0,2)
			ridge.append(Vector2(x,y))
		ridge.append(Vector2(356,187))
		draw_colored_polygon(ridge,Color(shore.lerp(sky,.19+layer*.31),.8))
	for i in 100:
		var x = rng.randf_range(0,356)
		var y = rng.randf_range(187,232)
		var gleam = abs(x-178) < 33+(y-187)*.78
		draw_line(Vector2(x,y),Vector2(x+rng.randf_range(5,30),y),Color(gold,.35 if gleam else .09),1,true)
	for r in [69,102,128]:
		draw_set_transform(Vector2(178,193),0,Vector2(1,.093))
		draw_arc(Vector2.ZERO,r,0,TAU,85,Color(gold,.6))
	draw_set_transform(Vector2.ZERO)
	for i in [2,-2,1,-1,0]:
		petal(i*.47,96-abs(i)*5,26,pink,gold)
	for i in [1,-1]:
		petal(i*1.41,105,19,pink.darkened(.34),gold)
		petal(i*.94,73,20,pink.darkened(.1),gold)
		petal(i*.43,59,14,pink,gold)
	for x in [42,68,291,311]:
		var p = Vector2(x,rng.randf_range(38,111))
		var r = rng.randf_range(4,9)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(2,0),p+Vector2(0,r),p-Vector2(2,0)]),gold)
		draw_line(p-Vector2(r*.66,0),p+Vector2(r*.66,0),gold,1,true)

func petal(angle, length_, breadth, base, rim):
	var pts = PackedVector2Array()
	var colors = PackedColorArray()
	for i in 48:
		var u = i/24. if i<=24 else (48-i)/24.
		var dx = breadth * sin(PI*pow(u,.8)) * (1 if i<=24 else -1)
		var point = Vector2(dx,-length_*u).rotated(angle)
		pts.append(Vector2(178,190)+point)
		colors.append(base.darkened(.35).lerp(rim,pow(u,1.38)))
	draw_polygon(pts,colors)
	pts.append(pts[0])
	draw_polyline(pts,Color(rim,.88),1.15,true)
