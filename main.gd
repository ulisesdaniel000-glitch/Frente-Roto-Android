extends Node2D
const W=Vector2(2400,1500)
const TILT=0.65
const POINT=Vector2(1200,750)
const BAR=150.0
const Art=preload("res://art.gd")
const COL=[Color(0.25,0.55,1),Color(0.95,0.3,0.25)]

class Soldier:
	var team=0; var squad=0; var mg=false
	var pos=Vector2.ZERO; var dest=Vector2.ZERO
	var hp=100.0; var morale=100.0; var xp=0.0; var supp=0.0
	var ammo=30; var reload=0.0; var cd=0.0; var bleed=0.0
	var down=false; var dead=false; var target=null
	var at=false; var veh=false; var seen=false; var hold=false
	var face=Vector2.RIGHT; var walk=0.0; var flash=0.0; var fall=0.0
	var path=PackedVector2Array(); var path_to=Vector2.INF
	var patrol=[]; var leader=null
	func active(): return not dead and not down

var soldiers=[]; var covers=[]; var shots=[]
var selected={}; var attack_mode=false
var score=[0.0,0.0]; var winner=-1
var paused=false; var speed=1.0
var think=0.0; var ai_t=0.0
var cam=Vector2(600,750); var zoom=0.8
var touches={}; var dragged=false
var info: Label
var houses=[]; var booms=[]; var grid: AStarGrid2D
var res=[0.0,0.0]; var next_sq=[0,0]; var mode="Mover"; var buttons={}
var box=Rect2(); var start=Vector2.ZERO; var frame=0

func _ready():
	setup(); build_ui()

func setup(seed_value=7):
	seed(seed_value)
	soldiers.clear(); covers.clear(); shots.clear(); selected.clear(); houses.clear(); booms.clear()
	score=[0.0,0.0]; winner=-1; ai_t=0.0; res=[100.0,100.0]; next_sq=[0,0]
	grid=AStarGrid2D.new()
	grid.region=Rect2i(0,0,60,38); grid.cell_size=Vector2(40,40); grid.offset=Vector2(20,20)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for p in [Vector2(620,330),Vector2(880,520),Vector2(760,1080),Vector2(1030,260),Vector2(980,1220)]:
		for q in [p,W-p]:
			var h={"rect":Rect2(q-Vector2(60,40),Vector2(120,80)),"hp":300.0}
			houses.append(h); set_solid(h.rect,true)
			for d in [Vector2(-72,0),Vector2(72,0),Vector2(0,-52),Vector2(0,52)]:
				covers.append({"pos":q+d,"kind":1,"hp":1500.0,"house":h})
	for i in 60:
		var p=Vector2(randf_range(300,1180),randf_range(80,1420))
		var k=[0,0,1,2][randi()%4]
		for q in [p,W-p]:
			if not houses.any(func(h): return h.rect.grow(30).has_point(q)):
				covers.append({"pos":q,"kind":k,"hp":[200.0,400.0,900.0][k]})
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

func buy(team,type):
	var cost=350 if type==3 else 150
	if res[team]<cost or alive(team)>=45: return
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
	booms.append([p,0.6])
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
	o.hp-=dmg; o.morale-=12
	if o.hp>0: return
	o.hp=0.0; o.down=true; o.bleed=0.6 if o.veh else 20.0
	if o.veh: booms.append([o.pos,0.9])
	for a in soldiers:
		if a.team==o.team and a.pos.distance_to(o.pos)<150: a.morale-=15

func _process(delta):
	if not paused and winner<0:
		step(min(delta,0.05)*speed)
	if info:
		info.text="AZUL %d  ROJO %d  |  Unidades %d/%d  |  Recursos %d%s" % [score[0],score[1],alive(0),alive(1),res[0],"" if winner<0 else ("   ¡VICTORIA!" if winner==0 else "   DERROTA")]
	for n in buttons:
		buttons[n].modulate=Color.YELLOW if n==mode else Color.WHITE
	queue_redraw()

func alive(t):
	return soldiers.filter(func(s): return s.team==t and s.active()).size()

func step(dt):
	ai_t-=dt; frame+=1
	if ai_t<=0:
		ai_t=4.0; commander(1)
	for list in [[shots,2],[booms,1]]:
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
	if frame%200==0: soldiers.assign(soldiers.filter(func(s): return not s.dead or s.fall<40))
	var n=[0,0]
	for s in soldiers:
		if s.active() and s.pos.distance_to(POINT)<150: n[s.team]+=1
	for t in 2:
		res[t]+=dt*4
		if n[t]>0 and n[1-t]==0: score[t]+=dt*0.6; res[t]+=dt*3
		if score[t]>=100 or alive(1-t)==0: winner=t

