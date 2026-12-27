extends Node3D

const FOREST_DIFFUSE := preload("res://assets/external/terrain/forest_ground_01/diffuse.jpg")
const FOREST_NORMAL := preload("res://assets/external/terrain/forest_ground_01/nor_gl.jpg")
const DIRT_DIFFUSE := preload("res://assets/external/terrain/dirt_aerial_02/diffuse.jpg")
const DIRT_NORMAL := preload("res://assets/external/terrain/dirt_aerial_02/nor_gl.jpg")
const FARMHOUSE := preload("res://assets/external/buildings/old_farmhouse.glb")
const VILLAGE_HOUSE := preload("res://assets/external/buildings/old_village_house.glb")
const BARRACKS := preload("res://assets/external/buildings/military_barracks.glb")
const BUNKER := preload("res://assets/external/fortifications/concrete_bunker.glb")
const CHECKPOINT := preload("res://assets/external/fortifications/military_checkpoint.glb")
const SANDBAGS := preload("res://assets/external/fortifications/sandbag_firing_position_lod2.glb")
const TREES := [
	preload("res://assets/external/vegetation/conifer_detailed.glb"),
	preload("res://assets/external/vegetation/broadleaf_spreading.glb"),
	preload("res://assets/external/vegetation/broadleaf_small.glb")
]
var battlefield: Variant

func build(owner: Variant) -> void:
	battlefield = owner
	_build_forest_floor()
	_build_roads()
	_build_forests()
	_build_settlement()
	_build_defenses()

func _height(x: float, z: float) -> float:
	return float(battlefield.call("_height_at",x,z))

func _material(diffuse: Texture2D, normal: Texture2D = null) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = diffuse
	mat.roughness = 0.96
	if normal != null:
		mat.normal_enabled = true
		mat.normal_texture = normal
	return mat

func _add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uv_scale: float) -> void:
	st.set_uv(Vector2(a.x*uv_scale,a.z*uv_scale))
	st.add_vertex(a)
	st.set_uv(Vector2(b.x*uv_scale,b.z*uv_scale))
	st.add_vertex(b)
	st.set_uv(Vector2(c.x*uv_scale,c.z*uv_scale))
	st.add_vertex(c)

func _ribbon(points: PackedVector3Array, width: float, y_offset: float, material: Material, uv_scale: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size()-1):
		var a := points[i]
		var b := points[i+1]
		var direction := Vector2(b.x-a.x,b.z-a.z).normalized()
		var side := Vector3(-direction.y,0,direction.x)*width*0.5
		a.y = _height(a.x,a.z)+y_offset
		b.y = _height(b.x,b.z)+y_offset
		_add_triangle(st,a-side,a+side,b-side,uv_scale)
		_add_triangle(st,b-side,a+side,b+side,uv_scale)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	add_child(mi)

func _build_roads() -> void:
	var dirt := _material(DIRT_DIFFUSE,DIRT_NORMAL)
	var road := PackedVector3Array([
		Vector3(0,0,250),Vector3(400,0,360),Vector3(770,0,500),Vector3(1100,0,640),
		Vector3(1430,0,795),Vector3(1770,0,930),Vector3(2100,0,1080),Vector3(2400,0,1220)
	])
	_ribbon(road,34.0,1.6,dirt,0.12)
	var track := PackedVector3Array([
		Vector3(550,0,1490),Vector3(840,0,1370),Vector3(1120,0,1260),
		Vector3(1420,0,1180),Vector3(1740,0,1140),Vector3(2020,0,1220)
	])
	_ribbon(track,13.0,1.8,dirt,0.12)

