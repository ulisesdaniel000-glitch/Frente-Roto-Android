extends SceneTree
func _init(): run()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var ground=load("res://assets/ground_tile.svg") as Texture2D
	var infantry=load("res://assets/infantry.svg") as Texture2D
	var tank=load("res://assets/tank.svg") as Texture2D
	var covers=load("res://assets/cover_props.svg") as Texture2D
	var house=load("res://assets/house.svg") as Texture2D
	var ruins=load("res://assets/house_ruins.svg") as Texture2D
	assert(ground.get_size()==Vector2(192,192) and ground.get_image().get_used_rect().has_area())
	assert(infantry.get_size()==Vector2(96,96) and infantry.get_image().get_used_rect().has_area())
	assert(tank.get_size()==Vector2(160,112) and tank.get_image().get_used_rect().has_area())
	assert(covers.get_size()==Vector2(384,128) and covers.get_image().get_used_rect().has_area())
	assert(house.get_size()==Vector2(180,148) and house.get_image().get_used_rect().has_area())
	assert(ruins.get_size()==Vector2(180,148) and ruins.get_image().get_used_rect().has_area())
	assert(g.buttons.size()==14)
	assert(g.card_buttons.size()==3)
	assert(g.buttons.has("+Fusil") and g.buttons.has("+MG") and g.buttons.has("+Tanque"))
	g.setup(91)
	g.res[0]=1000.0
	var initial_force=g.alive(0)
	g.press("+Fusil",g.buttons["+Fusil"])
	assert(g.deployment_type==0)
	assert(g.can_deploy_at(Vector2(500,750)))
	assert(not g.can_deploy_at(Vector2(1500,750)))
	assert(g.deploy_player(0,Vector2(500,750)))
	assert(g.alive(0)==initial_force+5)
	assert(g.res[0]==850.0)
	assert(g.deployment_type==-1)
	var viewport_size=g.get_viewport_rect().size
	if viewport_size.x>0 and viewport_size.y>0:
		assert(g.control_bar_height()<viewport_size.y*0.3)
		assert(g.minimap().end.x<=viewport_size.x)
	for n in ["Todos","Atacar","Patrullar","+Fusil","Defender","Replegar","Mover","Pausa","Pausa"]:
		g.press(n,g.buttons[n])
	g.tap(Vector2(600,300)); g.zoom_at(Vector2(400,300),1.5)
	for i in 300:
		g.step(0.05)
		if i%20==0: await process_frame
	g.explode(g.houses[0].rect.get_center(),0)
	for i in 6: g.explode(g.houses[0].rect.get_center(),0)
	await process_frame
	print("UI OK, unidades ",g.soldiers.size()," casa0 hp ",g.houses[0].hp)
	quit()
