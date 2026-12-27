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
const BattlefieldLayout := preload("res://battlefield_layout.gd")
var battlefield: Variant

func build(owner: Variant) -> void:
	battlefield = owner
	_build_forest_floor()
	_build_roads()
	_build_forests()
	_build_cover_props()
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

func _add_triangle_up(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uv_scale: float) -> void:
	if (b-a).cross(c-a).y < 0.0:
		var swap := b
		b = c
		c = swap
	_add_triangle(st,a,b,c,uv_scale)

func _ribbon(points: PackedVector3Array, width: float, y_offset: float, material: Material, uv_scale: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size()-1):
		var start := points[i]
		var finish := points[i+1]
		var direction := Vector2(finish.x-start.x,finish.z-start.z).normalized()
		if direction.length_squared() < 0.0001:
			continue
		var side := Vector3(-direction.y,0.0,direction.x)*width*0.5
		var previous := start
		previous.y = _height(previous.x,previous.z)+y_offset
		for subdivision in range(1,21):
			var t := float(subdivision)/20.0
			var current := start.lerp(finish,t)
			current.y = _height(current.x,current.z)+y_offset
			_add_triangle_up(st,previous-side,previous+side,current-side,uv_scale)
			_add_triangle_up(st,current-side,previous+side,current+side,uv_scale)
			previous = current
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

func _build_forests() -> void:
	# Los GLB disponibles son planos diminutos; se sustituyen por copas low-poly.
	# MultiMesh mantiene el coste de dibujo bajo en Android.
	var centers := [Vector2(380,330),Vector2(520,970),Vector2(1020,1310),Vector2(1720,320),Vector2(2030,1390),Vector2(2180,650)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var trunk_transforms: Array[Transform3D] = []
	var conifer_transforms: Array[Transform3D] = []
	var broadleaf_transforms: Array[Transform3D] = []
	for i in range(180):
		var center: Vector2 = centers[rng.randi_range(0,centers.size()-1)]
		var p := center+Vector2(rng.randf_range(-155.0,155.0),rng.randf_range(-115.0,115.0))
		var scale_factor := rng.randf_range(0.82,1.18)
		var ground := _height(p.x,p.y)
		var yaw := rng.randf_range(0.0,TAU)
		var trunk_basis := Basis().rotated(Vector3.UP,yaw).scaled(Vector3(scale_factor,scale_factor,scale_factor))
		trunk_transforms.append(Transform3D(trunk_basis,Vector3(p.x,ground+5.0*scale_factor,p.y)))
		if rng.randf() < 0.42:
			var conifer_basis := Basis().rotated(Vector3.UP,yaw).scaled(Vector3(scale_factor,scale_factor,scale_factor))
			conifer_transforms.append(Transform3D(conifer_basis,Vector3(p.x,ground+18.0*scale_factor,p.y)))
		else:
			var broadleaf_basis := Basis().rotated(Vector3.UP,yaw).scaled(Vector3(12.0*scale_factor,10.0*scale_factor,12.0*scale_factor))
			broadleaf_transforms.append(Transform3D(broadleaf_basis,Vector3(p.x,ground+15.0*scale_factor,p.y)))
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.8
	trunk_mesh.bottom_radius = 1.7
	trunk_mesh.height = 10.0
	trunk_mesh.radial_segments = 6
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.22,0.16,0.10)
	trunk_mat.roughness = 1.0
	_add_multimesh(trunk_mesh,trunk_mat,trunk_transforms,"TreeTrunks")
	var conifer_mesh := CylinderMesh.new()
	conifer_mesh.top_radius = 0.15
	conifer_mesh.bottom_radius = 10.0
	conifer_mesh.height = 24.0
	conifer_mesh.radial_segments = 7
	var conifer_mat := StandardMaterial3D.new()
	conifer_mat.albedo_color = Color(0.10,0.19,0.12)
	conifer_mat.roughness = 1.0
	_add_multimesh(conifer_mesh,conifer_mat,conifer_transforms,"ConiferCanopies")
	var broadleaf_mesh := SphereMesh.new()
	broadleaf_mesh.radius = 1.0
	broadleaf_mesh.height = 2.0
	broadleaf_mesh.radial_segments = 7
	broadleaf_mesh.rings = 4
	var broadleaf_mat := StandardMaterial3D.new()
	broadleaf_mat.albedo_color = Color(0.18,0.25,0.14)
	broadleaf_mat.roughness = 1.0
	_add_multimesh(broadleaf_mesh,broadleaf_mat,broadleaf_transforms,"BroadleafCanopies")

func _add_multimesh(mesh: Mesh, material: Material, transforms: Array, node_name: String) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		var instance_transform: Transform3D = transforms[i]
		multimesh.set_instance_transform(i,instance_transform)
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	instance.material_override = material
	add_child(instance)

func _build_cover_props() -> void:
	var positions: Array[Dictionary] = []
	for center in BattlefieldLayout.house_centers():
		for offset in [Vector2(-72,0),Vector2(72,0),Vector2(0,-52),Vector2(0,52)]:
			positions.append({"pos":center+offset,"kind":1})
	positions.append_array(BattlefieldLayout.random_cover_data())
	var transforms: Array = [[],[],[]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 334
	for cover in positions:
		var kind := clampi(int(cover.kind),0,2)
		var p: Vector2 = cover.pos
		var dimensions: Vector3 = [Vector3(18.0,4.0,7.0),Vector3(20.0,5.0,8.0),Vector3(16.0,7.0,9.0)][kind]
		var scale_factor := rng.randf_range(0.88,1.12)
		var basis := Basis().rotated(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(scale_factor,scale_factor,scale_factor))
		transforms[kind].append(Transform3D(basis,Vector3(p.x,_height(p.x,p.y)+dimensions.y*scale_factor*0.5,p.y)))
	var colors := [Color(0.28,0.22,0.15),Color(0.55,0.48,0.34),Color(0.34,0.35,0.31)]
	for kind in range(3):
		var mesh := BoxMesh.new()
		mesh.size = [Vector3(18,4,7),Vector3(20,5,8),Vector3(16,7,9)][kind]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[kind]
		mat.roughness = 1.0
		_add_multimesh(mesh,mat,transforms[kind],"CoverProps_%d" % kind)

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
	var centers := BattlefieldLayout.house_centers()
	for i in range(centers.size()):
		var scene: PackedScene = FARMHOUSE if i%2==0 else VILLAGE_HOUSE
		var width := rng.randf_range(68.0,86.0)
		_spawn_asset(scene,centers[i],width,rng.randf_range(-PI,PI))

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
