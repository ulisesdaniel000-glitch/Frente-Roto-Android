extends Node2D
const W=Vector2(2400,1500)
const TILT=0.65
const POINT=Vector2(1200,750)
const BAR=100.0
const COL=[Color(0.25,0.55,1),Color(0.95,0.3,0.25)]

class Soldier:
	var team=0; var squad=0; var mg=false
	var pos=Vector2.ZERO; var dest=Vector2.ZERO
	var hp=100.0; var morale=100.0; var xp=0.0; var supp=0.0
	var ammo=30; var reload=0.0; var cd=0.0; var bleed=0.0
	var down=false; var dead=false; var target=null
	func active(): return not dead and not down

var soldiers=[]; var covers=[]; var shots=[]
var selected={}; var attack_mode=false
var score=[0.0,0.0]; var winner=-1
var paused=false; var speed=1.0
var think=0.0; var ai_t=0.0
var cam=Vector2(600,750); var zoom=0.8
var touches={}; var dragged=false
var info: Label

func _ready():
	setup(); build_ui()

func setup(seed_value=7):
	seed(seed_value)
	soldiers.clear(); covers.clear(); shots.clear(); selected.clear()
	score=[0.0,0.0]; winner=-1; ai_t=0.0
	# cubiertas simetricas: arboles (0), muros (1), trincheras (2)
	for i in 70:
		var p=Vector2(randf_range(300,1180),randf_range(80,1420))
		var k=randi()%3
		for q in [p,W-p]:
			covers.append({"pos":q,"kind":k,"hp":[200.0,400.0,900.0][k]})
	for t in 2:
		for sq in 4:
			for i in 5:
				var s=Soldier.new()
				s.team=t; s.squad=sq; s.mg=sq==3
				s.pos=Vector2(150 if t==0 else 2250, 300+sq*300+(i-2)*35)
				s.dest=s.pos
				if s.mg: s.ammo=80
				soldiers.append(s)

func order(team,sq,p,use_cover=true,radius=130.0):
	var i=0
	for s in soldiers:
		if s.team==team and s.squad==sq and s.active():
			var d=p+Vector2((i%2)*40-20,(i-2)*38)
			if use_cover: d=cover_spot(s,d,radius)
			s.dest=d.clamp(Vector2.ZERO,W)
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

func _process(delta):
	if not paused and winner<0:
		step(min(delta,0.05)*speed)
	if info:
		info.text="AZUL %d   ROJO %d   |   Vivos %d / %d%s" % [score[0],score[1],alive(0),alive(1),"" if winner<0 else ("¡VICTORIA!" if winner==0 else "DERROTA")]
	queue_redraw()

func alive(t):
	return soldiers.filter(func(s): return s.team==t and s.active()).size()

func step(dt):
	think-=dt; ai_t-=dt
	var retarget=think<=0
	if retarget: think=0.3
	if ai_t<=0:
		ai_t=4.0; commander(1)
	for i in range(shots.size()-1,-1,-1):
		shots[i][2]-=dt
		if shots[i][2]<=0: shots.remove_at(i)
	for s in soldiers:
		if s.dead: continue
		if s.down:
			s.bleed-=dt
			if s.bleed<=0: s.dead=true
			continue
		update_soldier(s,dt,retarget)
	var n=[0,0]
	for s in soldiers:
		if s.active() and s.pos.distance_to(POINT)<150: n[s.team]+=1
	for t in 2:
		if n[t]>0 and n[1-t]==0: score[t]+=dt*1.5
		if score[t]>=100 or alive(1-t)==0: winner=t

