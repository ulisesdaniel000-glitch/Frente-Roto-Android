extends Node3D
class_name CardDeployer3D
## Despliegue táctil sobre el plano del mapa, respetando la zona azul de v0.5.

const MAP_SIZE := Vector2(2400.0, 1500.0)
const ZONE_X_MIN := 55.0
const ZONE_X_MAX := MAP_SIZE.x * 0.42
const ZONE_MARGIN_Z := 65.0

var battlefield: Node3D
var camera: Camera3D
var simulation: Node
var deck: DeckController
var preview: MeshInstance3D

func configure(p_battlefield: Node3D, p_camera: Camera3D, p_simulation: Node, p_deck: DeckController) -> void:
	battlefield = p_battlefield
	camera = p_camera
	simulation = p_simulation
	deck = p_deck
	_create_preview()

func _create_preview() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 15.0
	torus.outer_radius = 19.0
	torus.ring_segments = 24
	torus.radial_segments = 6
	preview = MeshInstance3D.new()
	preview.mesh = torus
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.22, 0.72, 1.0, 0.78)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	preview.material_override = material
	preview.visible = false
	add_child(preview)

func has_selected_card() -> bool:
	return deck != null and deck.get_selected_card() != null

func _map_point(screen_position: Vector2) -> Variant:
	if camera == null:
		return null
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var plane := Plane(Vector3.UP, 0.0)
	var distance := plane.intersects_ray(origin, direction)
	if distance == null:
		return null
	return origin + direction * float(distance)

func can_deploy_at(point: Vector2) -> bool:
	if point.x < ZONE_X_MIN or point.x > ZONE_X_MAX:
		return false
	if point.y < ZONE_MARGIN_Z or point.y > MAP_SIZE.y - ZONE_MARGIN_Z:
		return false
	if simulation == null:
		return false
	for house in simulation.houses:
		if float(house.hp) > 0.0 and house.rect.grow(28.0).has_point(point):
			return false
	return true

func update_preview(screen_position: Vector2) -> void:
	if not has_selected_card():
		preview.visible = false
		return
	var point: Variant = _map_point(screen_position)
	if point == null:
		preview.visible = false
		return
	var map_point := Vector2(point.x, point.z)
	preview.visible = can_deploy_at(map_point)
	if preview.visible:
		preview.position = Vector3(point.x, 1.8, point.z)

func try_deploy(screen_position: Vector2) -> bool:
	if not has_selected_card():
		return false
	var point: Variant = _map_point(screen_position)
	if point == null:
		deck.notify_message("NO SE PUDO PROYECTAR EL TOQUE SOBRE EL TERRENO")
		return true
	var map_point := Vector2(point.x, point.z)
	if not can_deploy_at(map_point):
		deck.notify_message("ZONA NO DISPONIBLE: DESPLEGÁ EN TU SECTOR AZUL")
		return true
	var card := deck.get_selected_card()
	if not deck.can_field_card(card):
		deck.notify_message("SUMINISTROS INSUFICIENTES O LÍMITE DE FUERZAS")
		return true
	if not deck.consume_selected():
		return true
	var squad_id: int = simulation.spawn(0, card.unit_type, map_point)
	simulation.selected.clear()
	simulation.selected[squad_id] = true
	preview.visible = false
	deck.notify_message("UNIDAD DESPLEGADA • ESCUADRA %02d" % (squad_id + 1))
	if battlefield != null:
		battlefield.call("_sync_units")
		battlefield.call("_update_hud")
	return true

func cancel_selection() -> void:
	if deck != null:
		deck.select_card(-1)
	preview.visible = false
