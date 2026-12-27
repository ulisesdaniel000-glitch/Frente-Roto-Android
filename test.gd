extends SceneTree
func _init():
	var g=load("res://main.gd").new()
	for seed_value in range(1,9):
		g.setup(seed_value)
		var t=0.0
		var k=0
		while g.winner<0 and t<600:
			if k%80==0: g.commander(0)
			k+=1
			g.step(0.05); t+=0.05
		print("semilla ",seed_value," ganador ",g.winner," t=",int(t)," vivos ",g.alive(0),"/",g.alive(1))
	g.free(); quit()