func _build_forest_floor() -> void:
	var centers := [Vector2(380,330),Vector2(520,970),Vector2(1020,1310),Vector2(1720,320),Vector2(2030,1390),Vector2(2180,650)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1881
	var mat := _material(FOREST_DIFFUSE,FOREST_NORMAL)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for center in centers:
		var points := PackedVector2Array()
		for i in range(14):
			var angle := TAU*float(i)/14.0
			points.append(center+Vector2(cos(angle)*rng.randf_range(125,175),sin(angle)*rng.randf_range(90,135)))
		var indices := Geometry2D.triangulate_polygon(points)
		if indices.is_empty(): continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for index in indices:
			var p: Vector2 = points[index]
			st.set_uv(Vector2(p.x*0.035,p.y*0.035))
			st.add_vertex(Vector3(p.x,_height(p.x,p.y)+0.22,p.y))
		st.generate_normals()
		var patch := MeshInstance3D.new()
		patch.mesh = st.commit()
		patch.material_override = mat
		add_child(patch)

func _tree_data(scene: PackedScene) -> Dictionary:
	var root := scene.instantiate() as Node3D
	if root == null: return {}
	var meshes := root.find_children("*","MeshInstance3D",true,false)
	if meshes.is_empty():
		root.free()
		return {}
	var mi := meshes[0] as MeshInstance3D
	var data := {"mesh":mi.mesh,"transform":mi.transform}
	root.free()
	return data

func _build_forests() -> void:
	var centers := [Vector2(380,330),Vector2(520,970),Vector2(1020,1310),Vector2(1720,320),Vector2(2030,1390),Vector2(2180,650)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	for scene in TREES:
		var data := _tree_data(scene)
		if data.is_empty(): continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = data["mesh"] as Mesh
		mm.instance_count = 40
		var local_transform: Transform3D = data["transform"]
		for i in range(40):
			var center: Vector2 = centers[rng.randi_range(0,centers.size()-1)]
			var p := center+Vector2(rng.randf_range(-155,155),rng.randf_range(-115,115))
			var scale_factor := rng.randf_range(0.82,1.18)
			var basis := Basis().rotated(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale_factor)
			mm.set_instance_transform(i,Transform3D(basis,Vector3(p.x,_height(p.x,p.y),p.y))*local_transform)
		var forest := MultiMeshInstance3D.new()
		forest.multimesh = mm
		add_child(forest)

func _spawn_asset(scene: PackedScene, pos: Vector2, target_width: float, yaw: float = 0.0) -> void:
	var instance := scene.instantiate() as Node3D
	if instance == null: return
	var meshes := instance.find_children("*","MeshInstance3D",true,false)
	var offset_y := 0.0
	if not meshes.is_empty():
		var mi := meshes[0] as MeshInstance3D
		var bounds := mi.get_aabb()
		var footprint := maxf(bounds.size.x,bounds.size.z)
		if footprint > 0.001:
			var scale_factor := target_width/footprint
			instance.scale = Vector3.ONE*scale_factor
			offset_y = -bounds.position.y*scale_factor
	instance.position = Vector3(pos.x,_height(pos.x,pos.y)+offset_y,pos.y)
	instance.rotation.y = yaw
	add_child(instance)

func _build_settlement() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	for i in range(10):
		var p := Vector2(1480+rng.randf_range(-170,170),710+rng.randf_range(-150,150))
		var scene: PackedScene = FARMHOUSE if rng.randf()<0.55 else VILLAGE_HOUSE
		_spawn_asset(scene,p,rng.randf_range(18,34),rng.randf_range(-PI,PI))
	for i in range(4):
		var p := Vector2(1960+rng.randf_range(-100,100),1220+rng.randf_range(-90,90))
		var scene: PackedScene = BARRACKS if i==0 else (FARMHOUSE if rng.randf()<0.5 else VILLAGE_HOUSE)
		_spawn_asset(scene,p,rng.randf_range(20,34),rng.randf_range(-PI,PI))

func _build_defenses() -> void:
	var dirt := _material(DIRT_DIFFUSE,DIRT_NORMAL)
	var trench := PackedVector3Array([Vector3(1080,0,940),Vector3(1160,0,925),Vector3(1240,0,945),Vector3(1320,0,930),Vector3(1400,0,950)])
	_ribbon(trench,13.0,0.65,dirt,0.12)
	for i in range(6):
		var x := 1110+float(i)*34.0
		var z := 940+sin(float(i)*0.45)*13.0
		_spawn_asset(SANDBAGS,Vector2(x,z),19.0,-0.12+float(i%2)*0.08)
	_spawn_asset(BUNKER,Vector2(1030,900),28.0,0.22)
	_spawn_asset(CHECKPOINT,Vector2(390,570),48.0,-0.28)
	for i in range(8):
		var p := Vector2(660+float(i)*19.0,1070+sin(float(i)*0.7)*15.0)
		var crater := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 8.0
		mesh.bottom_radius = 11.0
		mesh.height = 1.0
		mesh.radial_segments = 8
		crater.mesh=mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12,0.12,0.095)
		mat.roughness = 1.0
		crater.material_override=mat
		crater.position=Vector3(p.x,_height(p.x,p.y)+0.8,p.y)
		add_child(crater)
