@tool
extends "res://World/Craft.gd"

const Garden = preload("res://Gameplay/Garden.gd")
var catalog = Garden.CATALOG.data
var state
var save_garden: Callable
var blossoms=[null,null,null]
var highlights=[]
var arrangement
var gift_shelves={}
var keepsakes={}
const WINDOW=Vector3(-1.565,.664,-2.534)
signal changed
var NAMES = catalog.neighbors.map(func(home): return home.name)
var TYPES = catalog.plants.map(func(plant): return plant.name)
const WOOD="76443b"
const TREE_PALETTES=[
	["38785c","629b50","85b84c","b8d956"],
	["c26b86","e68493","ffa1ad","ffc9be"],
	["26716a","398866","5da25f","97c75f"],
	["986795","c487bd","ea9ece","ffc9e0"]]
var world
var land
var tree_root
var canopy={}
var beds=[]
var plants=[null,null,null]
var gates=[]
var poles=[]
var panes=[]
var roof_bounds=[]
var cottages=[]
var groves=[]
var tree_parts=[]
var garden_props=[]
var age_now=0.
var plant_ids=[-1,-1,-1]
var lit=[false,false,false]
var tick_time=0.
var visual_age=0.
var fruit=[]

func build(valley):
	world=valley
	land=valley.meadow
	var mill=land.layout.mill
	var r=3.*land.layout.mill_scale
	roof_bounds.append(Rect2(mill.x-r,mill.z-r,2*r,2.08333*r))
	seed(314328)
	tree_root=tree(land.layout.tree,7.5,1)
	for i in 7:
		var a=i*2.4
		var z=sin(a)*1.78
		var root=joint(tree_root,Vector3(cos(a)*1.78,3.05+.35*sin(i*1.74),z))
		stem(root,Vector3.UP*.96,Vector3.ZERO,.015,"e9ae61")
		star(root,Vector3.ZERO,.19,"*ffd25c")
		fruit.append(root)
	tree_root.scale=Vector3.ONE*.38
	for i in 3:
		plot(land.layout.plots[i])
		cottage(land.layout.homes[i],i)
	yard()
	woodland()
	batch(self)

func leaf(color):
	if not canopy.has(color):
		var sh=ShaderMaterial.new()
		sh.shader=preload("res://Assets/Shaders/Canopy.gdshader")
		sh.set_shader_parameter("tint",Color(color))
		canopy[color]=sh
	return canopy[color]

func tree(at,h,kind,solid=true):
	var p=joint(self,at,"Grove")
	var pal=TREE_PALETTES[kind]
	var bend=Vector3(.31,h*.45,0.)
	stem(p,Vector3(0,-.22,0),bend,h*.062,WOOD,h*.036,9)
	for s in 5:
		var a=s*TAU/5
		stem(p,Vector3(.05,.73,0),Vector3(sin(a),-.09,cos(a))*h*.135,.19,WOOD,.064,6)
	for i in 9:
		var a=i*2.4
		var edge=Vector3(sin(a),0.,cos(a))
		var tier=(i%3)/2.
		var c=Vector3(.13,h*(.59+.24*tier),0.)+edge*h*(.325-.175*tier)
		var elbow=c.lerp(bend,.38)-Vector3.UP*h*.089
		stem(p,bend-Vector3.UP*h*.128,elbow,h*.035,WOOD,h*.016,7)
		stem(p,elbow,c,h*.017,WOOD,.023,6)
		ball(p,c,Vector3(.263,.184,.247)*h,leaf(pal[i%3]),10).rotation.z=randf_range(-.37,.37)
		for j in 5:
			var v=Vector3(randf_range(-.194,.194),randf_range(-.098,.143),randf_range(-.2,.2))
			var shade=clampi(1+i%3+roundi(v.y*10.),0,3)
			ball(p,c+v*h,Vector3(.135,.103,.121)*h,leaf(pal[shade]),7)
	batch(p)
	for part in p.get_children():
		if part is MeshInstance3D:
			tree_parts.append(part)
			part.visibility_range_end=world.quality.tree_range
	if solid:
		var r=.41 if at==land.layout.tree else h*.056
		world.obstructions.append(Rect2(at.x-r,at.z-r,2*r,2*r))
	return p

