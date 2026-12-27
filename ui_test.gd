extends SceneTree
func _init(): run()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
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
