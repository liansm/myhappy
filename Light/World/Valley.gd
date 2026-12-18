@tool
extends "res://World/Craft.gd"

const TIMBER="5f3943"
const WOOD="985947"
const EDGE="d7945a"
const TRIM="eaba78"
const PLASTER="f1d8b3"
const Presets = preload("res://Data/quality.json")
var quality_id = "balanced" if OS.has_feature("mobile") else "high"
var quality = Presets.data[quality_id]
var layout: Dictionary
var preview_only=false
var inside
var outside
var sun
var cup
var room_fill
var sky_mat
var weather
var window_light
var stars=[]
var blooms=[]
var meadow=preload("res://World/Meadow.gd").new()
var village=preload("res://World/Village.gd").new()
var obstructions=[]
var fences={}
var glints
var elapsed=0.0
var ambience
var threshold=0.0

func _ready():
	seed(25825)
	if not preview_only:lighting()
	inside=joint(self,Vector3.ZERO,"Bookshop")
	outside=joint(self,Vector3.ZERO,"Garden")
	cabin()
	garden()
	if preview_only:return
	weather=particles(Vector3(0,3,-5),Vector3(5,3,2),700,"!a7d8ff89",Vector3(.009,.18,.009),true)
	glints=particles(Vector3(0,2.2,-5),Vector3(10,2.6,10),200,"*ffdc7a",Vector3(.012,.012,.012),false)
	particles(Vector3(0,2,-17),Vector3(20,3,16),380,"*ffefa3",Vector3(.024,.024,.024),false)
	set_day(0)

func set_quality(id):
	if not id is String or not Presets.data.has(id) or quality_id == id:
		return
	quality_id=id
	quality=Presets.data[id]
	if not is_node_ready():return
	sun.directional_shadow_max_distance=quality.shadow_range
	meadow.field()
	village.apply_tree_range()

func lighting():
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=layout.sun_angles
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=quality.shadow_range
	sun.shadow_blur=1.6
	sun.shadow_bias=.06
	sun.shadow_normal_bias=1.0
	sun.directional_shadow_blend_splits=true
	var we=WorldEnvironment.new()
	ambience=Environment.new()
	ambience.background_mode=Environment.BG_SKY
	ambience.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambience.ambient_light_energy=.64
	ambience.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	ambience.tonemap_white=3.0
	ambience.fog_enabled=true
	ambience.fog_density=.018
	ambience.fog_sky_affect=.02
	ambience.fog_light_energy=.69
	ambience.fog_height=0
	ambience.fog_height_density=.018
	var sh=Shader.new()
	sh.code="""shader_type sky;
	uniform sampler2D art : source_color,filter_linear;
	uniform float day;
	void sky(){
		float az=atan(EYEDIR.x,-EYEDIR.z);
		float u=0.5+0.308*asin(sin(az*2.-0.34));
		float v=clamp(0.87-asin(EYEDIR.y)*1.54,0.0,1.0);
		vec3 rgb=texture(art,vec2(u,v)).rgb;
		vec3 dusk=mix(vec3(0.015,0.026,0.105),vec3(.19,.35,.62),dot(rgb,vec3(.3,.55,.15)));
		vec3 azure=mix(vec3(0.26,0.64,0.92),vec3(.07,.4,.81),smoothstep(.02,.51,EYEDIR.y));
		vec3 sky=mix(azure,rgb*1.16,smoothstep(.41,.85,rgb.g)*.83+.17);
		COLOR=mix(dusk,sky,day);
	}"""
	sky_mat=ShaderMaterial.new()
	sky_mat.shader=sh
	sky_mat.set_shader_parameter("art",preload("res://Assets/Textures/sky.png"))
	ambience.sky=Sky.new()
	ambience.sky.sky_material=sky_mat
	we.environment=ambience
	add_child(we)
	room_fill=lamp(self,Vector3(-1,2.7,1),"cca7ff",.46,7.5)
	window_light=lamp(self,Vector3(-1.9,1.65,-2.55),"a7d8ff",.55,3.5)

func set_day(value):
	threshold=value
	sun.light_color=Color("a1b6ff").lerp(Color("ffedcd"),value)
	sun.light_energy=lerpf(.37,.51,value)
	ambience.ambient_light_color=Color("8491bf").lerp(Color("e4e5ff"),value)
	ambience.fog_light_color=Color("697dba").lerp(Color("b8e3ff"),value)
	ambience.fog_density=lerpf(.052,.009,value)
	sky_mat.set_shader_parameter("day",value)
	room_fill.light_color=Color("c1caff").lerp(Color("ffe5ba"),value)
	room_fill.light_energy=.33+value*.31
	window_light.light_color=Color("87bdff").lerp(Color("ffb869"),value)
	window_light.light_energy=.30+value*.45
	weather.emitting=value<.5
	weather.visible=value<.87
	glints.emitting=true