func apply_tree_range():
	for part in tree_parts:
		part.visibility_range_end=world.quality.tree_range

func woodland():
	# Leave the main hill and the skyline between the first two cottages open.
	for t in land.layout.trees:
		var pt=t.at
		pt.y=land.ground(pt.x,pt.z)
		groves.append(tree(pt,t.height,t.palette))
	if world.preview_only:return
	for i in 66:
		var x=randf_range(-57,57)
		var z=randf_range(-79,23)
		if absf(x)<31 and z<6. and z> -58:continue
		if absf(x)<11 and z< -54:continue
		if land.trail_distance(x,z)<2.2 or (x>28 and z< -45):continue
		tree(Vector3(x,land.ground(x,z),z),randf_range(4.2,8.8),[0,2,2,1,0].pick_random())
	for i in 430:
		var a=i*2.399
		var d=randf_range(60,83)
		var x=d*sin(a)
		var z=d*cos(a)-23
		if land.LIMITS.grow(1.).has_point(Vector2(x,z)):continue
		var h=randf_range(3.6,10.)
		var base=Vector3(x,land.ground(x,z)-.84,z)
		cyl(self,base+Vector3.UP*1.73,3.5,.2,WOOD)
		for j in 3:
			cyl(self,base+Vector3.UP*h*(.4+.19*j),.55*h,h*(.28-.05*j),["275f64","387769","659361"][j],0,7)
	for i in 320:
		var x=randf_range(-57,57)
		var z=randf_range(-78,23)
		if absf(x)<12 and z> -24 and z<7:continue
		if land.trail_distance(x,z)<2.4:continue
		var skip=false
		for home in land.layout.homes:
			if absf(home.x-x)<10 and absf(home.z-z)<11:skip=true
		if skip:continue
		var r=randf_range(.31,1.34)
		var pos=Vector3(x,land.ground(x,z)-.09,z)
		var rock=randf()<.37
		for j in 3:
			var offset=Vector3(randf_range(-.53,.53),0,randf_range(-.53,.53))*r
			var col=["839498","879191","9d9e92"].pick_random() if rock else leaf(["5b9a49","659e54","82b542"].pick_random())
			ball(self,pos+offset,Vector3(.8,.65,.84)*r*randf_range(.58,1.0),col,8).rotation.z=randf_range(-.42,.42)
		if r>.88:world.obstructions.append(Rect2(x-.59,z-.59,1.18,1.18))

func rail(a,b):
	var n=ceili(a.distance_to(b)/1.65)
	for i in n+1:
		var pos=a.lerp(b,i/float(n))
		box(self,pos+Vector3.UP*.49,Vector3(.144,.98,.144),"b67551")
		box(self,pos+Vector3.UP*.94,Vector3(.195,.1,.195),"ffdea3")
		cyl(self,pos+Vector3.UP*1.057,.14,.134,"864a3a",0,4).rotation.y=PI/4
	var span=(b-a).abs()
	for y in [.35,.743]:
		box(self,(a+b)*.5+Vector3.UP*y,span+Vector3(.092,.12,.092),"db9b60")
	var bounds=Rect2(a.x,a.z,0.,0.).expand(Vector2(b.x,b.z)).grow(.08)
	world.fences[bounds]=a.y+.803