func update_soldier(s,dt,retarget):
	s.cd-=dt
	s.supp=max(0.0,s.supp-dt*25)
	s.morale=min(100.0,s.morale+dt*4)
	var rng=430.0 if s.mg or s.veh else 340.0
	if s.target!=null and (not s.target.active() or s.pos.distance_to(s.target.pos)>rng): s.target=null
	if retarget:
		var best=INF
		for o in soldiers:
			if o.team!=s.team and o.active():
				var d=s.pos.distance_to(o.pos)
				if d>=rng: continue
				o.seen=o.seen or s.team==0
				# antitanque prioriza blindados; el resto los evita
				if o.veh: d*=0.3 if s.at or s.veh else 4.0
				if d<best: best=d; s.target=o
		if s.morale<25 and not s.veh:
			s.dest=Vector2(150 if s.team==0 else 2250,s.pos.y)
		elif s.leader!=null and s.leader.active():
			if s.pos.distance_to(s.leader.pos)>90: s.dest=s.leader.pos-s.leader.face*60
		elif not s.patrol.is_empty() and s.pos.distance_to(s.dest)<12:
			s.patrol.reverse(); s.dest=s.patrol[0]
		elif not s.veh and not s.hold and s.supp>40 and s.pos.distance_to(s.dest)<8 and cover_of(s,s.target.pos if s.target else POINT)==null:
			s.dest=cover_spot(s,s.pos,180.0)
	if s.target==null and s.morale>=25 and not s.veh:
		for o in soldiers:
			if o.team==s.team and o.down and not o.dead and not o.veh and s.pos.distance_to(o.pos)<120:
				if s.pos.distance_to(o.pos)>20:
					s.dest=o.pos; move(s,55.0,dt)
				else:
					o.down=false; o.fall=0.0; o.hp=40.0; o.dest=o.pos; s.dest=s.pos; s.xp+=1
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
	var i=0
	for sq in squads:
		var p=POINT+Vector2(0,(i%4-1.5)*30)
		if weak: p=Vector2(2000 if team==1 else 400,600+i*150)
		elif i%3==1 and not seen.is_empty(): p=seen.pick_random()+Vector2(0,-160 if i%2 else 160)
		if not squads[sq]: order(team,sq,p,true,50.0)
		i+=1

func build_ui():
	var layer=CanvasLayer.new(); add_child(layer)
	info=Label.new(); info.position=Vector2(20,12)
	info.add_theme_font_size_override("font_size",24); layer.add_child(info)
	var bar=GridContainer.new(); bar.columns=7; layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top=-BAR+6; bar.offset_bottom=-6
	for n in ["Todos","Ninguno","Caja","Mover","Atacar","Patrullar","Seguir","Defender","Replegar","+Fusil","+MG","+Tanque","Pausa","Reiniciar"]:
		var b=Button.new(); b.text=n; b.focus_mode=Control.FOCUS_NONE
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y=66
		b.add_theme_font_size_override("font_size",22)
		b.pressed.connect(press.bind(n,b)); bar.add_child(b); buttons[n]=b

func press(n,b):
	match n:
		"Todos":
			for s in mine(false): selected[s.squad]=true
		"Ninguno": selected.clear()
		"Caja","Mover","Atacar","Patrullar","Seguir": mode=n
		"Defender":
			for s in mine():
				order_one(s,s.pos if s.veh else cover_spot(s,s.pos,200.0)); s.hold=true
		"Replegar":
			for sq in selected: order(0,sq,Vector2(250,350+(sq%4)*260))
		"+Fusil": buy(0,0)
		"+MG": buy(0,1)
		"+Tanque": buy(0,3)
		"Pausa":
			paused=not paused; b.text="Reanudar" if paused else "Pausa"
		"Reiniciar": setup(randi())

func mine(only_selected=true):
	return soldiers.filter(func(s): return s.team==0 and s.active() and (not only_selected or selected.has(s.squad)))

func order_one(s,d):
	s.dest=d; s.patrol=[]; s.leader=null

func clamp_cam():
	zoom=clamp(zoom,0.4,2.0); cam=cam.clamp(Vector2.ZERO,W)

func zoom_at(p,factor):
	var w=xform().affine_inverse()*p
	zoom=clamp(zoom*factor,0.4,2.0)
	cam+=w-xform().affine_inverse()*p
	clamp_cam()

func xform():
	var half=get_viewport_rect().size/2
	return Transform2D(Vector2(zoom,0),Vector2(0,zoom*TILT),half-cam*Vector2(zoom,zoom*TILT))

func minimap():
	return Rect2(get_viewport_rect().size.x-260,10,250,156)

func _unhandled_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_at(e.position,1.1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 0.9)
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.y>get_viewport_rect().size.y-BAR: return
			dragged=not touches.is_empty()
			if not dragged: start=e.position
			touches[e.index]=e.position
		elif touches.has(e.index):
			touches.erase(e.index)
			if box.has_area():
				for s in mine(false):
					if box.abs().has_point(xform()*s.pos): selected[s.squad]=true
				box=Rect2(); mode="Mover"
			elif not dragged: tap(e.position)
	elif e is InputEventScreenDrag and touches.has(e.index):
		if touches.size()==1:
			if e.position.distance_to(start)>18: dragged=true
			if dragged:
				if mode=="Caja": box=Rect2(start,e.position-start)
				else: cam-=e.relative/Vector2(zoom,zoom*TILT)
		else:
			box=Rect2()
			for k in touches:
				if k!=e.index:
					var other=touches[k]
					var before=touches[e.index].distance_to(other)
					var mid=(touches[e.index]+other)/2
					cam-=e.relative/2/Vector2(zoom,zoom*TILT)
					if before>20: zoom_at(mid,e.position.distance_to(other)/before)
					break
		clamp_cam()
		touches[e.index]=e.position

func tap(p):
	if minimap().has_point(p):
		cam=(p-minimap().position)/minimap().size*W; return
	var w=xform().affine_inverse()*p
	for s in mine(false):
		if s.pos.distance_to(w)<30/zoom:
			if mode=="Seguir" and not selected.has(s.squad):
				for f in mine(): f.leader=s; f.patrol=[]; f.hold=false
				mode="Mover"
			elif selected.has(s.squad): selected.erase(s.squad)
			else: selected[s.squad]=true
			return
	var i=0
	for sq in selected:
		var from={}
		for s in mine():
			if s.squad==sq:
				from[s]=s.pos
				if mode=="Atacar": s.morale=max(s.morale,60.0)
		order(0,sq,w+Vector2(0,i*90),mode!="Atacar")
		if mode=="Patrullar":
			for s in from: s.patrol=[s.dest,from[s]]
		i+=1

func _draw():
	Art.world(self)

