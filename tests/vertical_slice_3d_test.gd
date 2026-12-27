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
	if scene.get_script() == null:
		push_error("battlefield_3d.gd no se pudo cargar en la escena.")
		quit(1)
		return
	scene.set("lightweight_test_mode", true)
	root.add_child(scene)
	print("VS-1: verificando componentes...")
	if scene.camera == null:
		push_error("El script no asignó la referencia de cámara 3D")
		scene.queue_free()
		quit(1)
		return
	if not scene.camera.is_inside_tree():
		push_error("La cámara existe pero no está dentro del árbol de escena")
		scene.queue_free()
		quit(1)
		return
	if scene.get_node_or_null("Camera3D") != scene.camera:
		push_error("La cámara no tiene el nombre esperado Camera3D")
		scene.queue_free()
		quit(1)
		return
	if scene.get_node_or_null("BattlefieldAssets") == null:
		push_error("Falta la capa de recursos del campo de batalla")
		scene.queue_free()
		quit(1)
		return
	if scene.camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		push_error("La cámara no está en modo ortográfico")
		scene.queue_free()
		quit(1)
		return
	if scene.terrain_mesh == null or scene.terrain_mesh.mesh == null:
		push_error("Falta la malla del terreno")
		scene.queue_free()
		quit(1)
		return
	if scene.simulation == null:
		push_error("No se conectó la simulación RTS existente")
		scene.queue_free()
		quit(1)
		return
	if scene.simulation.soldiers.size() < 30:
		push_error("La simulación no generó las escuadras iniciales")
		scene.queue_free()
		quit(1)
		return
	if scene.unit_nodes.size() != scene.simulation.soldiers.size():
		push_error("No todas las unidades lógicas tienen representación 3D")
		scene.queue_free()
		quit(1)
		return
	if scene.simulation.get_child_count() != 0:
		push_error("La simulación 2D creó UI dentro del puente visual")
		scene.queue_free()
		quit(1)
		return
	print("VS-2 PASS: simulación RTS conectada y unidades representadas en 3D.")
	scene.queue_free()
	quit()

# The full asset set is imported separately; this scene test uses the lightweight smoke-test mode.

# CI timeout uses TERM followed by KILL if the headless renderer stalls.

# CI uses asset import validation separately from the lightweight scene smoke test.

# Explicitly set the smoke-test flag through Object.set for dynamic script typing.

# Guard against missing root script before touching dynamic scene properties.
