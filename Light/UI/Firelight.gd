extends Control

# Each tongue bends independently above a fixed bed of coals. Use session time
# so pausing or rebuilding the interface never restarts the fire.
var frame := -1
var glow := GradientTexture2D.new()

func _ready():
	var ramp = Gradient.new()
	ramp.colors = PackedColorArray([Color("ffab477a"),Color("ff772e3d"),Color("ff671300")])
	ramp.offsets = PackedFloat32Array([0.,.44,1.])
	glow.gradient = ramp
	glow.width = 192
	glow.height = 192
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1.,.5)

func burn(seconds):
	var next = floori(seconds*30.)
	if next!=frame:
		frame = next
		queue_redraw()

func tongue(base: Vector2, width: float, height: float, lean: float, bend: float, color: Color):
	var tip = base+Vector2(lean,-height)
	var shape = PackedVector2Array()
	# Two curved sides start at the same rounded base and meet at a sharp tip.
	for side in [-1.,1.]:
		var lower = base+Vector2(side*width*1.5,-height*.10)
		var upper = base+Vector2(bend+side*width*.53,-height*.55)
		for i in 20:
			var t = i/20. if side<0. else 1.-i/20.
			shape.append(base.bezier_interpolate(lower,upper,tip,t))
	draw_colored_polygon(shape,color)
	shape.append(shape[0])
	draw_polyline(shape,color,1.,true)

func _draw():
	draw_set_transform(size*.5)
	var t = frame/30.
	var sway = sin(t*2.05)*4.8+sin(t*4.7)*2.4
	var lift = sin(t*3.8)*3.2+sin(t*6.5+.7)*1.6
	var radius = 79.+lift
	draw_texture_rect(glow,Rect2(Vector2(-radius,-radius+6.),Vector2.ONE*radius*2.),false)
	for i in 7:
		var age = fposmod(t*(.38+.055*(i%3))+i*.317,1.)
		var x = sin(i*2.4)*20.+sin(t*2.+i)*5.+sway*age
		var y = 2.-age*(52.+i*3.)
		draw_circle(Vector2(x,y),1.45-age*.85,Color(1.,.74,.35,sin(PI*age)*.88),true,-1,true)
	var base = Vector2(0,30)
	tongue(base,26.,66.+lift,sway-5.,9.+sway*.6,Color("ff923c"))
	tongue(base+Vector2(-9.,-1.),16.,43.+sin(t*4.1)*5.,-10.+sway*.7,-5.,Color("ff8a33"))
	tongue(base+Vector2(9.,-1.),16.,47.+sin(t*3.5+.9)*5.,12.+sway*.5,6.,Color("ff9f41"))
	tongue(base,23.,54.+lift,sway-3.,6.+sway*.3,Color("ffbe51"))
	tongue(base+Vector2(-5.,0.),15.,34.+sin(t*4.)*4.,-8.+sway*.4,-2.,Color("ffcf65"))
	tongue(base,17.,39.+sin(t*3.2)*4.,sway*.69+4.,-5.,Color("ffe28a"))
	tongue(base,10.,23.+lift*.5,sway*.45-2.,4.,Color("fff7cf"))
	for side in [-1.,1.]:
		var a = Vector2(-19.*side,28.)
		var b = Vector2(19.*side,37.)
		draw_line(a,b,Color("6b3521"),6.,true)
		draw_line(a+Vector2.UP*2.,b+Vector2.UP*2.,Color("ffad54"),1.6,true)
		draw_circle(b,3.,Color("e68a41"),true,-1,true)