func yard():
	for s in [-1,1]:
		var x=8.9*s
		rail(Vector3(x,0,5),Vector3(x,0,-14.6))
		rail(Vector3(x,0,-14.6),Vector3(.73+s*1.77,0,-14.6))
		rail(Vector3(x,0,5),Vector3(4.27*s,0,5))
		for j in 5:
			ball(self,Vector3(x-s*.48,.19,-13+j*2.86),Vector3(.62,.67,.81),leaf("76a94c"),10)
	# Detail the exterior of the existing room without closing its playable door.
	var facade=world.inside
	for x in [-4.29,.81,2.86,4.29]:
		box(facade,Vector3(x,1.77,-2.96),Vector3(.176,3.58,.16),WOOD)
	for x in [-3.,-1.52,-.07]:
		box(facade,Vector3(x,.67,-3.15),Vector3(1.4,.27,.46),"ae5636")
		for i in 8:
			var v=Vector3(x-.56+i*.16,.84,-3.14)
			ball(facade,v,.149,"599648",7)
			ball(facade,v+Vector3.UP*.12,.097,["ffd96b","f78488","fff8b6"].pick_random(),8)
	for s in [-1,1]:
		box(facade,Vector3(2.28*s,4.34,-3.37),Vector3(5.25,.225,.23),"a04437").rotation.z=-s*.343
		box(facade,Vector3(2.28*s,4.46,-3.41),Vector3(5.29,.105,.284),"ef9457").rotation.z=-s*.343
	cyl(facade,Vector3(0,4.14,-3.05),.31,.62,WOOD,.62,24).rotation.x=PI/2
	cyl(facade,Vector3(0,4.14,-3.23),.12,.47,"*ffb650",.47,24).rotation.x=PI/2
	star(facade,Vector3(0,4.14,-3.34),.43,"fff3b2")
	box(facade,Vector3(3.1,4.7,1.),Vector3(.78,2.6,.74),"ab6752")
	box(facade,Vector3(3.1,6.,1.),Vector3(.97,.24,.95),"f2c982")
	for i in 17:
		var z=-3.39-i*.59
		var step=ball(self,Vector3(world.road(z),-.055,z),Vector3(.73,.09,.466),["e4bf8a","f0d19b","f1ce90"].pick_random(),10)
		step.rotation.y=randf_range(-.34,.34)

