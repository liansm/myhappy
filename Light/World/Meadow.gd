@tool
extends "res://World/Craft.gd"

var layout
var mill_root
const LIMITS = Rect2(-54,-78,108,100)
var grass_mat = ShaderMaterial.new()
var flower_mat = ShaderMaterial.new()
var paths = []
var rotor
var world
var shadow
var rng = RandomNumberGenerator.new()

func build(valley):
	world = valley
	layout = world.layout
	for m in [grass_mat,flower_mat]:m.shader = preload("res://Assets/Shaders/Wind.gdshader")
	flower_mat.set_shader_parameter("flowers",true)
	for road in layout.roads:
		trail(road.map(func(point): return Vector2(point.x,point.z)))
	land(3 if world.preview_only else 1)
	if not world.preview_only:
		horizon()
		field()
	windmill()
	if world.preview_only:return
	contact_shadow()

func trail(points):
	for i in range(1,points.size()):
		var a=points[i-1]
		var b=points[i]
		if a.is_equal_approx(b):continue
		paths.append([a,b-a,(b-a)/a.distance_squared_to(b),Rect2(a,Vector2.ZERO).expand(b).grow(2.4)])

func trail_distance(x,z):
	var result = 9.
	if z>=-23.5 and z<=-2.8:
		result = absf(x-world.road(z))
		if z< -22:result+=(-z-22.)*.67
	if z< -18.5:
		var point = Vector2(x,z)
		for segment in paths:
			if not segment[3].has_point(point):continue
			var rel = point-segment[0]
			result = minf(result, (rel - segment[1]*clampf(rel.dot(segment[2]),0,1)).length())
	return result

func ground(x:float,z:float)->float:
	var d = maxf(absf(x)*1.6, maxf(-z,z*2.))
	if d<22:return 0.
	for home in layout.homes:
		var r = maxf(absf(x-home.x),absf(z-home.z-2.5))
		if r<14.:
			if r<=8.5:return home.y
			return lerpf(home.y,hills(x,z,d),smoothstep(8.5,14.,r))
	return hills(x,z,d)

func hills(x:float,z:float,d:float)->float:
	var h = 1.2 + 1.05*sin(x*.154+z*.106)+.66*cos(z*.26-x*.053)+.39*cos(x*.33+z*.06)
	h += 2.75*smoothstep(34.,68.,-z) + 2.6*smoothstep(29.,58.,absf(x))
	var m = Vector2(x-layout.mill.x,z-layout.mill.z).length()
	h = lerpf(layout.mill.y,h,smoothstep(4.,16.,m))
	h += (2.4+sin(x*.18)+cos(z*.24))*smoothstep(-2.,10.,maxf(absf(x)-53.,maxf(-78.-z,z-23.)))
	return h*smoothstep(22.,39.,d)

func meadow_color(x,z):
	var p = .45+.22*sin(.42*x+.29*z+sin(z*.48))+.22*sin(z*.43-x*.19)+.12*cos(x*.97+z*.87)
	return Color("569e68").lerp(Color("bcd852"),clampf(p,0.,1.))

