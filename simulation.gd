extends Node
## Simulación táctica lógica. No contiene presentación, entrada ni dibujo 2D.
const W := Vector2(2400.0, 1500.0)
const POINT := Vector2(1200.0, 750.0)
const SPATIAL_CELL_SIZE := 300.0
const SPATIAL_COLS := 8
const SPATIAL_ROWS := 5
const MAX_EFFECTS := 64
const BattlefieldLayout = preload("res://battlefield_layout.gd")

class Soldier:
	var team=0; var squad=0; var mg=false
	var pos=Vector2.ZERO; var dest=Vector2.ZERO
	var hp=100.0; var morale=100.0; var xp=0.0; var supp=0.0
	var ammo=30; var reload=0.0; var cd=0.0; var bleed=0.0
	var down=false; var dead=false; var target=null
	var at=false; var veh=false; var seen=false; var hold=false
	var face=Vector2.RIGHT; var walk=0.0; var flash=0.0; var fall=0.0; var hit=0.0
	var path=PackedVector2Array(); var path_to=Vector2.INF
	var patrol=[]; var leader=null
	func active(): return not dead and not down

var soldiers: Array = []
var covers: Array = []
var shots: Array = []
var selected: Dictionary = {}
var attack_mode := false
var score: Array = [0.0, 0.0]
var winner := -1
var paused := false
var speed := 1.0
var ai_t := 0.0
var houses: Array = []
var booms: Array = []
var impacts: Array = []
var grid: AStarGrid2D
var spatial_grid: Array = [[], []]
var wounded_by_team: Array = [[], []]
var res: Array = [0.0, 0.0]
var next_sq: Array = [0, 0]
var frame := 0

func _ready() -> void:
	setup()

func setup(seed_value=7):
	seed(seed_value)
	init_spatial_grid()
	soldiers.clear(); covers.clear(); shots.clear(); selected.clear(); houses.clear(); booms.clear(); impacts.clear()
	score=[0.0,0.0]; winner=-1; ai_t=0.0; res=[100.0,100.0]; next_sq=[0,0]
	grid=AStarGrid2D.new()
	grid.region=Rect2i(0,0,60,38); grid.cell_size=Vector2(40,40); grid.offset=Vector2(20,20)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for q in BattlefieldLayout.house_centers():
		var h={"rect":Rect2(q-Vector2(60,40),Vector2(120,80)),"hp":300.0}
		houses.append(h); set_solid(h.rect,true)
		for d in [Vector2(-72,0),Vector2(72,0),Vector2(0,-52),Vector2(0,52)]:
			covers.append({"pos":q+d,"kind":1,"hp":1500.0,"house":h})
	for cover in BattlefieldLayout.random_cover_data():
		var kind=int(cover.kind)
		covers.append({"pos":cover.pos,"kind":kind,"hp":[200.0,400.0,900.0][kind]})
	for t in 2:
		var x=150.0 if t==0 else 2250.0
		for i in 3: spawn(t,0,Vector2(x,350+i*350))
		spawn(t,1,Vector2(x,1300)); spawn(t,3,Vector2(x,750))

func set_solid(r,v):
	for x in 60:
		for y in 38:
			if r.has_point(Vector2(x*40+20,y*40+20)): grid.set_point_solid(Vector2i(x,y),v)

func spawn(team,type,p):
	var sq=next_sq[team]; next_sq[team]+=1
	for i in (1 if type==3 else 5):
		var s=Soldier.new()
		s.team=team; s.squad=sq; s.mg=type==1; s.at=type==0 and i==4; s.veh=type==3
		s.pos=p+(Vector2.ZERO if s.veh else Vector2((i%2)*30,(i-2)*30)); s.dest=s.pos
		s.face=Vector2.RIGHT if team==0 else Vector2.LEFT
		if s.mg: s.ammo=80
		if s.veh: s.hp=600.0
		if s.at: s.ammo=1
		soldiers.append(s)
	return sq

