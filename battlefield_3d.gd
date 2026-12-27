extends Node3D
## Escenario principal 3D. La simulación táctica no contiene presentación ni entrada 2D.
const MAP_SIZE := Vector2(2400.0, 1500.0)
const CAMERA_PITCH_DEG := 51.6
const CAMERA_DISTANCE := 1855.0
const CAMERA_START_SIZE := 980.0
const CAMERA_MIN_SIZE := 650.0
const CAMERA_MAX_SIZE := 1750.0
const GRID_X := 120
const GRID_Z := 75
const TREE_COUNT := 180
const VISUAL_SYNC_INTERVAL := 1.0 / 30.0
const HUD_REFRESH_INTERVAL := 0.20
const GRASS_DIFFUSE := preload("res://assets/external/terrain/leafy_grass/diffuse.jpg")
const GRASS_NORMAL := preload("res://assets/external/terrain/leafy_grass/nor_gl.jpg")
const TANK_SCENE := preload("res://assets/external/vehicles/main_battle_tank_lod2.glb")
const IFV_SCENE := preload("res://assets/external/vehicles/tracked_ifv_lod2.glb")
const AUDIO_RIFLE := preload("res://assets/external/audio/military_sfx_mini/military_sfx_mini_free/assault_rifles/ar/ar_single_near_01.ogg")
const AUDIO_MG := preload("res://assets/external/audio/military_sfx_mini/military_sfx_mini_free/machine_guns/mg/mg_single_near_01.ogg")
const AUDIO_EXPLOSION := preload("res://assets/external/audio/military_sfx_mini/military_sfx_mini_free/explosions/fx_exp/fx_exp_single_near_01.ogg")
const AUDIO_WIND := preload("res://assets/external/audio/wind_cornfield.ogg")
const AUDIO_COUNTRYSIDE := preload("res://assets/external/audio/countryside_ambience.ogg")
const VFX2D_SCRIPT := preload("res://addons/vfx_2d/vfx_2d.gd")
const UNIT_SELECTION_SCRIPT := preload("res://unit_selection.gd")
const DECK_CONTROLLER_SCRIPT := preload("res://DeckController.gd")
const CARD_DEPLOYER_SCRIPT := preload("res://CardDeployer3D.gd")
const CARD_HAND_HUD_SCRIPT := preload("res://CardHandHUD.gd")

class SelectionOverlay extends Control:
	var selection_rect := Rect2()
	var active := false

	func _draw() -> void:
		if not active:
			return
		var rect := selection_rect.abs()
		draw_rect(rect,Color(0.22,0.62,0.92,0.16),true)
		draw_rect(rect,Color(0.72,0.88,1.0,0.95),false,2.0)