func land(stride=1):
	var vs=PackedVector3Array()
	var ns=PackedVector3Array()
	var idx=PackedInt32Array()
	var colors=PackedColorArray()
	var cols=int(300.0/stride)+1
	for j in (int(290.0/stride)+1):
		var z = j*stride*.48-97.
		for i in cols:
			var x = (i*stride-150)*.48
			var y = ground(x,z)
			vs.append(Vector3(x,y-.036,z))
			var slope=Vector3(y-ground(x+.25,z),.25,y-ground(x,z+.25)).normalized()
			ns.append(slope)
			var dist=trail_distance(x,z)+.095*sin(2.1*x+z*2.2)+.07*sin(5.*z+x)
			var grass=meadow_color(x,z).darkened(.095)
			var sand=Color("ad7648").lerp(Color("e4af6e"),.46+.18*sin(1.8*x+2.9*z)+.14*cos(z*.9))
			colors.append(sand.lerp(grass,smoothstep(.68,1.51,dist)))
			if j>0 and i>0:
				var k=vs.size()-1
				idx.append_array(PackedInt32Array([k-cols-1,k-cols,k,k-cols-1,k,k-1]))
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	var floor_mesh=put(self,surface(vs,idx,ns,colors),Vector3.ZERO,m)
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func horizon():
	# Two staggered ridgelines with a continuous silhouette, shaded rock faces and snow.
	for layer in 2:
		var vs=[];var idx=[];var colors=[];var ns=[]
		var n=340
		var steps=[0.,.45,.75,.91,1.]
		for i in range(n+1):
			var a=TAU*i/n
			var p=sin(11.*a+layer)+.42*cos(26.*a+3*layer)+.23*sin(43.*a)+.15*sin(97.*a)
			var height = 13.+p*3.4 if layer==0 else 26.+p*7.7
			var radius = 99.+layer*30.+sin(9*a)*5.
			for j in steps.size():
				var k=steps[j]
				var b = a+(1-k)*.06*sin(a*16)
				var r=radius-(1-k)*26.+2.*sin(a*32+k*2.)
				var h=lerpf(-6.,height,k)
				vs.append(Vector3(sin(b)*r,h,-cos(b)*r-23.))
				ns.append(Vector3(-sin(b)+.5*sin(a*42),.6+.32*cos(14*a),cos(b)).normalized())
				var col=Color("295067").lerp(Color("4d8f90"),k) if layer==0 else Color("456884").lerp(Color("7691bc"),k)
				if layer==1 and h>26.+1.63*sin(31.*a):col=Color("e5eef8")
				col=col.darkened(.08+.09*sin(38*a+3*k))
				colors.append(col)
				if i*j>0:
					var l=vs.size()-1
					idx.append_array([l-6,l-1,l,l-6,l,l-5])
		var mat_rock=StandardMaterial3D.new()
		mat_rock.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_rock.vertex_color_use_as_albedo=true
		mat_rock.vertex_color_is_srgb=true
		mat_rock.cull_mode=BaseMaterial3D.CULL_DISABLED
		put(self,surface(vs,idx,ns,colors),Vector3.ZERO,mat_rock).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func grass_mesh():
	# Curved blades per tuft depend on the selected preset. Foliage uses the same wind coordinates as the flowers.
	var v=[];var idx=[];var ns=[]
	for i in int(world.quality.blades):
		var theta=i*2.4
		var dir=Vector3(sin(theta),0.,cos(theta))
		var side=Vector3(dir.z,0.,-dir.x)*rng.randf_range(.018,.042)
		var root=dir*rng.randf_range(.018,.19)
		var h=rng.randf_range(.21,.47)
		var bend=dir*rng.randf_range(.04,.18)
		var mid=root+Vector3.UP*h*.59+bend*.34
		var j=v.size()
		v.append_array([root-side,root+side,mid-side*.64,mid+side*.64,root+Vector3.UP*h+bend])
		for k in 5:ns.append(Vector3.UP)
		idx.append_array([j,j+1,j+2,j+2,j+1,j+3,j+2,j+3,j+4])
	return surface(v,idx,ns)

func petal_mesh():
	var v=[];var ids=[];var ns=[];var colors=[]
	for j in 5:
		var a=TAU*j/5
		var d=Vector3(sin(a),.32,cos(a))
		var s=Vector3(d.z,0,-d.x)
		var c=Vector3(0,.41,0)
		var k=v.size()
		v.append_array([c,c+d*.042-s*.031,c+d*.083-s*.018,c+d*.083+s*.018,c+d*.042+s*.031])
		for i in 5:
			ns.append(Vector3.UP)
			colors.append(Color("ffb22b") if i==0 else Color.WHITE)
		ids.append_array([k,k+1,k+2,k,k+2,k+3,k,k+3,k+4])
	var q=v.size()
	v.append_array([Vector3(-.009,0,0),Vector3(.009,0,0),Vector3(0,.424,0)])
	for i in 3:
		ns.append(Vector3.UP)
		colors.append(Color("517f3e"))
	ids.append_array([q,q+1,q+2])
	return surface(v,ids,ns,colors)

func in_plot(x,z):
	for bed in layout.plots:
		if absf(x-bed.x)<1.65 and absf(z-bed.z)<1.4:return true
	return false

func field():
	# Rebuild only decorative instances. Movement, navigation and garden state stay intact.
	for tile_node in get_children():
		if tile_node is MultiMeshInstance3D:
			tile_node.free()
	rng.seed=78401
	var quality=world.quality
	grass_mat.set_shader_parameter("simple_wind",world.quality_id=="low")
	flower_mat.set_shader_parameter("simple_wind",world.quality_id=="low")
	var blades=grass_mesh()
	var blossom=petal_mesh()
	# Tiles let the renderer skip grass behind the camera and past the near hills.
	for row in range(-7,3):
		for col in range(-5,5):
			var center=Vector3(col*12+6,0,row*12+6)
			var tufts=[];var tints=[];var heads=[];var petals=[]
			for j in roundi(quality.tufts*layout.density):
				var x=center.x+rng.randf_range(-6.,6.)
				var z=center.z+rng.randf_range(-6.,6.)
				if absf(x)<4.6 and z> -3.2 and z<4.1:continue
				if in_plot(x,z):continue
				var road=trail_distance(x,z)
				if road<.88:continue
				var h=ground(x,z)
				var patch=sin(.71*x+sin(z*.44))+.72*cos(z*.86-.48*x)+.35*sin(3.*z+x*2.)
				var scale_y=(1.04+.21*patch)*rng.randf_range(.57,1.48)*smoothstep(.74,1.61,road)
				if absf(x)<9 and z> -14.6:scale_y*=.63
				var base=Vector3(x,h-.056,z)-center
				var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.,scale_y,1.))
				tufts.append(Transform3D(basis,base))
				var tint=meadow_color(x,z).lerp(Color("e8e768"),rng.randf_range(-.13,.38))
				tints.append(tint)
				if patch>.6 and rng.randf()<.25 or j%40==1:
					var size=rng.randf_range(.66,1.16)
					heads.append(Transform3D(basis.scaled(Vector3(size,1.12,size)),base))
					var shade=sin(x*.5+z*.36)
					petals.append(Color("fffbe1") if j%4==1 else Color("ffca4e" if shade>.37 else ("bdb2ff" if shade<-.44 else "fff9eb")))
			tile(blades,tufts,tints,center,grass_mat,quality.grass_range)
			tile(blossom,heads,petals,center,flower_mat,quality.grass_range-(1 if quality.blades<=5 else 2))

