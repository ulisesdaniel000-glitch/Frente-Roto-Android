extends SceneTree

func _init() -> void:
	call_deferred("run")

func run() -> void:
	var battlefield = load("res://main.tscn").instantiate()
	root.add_child(battlefield)
	await process_frame
	assert(battlefield is Node3D)
	assert(battlefield.camera is Camera3D and battlefield.camera.current)
	assert(battlefield.terrain_mesh != null and battlefield.terrain_mesh.mesh != null)
	assert(battlefield.get_node_or_null("BattlefieldAssets") != null)
	assert(battlefield.simulation != null)
	assert(battlefield.simulation.soldiers.size() >= 30)
	assert(battlefield.unit_nodes.size() == battlefield.simulation.soldiers.size())
	assert(battlefield.minimap != null)
	assert(battlefield.selection_label != null)
	assert(battlefield.simulation.get_child_count() == 0)

	var first_unit = null
	for soldier in battlefield.simulation.soldiers:
		if soldier.team == 0 and soldier.active():
			first_unit = soldier
			break
	assert(first_unit != null)
	var unit_world := Vector3(first_unit.pos.x, battlefield._height_at(first_unit.pos.x, first_unit.pos.y) + 2.0, first_unit.pos.y)
	battlefield._handle_tap(battlefield.camera.unproject_position(unit_world))
	assert(battlefield.simulation.selected.has(first_unit.squad))
	battlefield._set_command_mode("advance")
	assert(battlefield.command_mode == "advance")
	var paused_before: bool = battlefield.simulation.paused
	battlefield._toggle_pause()
	assert(battlefield.simulation.paused != paused_before)
	battlefield.queue_free()
	await process_frame
	print("3D HUD AND INPUT PASS")
	quit()