func cottage(home,id):
	var p=joint(self,home,NAMES[id])
	cottages.append(p)
	var color=catalog.neighbors[id].roof
	roof_bounds.append(Rect2(home.x-4.72,home.z-3.76,9.44,7.52))
	world.obstructions.append(Rect2(home.x-4.13,home.z-3.28,8.26,6.91))
	box(p,Vector3(0,1.87,0),Vector3(8,3.94,6.35),"ffe1a9")
	box(p,Vector3(0,.24,0),Vector3(8.18,.59,6.52),"ac8c75")
	for j in 22:
		box(p,Vector3(0,3.85+j*.139,0),Vector3(8.12-.36*j,.15,6.33),"f5cb8a")
	for s in [-1,1]:
		for x in [-3.92,-1.13,1.13,3.92]:
			box(p,Vector3(x,1.95,s*3.17),Vector3(.19,3.9,.18),WOOD)
		for y in [.58,3.44,3.86]:
			box(p,Vector3(0,y,s*3.2),Vector3(8.09,.15,.156),WOOD)
		var slope=joint(p,Vector3(2.32*s,5.05,0))
		slope.rotation.z=-s*.653
		box(slope,Vector3.ZERO,Vector3(6.04,.29,7.55),color[0])
		for j in 12:
			box(slope,Vector3(s*(j*.49-2.692),.18,0),Vector3(.53,.12,7.64),color[1 if j%3 else 2]).rotation.z=.16*s
		for z in [-3.84,3.84]:
			box(slope,Vector3(0,.06,z),Vector3(6.23,.38,.21),WOOD)
			box(slope,Vector3(0,.176,z),Vector3(6.28,.115,.245),"ffc77e")
		batch(slope)
		for z in [-2.1,0,2.1]:
			box(p,Vector3(s*4.,1.87,z),Vector3(.22,3.68,.12),WOOD)
			box(p,Vector3(s*4.,1.99,z+.81),Vector3(.14,1.41,1.11),"476372")
			box(p,Vector3(s*4.,1.99,z+.81),Vector3(.2,.081,1.15),"ffcc83")
		var x=s*2.46
		box(p,Vector3(x,2.08,3.21),Vector3(1.84,1.88,.2),WOOD)
		var pane=box(p,Vector3(x,2.08,3.328),Vector3(1.6,1.59,.08),"48758c")
		if s==-1:panes.append([])
		panes[id].append(pane)
		for side in [-1,1]:
			box(p,Vector3(x+.386*side,2.08,3.4),Vector3(.073,1.7,.07),"ffdb97")
		box(p,Vector3(x,2.36,3.4),Vector3(1.7,.076,.07),"ffdb97")
		box(p,Vector3(x,.985,3.45),Vector3(2.11,.36,.46),color[1])
		for i in 10:
			ball(p,Vector3(x-.82+i*.18,1.25,3.45),.163,"4f9461",8)
			ball(p,Vector3(x-.82+i*.18,1.41,3.45),.096,["fe8292","fff9db","ffd044"].pick_random(),7)
		rail(home+Vector3(s*7.5,0,-4.48),home+Vector3(s*7.5,0,10.))
		rail(home+Vector3(s*7.5,0,10.),home+Vector3(s*1.68,0,10.))
		for j in 5:
			var at=home+Vector3((2.55+j*1.02)*s,.18,9.46)
			ball(self,at,Vector3(.82,.59,.74),leaf("699d4b"),9)
			for k in 4:
				ball(self,at+Vector3(randf_range(-.43,.43),.53,randf_range(-.42,.42)),.144,catalog.neighbors[id].flower,7)
	rail(home+Vector3(-7.5,0,-4.48),home+Vector3(7.5,0,-4.48))
	tree(home+Vector3(-4.87,0,6.13),5.3,int(catalog.neighbors[id].tree))
	box(p,Vector3(0,1.39,3.25),Vector3(1.89,2.95,.19),WOOD)
	box(p,Vector3(0,1.33,3.37),Vector3(1.52,2.65,.155),color[1])
	ball(p,Vector3(.56,1.23,3.51),.105,"ffbd50")
	box(p,Vector3(0,3.06,3.68),Vector3(2.76,.22,1.29),color[2]).rotation.x=.23
	box(p,Vector3(0,6.94,0),Vector3(.42,.32,7.95),color[0])
	box(p,Vector3(2.45,5.79,-1.2),Vector3(.92,3.35,.94),"ba7158")
	box(p,Vector3(2.45,7.43,-1.2),Vector3(1.12,.29,1.18),"ffdda1")
	cyl(p,Vector3(0,4.88,3.3),.24,.86,WOOD,.86,24).rotation.x=PI/2
	cyl(p,Vector3(0,4.88,3.46),.14,.694,"*ffba58",.694,24).rotation.x=PI/2
	star(p,Vector3(0,4.88,3.57),.68,"fff9c1")
	for i in 8:
		ball(p,Vector3(0,-.05,3.89+i*.75),Vector3(1.13,.082,.46),"ebcc9b",9)
	# Keep the panes separate so the windows answer the light at the gate.
	var glass=joint(p)
	for n in panes[id]:n.reparent(glass)
	batch(p)
	var anchor=land.layout.lamps[id]
	gates.append(anchor)
	var post=joint(self,anchor,"PorchLamp")
	cyl(post,Vector3.UP*1.09,2.29,.095,WOOD,.085)
	cyl(post,Vector3.UP*1.67,.15,.18,"efb44c")
	cyl(post,Vector3.UP*2.49,.37,.476,color[0],.071,6)
	cyl(post,Vector3.UP*1.74,.13,.38,WOOD,.34,6)
	for j in 6:
		var t=TAU*j/6
		stem(post,Vector3(.31*sin(t),1.76,.31*cos(t)),Vector3(.35*sin(t),2.35,.35*cos(t)),.029,"b07337")
	var lens=cyl(post,Vector3.UP*2.04,.58,.291,"415577",.341,6)
	var beacon=joint(post,Vector3.UP*2.04)
	star(post,Vector3(0,2.04,.337),.22,"ffe899")
	lamp(beacon,Vector3(0,.08,.18),"ffab49",3.5,4.6)
	if not world.preview_only:halo(beacon)
	for k in 9:
		var t=k*2.399
		star(beacon,Vector3(sin(t)*.51,k*.22+.49,cos(t)*.54),.061+k*.005,"*ffe177")
	poles.append([lens,beacon])
	set_lit(id,false)

