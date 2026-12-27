extends SceneTree

func _init():
	run()

func run():
	var menu = load("res://menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	assert(menu.has_method("_start_operation"))
	assert(menu.has_method("_show_controls"))
	assert(menu.get_child_count() > 0)
	print("MENU OK")
	menu.queue_free()
	await process_frame
	quit()
