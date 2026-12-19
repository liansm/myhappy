extends Control

# A perforated stamp in the colours of the sender's cottage.
var roof: Array
var blossom: String

func patch(points: PackedVector2Array, color: String):
	draw_colored_polygon(points, Color(color))
	points.append(points[0])
	draw_polyline(points, Color(color), .8, true)

func block(x,y,w,h,col):
	draw_rect(Rect2(x,y,w,h), Color(col))

func dot(x,y,r,col):
	draw_circle(Vector2(x,y),r,Color(col),true,-1,true)

func _draw():
	var paper = "fffef2"
	var ink = Color("395369aa")
	block(3,3,106,121,"bca88090")
	block(0,0,106,121,paper)
	for i in 11:
		for edge in [0,121]:
			dot(3+10*i,edge,3.7,paper)
	for i in 12:
		for edge in [0,106]:
			dot(edge,5+10*i,3.7,paper)
	block(6,6,94,109,"8dccda")
	block(6,6,94,22,"79bacf")
	block(6,28,94,18,"83c4d7")
	dot(75,29,14,"ffe99b")
	for i in 3:
		dot(23+i*11,29,7 if i!=1 else 11,"fff6db")
	block(18,29,33,7,"fff6db")
	patch([Vector2(6,75),Vector2(52,47),Vector2(100,61),Vector2(100,103),Vector2(6,103)],"5c9583")
	block(6,79,94,36,"98bd72")
	block(18,62,4,25,"774a3d")
	for xy in [Vector2(16,60),Vector2(26,63),Vector2(22,51)]:
		dot(xy.x,xy.y,10,blossom)
	block(38,57,50,34,"fff0b6")
	block(73,39,6,18,roof[0])
	patch([Vector2(32,60),Vector2(62,34),Vector2(94,60)],roof[1])
	patch([Vector2(37,57),Vector2(62,34),Vector2(62,41)],roof[2])
	dot(62,51,4,"ffdf82")
	block(57,70,11,21,roof[0])
	for x in [42,73]:
		block(x,67,10,12,roof[1])
		block(x+1,68,8,10,"ffe385")
		block(x+4,67,1,12,roof[1])
	patch([Vector2(57,91),Vector2(68,91),Vector2(80,115),Vector2(33,115)],"ffdf9f")
	for x in [12,23,32,86,93]:
		dot(x,101+4*sin(x),3,"fff6c7")
		dot(x+1,109+2*sin(x),2,blossom)
	draw_arc(Vector2(8,107),23,0,TAU,48,ink,1.7,true)
	draw_arc(Vector2(8,107),19,0,TAU,48,ink,1.1,true)
	for j in 3:
		var pts=PackedVector2Array()
		for k in 58:
			pts.append(Vector2(-71+k,100+j*7+2*sin(k*.19)))
		draw_polyline(pts,ink,1.65,true)
	var star=PackedVector2Array()
	for i in 8:
		star.append(Vector2(8,107)+Vector2.from_angle(i*PI/4)*(4. if i%2 else 13.))
	draw_colored_polygon(star,ink)