func init_spatial_grid():
	for team in 2:
		if spatial_grid[team].size()==SPATIAL_COLS*SPATIAL_ROWS: continue
		spatial_grid[team].clear()
		for i in SPATIAL_COLS*SPATIAL_ROWS: spatial_grid[team].append([])

func rebuild_spatial_grid():
	for team in 2:
		for cell in spatial_grid[team]: cell.clear()
		wounded_by_team[team].clear()
	for s in soldiers:
		if s.dead: continue
		if s.down:
			wounded_by_team[s.team].append(s)
			continue
		var x=clampi(int(s.pos.x/SPATIAL_CELL_SIZE),0,SPATIAL_COLS-1)
		var y=clampi(int(s.pos.y/SPATIAL_CELL_SIZE),0,SPATIAL_ROWS-1)
		spatial_grid[s.team][y*SPATIAL_COLS+x].append(s)

func nearest_enemy(s,rng):
	var cx=clampi(int(s.pos.x/SPATIAL_CELL_SIZE),0,SPATIAL_COLS-1)
	var cy=clampi(int(s.pos.y/SPATIAL_CELL_SIZE),0,SPATIAL_ROWS-1)
	var reach=ceili((rng+8.0)/SPATIAL_CELL_SIZE)
	var range_squared=rng*rng
	var best=range_squared
	var closest=null
	for y in range(maxi(0,cy-reach),mini(SPATIAL_ROWS,cy+reach+1)):
		for x in range(maxi(0,cx-reach),mini(SPATIAL_COLS,cx+reach+1)):
			for o in spatial_grid[1-s.team][y*SPATIAL_COLS+x]:
				if not o.active(): continue
				var distance_squared=s.pos.distance_squared_to(o.pos)
				if distance_squared>=range_squared: continue
				o.seen=o.seen or s.team==0
				if o.veh: distance_squared*=0.09 if s.at or s.veh else 16.0
				if distance_squared<best:
					best=distance_squared
					closest=o
	return closest

func nearest_wounded(s,max_distance):
	var best=max_distance*max_distance
	var closest=null
	for o in wounded_by_team[s.team]:
		if o.veh or not o.down or o.dead: continue
		var distance_squared=s.pos.distance_squared_to(o.pos)
		if distance_squared<best:
			best=distance_squared
			closest=o
	return closest

func buy(team,type):
	var cost=350 if type==3 else 150
	var squad_size=1 if type==3 else 5
	if res[team]<cost or alive(team)+squad_size>45: return
	res[team]-=cost
	spawn(team,type,Vector2(100 if team==0 else 2300,randf_range(400,1100)))

func order(team,sq,p,use_cover=true,radius=130.0):
	var i=0
	for s in soldiers:
		if s.team==team and s.squad==sq and s.active():
			var d=p+(Vector2.ZERO if s.veh else Vector2((i%2)*40-20,(i-2)*38))
			if use_cover and not s.veh: d=cover_spot(s,d,radius)
			for h in houses:
				if h.hp>0 and h.rect.grow(10).has_point(d): d.y=h.rect.end.y+30
			s.dest=d.clamp(Vector2.ZERO,W); s.hold=false; s.patrol=[]; s.leader=null
			i+=1

func cover_spot(s,around,radius):
	# punto libre detras de una cubierta, del lado opuesto al enemigo
	var threat=s.target.pos if s.target!=null else Vector2(W.x if s.team==0 else 0.0,around.y)
	var best=around; var bd=radius
	for c in covers:
		var d=c.pos.distance_to(around)
		if d<bd:
			var spot=c.pos+(c.pos-threat).normalized()*22
			var free=true
			for o in soldiers:
				if o!=s and o.active() and o.dest.distance_to(spot)<18: free=false
			if free: best=spot; bd=d
	return best

func cover_of(s,from):
	for c in covers:
		if c.pos.distance_to(s.pos)<36 and (from-c.pos).dot(s.pos-c.pos)<0: return c
	return null

