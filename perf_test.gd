extends SceneTree

const TEAM_SIZE=45
const SAMPLES=600
const STEP=1.0/60.0

func _init():
	run_test()

func run_test():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.soldiers.clear()
	game.ai_t=60.0
	for team in 2:
		for i in TEAM_SIZE:
			var soldier=game.Soldier.new()
			soldier.team=team
			soldier.squad=i
			soldier.veh=i%15==0
			soldier.mg=i%10==0
			soldier.at=i%12==0
			soldier.hp=1000000.0
			soldier.ammo=100000
			soldier.pos=Vector2(930+team*400+(i%5)*25,480+(i/5)*42)
			soldier.dest=soldier.pos
			soldier.face=Vector2.RIGHT if team==0 else Vector2.LEFT
			game.soldiers.append(soldier)
	var timings=PackedInt64Array()
	timings.resize(SAMPLES)
	for i in SAMPLES:
		var started=Time.get_ticks_usec()
		game.step(STEP)
		timings[i]=Time.get_ticks_usec()-started
	timings.sort()
	var total=0
	for sample in timings: total+=sample
	var average=float(total)/SAMPLES
	var p95=timings[int(SAMPLES*0.95)]
	var p99=timings[int(SAMPLES*0.99)]
	print("PERF units=",game.soldiers.size()," avg_us=",int(average)," p95_us=",p95," p99_us=",p99," max_us=",timings[-1])
	assert(game.soldiers.size()==TEAM_SIZE*2)
	assert(average<5000.0 and p95<12000 and p99<18000)
	game.queue_free()
	await process_frame
	quit()