func particles(at,w,n,c,size,rain):
	var fx=CPUParticles3D.new()
	fx.amount=n
	fx.lifetime=1.1 if rain else 7.0
	fx.preprocess=fx.lifetime
	fx.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	fx.emission_box_extents=w
	fx.direction=Vector3(-.08,-1,0) if rain else Vector3(.3,1,.1)
	fx.spread=2 if rain else 50
	fx.gravity=Vector3(0,-1,0) if rain else Vector3.ZERO
	fx.initial_velocity_min=6.2 if rain else .15
	fx.initial_velocity_max=8.1 if rain else .34
	fx.scale_amount_min=.4
	fx.scale_amount_max=1.46
	fx.mesh=BoxMesh.new()
	fx.mesh.size=size
	fx.mesh.material=mat(c)
	fx.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fx)
	fx.position=at
	return fx

func book(p,x,y,z,b,h,col):
	box(p,Vector3(x,y+h/2,z),Vector3(b,h,.235),col)
	for k in [.13,.88]:box(p,Vector3(x,y+h*k,z+.119),Vector3(b*.94,.009,.005),TRIM)

func vine(p,v,length):
	var last=v
	for j in range(length):
		var at=v+Vector3(.067*sin(j*.76+v.x),-.113*j,.049*sin(j*.8))
		if j:stem(p,last,at,.009,"43605a")
		for s in [-1,1]:
			var n=ball(p,at+Vector3(.047*s,-.051,.01),Vector3(.046,.097,.021),["395e58","719966","507c56"].pick_random(),10)
			n.rotation.z=.66*s
			n.rotation.y=randf_range(-1,1)
		last=at

func flowers(p,v):
	cyl(p,v+Vector3(0,.119,0),.238,.119,"68819d",.16)
	cyl(p,v+Vector3(0,.209,0),.046,.166,TRIM)
	for i in 22:
		var a=i*2.399
		var q=v+Vector3(.214*cos(a),.30+randf()*.17,.158*sin(a))
		stem(p,v+Vector3(0,.19,0),q,.006,"526a5b")
		if i%4==0:
			ball(p,q,Vector3(.045,.135,.03),"66855c",12).rotation.z=cos(a)
		else:
			ball(p,q,Vector3(.075,.067,.07),["bbafd9","849cdc","eff0ff","827ecd"].pick_random(),8)

func candle(p,v,height):
	cyl(p,v+Vector3(0,height*.5,0),height,.055,"ffd799")
	ball(p,v+Vector3(0,height+.04,0),Vector3(.019,.051,.018),"*ffb55a")
	lamp(p,v+Vector3(0,height+.09,0),"ffb058",.25,1.15)

