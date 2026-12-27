extends SceneTree

const BattlefieldLayout = preload("res://battlefield_layout.gd")

func _init() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run() -> void:
	print("VS-1: cargando escena 3D completa...")
	var packed := load("res://battlefield_3d.tscn") as PackedScene
	if packed == null:
		_fail("No se pudo cargar battlefield_3d.tscn")
		return
	var scene := packed.instantiate()
	if scene == null:
		_fail("No se pudo instanciar el escenario 3D")
		return
	root.add_child(scene)
	await process_frame
	if scene.lightweight_test_mode:
		_fail("La prueba no debe usar lightweight_test_mode")
		scene.queue_free()
		return
	if scene.camera == null or not scene.camera.is_inside_tree():
		_fail("La cámara 3D no está activa en la escena completa")
		scene.queue_free()
		return
	if scene.terrain_mesh == null or scene.terrain_mesh.mesh == null:
		_fail("Falta la malla del terreno")
		scene.queue_free()
		return
	var faces: PackedVector3Array = scene.terrain_mesh.mesh.get_faces()
	if faces.size() < 3 or faces.size()%3 != 0:
		_fail("La malla del terreno no contiene triángulos válidos")
		scene.queue_free()
		return
	for i in range(0,faces.size(),3):
		var normal := (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i])
		if normal.y <= 0.0:
			_fail("Se detectó un triángulo del terreno con normal no orientada hacia arriba")
			scene.queue_free()
			return
	var assets := scene.get_node_or_null("BattlefieldAssets")
	if assets == null:
		_fail("Falta BattlefieldAssets")
		scene.queue_free()
		return
	var trunks := assets.get_node_or_null("TreeTrunks") as MultiMeshInstance3D
	if trunks == null or trunks.multimesh == null or trunks.multimesh.instance_count != 180:
		_fail("La vegetación procedural no generó los 180 troncos esperados")
		scene.queue_free()
		return
	if assets.get_node_or_null("ConiferCanopies") == null or assets.get_node_or_null("BroadleafCanopies") == null:
		_fail("Faltan las copas de coníferas o árboles de hoja ancha")
		scene.queue_free()
		return
	if scene.simulation == null or scene.simulation.soldiers.size() < 30:
		_fail("La simulación RTS no generó sus unidades iniciales")
		scene.queue_free()
		return
	var expected_centers := BattlefieldLayout.house_centers()
	if scene.simulation.houses.size() != expected_centers.size():
		_fail("La cantidad de casas de la simulación no coincide con el layout compartido")
		scene.queue_free()
		return
	for i in range(expected_centers.size()):
		if scene.simulation.houses[i].rect.get_center().distance_to(expected_centers[i]) > 0.01:
			_fail("Una casa lógica no coincide con la posición compartida del escenario")
			scene.queue_free()
			return
	var visible_cover_count := 0
	for kind in range(3):
		var cover_node := assets.get_node_or_null("CoverProps_%d" % kind) as MultiMeshInstance3D
		if cover_node != null and cover_node.multimesh != null:
			visible_cover_count += cover_node.multimesh.instance_count
	if visible_cover_count != scene.simulation.covers.size():
		_fail("Las coberturas 3D visibles no coinciden con las coberturas de la simulación")
		scene.queue_free()
		return
	if scene.unit_nodes.size() != scene.simulation.soldiers.size():
		_fail("No todas las unidades lógicas tienen representación 3D")
		scene.queue_free()
		return
	if scene.simulation.get_child_count() != 0:
		_fail("La simulación creó una interfaz 2D dentro del puente visual")
		scene.queue_free()
		return
	print("VS-3D FULL PASS: terreno, normales, assets, vegetación, casas, coberturas y unidades.")
	scene.queue_free()
	await process_frame
	quit()

# Esta prueba inicia el escenario completo; no activa el modo liviano de diagnóstico.
# También comprueba la orientación geométrica de cada triángulo del terreno.