func tile(mesh,transforms,colors,at,material,reach):
	if transforms.is_empty():return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
		mm.set_instance_color(i,colors[i])
	var inst=MultiMeshInstance3D.new()
	inst.multimesh=mm
	inst.material_override=material
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.visibility_range_end=reach
	add_child(inst)
	inst.position=at

func windmill():
	var p=joint(self,layout.mill,"Windmill")
	mill_root=p
	p.scale=Vector3.ONE*layout.mill_scale
	cyl(p,Vector3.UP*4.4,8.96,2.82,"fce3bd",1.78,14)
	cyl(p,Vector3.UP*.49,1.2,2.97,"a88b7b",2.88,14)
	cyl(p,Vector3.UP*9.91,3.45,2.49,"af5345",.08,16)
	cyl(p,Vector3.UP*8.27,.3,2.42,"73394a")
	cyl(p,Vector3.UP*4.59,.22,3.24,"915640")
	cyl(p,Vector3.UP*5.48,.11,3.24,"713f42")
	for i in 28:
		var a=TAU*i/28.
		box(p,Vector3(3.11*sin(a),5.07,3.11*cos(a)),Vector3(.102,.88,.11),"874640")
		if i%4==0:
			var w=joint(p)
			w.rotation.y=a
			box(w,Vector3(0,2.53,2.52),Vector3(.72,1.32,.13),"593b43")
			box(w,Vector3(0,2.59,2.6),Vector3(.48,1.06,.104),"*ffbe62")
			batch(w)
	box(p,Vector3(0,1.27,2.7),Vector3(1.6,2.55,.36),"723f3b")
	rotor=joint(p,Vector3(0,7.58,3.6),"Sails")
	cyl(rotor,Vector3(0,0,-.97),2.62,.48,"814532").rotation.x=PI/2
	ball(rotor,Vector3(0,0,.34),.43,"ffbd53")
	for i in 4:
		var sail=joint(rotor)
		sail.rotation.z=PI*i/2.
		box(sail,Vector3(0,3.14,0),Vector3(.19,6.36,.17),"804547")
		box(sail,Vector3(-.58,4.,0),Vector3(1.13,4.33,.068),"fff0c7")
		for h in [1.81,2.92,4.01,5.11,6.22]:
			box(sail,Vector3(-.53,h,.055),Vector3(1.38,.09,.08),"b86b42")
		box(sail,Vector3(-.58,5.85,.06),Vector3(1.09,.38,.04),"d76344")
		batch(sail)
	batch(p)
	var radius=3.*layout.mill_scale
	world.obstructions.append(Rect2(layout.mill.x-radius,layout.mill.z-radius,2*radius,2*radius))

func contact_shadow():
	var g=Gradient.new()
	g.colors=PackedColorArray([Color(.09,.085,.17,.55),Color(.14,.13,.17,0.)])
	var t=GradientTexture2D.new()
	t.gradient=g
	t.fill=GradientTexture2D.FILL_RADIAL
	t.fill_from=Vector2(.5,.5)
	t.fill_to=Vector2(.98,.5)
	t.width=96;t.height=96
	shadow=Sprite3D.new()
	shadow.texture=t
	shadow.axis=Vector3.AXIS_Y
	shadow.pixel_size=.0108
	shadow.visible=false
	add_child(shadow)

func follow(at):
	var height=at.y-ground(at.x,at.z)
	at.y-=height
	shadow.visible=at.z< -3.06
	shadow.position=at+Vector3.UP*.048
	shadow.modulate.a=1.-.6*smoothstep(0.,1.1,height)
	var normal=Vector3(at.y-ground(at.x+.15,at.z),.15,at.y-ground(at.x,at.z+.15)).normalized()
	shadow.quaternion=Quaternion(Vector3.UP,normal)
	var walker=Vector3(at.x,height,at.z)
	grass_mat.set_shader_parameter("walker",walker)
	flower_mat.set_shader_parameter("walker",walker)

func _process(dt):
	if rotor:rotor.rotation.z+=dt*.22