func cabin():
	var p=inside
	# Continuous floor and real opening between the two exterior walls.
	for j in 24:
		var z=-2.72+j*.29
		box(p,Vector3(0,-.063,z),Vector3(8.86,.12,.288),["ae7254","b77c59","a46a51","bd825e"].pick_random())
		for x in [-2.8,0,2.8]:
			box(p,Vector3(x+(j%2)*1.3,-.004,z),Vector3(.007,.003,.29),TIMBER)
	for s in [-1,1]:
		box(p,Vector3(4.36*s,1.75,.55),Vector3(.18,3.5,6.95),PLASTER)
		box(p,Vector3(4.2*s,.49,.55),Vector3(.18,.98,6.95),WOOD)
		box(p,Vector3(4.13*s,.98,.55),Vector3(.18,.075,6.95),EDGE)
		for j in 6:box(p,Vector3(4.11*s,1.84,-2.77+j*1.34),Vector3(.19,3.69,.17),TIMBER)
	box(p,Vector3(0,1.8,4),Vector3(8.84,3.6,.16),PLASTER)
	box(p,Vector3(0,3.63,.55),Vector3(8.9,.14,7.15),TIMBER)
	for x in range(-4,5,2):box(p,Vector3(x,3.48,.55),Vector3(.17,.27,7.12),WOOD)
	for s in [-1,1]:
		box(p,Vector3(2.22*s,4.35,.55),Vector3(5.13,.16,7.7),"814448").rotation.z=-s*.343
		for k in 14:
			box(p,Vector3(2.22*s,4.425,-3.1+k*.56),Vector3(5.14,.053,.093),"663748").rotation.z=-s*.343
	for side in [-1,1]:
		for i in 14:box(p,Vector3(0,3.62+i*.105,.55+side*3.35),Vector3(8.9-.607*i,.107,.18),WOOD)
	box(p,Vector3(-3.92,1.77,-2.8),Vector3(.91,3.54,.19),PLASTER)
	box(p,Vector3(3.6,1.77,-2.8),Vector3(1.61,3.54,.19),PLASTER)
	box(p,Vector3(-1.35,.32,-2.8),Vector3(4.42,.64,.18),WOOD)
	box(p,Vector3(0,3.23,-2.8),Vector3(8.74,.73,.18),WOOD)
	for x in [-3.5,-2.45,-1.39,-.32,.77,2.88]:
		box(p,Vector3(x,1.748,-2.78),Vector3(.133 if x in [-3.5,.77,2.88] else .052,3.5,.17),TIMBER)
		box(p,Vector3(x,1.75,-2.69),Vector3(.019,3.5,.011),TRIM)
	for h in [.62,1.73,2.64,2.91]:
		box(p,Vector3(-1.37,h,-2.8),Vector3(4.34,.053,.165),WOOD)
	box(p,Vector3(-1.37,.618,-2.63),Vector3(4.44,.085,.47),EDGE)
	box(p,Vector3(1.83,2.76,-2.8),Vector3(2.12,.38,.25),TIMBER)
	box(p,Vector3(1.83,.015,-2.82),Vector3(2.15,.035,.46),EDGE)
	for side in [-1,1]:
		var x=1.823+side*.961
		box(p,Vector3(x,1.27,-2.8),Vector3(.117,2.55,.29),WOOD)
		box(p,Vector3(x,1.27,-2.638),Vector3(.033,2.55,.039),TRIM)
	for i in 20:
		var x=-3.40+i*.042
		var h=1.53+.25*sin(i*.17)
		cyl(p,Vector3(x,2.935-h*.5,-2.52+.03*cos(i*1.32)),h,.047,"7774a3" if i%2==0 else "9990b8",.055,8)
	for i in range(7):vine(p,Vector3(randf_range(-.29,.63),2.97,-2.565),randi_range(5,15))
	for i in range(8):vine(p,Vector3(randf_range(-3.37,-2.0),2.98,-2.32),randi_range(4,11))
	# Brass hanging mobiles with a few points of lamplight.
	for i in 13:
		var x=-2.74+.274*i
		var y=[1.13,1.39,1.92,1.47,1.83,2.16,2.0,1.94,1.62,1.26,.99,1.36,1.07][i]
		var z=-2.395+.047*sin(i*2.8)
		cyl(p,Vector3(x,(3+y)*.5,z),3-y,.0038,TRIM,.004,6)
		ball(p,Vector3(x,y+.115,z),.016,"*ffca72")
		var at=Vector3(x,y,z)
		if i%4==1:hoop(p,at,.094,.005,TRIM).rotation.x=PI/2
		stars.append(star(joint(p),at,.058+.014*(i%3),"*ffc36a"))
	# Upholstered window seat / tea / stacked books
	box(p,Vector3(-1.06,.176,-2.125),Vector3(2.66,.353,.826),WOOD)
	box(p,Vector3(-1.06,.37,-2.125),Vector3(2.73,.071,.865),EDGE)
	box(p,Vector3(-1.06,.429,-2.125),Vector3(2.65,.085,.839),"897595")
	for x in [-1.9,-.17]:
		var pl=ball(p,Vector3(x,.596,-2.22),Vector3(.396,.174,.305),"716993" if x<-.8 else "c78f7f",24)
		pl.rotation.z=x*.211
		pl.rotation.x=.39
		star(p,Vector3(x,.616,-1.944),.079,TRIM)
	flowers(p,Vector3(.372,.671,-2.59))
	flowers(p,Vector3(-2.917,.674,-2.58))
	for i in 3:
		box(p,Vector3(-1.68,.499+i*.063,-1.962),Vector3(.37,.060,.262),[TIMBER,BLUE_BOOK,"a36045"][i]).rotation.y=i*.134
	cup=joint(p,Vector3.ZERO,"Teacup")
	cyl(cup,Vector3(-1.68,.679,-1.962),.017,.13,"e3d8ca")
	cyl(cup,Vector3(-1.68,.752,-1.962),.128,.058,"fff1d9",.093)
	cyl(cup,Vector3(-1.68,.818,-1.962),.007,.084,"824a37")
	hoop(cup,Vector3(-1.68,.816,-1.962),.093,.005,GILT)
	hoop(cup,Vector3(-1.767,.757,-1.96),.049,.012,"f1d0ae").rotation.x=PI/2
	candle(p,Vector3(-.437,.487,-1.9),.15)
	candle(p,Vector3(-.299,.487,-1.938),.094)
	for x in [-3.52,3.56]:
		box(p,Vector3(x,1.41,-2.405),Vector3(1.31,2.82,.39),TIMBER)
		for j in 6:
			var y=.252+j*.436
			box(p,Vector3(x,y,-2.12),Vector3(1.33,.067,.56),WOOD)
			for k in 10:book(p,x-.54+k*.119,y+.034,-2.03,.108,randf_range(.225,.39),[BLUE_BOOK,"a45451","597772","c5986b","795776"].pick_random())
		flowers(p,Vector3(x,2.82,-2.3))
		vine(p,Vector3(x-.264,2.86,-1.8),11)
	# Carpet with inlaid border
	for j in 5:
		var rug=cyl(p,Vector3(-.5,.004+j*.002,.266),.006,2.28-[0,.048,.09,.197,.217][j],["673953","edbb78","905367","ffd18c","6a455d"][j],-1,64)
		rug.scale.z*=.72
	for i in 16:
		var a=i*TAU/16
		star(p,Vector3(-.5+1.72*sin(a),.021,.266+1.23*cos(a)),.116,GILT).rotation.x=-PI/2
	for x in [-3.52,3.62]:
		box(p,Vector3(x,.427,1.46),Vector3(1.19,.849,1.84),WOOD)
		box(p,Vector3(x,.874,1.46),Vector3(1.34,.075,1.9),EDGE)
		flowers(p,Vector3(x,.92,1.1))
		candle(p,Vector3(x,.924,1.79),.26)
	for x in [-3.72,3.71]:
		vine(p,Vector3(x,3.34,-2.97),16)
		box(p,Vector3(x,2.24,-3.08),Vector3(.18,.35,.18),"*ffbd68")
		cyl(p,Vector3(x,2.47,-3.08),.128,.238,TIMBER,.034,4)
		cyl(p,Vector3(x,2.03,-3.08),.072,.165,TIMBER,.165,4)
	obstructions=[Rect2(-2.47,-2.75,2.83,1.12),Rect2(-4.35,-2.81,1.56,1.01),Rect2(2.83,-2.81,1.55,1.01),Rect2(-4.33,.48,1.52,2),Rect2(2.9,.48,1.49,2)]
	batch(p)