class TacticalMinimap extends Control:
	const MAP_EXTENT := Vector2(2400.0,1500.0)
	var battlefield: Variant

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.035,0.055,0.05,0.97),true)
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.52,0.62,0.43,0.95),false,1.5)
		for i in range(1,4):
			var x := size.x*float(i)/4.0
			var y := size.y*float(i)/4.0
			draw_line(Vector2(x,0),Vector2(x,size.y),Color(0.35,0.43,0.34,0.45),1.0)
			draw_line(Vector2(0,y),Vector2(size.x,y),Color(0.35,0.43,0.34,0.45),1.0)
		var road := PackedVector2Array([Vector2(0,size.y*0.17),Vector2(size.x*0.18,size.y*0.24),Vector2(size.x*0.43,size.y*0.39),Vector2(size.x*0.68,size.y*0.56),Vector2(size.x,size.y*0.82)])
		for i in range(road.size()-1):
			draw_line(road[i],road[i+1],Color(0.72,0.63,0.43,0.9),2.0)
		if battlefield == null or battlefield.simulation == null:
			return

		var squads: Dictionary = {}
		for soldier in battlefield.simulation.soldiers:
			if not soldier.active():
				continue
			var key := "%d_%d" % [soldier.team,soldier.squad]
			if not squads.has(key):
				squads[key] = {
					"sum": soldier.pos,
					"count": 1,
					"team": soldier.team,
					"vehicle": soldier.veh,
					"selected": soldier.team == 0 and battlefield.simulation.selected.has(soldier.squad)
				}
			else:
				var data: Dictionary = squads[key]
				var sum: Vector2 = data["sum"]
				data["sum"] = sum + soldier.pos
				data["count"] = int(data["count"]) + 1
				squads[key] = data

		for key in squads:
			var data: Dictionary = squads[key]
			var center: Vector2 = data["sum"] / float(data["count"])
			var marker_position := Vector2(center.x / MAP_EXTENT.x * size.x,center.y / MAP_EXTENT.y * size.y)
			var marker_color := Color(0.22,0.58,0.98) if int(data["team"]) == 0 else Color(0.95,0.25,0.20)
			var radius := 4.5 if bool(data["vehicle"]) else 3.5
			draw_circle(marker_position,radius,marker_color)
			if bool(data["selected"]):
				draw_arc(marker_position,radius+3.0,0.0,TAU,20,Color(0.88,0.96,1.0),1.8)

		var view_points: Array = battlefield._camera_ground_corners()
		if view_points.size() == 4:
			var polygon := PackedVector2Array()
			for point in view_points:
				polygon.append(Vector2(point.x / MAP_EXTENT.x * size.x,point.y / MAP_EXTENT.y * size.y))
			polygon.append(polygon[0])
			draw_polyline(polygon,Color(0.88,0.92,0.74,0.95),1.5,true)

	func _gui_input(event: InputEvent) -> void:
		var local_position := Vector2.ZERO
		var pressed := false
		if event is InputEventScreenTouch and event.pressed:
			local_position = get_global_transform_with_canvas().affine_inverse() * event.position
			pressed = true
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			local_position = get_global_transform_with_canvas().affine_inverse() * event.position
			pressed = true
		if not pressed or battlefield == null or size.x <= 0.0 or size.y <= 0.0:
			return
		var map_point := Vector2(clampf(local_position.x / size.x,0.0,1.0) * MAP_EXTENT.x,clampf(local_position.y / size.y,0.0,1.0) * MAP_EXTENT.y)
		battlefield._center_camera_on_map_point(map_point)
		accept_event()

var camera: Camera3D
var terrain_mesh: MeshInstance3D
var noise := FastNoiseLite.new()
var camera_target := Vector3(1200.0, 0.0, 750.0)
var drag_active := false
var last_pointer := Vector2.ZERO
var touch_origin := Vector2.ZERO
var touch_moved := false
var touch_points: Dictionary = {}
var pinch_last_distance := 0.0
var pinch_last_midpoint := Vector2.ZERO
var simulation: Variant
var unit_selection: Variant
var unit_nodes: Dictionary = {}
var selection_overlay: SelectionOverlay
var selection_box_mode := false
var selection_dragging := false
var selection_start_screen := Vector2.ZERO
var selection_current_screen := Vector2.ZERO
var lightweight_test_mode := false
var effect_layer: CanvasLayer
var ambient_players: Array[AudioStreamPlayer] = []
var audio_instances: Array[AudioStreamPlayer3D] = []
var last_gunshot_ms := 0
var minimap: TacticalMinimap
var selection_label: Label
var pause_button: Button
var command_mode := "move"
var deck_controller: DeckController
var card_deployer: CardDeployer3D
var card_hand_hud: CardHandHUD
var visual_sync_accumulator := 0.0
var hud_refresh_accumulator := 0.0