func move(s,v,dt):
	if s.path_to.distance_to(s.dest)>20:
		s.path_to=s.dest
		s.path=grid.get_point_path(Vector2i(s.pos/40).clamp(Vector2i.ZERO,Vector2i(59,37)),Vector2i(s.dest/40).clamp(Vector2i.ZERO,Vector2i(59,37)))
		if s.path.size()>0: s.path.remove_at(0)
	if s.path.size()>0 and s.pos.distance_to(s.path[0])<8: s.path.remove_at(0)
	var next=s.path[0] if s.path.size()>1 else s.dest
	s.face=s.pos.direction_to(next); s.walk+=v*dt
	s.pos=s.pos.move_toward(next,v*dt)

func explode(p,team):
	if booms.size()<MAX_EFFECTS: booms.append([p,0.6])
	for o in soldiers:
		if o.active() and o.pos.distance_to(p)<75:
			if o.team!=team:
				if o.veh: hurt(o,110.0)
				else: hurt(o,30.0 if cover_of(o,p) else 60.0)
			o.supp=100.0
			if not o.veh and not o.hold: o.dest=cover_spot(o,o.pos,160.0)
	for h in houses:
		if h.hp>0 and h.rect.grow(20).has_point(p):
			h.hp-=60
			if h.hp<=0:
				set_solid(h.rect,false)
				covers.assign(covers.filter(func(c): return c.get("house")!=h))

func hurt(o,dmg):
	o.hp-=dmg; o.morale-=12; o.hit=0.24
	if impacts.size()<MAX_EFFECTS: impacts.append([o.pos,0.22,o.team])
	if o.hp>0: return
	o.hp=0.0; o.down=true; o.bleed=0.6 if o.veh else 20.0
	if o.veh and booms.size()<MAX_EFFECTS: booms.append([o.pos,0.9])
	for a in soldiers:
		if a.team==o.team and a.pos.distance_to(o.pos)<150: a.morale-=15

func alive(t):
	var count=0
	for s in soldiers:
		if s.team==t and s.active(): count+=1
	return count

func step(dt):
	ai_t-=dt; frame+=1
	if ai_t<=0:
		ai_t=4.0; commander(1)
	rebuild_spatial_grid()
	for list in [[shots,2],[booms,1],[impacts,1]]:
		for i in range(list[0].size()-1,-1,-1):
			list[0][i][list[1]]-=dt
			if list[0][i][list[1]]<=0: list[0].remove_at(i)
	for i in soldiers.size():
		var s=soldiers[i]
		s.flash-=dt
		if s.down or s.dead:
			s.fall+=dt
			if not s.dead:
				s.bleed-=dt
				if s.bleed<=0: s.dead=true
			continue
		# IA escalonada: cada unidad piensa en un cuadro distinto
		update_soldier(s,dt,(frame+i)%6==0)
	# restos viejos fuera de memoria
	if frame%200==0: soldiers.assign(soldiers.filter(func(s): return not s.dead or s.fall<40.0))
	var n=[0,0]
	for s in soldiers:
		if s.active() and s.pos.distance_to(POINT)<150: n[s.team]+=1
	for t in 2:
		res[t]+=dt*4
		if n[t]>0 and n[1-t]==0: score[t]+=dt*0.6; res[t]+=dt*3
		if score[t]>=100 or alive(1-t)==0: winner=t