func halo(p):
	var g=Gradient.new()
	g.colors=PackedColorArray([Color(1.,.9,.54,.85),Color(1.,.58,.13,.31),Color(1.,.43,.02,0.)])
	g.offsets=PackedFloat32Array([0.,.32,1.])
	var t=GradientTexture2D.new()
	t.gradient=g
	t.fill=GradientTexture2D.FILL_RADIAL
	t.fill_from=Vector2(.5,.5)
	t.fill_to=Vector2(1.,.5)
	t.width=128;t.height=128
	var s=Sprite3D.new()
	s.texture=t;s.pixel_size=.025
	s.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	s.position.z=.34
	p.add_child(s)

func set_lit(i,enabled):
	lit[i]=enabled
	poles[i][0].material_override=mat("*ffcf58" if enabled else "455879")
	poles[i][1].visible=enabled
	for pane in panes[i]:pane.material_override=mat("*ffad42" if enabled else "416680")

func plot(at):
	world.obstructions.append(Rect2(at.x-1.28,at.z-1.05,2.56,2.1))
	var p=joint(self,at,"SeedBed")
	beds.append(p)
	box(p,Vector3.UP*.083,Vector3(2.38,.24,1.86),"86503c")
	for s in [-1,1]:
		box(p,Vector3(1.23*s,.15,0),Vector3(.135,.34,2.13),"c78856")
		box(p,Vector3(0,.15,.966*s),Vector3(2.42,.34,.166),"dd9a5e")
		for v in [-1,1]:
			box(p,Vector3(1.23*s,.177,.98*v),Vector3(.185,.47,.185),WOOD)
	for z in [-.56,0,.56]:
		ball(p,Vector3(0,.195,z),Vector3(1.11,.09,.247),"a46345",10)
	batch(p)
	var marker=star(p,Vector3(0,.68,0),.158,"*fff284")
	garden_props.append(marker)
	var glow=joint(self,at,"HarvestStars")
	for i in 3:
		var center=Vector3((i-1)*.37,.14 if i==1 else 0.,.06)
		var size=.15 if i==1 else .095
		star(glow,center,size*1.26,"d77e22")
		star(glow,center+Vector3.BACK*.033,size,"*ffeb7e")
	batch(glow)
	glow.visible=false
	highlights.append(glow)

func sprout(i,kind):
	var model=catalog.plants[kind].model
	if plants[i]:plants[i].queue_free()
	var p=joint(beds[i],Vector3.UP*.245,"Flowers")
	var heads=joint(p,Vector3.ZERO,"Blossoms")
	blossoms[i]=heads
	plants[i]=p
	plant_ids[i]=kind
	garden_props[i].visible=false
	for j in 6:
		var a=Vector3((j%3-1)*.694,0.,-.37 if j<3 else .35)
		var h=.89+.19*sin(j*2.)
		if model=="pumpkin":h=.23
		var top=a+Vector3(.056,h,0)
		stem(p,a,top,.03,"42894a",.021)
		for s in [-1,1]:
			ball(p,a+Vector3(s*.139,h*.48,.036),Vector3(.221,.049,.108),"63993e",8).rotation.z=s*.52
		var facing=-.76+.21*sin(j*1.6)
		flower_head(heads,top,model,facing)
	batch(heads)
	batch(p)

