extends Node3D
## VS-1: escenario 3D independiente. No modifica la simulación 2D existente.
const MAP_SIZE := Vector2(2400.0, 1500.0)
const GRID_X := 120
const GRID_Z := 75
const TREE_COUNT := 180
const GRASS_DIFFUSE := preload("res://assets/external/terrain/leafy_grass/diffuse.jpg")
const GRASS_NORMAL := preload("res://assets/external/terrain/leafy_grass/nor_gl.jpg")
const TANK_SCENE := preload("res://assets/external/vehicles/main_battle_tank_lod2.glb")
const IFV_SCENE := preload("res://assets/external/vehicles/tracked_ifv_lod2.glb")

var camera: Camera3D
var terrain_mesh: MeshInstance3D
var noise := FastNoiseLite.new()
var camera_target := Vector3(1200.0, 0.0, 750.0)
var drag_active := false
var last_pointer := Vector2.ZERO
var touch_origin := Vector2.ZERO
var touch_moved := false
var simulation: Node2D
var unit_nodes: Dictionary = {}
var lightweight_test_mode := false

func _ready() -> void:
	noise.seed = 4817
	noise.frequency = 0.009
	noise.fractal_octaves = 3
	_build_lighting()
	_build_terrain()
	var asset_layer := Node3D.new()
	asset_layer.name = "BattlefieldAssets"
	asset_layer.set_script(preload("res://battlefield_assets.gd"))
	add_child(asset_layer)
	if not lightweight_test_mode:
		asset_layer.call("build", self)
	_build_simulation_bridge()
	_build_camera()
	_build_hud()
func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.24, 0.30, 0.31)
	sky_material.sky_horizon_color = Color(0.57, 0.58, 0.49)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.67, 0.70, 0.62)
	environment.ambient_light_energy = 0.65
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.76)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 1800.0
	add_child(sun)

func _height_at(x: float, z: float) -> float:
	return noise.get_noise_2d(x, z) * 10.0 + sin(x * 0.002) * 2.0

func _build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(GRID_Z):
		for x in range(GRID_X):
			var x0 := MAP_SIZE.x * float(x) / GRID_X
			var x1 := MAP_SIZE.x * float(x + 1) / GRID_X
			var z0 := MAP_SIZE.y * float(z) / GRID_Z
			var z1 := MAP_SIZE.y * float(z + 1) / GRID_Z
			var p0 := Vector3(x0,_height_at(x0,z0),z0)
			var p1 := Vector3(x1,_height_at(x1,z0),z0)
			var p2 := Vector3(x0,_height_at(x0,z1),z1)
			var p3 := Vector3(x1,_height_at(x1,z1),z1)
			_add_triangle(st,p0,p2,p1,Color.WHITE)
			_add_triangle(st,p1,p2,p3,Color.WHITE)
	st.generate_normals()
	terrain_mesh = MeshInstance3D.new()
	terrain_mesh.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_texture = GRASS_DIFFUSE
	material.normal_enabled = true
	material.normal_texture = GRASS_NORMAL
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.96
	terrain_mesh.material_override = material
	add_child(terrain_mesh)
func _add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_uv(Vector2(a.x*0.02,a.z*0.02))
	st.set_color(color)
	st.add_vertex(a)
	st.set_uv(Vector2(b.x*0.02,b.z*0.02))
	st.set_color(color)
	st.add_vertex(b)
	st.set_uv(Vector2(c.x*0.02,c.z*0.02))
	st.set_color(color)
	st.add_vertex(c)
func _ribbon(points: PackedVector3Array, width: float, color: Color, y_offset: float = 1.2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var direction := Vector2(b.x - a.x, b.z - a.z).normalized()
		var side := Vector3(-direction.y, 0.0, direction.x) * width * 0.5
		a.y = _height_at(a.x, a.z) + y_offset
		b.y = _height_at(b.x, b.z) + y_offset
		_add_triangle(st, a - side, a + side, b - side, color)
		_add_triangle(st, b - side, a + side, b + side, color)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)