func _ready() -> void:
	noise.seed = 4817
	noise.frequency = 0.009
	noise.fractal_octaves = 3
	_build_lighting()
	_build_terrain()
	_build_map_boundary()
	var asset_layer := Node3D.new()
	asset_layer.name = "BattlefieldAssets"
	asset_layer.set_script(preload("res://battlefield_assets.gd"))
	add_child(asset_layer)
	if not lightweight_test_mode:
		asset_layer.call("build",self)
	if not lightweight_test_mode:
		_build_vfx_layer()
		_build_audio()
	_build_simulation_bridge()
	_build_camera()
	deck_controller = DECK_CONTROLLER_SCRIPT.new()
	deck_controller.name = "DeckController"
	add_child(deck_controller)
	deck_controller.configure(simulation)
	card_deployer = CARD_DEPLOYER_SCRIPT.new()
	card_deployer.name = "CardDeployer3D"
	add_child(card_deployer)
	card_deployer.configure(self, camera, simulation, deck_controller)
	unit_selection = UNIT_SELECTION_SCRIPT.new()
	unit_selection.configure(self)
	_build_hud()
	_update_hud()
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
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.53,0.58,0.51)
	environment.fog_light_energy = 0.72
	environment.fog_sky_affect = 0.16
	environment.fog_depth_begin = 1050.0
	environment.fog_depth_end = 3300.0
	environment.fog_depth_curve = 1.15
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.76)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 1100.0
	add_child(sun)

func _height_at(x: float, z: float) -> float:
	return noise.get_noise_2d(x, z) * 10.0 + sin(x * 0.002) * 2.0

func _build_vfx_layer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	effect_layer = layer
	add_child(effect_layer)

func _build_audio() -> void:
	var wind_stream := AUDIO_WIND.duplicate() as AudioStreamOggVorbis
	wind_stream.loop = true
	var wind_player := AudioStreamPlayer.new()
	wind_player.stream = wind_stream
	wind_player.volume_db = -26.0
	add_child(wind_player)
	wind_player.play()
	ambient_players.append(wind_player)
	var field_stream := AUDIO_COUNTRYSIDE.duplicate() as AudioStreamOggVorbis
	field_stream.loop = true
	var field_player := AudioStreamPlayer.new()
	field_player.stream = field_stream
	field_player.volume_db = -31.0
	add_child(field_player)
	field_player.play()
	ambient_players.append(field_player)

func _spawn_vfx(effect_name: String, world_position: Vector2, size_multiplier: float = 1.0) -> void:
	if effect_layer == null or camera == null:
		return
	var effect := VFX2D_SCRIPT.new() as Node2D
	if effect == null:
		return
	effect.set("effect",effect_name)
	effect.set("size",Vector2(128,128)*size_multiplier)
	effect_layer.add_child(effect)
	effect.global_position = camera.unproject_position(Vector3(world_position.x,_height_at(world_position.x,world_position.y)+2.0,world_position.y))

func _play_world_sound(stream: AudioStream, world_position: Vector2, volume_db: float = -8.0) -> void:
	if audio_instances.size() >= 12:
		var oldest: AudioStreamPlayer3D = audio_instances.pop_front()
		if is_instance_valid(oldest):
			oldest.stop()
			oldest.queue_free()
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.unit_size = 24.0
	player.max_distance = 650.0
	add_child(player)
	player.global_position = Vector3(world_position.x,_height_at(world_position.x,world_position.y)+2.0,world_position.y)
	audio_instances.append(player)
	player.finished.connect(func():
		audio_instances.erase(player)
		player.queue_free()
	)
	player.play()

func _update_hud() -> void:
	if card_hand_hud != null:
		card_hand_hud.refresh()
	if selection_label == null or simulation == null:
		return
	var selected_units := 0
	for soldier in simulation.soldiers:
		if soldier.team == 0 and simulation.selected.has(soldier.squad):
			selected_units += 1
	selection_label.text = "SEL: %d  UNID: %d  %s" % [simulation.selected.size(),selected_units,"CAJA" if selection_box_mode else ("MOVER" if command_mode == "move" else "AVANZAR")]
	if pause_button != null:
		pause_button.text = "REANUDAR" if simulation.paused else "PAUSAR"

func _set_command_mode(mode: String) -> void:
	command_mode = mode
	_update_hud()

func _toggle_selection_box_mode() -> void:
	selection_box_mode = not selection_box_mode
	if not selection_box_mode:
		selection_dragging = false
		_update_selection_overlay()
	_update_hud()

func _cycle_nearby_units() -> void:
	if unit_selection != null and unit_selection.cycle_nearby():
		_sync_units()
		_update_hud()

