extends SceneTree

func _init():
	run()

func run():
	var menu = load("res://menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	assert(menu.GAME_SCENE == "res://battlefield_3d.tscn")
	assert(menu.has_method("_show_main"))
	assert(menu.has_method("_show_campaign"))
	assert(menu.has_method("_show_briefing"))
	assert(menu.has_method("_show_settings"))
	assert(menu.has_method("_show_credits"))
	assert(menu.has_method("_save_settings"))
	assert(menu.get_child_count() > 0)
	menu._show_campaign()
	await process_frame
	assert(menu.page_title.text == "SELECCIÓN DE CAMPAÑA")
	menu._show_briefing()
	await process_frame
	assert(menu.page_title.text == "ORDEN DE OPERACIONES  /  01")
	menu._show_settings()
	await process_frame
	assert(menu.page_title.text == "AJUSTES")
	menu.settings.master_volume = 0.65
	menu._save_settings()
	menu._show_credits()
	await process_frame
	assert(menu.page_title.text == "CRÉDITOS")
	menu._show_main()
	await process_frame
	assert(menu.page_title.text == "LA LÍNEA NO DEBE CAER.")
	print("MENU FLOW OK")
	menu.queue_free()
	await process_frame
	quit()
