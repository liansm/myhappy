@tool
extends Node3D

# All local meshes use metres, +Y up, +Z toward the face.
var mats := {}
var shapes := {}

func joint(p,at=Vector3.ZERO,label="Pivot"):
	var n=Node3D.new()
	n.name=label
	p.add_child(n)
	n.position=at
	return n

func mat(key):
	if typeof(key)==TYPE_OBJECT: return key
	if mats.has(key):return mats[key]
	var m=StandardMaterial3D.new()
	var col=Color.from_string(key.trim_prefix("*").trim_prefix("!"),Color.MAGENTA)
	m.albedo_color=col
	m.roughness=.86
	m.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if key.begins_with("*"):
		m.emission_enabled=true
		m.emission=col
		m.emission_energy_multiplier=1.25
	if key.begins_with("!"): m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if col.a<1.0:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	mats[key]=m
	return m

func put(p,mesh,pos,key,sz=Vector3.ONE):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat(key)
	p.add_child(n)
	n.position=pos
	n.scale=sz
	if n.material_override is StandardMaterial3D and n.material_override.transparency!=0:
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func box(p,pos,sz,key):
	if not shapes.has("cube"):shapes.cube=BoxMesh.new()
	return put(p,shapes.cube,pos,key,sz)

func ball(p,pos,r,key,seg=16):
	if not shapes.has(seg):
		var m=SphereMesh.new()
		m.radius=1
		m.height=2
		m.radial_segments=seg
		m.rings=seg/2
		shapes[seg]=m
	if typeof(r)!=TYPE_VECTOR3:r=r*Vector3.ONE
	return put(p,shapes[seg],pos,key,r)

func cyl(p,pos,h,r,key,top=-1.0,segments=16):
	var ratio=1.0 if top<0 else top/r
	var id=str(segments,"/",ratio)
	if not shapes.has(id):
		var c=CylinderMesh.new()
		c.height=1
		c.bottom_radius=1
		c.top_radius=ratio
		c.radial_segments=segments
		c.rings=1
		shapes[id]=c
	return put(p,shapes[id],pos,key,Vector3(r,h,r))

func stem(p,a,b,r,key,rt=-1.0,seg=10):
	var n=cyl(p,(a+b)/2.0,a.distance_to(b),r,key,rt,seg)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return n

func hoop(p,pos,r,t,key):
	var m=TorusMesh.new()
	m.inner_radius=r-t
	m.outer_radius=r+t
	m.rings=40
	m.ring_segments=8
	return put(p,m,pos,key)

func surface(verts,ids,normals=[],colors=[]):
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=PackedVector3Array(verts)
	a[Mesh.ARRAY_INDEX]=PackedInt32Array(ids)
	if normals.size():a[Mesh.ARRAY_NORMAL]=PackedVector3Array(normals)
	if colors.size():a[Mesh.ARRAY_COLOR]=PackedColorArray(colors)
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m

# Rows of elliptical cross-sections. Each row is [y, half width, depth, z centre, x centre].
func form(p,at,rows,key,count=32,ribs=0,depth=.0):
	var v=[];var ids=[];var normals=[]
	for k in rows.size():
		var row=rows[k]
		for i in count:
			var a=i*TAU/count
			var s=1+depth*cos(a*ribs)
			v.append(Vector3(row[1]*sin(a)*s+(row[4] if row.size()>4 else 0.0),row[0],row[2]*cos(a)*s+(row[3] if row.size()>3 else 0.0)))
			if k:
				var j=(k-1)*count+i
				var f=(k-1)*count+(i+1)%count
				ids.append_array([j,j+count,f,f,j+count,f+count])
	for k in rows.size():
		for i in count:
			var u=v[k*count+(i+1)%count]-v[k*count+(i+count-1)%count]
			var b=v[min(k+1,rows.size()-1)*count+i]-v[max(k-1,0)*count+i]
			normals.append(u.cross(b).normalized())
	return put(p,surface(v,ids,normals),at,key)

func star(p,at,r,key):
	var verts=[Vector3(0,0,r*.25),Vector3(0,0,-r*.25)]
	var ids=[];var norms=[Vector3.FORWARD,Vector3.BACK]
	for j in 8:
		var a=j*PI/4
		var q=Vector3(sin(a)*.84,cos(a),0)
		verts.append(q*r*(.34 if j%2 else 1.0))
		norms.append(q.normalized())
		ids.append_array([0,j+2,(j+1)%8+2,1,(j+1)%8+2,j+2])
	return put(p,surface(verts,ids,norms),at,key)

func lamp(p,at,color,energy,r):
	var l=OmniLight3D.new()
	p.add_child(l)
	l.position=at
	l.light_color=Color(color)
	l.light_energy=energy
	l.omni_range=r
	l.omni_attenuation=1.45
	return l

# Merge static objects with shared materials. Animated pivots remain independent.
func batch(p):
	var groups={}
	for n in p.get_children():
		if not n is MeshInstance3D:continue
		var m=n.material_override
		if m is StandardMaterial3D and m.transparency!=0: continue
		if not groups.has(m):groups[m]=[]
		groups[m].append(n)
	for m in groups:
		var parts=groups[m]
		if parts.size()<2:continue
		var vs=PackedVector3Array();var ns=PackedVector3Array();var ids=PackedInt32Array()
		for n in parts:
			var a=n.mesh.surface_get_arrays(0)
			var base=vs.size()
			vs.append_array(n.transform*a[Mesh.ARRAY_VERTEX])
			var normal=n.transform.basis.inverse().transposed()
			for v in a[Mesh.ARRAY_NORMAL]:ns.append((normal*v).normalized())
			for ix in a[Mesh.ARRAY_INDEX]:ids.append(base+ix)
			n.free()
		put(p,surface(vs,ids,ns),Vector3.ZERO,m)