func _update_selection_overlay() -> void:
	if selection_overlay == null:
		return
	selection_overlay.selection_rect = Rect2(selection_start_screen,selection_current_screen-selection_start_screen).abs()
	selection_overlay.active = selection_dragging and touch_moved
	selection_overlay.queue_redraw()

func _toggle_pause() -> void:
	if simulation != null:
		simulation.paused = not simulation.paused
	_update_hud()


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
	# El terreno debe seguir siendo visible desde ambos lados en el renderer
	# Compatibility de Android; evita que una diferencia de winding lo oculte.
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(0.92, 0.96, 0.84)
	material.normal_enabled = true
	material.normal_texture = GRASS_NORMAL
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.96
	terrain_mesh.material_override = material
	add_child(terrain_mesh)
func _add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var second := b
	var third := c
	if (second-a).cross(third-a).y < 0.0:
		var swap := second
		second = third
		third = swap
	st.set_uv(Vector2(a.x*0.02,a.z*0.02))
	st.set_color(color)
	st.add_vertex(a)
	st.set_uv(Vector2(second.x*0.02,second.z*0.02))
	st.set_color(color)
	st.add_vertex(second)
	st.set_uv(Vector2(third.x*0.02,third.z*0.02))
	st.set_color(color)
	st.add_vertex(third)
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
	# La simulación lógica es la autoridad para IA, movimiento, daño y objetivos.
	var simulation_script = load("res://simulation.gd")
	simulation = simulation_script.new()
	simulation.set("visual_bridge_mode", true)
	add_child(simulation)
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
	root.scale = Vector3.ONE * (5.0 if soldier.veh else 9.0)
	add_child(root)
	var team_color := Color(0.22,0.48,0.68) if soldier.team == 0 else Color(0.78,0.25,0.20)
	var dark_color := team_color.darkened(0.48)
	var body_material := _unit_material(team_color)
	var dark_material := _unit_material(dark_color)
	var detail_material := _unit_material(Color(0.20,0.22,0.18))
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.80 if soldier.veh else 0.72
	ring_mesh.outer_radius = 0.90 if soldier.veh else 0.82
	ring_mesh.ring_segments = 12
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
		torso.radial_segments = 6
		torso.rings = 3
		_add_unit_part(root,torso,body_material,Vector3(0,1.05,0))
		var head := SphereMesh.new()
		head.radius = 0.31
		head.height = 0.62
		head.radial_segments = 6
		head.rings = 3
		_add_unit_part(root,head,_unit_material(Color(0.49,0.40,0.30)),Vector3(0,1.98,0))
		var helmet := SphereMesh.new()
		helmet.radius = 0.34
		helmet.height = 0.28
		helmet.radial_segments = 6
		helmet.rings = 3
		_add_unit_part(root,helmet,dark_material,Vector3(0,2.18,0))
		var pack := BoxMesh.new()
		pack.size = Vector3(0.52,0.72,0.34)
		_add_unit_part(root,pack,dark_material,Vector3(0,1.12,0.43))
		var rifle := BoxMesh.new()
		rifle.size = Vector3(0.13,0.13,1.0)
		_add_unit_part(root,rifle,detail_material,Vector3(0.28,1.18,-0.38))
	return {"root":root,"ring":ring,"last_hp":soldier.hp,"last_flash":0.0,"was_dead":soldier.dead}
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
		if soldier.hp < float(visual.get("last_hp",soldier.hp))-0.5:
			_spawn_vfx("spark",soldier.pos,0.55)
		if soldier.flash > float(visual.get("last_flash",0.0))+0.05:
			var now := Time.get_ticks_msec()
			if now-last_gunshot_ms > 110:
				_play_world_sound(AUDIO_MG if soldier.mg else AUDIO_RIFLE,soldier.pos,-13.0)
				last_gunshot_ms = now
		if soldier.dead and not bool(visual.get("was_dead",false)):
			if soldier.veh:
				_spawn_vfx("explosion",soldier.pos,1.35)
				_play_world_sound(AUDIO_EXPLOSION,soldier.pos,-3.0)
			else:
				_spawn_vfx("smoke",soldier.pos,0.8)
		visual["last_hp"] = soldier.hp
		visual["last_flash"] = soldier.flash
		visual["was_dead"] = soldier.dead
		unit_nodes[unit_id] = visual
		var root: Node3D = visual.root
		var terrain_y := _height_at(soldier.pos.x,soldier.pos.y)
		root.position = Vector3(soldier.pos.x,terrain_y,soldier.pos.y)
		var facing: Vector2 = soldier.face
		if facing.length_squared() > 0.001:
			root.look_at(root.global_position+Vector3(facing.x,0.0,facing.y),Vector3.UP)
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
	camera.size = CAMERA_START_SIZE
	camera.far = 5000.0
	add_child(camera)
	_clamp_camera_target()
	_update_camera()
	camera.current = true

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var title := Label.new()
	title.text = "FRENTE ROTO  /  SECTOR CENTRAL"
	title.position = Vector2(20,14)
	title.add_theme_color_override("font_color",Color(0.86,0.90,0.79))
	title.add_theme_font_size_override("font_size",17)
	layer.add_child(title)
	var note := Label.new()
	note.text = "OPERACIÓN TÁCTICA  •  TERRENO Y UNIDADES 3D"
	note.position = Vector2(20,39)
	note.add_theme_color_override("font_color",Color(0.65,0.74,0.63))
	note.add_theme_font_size_override("font_size",11)
	layer.add_child(note)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var map_panel := PanelContainer.new()
	map_panel.position = Vector2(viewport_size.x-202.0,14.0)
	var map_style := StyleBoxFlat.new()
	map_style.bg_color = Color(0.035,0.055,0.05,0.94)
	map_style.border_color = Color(0.42,0.51,0.39,0.95)
	map_style.set_border_width_all(1)
	map_style.set_corner_radius_all(3)
	map_panel.add_theme_stylebox_override("panel",map_style)
	minimap = TacticalMinimap.new()
	minimap.battlefield = self
	minimap.custom_minimum_size = Vector2(180,116)
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	map_panel.add_child(minimap)
	layer.add_child(map_panel)
	var command_panel := PanelContainer.new()
	command_panel.position = Vector2(18,viewport_size.y-68.0)
	command_panel.custom_minimum_size = Vector2(580,58)
	command_panel.size = Vector2(580,58)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035,0.055,0.05,0.94)
	panel_style.border_color = Color(0.42,0.51,0.39,0.95)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(3)
	command_panel.add_theme_stylebox_override("panel",panel_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	command_panel.add_child(row)
	selection_label = Label.new()
	selection_label.text = "ESCUADRAS: 0  •  SELECCIONÁ UNIDADES"
	selection_label.custom_minimum_size = Vector2(150,34)
	selection_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection_label.add_theme_color_override("font_color",Color(0.82,0.87,0.77))
	selection_label.add_theme_font_size_override("font_size",11)
	row.add_child(selection_label)
	var move_button := Button.new()
	move_button.text = "MOVER"
	move_button.custom_minimum_size = Vector2(64,44)
	move_button.focus_mode = Control.FOCUS_NONE
	move_button.pressed.connect(func(): _set_command_mode("move"))
	row.add_child(move_button)
	var advance_button := Button.new()
	advance_button.text = "AVANZAR"
	advance_button.custom_minimum_size = Vector2(72,44)
	advance_button.focus_mode = Control.FOCUS_NONE
	advance_button.pressed.connect(func(): _set_command_mode("advance"))
	row.add_child(advance_button)
	pause_button = Button.new()
	pause_button.text = "PAUSAR"
	pause_button.custom_minimum_size = Vector2(64,44)
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.pressed.connect(_toggle_pause)
	row.add_child(pause_button)
	var box_button := Button.new()
	box_button.text = "CAJA"
	box_button.custom_minimum_size = Vector2(64,44)
	box_button.focus_mode = Control.FOCUS_NONE
	box_button.pressed.connect(_toggle_selection_box_mode)
	row.add_child(box_button)
	var cycle_button := Button.new()
	cycle_button.text = "CICLAR"
	cycle_button.custom_minimum_size = Vector2(68,44)
	cycle_button.focus_mode = Control.FOCUS_NONE
	cycle_button.pressed.connect(_cycle_nearby_units)
	row.add_child(cycle_button)
	layer.add_child(command_panel)
	card_hand_hud = CARD_HAND_HUD_SCRIPT.new()
	card_hand_hud.name = "CardHandHUD"
	card_hand_hud.position = Vector2(18.0, viewport_size.y - 160.0)
	card_hand_hud.size = Vector2(580.0, 88.0)
	card_hand_hud.configure(deck_controller)
	layer.add_child(card_hand_hud)
	selection_overlay = SelectionOverlay.new()
	selection_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	selection_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selection_overlay.z_index = 100
	layer.add_child(selection_overlay)
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = event.position
			if touch_points.size() == 1:
				drag_active = true
				touch_moved = false
				touch_origin = event.position
				last_pointer = event.position
				if selection_box_mode:
					selection_dragging = true
					selection_start_screen = event.position
					selection_current_screen = event.position
					_update_selection_overlay()
			elif touch_points.size() == 2:
				selection_dragging = false
				_update_selection_overlay()
				var points: Array = touch_points.values()
				var first: Vector2 = points[0]
				var second: Vector2 = points[1]
				pinch_last_distance = first.distance_to(second)
				pinch_last_midpoint = (first+second)*0.5
				touch_moved = true
		else:
			if touch_points.has(event.index):
				touch_points.erase(event.index)
			if touch_points.is_empty():
				if selection_dragging:
					var rect := Rect2(selection_start_screen,selection_current_screen-selection_start_screen).abs()
					if touch_moved and rect.size.length() > 10.0:
						unit_selection.select_in_screen_rect(rect)
					else:
						if unit_selection.select_at_screen(event.position):
							_sync_units()
							_update_hud()
					selection_dragging = false
					selection_box_mode = false
					_update_selection_overlay()
					_sync_units()
					_update_hud()
				elif drag_active and not touch_moved:
					_handle_tap(event.position)
				drag_active = false
				touch_moved = false
				pinch_last_distance = 0.0
			elif touch_points.size() == 1:
				var remaining: Vector2 = touch_points.values()[0]
				last_pointer = remaining
				touch_origin = remaining
				drag_active = true
				touch_moved = true
		elif event is InputEventScreenDrag and touch_points.has(event.index):
		if card_deployer != null:
			card_deployer.update_preview(event.position)
		var previous: Vector2 = touch_points[event.index]
		touch_points[event.index] = event.position
		if touch_points.size() >= 2:
			var points: Array = touch_points.values()
			var first: Vector2 = points[0]
			var second: Vector2 = points[1]
			var distance := first.distance_to(second)
			var midpoint := (first+second)*0.5
			var pan := midpoint-pinch_last_midpoint
			if pinch_last_distance > 1.0 and distance > 1.0:
				camera.size = clampf(camera.size*pinch_last_distance/distance,CAMERA_MIN_SIZE,CAMERA_MAX_SIZE)
			_pan_camera_by_screen(pan)
			pinch_last_distance = distance
			pinch_last_midpoint = midpoint
			touch_moved = true
			_update_camera()
		else:
			if selection_dragging:
				selection_current_screen = event.position
				if event.position.distance_to(touch_origin) > 10.0:
					touch_moved = true
				_update_selection_overlay()
			else:
				var delta: Vector2 = event.position-previous
				if event.position.distance_to(touch_origin) > 10.0:
					touch_moved = true
				if touch_moved:
					_pan_camera_by_screen(delta)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.size = maxf(CAMERA_MIN_SIZE,camera.size*0.88)
			_clamp_camera_target()
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.size = minf(CAMERA_MAX_SIZE,camera.size*1.12)
			_clamp_camera_target()
			_update_camera()

func _handle_tap(screen_position: Vector2) -> void:
	if simulation == null:
		return
	if card_deployer != null and card_deployer.has_selected_card():
		card_deployer.try_deploy(screen_position)
		return
	if unit_selection != null and unit_selection.select_at_screen(screen_position):
		_sync_units()
		_update_hud()
		return
	if simulation.selected.is_empty():
		return
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	if absf(direction.y) < 0.0001:
		return
	var distance_to_ground := -origin.y/direction.y
	if distance_to_ground < 0.0:
		return
	var point := origin+direction*distance_to_ground
	var destination := Vector2(clampf(point.x,0.0,MAP_SIZE.x),clampf(point.z,0.0,MAP_SIZE.y))
	var use_cover := command_mode == "move"
	for squad_id in simulation.selected.keys():
		simulation.order(0,int(squad_id),destination,use_cover)

func _clamp_camera_target() -> void:
	if camera == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y,1.0)
	var pitch := deg_to_rad(CAMERA_PITCH_DEG)
	var half_width := camera.size * aspect * 0.5
	var half_depth := camera.size / (2.0 * sin(pitch))
	if half_width * 2.0 >= MAP_SIZE.x:
		camera_target.x = MAP_SIZE.x * 0.5
	else:
		camera_target.x = clampf(camera_target.x,half_width,MAP_SIZE.x-half_width)
	if half_depth * 2.0 >= MAP_SIZE.y:
		camera_target.z = MAP_SIZE.y * 0.5
	else:
		camera_target.z = clampf(camera_target.z,half_depth,MAP_SIZE.y-half_depth)