func flower_head(p,top,model,facing=0.,branch=Vector3.DOWN):
	var basis=Basis(Vector3.UP,facing)
	if model=="sunflower":
		for k in 14:
			var t=k*TAU/14
			var tip=basis*Vector3(.18*sin(t),.18*cos(t),0)
			var petal=ball(p,top+tip,Vector3(.054,.121,.057),"ffcd27" if k%2 else "ffab24",9)
			petal.quaternion=(basis*Basis(Vector3.BACK,-t)).get_rotation_quaternion()
		ball(p,top,Vector3(.146,.146,.089),"854025",14).rotation.y=facing
		for k in 13:
			var t=k*2.4
			var r=.028*sqrt(k)
			var dot_pos=Vector3(sin(t)*r,cos(t)*r,.089*sqrt(1.-r*r/.0213))
			ball(p,top+basis*dot_pos,.014,"d98b41",6)
	elif model=="bluebell":
		for k in 4:
			var side=1. if k%2 else -1.
			var base=top+branch*.111*k
			var tip=base+Vector3(side*(.086+k*.016),.042,0)
			stem(p,base,tip,.014,"46784b",.01)
			stem(p,tip,tip-Vector3.UP*.048,.011,"46784b")
			var bell=tip-Vector3.UP*.151
			form(p,bell,[[0.,.109,.109],[.024,.101,.101],[.085,.071,.071],[.122,.06,.06],[.134,.011,.011]],"9984f7" if k%2==0 else "78b4fc",14,7,.07)
			ball(p,bell,.039,"ffde8a",8)
	else:
		for k in 9:
			var t=k*TAU/9
			ball(p,top+Vector3(sin(t)*.14,0,cos(t)*.14),Vector3(.13,.209,.13),"ff942b" if k%2 else "f58726",14)
		stem(p,top,top+Vector3(.07,.32,0),.061,"5a7938",.031)
		ball(p,top+Vector3(-.037,.27,.043),Vector3(.142,.031,.066),"78aa46",12).rotation.z=-.27

func arrange_window():
	if arrangement:
		arrangement.visible=false
		arrangement.queue_free()
	var p=joint(world.inside,WINDOW,"Windowsill")
	arrangement=p
	make_display(p,state.displayed().get("model",""),true)

func make_display(p,model,illuminate):
	if model=="pumpkin":
		cyl(p,Vector3.UP*.021,.042,.165,"945241",.192,32)
		hoop(p,Vector3.UP*.045,.181,.008,"ffc67b")
		var squash=joint(p,Vector3.UP*.16)
		squash.scale=Vector3.ONE*.57
		flower_head(squash,Vector3.ZERO,model)
		batch(squash)
		return
	form(p,Vector3.ZERO,[[0.,.075,.075],[.025,.083,.083],[.13,.119,.119],[.181,.11,.11],[.241,.06,.06],[.29,.053,.053],[.31,.069,.069]],"82c9c4",32,10,.04)
	cyl(p,Vector3.UP*.296,.004,.054,"345569")
	for y in [.025,.31]:
		hoop(p,Vector3.UP*y,.081 if y<.1 else .066,.009,"ffce7c")
	star(p,Vector3(0,.135,.126),.048,"ffdf92")
	for side in [-1,1]:
		star(p,Vector3(.059*side,.137,.111),.016,"ffdf92")
		ball(p,Vector3(.044*side,.107,.11),.006,"ffdf92",8)
	if not model.is_empty():
		var bunch=joint(p,Vector3.UP*.284)
		bunch.scale=Vector3.ONE*.423
		for i in 3:
			var top=[Vector3(-.384,.62,.015),Vector3(.35,.75,.01),Vector3(-.07,1.043,.105)][i]
			stem(bunch,Vector3.ZERO,top,.025,"407452",.018)
			for side in [-1,1]:
				var pos=top*.4+Vector3(.116*side,0,.02)
				ball(bunch,pos,Vector3(.174,.054,.083),"75b554",10).rotation.z=side*.61
			flower_head(bunch,top,model,[-.18,.24,.06][i],-top.normalized())
		batch(bunch)
		if illuminate:lamp(p,Vector3(0,.60,.34),"ffdfae",.28,.85)
	batch(p)

