extends SceneTree
func _init():
	var g=load("res://simulation.gd").new()
	for seed_value in range(1,9):
		g.setup(seed_value)
		var t=0.0
		var k=0
		while g.winner<0 and t<600:
			if k%80==0: g.commander(0)
			k+=1
			g.step(0.05); t+=0.05
		print("semilla ",seed_value," ganador ",g.winner," t=",int(t)," vivos ",g.alive(0),"/",g.alive(1))
	g.setup(29)
	g.soldiers.clear()
	var ally=g.Soldier.new(); ally.team=0; ally.pos=Vector2(299,120)
	var nearest=g.Soldier.new(); nearest.team=1; nearest.pos=Vector2(320,120)
	var distant=g.Soldier.new(); distant.team=1; distant.pos=Vector2(340,120)
	var wounded=g.Soldier.new(); wounded.team=0; wounded.down=true; wounded.pos=Vector2(315,120)
	g.soldiers.append_array([ally,nearest,distant,wounded])
	g.rebuild_spatial_grid()
	assert(g.nearest_enemy(ally,340.0)==nearest)
	assert(g.nearest_wounded(ally,120.0)==wounded)
	g.setup(30)
	g.res[0]=100000.0
	while g.alive(0)+5<=45: g.buy(0,0)
	assert(g.alive(0)<=45)
	var unit_limit=g.alive(0)
	g.buy(0,0)
	assert(g.alive(0)==unit_limit)
	g.setup(31)
	for i in 100: g.explode(Vector2(-10000,-10000),0)
	for i in 100: g.hurt(g.soldiers[0],0.0)
	assert(g.booms.size()==64 and g.impacts.size()==64)
	g.setup(32)
	g.soldiers.clear()
	var vehicle=g.Soldier.new(); vehicle.team=1; vehicle.veh=true; vehicle.hp=1000.0; vehicle.pos=Vector2(500,500); vehicle.face=Vector2.RIGHT
	g.soldiers.append(vehicle)
	g.hurt(vehicle,100.0,Vector2(700,500))
	assert(is_equal_approx(vehicle.hp,965.0))
	vehicle.hp=1000.0
	g.hurt(vehicle,100.0,Vector2(500,700))
	assert(is_equal_approx(vehicle.hp,935.0))
	vehicle.hp=1000.0
	g.hurt(vehicle,100.0,Vector2(300,500))
	assert(is_equal_approx(vehicle.hp,900.0))
	g.free(); quit()