func _pan_camera_by_screen(delta_screen: Vector2) -> void:
	if camera == null:
		return
	var viewport_height := maxf(get_viewport().get_visible_rect().size.y,1.0)
	var pitch := deg_to_rad(CAMERA_PITCH_DEG)
	var world_units_per_pixel := camera.size / viewport_height
	camera_target.x -= delta_screen.x * world_units_per_pixel
	camera_target.z -= delta_screen.y * world_units_per_pixel / sin(pitch)
	_clamp_camera_target()
	_update_camera()

func _camera_ground_corners() -> Array:
	var result: Array = []
	if camera == null:
		return result
	var viewport_size := get_viewport().get_visible_rect().size
	var corners := [Vector2.ZERO,Vector2(viewport_size.x,0.0),viewport_size,Vector2(0.0,viewport_size.y)]
	for screen_point in corners:
		var origin := camera.project_ray_origin(screen_point)
		var direction := camera.project_ray_normal(screen_point)
		if absf(direction.y) < 0.0001:
			return []
		var distance := -origin.y / direction.y
		if distance < 0.0:
			return []
		var hit := origin + direction * distance
		result.append(Vector2(clampf(hit.x,0.0,MAP_SIZE.x),clampf(hit.z,0.0,MAP_SIZE.y)))
	return result

