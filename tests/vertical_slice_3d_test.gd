extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("VS-1: cargando escena...")
	var packed := load("res://battlefield_3d.tscn") as PackedScene
	if packed == null:
		push_error("No se pudo cargar battlefield_3d.tscn")
		quit(1)
		return
	print("VS-1: instanciando escenario...")
	var scene := packed.instantiate()
	root.add_child(scene)
	print("VS-1: verificando componentes...")
	if scene.get_node_or_null("Camera3D") == null:
		push_error("Falta cámara 3D; revisar el script de la escena")
		scene.queue_free()
		quit(1)
		return
	if scene.get_child_count() < 8:
		push_error("El escenario no generó todas sus capas")
		scene.queue_free()
		quit(1)
		return
	if scene.camera == null or scene.camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		push_error("La cámara no fue creada correctamente en modo ortográfico")
		scene.queue_free()
		quit(1)
		return
	if scene.terrain_mesh == null or scene.terrain_mesh.mesh == null:
		push_error("Falta la malla del terreno")
		scene.queue_free()
		quit(1)
		return
	print("VS-1 PASS: escena 3D, terreno, capas y cámara creados.")
	scene.queue_free()
	quit()
