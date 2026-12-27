extends Node3D
## VS-1: escenario 3D independiente. No modifica la simulación 2D existente.
const MAP_SIZE := Vector2(2400.0, 1500.0)
const GRID_X := 120
const GRID_Z := 75
const TREE_COUNT := 520

var camera: Camera3D
var terrain_mesh: MeshInstance3D
var noise := FastNoiseLite.new()
var camera_target := Vector3(1200.0, 0.0, 750.0)
var drag_active := false
var last_pointer := Vector2.ZERO

func _ready() -> void:
	noise.seed = 4817
	noise.frequency = 0.009
	noise.fractal_octaves = 3
	_build_lighting()
	_build_terrain()
	_build_roads()
	_build_forests()
	_build_settlement()
	_build_defenses()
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
			var x0 := -MAP_SIZE.x * 0.5 + MAP_SIZE.x * float(x) / GRID_X
			var x1 := -MAP_SIZE.x * 0.5 + MAP_SIZE.x * float(x + 1) / GRID_X
			var z0 := -MAP_SIZE.y * 0.5 + MAP_SIZE.y * float(z) / GRID_Z
			var z1 := -MAP_SIZE.y * 0.5 + MAP_SIZE.y * float(z + 1) / GRID_Z
			var p0 := Vector3(x0, _height_at(x0, z0), z0)
			var p1 := Vector3(x1, _height_at(x1, z0), z0)
			var p2 := Vector3(x0, _height_at(x0, z1), z1)
			var p3 := Vector3(x1, _height_at(x1, z1), z1)
			var n := noise.get_noise_2d((x0+x1)*0.5, (z0+z1)*0.5)
			var field := sin((x0 + 360.0) * 0.003) * cos((z0 - 110.0) * 0.002)
			var base := Color(0.25, 0.29, 0.19).lerp(Color(0.39, 0.36, 0.22), clampf(field * 0.5 + 0.5, 0.0, 1.0))
			base = base.lightened(n * 0.12)
			_add_triangle(st, p0, p2, p1, base)
			_add_triangle(st, p1, p2, p3, base.darkened(0.025))
	st.generate_normals()
	terrain_mesh = MeshInstance3D.new()
	terrain_mesh.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain_mesh.material_override = material
	add_child(terrain_mesh)

func _add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_color(color)
	st.add_vertex(a)
	st.set_color(color)
	st.add_vertex(b)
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
		Vector3(-1200,0,-500), Vector3(-800,0,-390), Vector3(-430,0,-250),
		Vector3(-100,0,-110), Vector3(230,0,45), Vector3(570,0,180),
		Vector3(900,0,330), Vector3(1200,0,470)
	])
	_ribbon(road, 34.0, Color(0.25,0.24,0.19), 1.6)
	var track := PackedVector3Array([
		Vector3(-650,0,740), Vector3(-360,0,620), Vector3(-80,0,510),
		Vector3(220,0,430), Vector3(540,0,390), Vector3(820,0,470)
	])
	_ribbon(track, 13.0, Color(0.36,0.31,0.22), 2.0)
	var verge := PackedVector3Array([
		Vector3(-1150,0,-530), Vector3(-780,0,-420), Vector3(-420,0,-280),
		Vector3(-90,0,-140), Vector3(240,0,15), Vector3(580,0,150),
		Vector3(910,0,300), Vector3(1180,0,440)
	])
	_ribbon(verge, 39.0, Color(0.47,0.41,0.28,0.55), 1.1)

func _build_forests() -> void:
	var tree_mesh := SphereMesh.new()
	tree_mesh.radius = 7.0
	tree_mesh.height = 17.0
	tree_mesh.radial_segments = 5
	tree_mesh.rings = 3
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
		var centers := [Vector2(-820,-420),Vector2(-680,220),Vector2(-180,560),Vector2(520,-430),Vector2(830,640),Vector2(980,-100)]
		var center: Vector2 = centers[cluster]
		var p := center + Vector2(rng.randf_range(-190,190),rng.randf_range(-140,140))
		var pos := Vector3(p.x, _height_at(p.x,p.y) + 7.0, p.y)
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
		var p := Vector2(280.0 + rng.randf_range(-170,170), -40.0 + rng.randf_range(-150,150))
		_make_building(p, Vector2(rng.randf_range(18,34),rng.randf_range(15,28)), Color(0.43,0.39,0.31))
	for i in range(8):
		var p := Vector2(760.0 + rng.randf_range(-100,100), 470.0 + rng.randf_range(-90,90))
		_make_building(p, Vector2(rng.randf_range(16,29),rng.randf_range(14,25)), Color(0.37,0.36,0.29))

func _build_defenses() -> void:
	for i in range(9):
		var x := -80.0 + float(i) * 28.0
		var z := 190.0 + sin(float(i) * 0.45) * 13.0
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
		var p := Vector2(-540.0 + float(i)*19.0, 320.0 + sin(float(i)*0.7)*15.0)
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

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1750.0
	camera.position = Vector3(camera_target.x, 1450.0, camera_target.z + 1150.0)
	camera.look_at(camera_target)
	add_child(camera)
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
			last_pointer = event.position
		else:
			drag_active = false
	elif event is InputEventScreenDrag and drag_active:
		var delta := event.position - last_pointer
		last_pointer = event.position
		camera_target.x = clampf(camera_target.x - delta.x * camera.size / 720.0, -1050.0, 1050.0)
		camera_target.z = clampf(camera_target.z - delta.y * camera.size / 720.0, -620.0, 620.0)
		_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(850.0, camera.size * 0.88)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(2400.0, camera.size * 1.12)
		_update_camera()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var delta := event.relative
		camera_target.x = clampf(camera_target.x - delta.x * camera.size / 720.0, -1050.0, 1050.0)
		camera_target.z = clampf(camera_target.z - delta.y * camera.size / 720.0, -620.0, 620.0)
		_update_camera()

func _update_camera() -> void:
	camera.position = Vector3(camera_target.x, 1450.0, camera_target.z + 1150.0)
	camera.look_at(camera_target)

func _process(_delta: float) -> void:
	pass