func _center_camera_on_map_point(point: Vector2) -> void:
	camera_target.x = point.x
	camera_target.z = point.y
	_clamp_camera_target()
	_update_camera()

func _update_camera() -> void:
	if camera == null:
		return
	var pitch := deg_to_rad(CAMERA_PITCH_DEG)
	camera.position = camera_target + Vector3(0.0,sin(pitch)*CAMERA_DISTANCE,cos(pitch)*CAMERA_DISTANCE)
	camera.look_at(camera_target,Vector3.UP)

func _build_map_boundary() -> void:
	var inset := 18.0
	var boundary := PackedVector3Array([
		Vector3(inset,0.0,inset),
		Vector3(MAP_SIZE.x-inset,0.0,inset),
		Vector3(MAP_SIZE.x-inset,0.0,MAP_SIZE.y-inset),
		Vector3(inset,0.0,MAP_SIZE.y-inset),
		Vector3(inset,0.0,inset)
	])
	_ribbon(boundary,5.0,Color(0.30,0.37,0.27,0.9),1.0)

func _process(delta: float) -> void:
	visual_sync_accumulator += delta
	if visual_sync_accumulator >= VISUAL_SYNC_INTERVAL:
		visual_sync_accumulator = fmod(visual_sync_accumulator, VISUAL_SYNC_INTERVAL)
		_sync_units()

	hud_refresh_accumulator += delta
	if hud_refresh_accumulator >= HUD_REFRESH_INTERVAL:
		hud_refresh_accumulator = 0.0
		if minimap != null:
			minimap.queue_redraw()
		_update_hud()
