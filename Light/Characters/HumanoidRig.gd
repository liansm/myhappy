extends Skeleton3D

# +Z is the character's forward direction. Bind in a T pose, measured in metres.
# A single skin covers the sweater and limbs. Face editing retains its live pivots.
const SPINE_Y = 0.10
const CHEST_Y = 0.30
const NECK_Y = 0.47
var drivers := {}
var extra_drivers := {}
var body: MeshInstance3D
var _groups := {}

func bone(label: String, parent: String, at: Vector3, basis := Basis.IDENTITY) -> int:
	var index = add_bone(label)
	if not parent.is_empty():
		set_bone_parent(index, find_bone(parent))
	set_bone_rest(index, Transform3D(basis, at))
	reset_bone_pose(index)
	return index

func build(hero):
	name = "Humanoid"
	bone("Root", "", Vector3.ZERO)
	drivers[bone("Hips", "Root", hero.hips.position)] = hero.hips
	bone("Spine", "Hips", Vector3.UP * SPINE_Y)
	bone("Chest", "Spine", Vector3.UP * .11)
	bone("UpperChest", "Chest", Vector3.UP * (CHEST_Y - SPINE_Y - .11))
	bone("Neck", "UpperChest", Vector3.UP * (NECK_Y - CHEST_Y))
	bone("Head", "Neck", hero.head.position - Vector3.UP * NECK_Y)
	for i in 2:
		var s = -1.0 if i == 0 else 1.0
		var side = "Right" if i == 0 else "Left"
		var leg = hero.legs[i]
		var arm = hero.arms[i]
		bone(side+"Shoulder", "UpperChest", Vector3(s*.09, .355-CHEST_Y, 0))
		var upper = bone(side+"UpperArm", side+"Shoulder", Vector3(s*.102,0,0), Basis(Vector3.BACK, s*PI/2))
		var elbow = bone(side+"LowerArm", side+"UpperArm", arm[1].position)
		var wrist = bone(side+"Hand", side+"LowerArm", arm[2].position)
		var thigh = bone(side+"UpperLeg", "Hips", leg[0].position)
		var knee = bone(side+"LowerLeg", side+"UpperLeg", leg[1].position)
		var ankle = bone(side+"Foot", side+"LowerLeg", leg[2].position)
		bone(side+"Toes", side+"Foot", Vector3(0,-.054,.115))
		# The shoulder anchor is already included in the upper arm's rest translation.
		drivers[upper] = arm[0]
		drivers[elbow] = arm[1]
		drivers[wrist] = arm[2]
		drivers[thigh] = leg[0]
		drivers[knee] = leg[1]
		drivers[ankle] = leg[2]
		_take(arm[0], upper, elbow, arm[1].position.y, .065)
		_take(arm[1], elbow, upper, 0., .065)
		_take(arm[2], wrist)
		_take(leg[0], thigh, knee, leg[1].position.y, .06)
		_take(leg[1], knee, thigh, 0., .06)
		_take(leg[2], ankle)
	_take(hero.chest, find_bone("UpperChest"), find_bone("Hips"), -.07, .17, Vector3.DOWN * CHEST_Y)
	body = _finish_mesh("Body")

func sync(hero):
	# Pivots also position the face, visible skirt, held star and local lights.
	for index in drivers:
		var pose: Transform3D = drivers[index].transform
		pose.origin = get_bone_rest(index).origin if drivers[index] != hero.hips else pose.origin
		set_bone_pose(index, pose)
	set_bone_pose(find_bone("Spine"), hero.chest.transform.translated_local(Vector3.UP * SPINE_Y))
	set_bone_pose(find_bone("Head"), hero.head.transform.translated(Vector3.DOWN * NECK_Y))
	for index in extra_drivers:
		set_bone_pose(index, extra_drivers[index].transform)

func _take(pivot, index, neighbor=-1, seam=0., width=0., offset=Vector3.ZERO):
	for child in pivot.get_children():
		if child is MeshInstance3D:
			_append(child, index, child.transform.translated(offset), neighbor, seam, width, offset.y)
			child.free()

# Blend on both sides of the elbows and knees; preserve each source material.
func _append(part, index, local, neighbor=-1, seam=0., width=0., offset_y=0.):
	var material = part.material_override
	if not _groups.has(material):
		_groups[material] = {"v":[], "n":[], "b":[], "w":[], "i":[]}
	var group = _groups[material]
	var src = part.mesh.surface_get_arrays(0)
	var base = group.v.size()
	var bind = get_bone_global_rest(index) * local
	var normal = bind.basis.inverse().transposed()
	var verts = src[Mesh.ARRAY_VERTEX]
	var normals = src[Mesh.ARRAY_NORMAL]
	for j in verts.size():
		var amount = 0.0
		if neighbor >= 0:
			var dist = (local * verts[j]).y - offset_y - seam
			amount = .5 * (1.0 - smoothstep(0., width, absf(dist)))
		group.v.append(bind * verts[j])
		group.n.append((normal * normals[j]).normalized())
		group.b.append_array([index, maxi(0,neighbor), 0, 0])
		group.w.append_array([1.0-amount, amount, 0., 0.])
	for k in src[Mesh.ARRAY_INDEX]:
		group.i.append(base+k)

func _finish_mesh(label):
	var mesh = ArrayMesh.new()
	for material in _groups:
		var group = _groups[material]
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(group.v)
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array(group.n)
		arrays[Mesh.ARRAY_BONES] = PackedInt32Array(group.b)
		arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(group.w)
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(group.i)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1, material)
	_groups.clear()
	var part = MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.skin = create_skin_from_rest_transforms()
	part.skeleton = NodePath("..")
	part.custom_aabb = AABB(Vector3(-1.0,-.25,-.75),Vector3(2.,2.5,1.75))
	add_child(part)
	return part

# Freeze the selected facial geometry only for GLB output. Keep expression controls animated.
func bind_details(hero):
	var animated = {
		hero.eyes[0]:"EyeR", hero.eyes[1]:"EyeL", hero.mouth:"Smile",
		hero.brows[0]:"BrowR", hero.brows[1]:"BrowL", hero.hair_tail:"Bob",
		hero.ribbons[0]:"RibbonR", hero.ribbons[1]:"RibbonL", hero.clip:"StarPin"
	}
	_collect(hero.head, find_bone("Head"), Transform3D.IDENTITY, animated)
	var skirt = bone("Skirt", "Hips", hero.skirt.position, hero.skirt.basis)
	extra_drivers[skirt] = hero.skirt
	_collect(hero.skirt, skirt, Transform3D.IDENTITY, {})
	var details = _finish_mesh("Details")
	body.skin = details.skin

func _collect(root, index, parent_pose, animated):
	for node in root.get_children():
		if not node is Node3D or not node.visible:
			continue
		var local = parent_pose * node.transform
		if node is MeshInstance3D:
			_append(node, index, local)
		elif animated.has(node):
			var driver = bone(animated[node], get_bone_name(index), local.origin, local.basis)
			extra_drivers[driver] = node
			_collect(node, driver, Transform3D.IDENTITY, animated)
		else:
			_collect(node, index, local, animated)