func update_soldier(s,dt,retarget):
	s.cd-=dt
	s.hit=max(0.0,s.hit-dt)
	s.supp=max(0.0,s.supp-dt*25)
	s.morale=min(100.0,s.morale+dt*4)
	var rng=430.0 if s.mg or s.veh else 340.0
	if s.target!=null and (not s.target.active() or s.pos.distance_squared_to(s.target.pos)>rng*rng): s.target=null
	if retarget:
		s.target=nearest_enemy(s,rng)
		if s.morale<25 and not s.veh:
			s.dest=Vector2(150 if s.team==0 else 2250,s.pos.y)
		elif s.leader!=null and s.leader.active():
			if s.pos.distance_to(s.leader.pos)>90: s.dest=s.leader.pos-s.leader.face*60
		elif not s.patrol.is_empty() and s.pos.distance_to(s.dest)<12:
			s.patrol.reverse(); s.dest=s.patrol[0]
		elif not s.veh and not s.hold and s.supp>40 and s.pos.distance_to(s.dest)<8 and cover_of(s,s.target.pos if s.target else POINT)==null:
			s.dest=cover_spot(s,s.pos,180.0)
	if s.target==null and s.morale>=25 and not s.veh:
		var wounded=nearest_wounded(s,120.0)
		if wounded!=null:
			if s.pos.distance_to(wounded.pos)>20:
				s.dest=wounded.pos; move(s,55.0,dt)
			else:
				wounded.down=false; wounded.fall=0.0; wounded.hp=40.0; wounded.dest=wounded.pos; s.dest=s.pos; s.xp+=1
			return
		if s.supp<=0: s.hp=min(100.0,s.hp+dt*2)
	if s.reload>0:
		s.reload-=dt
		if s.reload<=0: s.ammo=80 if s.mg else (1 if s.at else 30)
	var moving=s.pos.distance_to(s.dest)>3
	if moving:
		move(s,35.0 if s.supp>60 else (45.0 if s.veh else (50.0 if s.mg else 75.0)),dt)
	if s.target!=null and s.cd<=0 and s.reload<=0 and not (moving and (s.mg or s.at)):
		fire(s,s.target,moving)

func fire(s,o,moving):
	s.cd=(3.0 if s.veh else (0.18 if s.mg else 0.7))+randf()*0.2
	s.flash=0.1
	if not moving: s.face=s.pos.direction_to(o.pos)
	shots.append([s.pos,o.pos,0.08,s.team])
	if s.veh or (s.at and o.veh):
		if s.at: s.reload=6.0
		explode(o.pos+Vector2(randf_range(-30,30),randf_range(-30,30)),s.team)
		return
	s.ammo-=1
	if s.ammo<=0: s.reload=5.0 if s.mg else (6.0 if s.at else 2.5)
	o.supp=min(100.0,o.supp+(14 if s.mg else 8))
	if o.veh: return
	var chance=0.35+min(s.xp,10)*0.02
	if moving: chance*=0.5
	if s.supp>40: chance*=0.6
	var c=cover_of(o,s.pos)
	if c!=null:
		chance*=[0.55,0.35,0.25][c.kind]
		c.hp-=4
		if c.hp<=0: covers.erase(c)
	if randf()>chance: return
	hurt(o,14.0 if s.mg else 22.0)
	if o.down: s.xp+=1; s.target=null

func commander(team):
	# solo conoce a los enemigos que sus soldados ven (target)
	var seen=[]; var squads={}
	for s in soldiers:
		if s.team!=team or not s.active(): continue
		squads[s.squad]=squads.get(s.squad,false) or s.target!=null
		if s.target!=null: seen.append(s.target.pos)
	buy(team,3 if randf()<0.3 else (1 if randf()<0.3 else 0))
	var weak=alive(team)<6 and seen.size()>alive(team)
	var contact=POINT
	for enemy_pos in seen: contact+=enemy_pos
	if not seen.is_empty(): contact=(contact-POINT)/seen.size()
	var flank=Vector2(0,1 if team==1 else -1)
	var i=0
	for sq in squads:
		var side=1.0 if i%2==0 else -1.0
		var p=POINT+Vector2(0,(i%4-1.5)*65)+flank*side*55
		if weak: p=Vector2(2000 if team==1 else 400,600+i*150)
		elif not seen.is_empty() and i%3==1: p=contact+flank*side*210
		elif not seen.is_empty() and i%3==2: p=contact+flank*side*80
		if not squads[sq]: order(team,sq,p,true,85.0)
		i+=1

func mine(only_selected=true):
	return soldiers.filter(func(s): return s.team==0 and s.active() and (not only_selected or selected.has(s.squad)))

func order_one(s,d):
	s.dest=d; s.patrol=[]; s.leader=null

func _process(delta: float) -> void:
	if not paused and winner < 0:
		step(minf(delta, 0.05) * speed)