func _build_roads() -> void:
	var road := PackedVector3Array([
		Vector3(0,0,250), Vector3(400,0,360), Vector3(770,0,500),
		Vector3(1100,0,640), Vector3(1430,0,795), Vector3(1770,0,930),
		Vector3(2100,0,1080), Vector3(2400,0,1220)
	])
	_ribbon(road, 34.0, Color(0.25,0.24,0.19), 1.6)
	var track := PackedVector3Array([
		Vector3(550,0,1490), Vector3(840,0,1370), Vector3(1120,0,1260),
		Vector3(1420,0,1180), Vector3(1740,0,1140), Vector3(2020,0,1220)
	])
	_ribbon(track, 13.0, Color(0.36,0.31,0.22), 2.0)
	var verge := PackedVector3Array([
		Vector3(50,0,220), Vector3(420,0,330), Vector3(780,0,470),
		Vector3(1110,0,610), Vector3(1440,0,765), Vector3(1780,0,900),
		Vector3(2110,0,1050), Vector3(2380,0,1190)
	])
	_ribbon(verge, 39.0, Color(0.47,0.41,0.28,0.55), 1.1)

func _build_forests() -> void:
	var tree_mesh := CylinderMesh.new()
	tree_mesh.top_radius = 0.35
	tree_mesh.bottom_radius = 8.0
	tree_mesh.height = 19.0
	tree_mesh.radial_segments = 5
	var forest_mat := StandardMaterial3D.new()
	forest_mat.albedo_color = Color(0.12,0.19,0.12)
	forest_mat.roughness = 1.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tree_mesh
	mm.instance_count = TREE_COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var placed := 0
	while placed < TREE_COUNT:
		var cluster := rng.randi_range(0, 5)
		var centers := [Vector2(380,330),Vector2(520,970),Vector2(1020,1310),Vector2(1720,320),Vector2(2030,1390),Vector2(2180,650)]
		var center: Vector2 = centers[cluster]
		var p := center + Vector2(rng.randf_range(-190,190),rng.randf_range(-140,140))
		var pos := Vector3(p.x, _height_at(p.x,p.y) + 9.5, p.y)
		var scale := rng.randf_range(0.75,1.45)
		mm.set_instance_transform(placed, Transform3D(Basis().scaled(Vector3(scale,scale*rng.randf_range(0.8,1.3),scale)), pos))
		placed += 1
	var forest := MultiMeshInstance3D.new()
	forest.multimesh = mm
	forest.material_override = forest_mat
	add_child(forest)

func _make_building(pos: Vector2, size: Vector2, tint: Color) -> void:
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x, 9.0, size.y)
	body.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.95
	body.material_override = mat
	body.position = Vector3(pos.x, _height_at(pos.x,pos.y) + 5.0, pos.y)
	add_child(body)
	var roof := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(size.x + 3.0, 2.0, size.y + 3.0)
	roof.mesh = roof_mesh
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.24,0.22,0.18)
	roof.material_override = roof_mat
	roof.position = body.position + Vector3(0,5.5,0)
	add_child(roof)

func _build_settlement() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 72
	for i in range(17):
		var p := Vector2(1480.0 + rng.randf_range(-170,170), 710.0 + rng.randf_range(-150,150))
		_make_building(p, Vector2(rng.randf_range(18,34),rng.randf_range(15,28)), Color(0.43,0.39,0.31))
	for i in range(8):
		var p := Vector2(1960.0 + rng.randf_range(-100,100), 1220.0 + rng.randf_range(-90,90))
		_make_building(p, Vector2(rng.randf_range(16,29),rng.randf_range(14,25)), Color(0.37,0.36,0.29))

func _build_defenses() -> void:
	for i in range(9):
		var x := 1120.0 + float(i) * 28.0
		var z := 940.0 + sin(float(i) * 0.45) * 13.0
		var trench := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(23.0, 2.5, 8.0)
		trench.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.16,0.15,0.11)
		trench.material_override = mat
		trench.position = Vector3(x,_height_at(x,z)+1.0,z)
		trench.rotation.y = -0.12
		add_child(trench)
	for i in range(13):
		var p := Vector2(660.0 + float(i)*19.0, 1070.0 + sin(float(i)*0.7)*15.0)
		var crater := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 8.0
		mesh.bottom_radius = 11.0
		mesh.height = 1.0
		mesh.radial_segments = 8
		crater.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12,0.12,0.095)
		mat.roughness = 1.0
		crater.material_override = mat
		crater.position = Vector3(p.x,_height_at(p.x,p.y)+0.8,p.y)
		add_child(crater)