const BLUE_BOOK="486877"
const GILT="f4bd71"

func road(z):
	return 1.82+smoothstep(3,9,-z)*1.35*sin((-z-4)*.39)

func garden():
	outside.add_child(meadow)
	meadow.build(self)
	outside.add_child(village)
	village.build(self)
	if preview_only:return
	for i in 4:
		var a=Vector3(road(-5-i*5.29),1.1,-5-i*5.29)
		var wish=joint(self,a,"FieldStar")
		star(wish,Vector3.ZERO,.19,"*ffc84b")
		hoop(wish,Vector3.ZERO,.245,.012,"*fff4b7").rotation.x=PI/2
		blooms.append(wish)

func in_house(at):
	return absf(at.x)<4.48 and at.z> -2.804 and at.z<4.12

func fence_top(pos):
	var pt=Vector2(pos.x,pos.z)
	for rect in fences:
		if rect.grow(.207).has_point(pt):return fences[rect]
	return -INF

func passable(pos):
	var pt=Vector2(pos.x,pos.z)
	if not meadow.LIMITS.has_point(pt):return false
	if absf(pos.x)<4.73 and pos.z> -3.16 and pos.z<4.35:
		if absf(pos.x)>3.82 or pos.z>3.45:return false
		if pos.z< -2.35 and absf(pos.x-1.83)>.65:return false
	for rect in obstructions:
		if rect.grow(.207).has_point(pt):return false
	return pos.y+.001>=fence_top(pos)

func safe_camera(focus,desired):
	var last=focus
	for i in range(1,17):
		var pos=focus.lerp(desired,i/16.)
		var pt=Vector2(pos.x,pos.z)
		for rect in village.roof_bounds:
			if rect.has_point(pt):
				return last if i>=5 else focus+Vector3.UP*2.45+(desired-focus).normalized()*.12
		if pos.y<meadow.ground(pos.x,pos.z)+.34:pos.y=meadow.ground(pos.x,pos.z)+.34
		last=pos
	return last

func _process(delta):
	elapsed+=delta
	for i in stars.size():stars[i].rotation.y=.52*sin(1.32*elapsed+i*.75)
	for i in blooms.size():
		blooms[i].rotation.y=.45*sin(elapsed*1.3+i)
		blooms[i].position.y=1.079+.142*sin(elapsed*1.67+i)
