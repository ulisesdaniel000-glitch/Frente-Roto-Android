extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("VS-1: cargando escena...")
	var packed := load("res://battlefield_3d.tscn") as PackedScene
	assert(packed != null, "No se pudo cargar battlefield_3d.tscn")
	print("VS-1: instanciando escenario...")
	var scene := packed.instantiate()
	root.add_child(scene)
	print("VS-1: verificando componentes...")
	assert(scene.get_node_or_null("Camera3D") != null, "Falta cámara 3D")
	assert(scene.get_child_count() >= 8, "El escenario no generó sus capas")
	assert(scene.camera != null, "La referencia de cámara no fue creada")
	assert(scene.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "La cámara no es ortográfica")
	assert(scene.terrain_mesh != null and scene.terrain_mesh.mesh != null, "Falta terreno")
	print("VS-1 PASS: escena 3D, terreno, capas y cámara creados.")
	scene.queue_free()
	quit()