func _build_simulation_bridge() -> void:
	# La simulación original sigue siendo la autoridad: IA, movimiento, daño y objetivos.
	# Se oculta su presentación 2D y se conserva únicamente el estado de combate.
	var simulation_script = load("res://main.gd")
	simulation = simulation_script.new()
	simulation.set("visual_bridge_mode", true)
	add_child(simulation)
	simulation.visible = false
	simulation.set_process_unhandled_input(false)
	simulation.set_process_input(false)
	_sync_units()

func _unit_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	return material

func _add_unit_part(parent: Node3D, mesh: Mesh, material: Material, offset: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = offset
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(part)
	return part

func _create_unit_visual(soldier) -> Dictionary:
	var root := Node3D.new()
	root.name = "Unit_%d_%d" % [soldier.team,soldier.squad]
	add_child(root)
	var team_color := Color(0.22,0.48,0.68) if soldier.team == 0 else Color(0.78,0.25,0.20)
	var dark_color := team_color.darkened(0.48)
	var body_material := _unit_material(team_color)
	var dark_material := _unit_material(dark_color)
	var detail_material := _unit_material(Color(0.20,0.22,0.18))
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 4.0 if soldier.veh else 0.72
	ring_mesh.outer_radius = 4.35 if soldier.veh else 0.82
	var ring := _add_unit_part(root,ring_mesh,_unit_material(team_color),Vector3(0,0.12,0))
	ring.visible = false
	if soldier.veh and not lightweight_test_mode:
		var vehicle_scene: PackedScene = TANK_SCENE if int(soldier.squad) % 2 == 0 else IFV_SCENE
		var vehicle_model := vehicle_scene.instantiate() as Node3D
		vehicle_model.scale = Vector3.ONE * 0.72
		root.add_child(vehicle_model)
	elif soldier.veh:
		var hull := BoxMesh.new()
		hull.size = Vector3(2.2,1.0,4.4)
		_add_unit_part(root,hull,body_material,Vector3(0,0.9,0))
		var turret := CylinderMesh.new()
		turret.top_radius = 0.65
		turret.bottom_radius = 0.8
		turret.height = 0.55
		_add_unit_part(root,turret,dark_material,Vector3(0,1.65,0))
	else:
		var torso := CapsuleMesh.new()
		torso.radius = 0.42
		torso.height = 1.45
		_add_unit_part(root,torso,body_material,Vector3(0,1.05,0))
		var head := SphereMesh.new()
		head.radius = 0.31
		head.height = 0.62
		_add_unit_part(root,head,_unit_material(Color(0.49,0.40,0.30)),Vector3(0,1.98,0))
		var helmet := SphereMesh.new()
		helmet.radius = 0.34
		helmet.height = 0.28
		_add_unit_part(root,helmet,dark_material,Vector3(0,2.18,0))
		var pack := BoxMesh.new()
		pack.size = Vector3(0.52,0.72,0.34)
		_add_unit_part(root,pack,dark_material,Vector3(0,1.12,0.43))
		var rifle := BoxMesh.new()
		rifle.size = Vector3(0.13,0.13,1.0)
		_add_unit_part(root,rifle,detail_material,Vector3(0.28,1.18,-0.38))
	return {"root":root,"ring":ring}
func _sync_units() -> void:
	if simulation == null:
		return
	var live_ids: Dictionary = {}
	for soldier in simulation.soldiers:
		var unit_id: int = soldier.get_instance_id()
		live_ids[unit_id] = true
		if not unit_nodes.has(unit_id):
			unit_nodes[unit_id] = _create_unit_visual(soldier)
		var visual: Dictionary = unit_nodes[unit_id]
		var root: Node3D = visual.root
		var terrain_y := _height_at(soldier.pos.x, soldier.pos.y)
		root.position = Vector3(soldier.pos.x, terrain_y, soldier.pos.y)
		var facing: Vector2 = soldier.face
		if facing.length_squared() > 0.001:
			root.look_at(root.global_position + Vector3(facing.x, 0.0, facing.y), Vector3.UP)
		visual.ring.visible = soldier.team == 0 and simulation.selected.has(soldier.squad)
		root.visible = not soldier.dead or soldier.fall < 40.0
	for unit_id in unit_nodes.keys():
		if not live_ids.has(unit_id):
			unit_nodes[unit_id].root.queue_free()
			unit_nodes.erase(unit_id)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1750.0
	camera.position = Vector3(camera_target.x, 1450.0, camera_target.z + 1150.0)
	add_child(camera)
	camera.look_at(camera_target)
	camera.current = true

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "FRENTE ROTO  /  SECTOR CENTRAL     •     RECONOCIMIENTO"
	title.position = Vector2(22,18)
	title.add_theme_color_override("font_color", Color(0.83,0.88,0.78))
	title.add_theme_font_size_override("font_size", 18)
	layer.add_child(title)
	var note := Label.new()
	note.text = "VS-1  |  TERRENO 3D  |  CÁMARA TÁCTICA"
	note.position = Vector2(22,44)
	note.add_theme_color_override("font_color", Color(0.64,0.72,0.62))
	note.add_theme_font_size_override("font_size", 12)
	layer.add_child(note)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			drag_active = true
			touch_moved = false
			touch_origin = event.position
			last_pointer = event.position
		else:
			if drag_active and not touch_moved:
				_handle_tap(event.position)
			drag_active = false
	elif event is InputEventScreenDrag and drag_active:
		var delta: Vector2 = event.position - last_pointer
		if event.position.distance_to(touch_origin) > 10.0: touch_moved = true
		last_pointer = event.position
		if touch_moved:
			camera_target.x = clampf(camera_target.x - delta.x * camera.size / 720.0, 0.0, MAP_SIZE.x)
			camera_target.z = clampf(camera_target.z - delta.y * camera.size / 720.0, 0.0, MAP_SIZE.y)
			_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(850.0, camera.size * 0.88)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(2400.0, camera.size * 1.12)
		_update_camera()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var delta: Vector2 = event.relative
		camera_target.x = clampf(camera_target.x - delta.x * camera.size / 720.0, 0.0, MAP_SIZE.x)
		camera_target.z = clampf(camera_target.z - delta.y * camera.size / 720.0, 0.0, MAP_SIZE.y)
		_update_camera()

func _handle_tap(screen_position: Vector2) -> void:
	if simulation == null: return
	var closest = null
	var closest_distance := 30.0
	for soldier in simulation.soldiers:
		if soldier.team != 0 or not soldier.active(): continue
		var world_position := Vector3(soldier.pos.x, _height_at(soldier.pos.x, soldier.pos.y) + (2.0 if not soldier.veh else 1.0), soldier.pos.y)
		var screen_unit := camera.unproject_position(world_position)
		var distance := screen_unit.distance_to(screen_position)
		if distance < closest_distance:
			closest_distance = distance
			closest = soldier
	if closest != null:
		if simulation.selected.has(closest.squad):
			simulation.selected.erase(closest.squad)
		else:
			simulation.selected[closest.squad] = true
		_sync_units()
		return
	if simulation.selected.is_empty(): return
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	if absf(direction.y) < 0.0001: return
	var distance_to_ground := -origin.y / direction.y
	if distance_to_ground < 0.0: return
	var point := origin + direction * distance_to_ground
	var destination := Vector2(clampf(point.x, 0.0, MAP_SIZE.x), clampf(point.z, 0.0, MAP_SIZE.y))
	for squad_id in simulation.selected.keys():
		simulation.order(0, int(squad_id), destination, true)

func _update_camera() -> void:
	camera.position = Vector3(camera_target.x, 1450.0, camera_target.z + 1150.0)
	camera.look_at(camera_target)

func _process(_delta: float) -> void:
	_sync_units()