func update_soldier(s,dt,retarget):
	s.cd-=dt
	s.supp=max(0.0,s.supp-dt*25)
	s.morale=min(100.0,s.morale+dt*4)
	var rng=430.0 if s.mg else 340.0
	if s.target!=null and (not s.target.active() or s.pos.distance_to(s.target.pos)>rng): s.target=null
	if retarget:
		var bd=rng
		for o in soldiers:
			if o.team!=s.team and o.active() and s.pos.distance_to(o.pos)<bd:
				bd=s.pos.distance_to(o.pos); s.target=o
		if s.morale<25:
			s.dest=Vector2(150 if s.team==0 else 2250,s.pos.y)
		elif s.supp>40 and s.pos.distance_to(s.dest)<8 and cover_of(s,s.target.pos if s.target else POINT)==null:
			s.dest=cover_spot(s,s.pos,180.0)
	# rescatar companeros caidos cercanos
	if s.target==null and s.morale>=25:
		for o in soldiers:
			if o.team==s.team and o.down and not o.dead and s.pos.distance_to(o.pos)<120:
				if s.pos.distance_to(o.pos)>20:
					s.pos=s.pos.move_toward(o.pos,55*dt)
				else:
					o.down=false; o.hp=40.0; o.dest=o.pos; s.xp+=1
				return
		if s.supp<=0: s.hp=min(100.0,s.hp+dt*2)
	if s.reload>0:
		s.reload-=dt
		if s.reload<=0: s.ammo=80 if s.mg else 30
	var moving=s.pos.distance_to(s.dest)>3
	if moving:
		var v=35.0 if s.supp>60 else (50.0 if s.mg else 75.0)
		s.pos=s.pos.move_toward(s.dest,v*dt)
	if s.target!=null and s.cd<=0 and s.reload<=0 and not (s.mg and moving):
		fire(s,s.target,moving)

func fire(s,o,moving):
	s.cd=(0.18 if s.mg else 0.7)+randf()*0.2
	s.ammo-=1
	if s.ammo<=0: s.reload=5.0 if s.mg else 2.5
	shots.append([s.pos,o.pos,0.08,s.team])
	o.supp=min(100.0,o.supp+(14 if s.mg else 8))
	var chance=0.35+min(s.xp,10)*0.02
	if moving: chance*=0.5
	if s.supp>40: chance*=0.6
	var c=cover_of(o,s.pos)
	if c!=null:
		chance*=[0.55,0.35,0.25][c.kind]
		c.hp-=4
		if c.hp<=0: covers.erase(c)
	if randf()>chance: return
	o.hp-=14 if s.mg else 22
	o.morale-=12
	if o.hp<=0:
		o.down=true; o.bleed=20.0; o.hp=0.0; s.xp+=1; s.target=null
		for a in soldiers:
			if a.team==o.team and a.pos.distance_to(o.pos)<150: a.morale-=15

func commander(team):
	# solo conoce a los enemigos que sus soldados ven (target)
	var seen=[]
	for s in soldiers:
		if s.team==team and s.active() and s.target!=null: seen.append(s.target.pos)
	var home=Vector2(2000 if team==1 else 400,750)
	var weak=alive(team)<6 and seen.size()>alive(team)
	for sq in 4:
		var p=POINT+Vector2(0,(sq-1.5)*30)
		if weak: p=home+Vector2(0,(sq-1.5)*150)
		elif sq==0 and not seen.is_empty(): p=seen.pick_random()+Vector2(0,-160)
		elif sq==3: p.x+=90 if team==1 else -90
		var busy=soldiers.any(func(s): return s.team==team and s.squad==sq and s.target!=null)
		if not busy: order(team,sq,p,true,50.0)

func build_ui():
	var layer=CanvasLayer.new(); add_child(layer)
	info=Label.new(); info.position=Vector2(20,12)
	info.add_theme_font_size_override("font_size",26); layer.add_child(info)
	var bar=HBoxContainer.new(); layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top=-BAR+10; bar.offset_bottom=-10
	var names=["Todos","Mover","Defender","Replegar","Pausa","x1","Reiniciar"]
	for n in names:
		var b=Button.new(); b.text=n; b.focus_mode=Control.FOCUS_NONE
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",24)
		b.pressed.connect(press.bind(n,b)); bar.add_child(b)

func press(n,b):
	match b.text:
		"Todos": for i in 4: selected[i]=true
		"Mover": attack_mode=true; b.text="Atacar"
		"Atacar": attack_mode=false; b.text="Mover"
		"Defender":
			for s in soldiers:
				if s.team==0 and s.active() and selected.has(s.squad): s.dest=cover_spot(s,s.pos,200.0)
		"Replegar":
			for sq in selected: order(0,sq,Vector2(250,350+sq*260))
		"Pausa": paused=true; b.text="Seguir"
		"Seguir": paused=false; b.text="Pausa"
		"x1": speed=2.0; b.text="x2"
		"x2": speed=1.0; b.text="x1"
		"Reiniciar": setup(randi())