func restore(data,writer: Callable):
	save_garden=writer
	state=Garden.new(data)
	arrange_window()
	for i in catalog.neighbors.size():
		var home=catalog.neighbors[i].id
		set_lit(i,state.is_lit(home))
		for plant in catalog.plants:
			if state.received(home,plant.item_id):show_gift(i,plant)
		check_keepsake(i)
	for i in catalog.plots.size():
		var crop=data.plants.get(catalog.plots[i],{})
		var kind=catalog.plants.find_custom(func(p): return p.id==crop.get("id",""))
		if kind>=0:sprout(i,kind)
	update_age(0.,true)

func visit():
	if state.visit(Time.get_unix_time_from_system()):changed.emit()

# Commit a private copy first. A failed write must leave both the scene and inventory intact.
func commit(next):
	if save_garden.call(next.data)!=OK:return false
	state=next
	return true

func sow(i,kind):
	if kind<0 or kind>=catalog.plants.size():return false
	var next=Garden.new(state.data.duplicate(true))
	if not next.sow(catalog.plots[i],catalog.plants[kind].id,Time.get_unix_time_from_system()) or not commit(next):return false
	sprout(i,kind)
	update_age(0.,true)
	sparkles(land.layout.plots[i]+Vector3.UP*.32,false)
	return true

func tend(i,harvesting):
	var next=Garden.new(state.data.duplicate(true))
	var plot=catalog.plots[i]
	var now=Time.get_unix_time_from_system()
	if harvesting:
		if not next.harvest(plot,now) or not commit(next):return false
		plants[i].visible=false
		plants[i].queue_free()
		plants[i]=null
		blossoms[i]=null
		plant_ids[i]=-1
		garden_props[i].visible=true
	else:
		if not next.water_crop(plot,now) or not commit(next):return false
	update_age(0.,true)
	sparkles(land.layout.plots[i]+Vector3.UP*(.53 if harvesting else 1.1),not harvesting)
	return true

func decorate(item):
	var next=Garden.new(state.data.duplicate(true))
	if not next.decorate(item) or not commit(next):return false
	arrange_window()
	return true

func show_gift(i,plant):
	# The shelf sits on the existing fence, clear of the path and the arrival marker.
	if not gift_shelves.has(i):
		var shelf=joint(self,land.layout.homes[i]+Vector3(-2.64,1.079,10.06),"PorchGifts")
		gift_shelves[i]=shelf
		box(shelf,Vector3(0,-.06,0),Vector3(2.32,.114,.65),"874232")
		box(shelf,Vector3.ZERO,Vector3(2.38,.058,.69),"e1a169")
		for side in [-1,1]:
			stem(shelf,Vector3(side*.89,-.45,0),Vector3(side*.89,-.067,.265),.045,"8c4737")
			star(shelf,Vector3(side*.94,-.06,.328),.045,"ffdb78")
		batch(shelf)
	var slot=catalog.plants.find_custom(func(p):return p.id==plant.id)
	var gift=joint(gift_shelves[i],Vector3((slot-1)*.74,.031,0),plant.item_id)
	gift.scale=Vector3.ONE*1.31
	gift.rotation.y=.24
	make_display(gift,plant.model,false)

