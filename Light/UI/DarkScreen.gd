extends Control

# Sibling of the HUD so rebuilding it cannot expose the room. The readout sits above it.
const FADE_OUT = .92
const FADE_IN = 1.25
var opacity := 0.0
var waking := false
var old_cursor := Input.MOUSE_MODE_VISIBLE
var was_disabled := false
var glow: GradientTexture2D

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 1
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var gradient = Gradient.new()
	gradient.colors = PackedColorArray([Color("ffdb9b80"),Color("ecaa642b"),Color("ffcc7600")])
	gradient.offsets = PackedFloat32Array([0.,.41,1.])
	glow = GradientTexture2D.new()
	glow.gradient = gradient
	glow.width = 256
	glow.height = 256
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5,.5)
	glow.fill_to = Vector2(1.,.5)

func darken():
	if visible:return
	was_disabled = get_viewport().disable_3d
	old_cursor = Input.mouse_mode
	if old_cursor == Input.MOUSE_MODE_VISIBLE:Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	opacity = 0.
	waking = false
	show()
	queue_redraw()

func wake():
	if not visible or waking:return
	waking = true
	get_viewport().disable_3d = was_disabled
	if old_cursor == Input.MOUSE_MODE_VISIBLE:Input.mouse_mode = old_cursor
	queue_redraw()

func reset():
	if not visible:return
	wake()
	hide()
	opacity = 0.
	waking = false

func advance(dt):
	if not visible:return
	if waking:
		opacity = move_toward(opacity, 0., dt/FADE_IN)
		if opacity == 0.:reset()
	elif opacity < 1.:
		opacity = move_toward(opacity, 1., dt/FADE_OUT)
		if opacity == 1.:get_viewport().disable_3d = true
	else:return
	queue_redraw()

func consume(event):
	if not visible:return false
	if event is InputEventKey:
		if event.pressed and not event.echo:wake()
	elif event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventJoypadButton:
		if event.pressed:wake()
	return true

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,smoothstep(0.,1.,opacity)))
	if not waking:return
	# Light a paper star, then let it dissolve as the room comes back.
	var t = 1.-opacity
	var a = smoothstep(0.,.28,t)*(1.-smoothstep(.29,.85,t))
	if a <= .001:return
	var center = size*.5
	var radius = (70.+t*310.)*size.y/768.
	draw_texture_rect(glow,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,Color(1.,1.,1.,.61*a))
	draw_arc(center,21.+96.*t,0.,TAU,96,Color(1.,.82,.55,.31*a),1.4,true)
	for i in 5:
		var at = center if i==0 else center+Vector2.from_angle(1.53*i+.39)*(24.+55.*t)*(1. if i%2 else .77)
		var star = PackedVector2Array()
		var scale_ = (19. if i==0 else 4.5)*(.62+a*.48)
		for k in 8:
			var angle=k*PI*.25
			star.append(at+Vector2(sin(angle)*.79,cos(angle))*scale_*(.31 if k%2 else 1.))
		draw_colored_polygon(star,Color(1.,.90,.69,.92*a))