func xform():
	var half=get_viewport_rect().size/2
	return Transform2D(Vector2(zoom,0),Vector2(0,zoom*TILT),half-cam*Vector2(zoom,zoom*TILT))

func minimap():
	return Rect2(get_viewport_rect().size.x-260,10,250,156)

func _unhandled_input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.y>get_viewport_rect().size.y-BAR: return
			if touches.is_empty(): dragged=false
			else: dragged=true
			touches[e.index]=e.position
		elif touches.has(e.index):
			touches.erase(e.index)
			if not dragged: tap(e.position)
	elif e is InputEventScreenDrag and touches.has(e.index):
		if touches.size()==1:
			if e.position.distance_to(touches[e.index])>0 and e.relative.length()>3: dragged=true
			if dragged: cam-=e.relative/Vector2(zoom,zoom*TILT)
		else:
			for k in touches:
				if k!=e.index:
					var before=touches[e.index].distance_to(touches[k])
					if before>10: zoom=clamp(zoom*e.position.distance_to(touches[k])/before,0.4,2.0)
					break
		cam=cam.clamp(Vector2.ZERO,W)
		touches[e.index]=e.position

func tap(p):
	if minimap().has_point(p):
		cam=(p-minimap().position)/minimap().size*W; return
	var w=xform().affine_inverse()*p
	for s in soldiers:
		if s.team==0 and s.active() and s.pos.distance_to(w)<30/zoom:
			if selected.has(s.squad): selected.erase(s.squad)
			else: selected[s.squad]=true
			return
	# Mover: formacion y cubierta. Atacar: asalto, ademas abandona la retirada
	for sq in selected:
		if attack_mode:
			for s in soldiers:
				if s.team==0 and s.squad==sq: s.morale=max(s.morale,60.0)
		order(0,sq,w,not attack_mode)

func _draw():
	draw_set_transform_matrix(xform())
	draw_rect(Rect2(Vector2.ZERO,W),Color(0.22,0.3,0.18))
	draw_rect(Rect2(0,720,W.x,60),Color(0.35,0.3,0.2))
	draw_arc(POINT,150,0,TAU,48,Color.YELLOW,4)
	for c in covers:
		if c.kind==0: draw_circle(c.pos,17,Color(0.08,0.2,0.08))
		elif c.kind==1: draw_rect(Rect2(c.pos-Vector2(8,22),Vector2(16,44)),Color(0.6,0.6,0.55))
		else: draw_rect(Rect2(c.pos-Vector2(12,28),Vector2(24,56)),Color(0.4,0.26,0.12))
	for s in soldiers:
		if s.dead: continue
		var col=COL[s.team]
		if s.down:
			draw_line(s.pos-Vector2(10,0),s.pos+Vector2(10,0),col.darkened(0.4),7); continue
		if s.team==0 and selected.has(s.squad): draw_arc(s.pos,17,0,TAU,20,Color.WHITE,2)
		var r=7.0 if s.supp>40 else 10.0
		draw_circle(s.pos,r,col)
		if s.mg: draw_circle(s.pos,4,Color.BLACK)
		draw_rect(Rect2(s.pos+Vector2(-12,-20),Vector2(24*s.hp/100,4)),Color.GREEN)
	for t in shots: draw_line(t[0],t[1],Color(1,0.9,0.5,0.7),1.5)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var m=minimap()
	draw_rect(m,Color(0,0,0,0.6))
	draw_arc(m.position+POINT/W*m.size,12,0,TAU,16,Color.YELLOW,2)
	for s in soldiers:
		# niebla de guerra simple: solo enemigos detectados
		if s.active() and (s.team==0 or soldiers.any(func(a): return a.team==0 and a.target==s)):
			draw_circle(m.position+s.pos/W*m.size,3,COL[s.team])
