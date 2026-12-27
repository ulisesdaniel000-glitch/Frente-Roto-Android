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
	assert(battlefield.unit_selection != null)
	assert(battlefield.selection_overlay != null)
	assert(battlefield.selection_label != null)
	assert(battlefield.simulation.get_child_count() == 0)

	var first_unit = null
	var second_squad_unit = null
	for soldier in battlefield.simulation.soldiers:
		if soldier.team != 0 or not soldier.active():
			continue
		if first_unit == null:
			first_unit = soldier
		elif soldier.squad != first_unit.squad:
			second_squad_unit = soldier
			break
	assert(first_unit != null and second_squad_unit != null)
	var first_screen: Vector2 = battlefield.camera.unproject_position(Vector3(first_unit.pos.x,battlefield._height_at(first_unit.pos.x,first_unit.pos.y)+2.0,first_unit.pos.y))
	var second_screen: Vector2 = battlefield.camera.unproject_position(Vector3(second_squad_unit.pos.x,battlefield._height_at(second_squad_unit.pos.x,second_squad_unit.pos.y)+2.0,second_squad_unit.pos.y))
	var selection_rect := Rect2(first_screen,second_screen-first_screen).abs().grow(12.0)
	battlefield.unit_selection.select_in_screen_rect(selection_rect)
	assert(battlefield.simulation.selected.has(first_unit.squad))
	assert(battlefield.simulation.selected.has(second_squad_unit.squad))
	assert(battlefield.simulation.selected.size() >= 2)
	assert(battlefield.unit_selection.cycle_nearby(2400.0))
	assert(battlefield.simulation.selected.size() == 1)
	battlefield._toggle_selection_box_mode()
	assert(battlefield.selection_box_mode)
	battlefield._toggle_selection_box_mode()
	assert(not battlefield.selection_box_mode)
	battlefield._set_command_mode("advance")
	assert(battlefield.command_mode == "advance")
	var paused_before: bool = battlefield.simulation.paused
	battlefield._toggle_pause()
	assert(battlefield.simulation.paused != paused_before)
	battlefield.queue_free()
	await process_frame
	print("3D HUD AND INPUT PASS")
	quit()