func check_keepsake(i):
	var home=catalog.neighbors[i]
	if keepsakes.has(home.id) or state.letter_count(home.id)<catalog.plants.size():return
	# Hang a folded paper envelope beside the brass window mobiles.
	var at=Vector3(-.528+i*.197,[1.324,1.132,1.247][i],-2.345)
	var p=joint(world.inside,at,"Keepsake_"+home.id)
	keepsakes[home.id]=p
	stem(p,Vector3.UP*.04,Vector3.UP*(2.97-at.y),.0026,"dca663")
	ball(p,Vector3.UP*.111,.012,"*ffc276",8)
	var paper=joint(p)
	paper.rotation.z=[.12,-.09,.08][i]
	box(paper,Vector3.ZERO,Vector3(.159,.106,.009),home.roof[2])
	var flap=surface([Vector3(-.079,.053,0),Vector3(0,-.014,0),Vector3(.079,.053,0)],
		[0,1,2],[Vector3.BACK,Vector3.BACK,Vector3.BACK])
	put(paper,flap,Vector3.BACK*.006,"fff1cc")
	for side in [-1,1]:
		stem(paper,Vector3(.078*side,-.051,.006),Vector3(.018*side,.001,.006),.0023,home.roof[0])
	ball(paper,Vector3(0,-.009,.009),Vector3(.022,.022,.006),home.roof[0],14)
	star(paper,Vector3(0,-.009,.017),.017,"*ffe784")
	batch(paper)

func give(i,kind):
	if i<0 or i>=catalog.neighbors.size() or kind<0 or kind>=catalog.plants.size():return false
	var plant=catalog.plants[kind]
	var next=Garden.new(state.data.duplicate(true))
	if not next.give(catalog.neighbors[i].id,plant.item_id) or not commit(next):return false
	show_gift(i,plant)
	check_keepsake(i)
	return true

func light_gate(i):
	var next=Garden.new(state.data.duplicate(true))
	if not next.light_gate(catalog.neighbors[i].id) or not commit(next):return false
	set_lit(i,true)
	var beacon=poles[i][1]
	beacon.scale=Vector3.ONE*.18
	create_tween().tween_property(beacon,"scale",Vector3.ONE,.78).set_trans(Tween.TRANS_SINE)
	return true

func water():
	state.water()
	changed.emit()
	sparkles(land.layout.tree+Vector3(.24,1.23,0.),true)

func sparkles(point,drops):
	var fx=world.particles(point,Vector3(.79,.12,.64),58,"*8af6ff" if drops else "*ffda65",Vector3(.025,.065,.025),false)
	fx.one_shot=true
	fx.lifetime=1.65
	fx.preprocess=0.
	fx.explosiveness=.51
	fx.gravity=Vector3(0,-3.,0) if drops else Vector3.ZERO
	fx.direction=Vector3.UP
	fx.initial_velocity_min=.39
	fx.initial_velocity_max=1.02
	fx.finished.connect(fx.queue_free)
	fx.restart()

func update_age(dt,snap=false):
	var now=Time.get_unix_time_from_system()
	age_now=state.age(now)
	# Early growth is visible within a visit. Mature branches keep filling out slowly.
	var growth=.38+.34*age_now/(age_now+165.)+.28*age_now/(age_now+86400.)
	visual_age=growth if snap else lerpf(visual_age,growth,1.-exp(-dt*1.55))
	tree_root.scale=Vector3.ONE*visual_age
	for j in fruit.size():
		fruit[j].visible=age_now>=j*catalog.tree.star_interval
		fruit[j].rotation.z=.14*sin(tick_time*1.37+j)
	for j in 3:
		if plants[j]:
			var t=state.growth(catalog.plots[j],now)
			var low=catalog.plants[plant_ids[j]].model=="pumpkin"
			var height=lerpf(.66 if low else .25,1.,smoothstep(0.,.93,t))
			plants[j].scale=Vector3(.80+.2*t,height,.80+.2*t)
			blossoms[j].visible=t>=.65
			highlights[j].visible=t>=1.
			highlights[j].position.y=(.99 if low else 1.93)+.07*sin(tick_time*2.+j)
			if highlights[j].visible:
				var cam=get_viewport().get_camera_3d()
				if cam:highlights[j].look_at(cam.global_position,Vector3.UP,true)
		else:
			highlights[j].visible=false
			garden_props[j].rotation.y=sin(tick_time*1.55)
			garden_props[j].position.y=.67+.092*sin(tick_time*2.+j)
		if lit[j]:
			poles[j][1].rotation.y=.48*sin(tick_time*.92+j)

func _process(dt):
	tick_time+=dt
	if state:update_age(dt)
