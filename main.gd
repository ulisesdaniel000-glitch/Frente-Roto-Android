extends Node2D
const W=Vector2(2400,1500)
const TILT=0.65
const POINT=Vector2(1200,750)
const SPATIAL_CELL_SIZE=300.0
const SPATIAL_COLS=8
const SPATIAL_ROWS=5
const MAX_EFFECTS=64
const Art=preload("res://art.gd")
const COL=[Color(0.25,0.55,1),Color(0.95,0.3,0.25)]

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

var soldiers=[]; var covers=[]; var shots=[]
var selected={}; var attack_mode=false
var score=[0.0,0.0]; var winner=-1
var paused=false; var speed=1.0
var think=0.0; var ai_t=0.0
var cam=Vector2(600,750); var zoom=0.8
var touches={}; var dragged=false
var info: Label
var houses=[]; var booms=[]; var impacts=[]; var grid: AStarGrid2D
var spatial_grid=[[],[]]; var wounded_by_team=[[],[]]
var res=[0.0,0.0]; var next_sq=[0,0]; var mode="Mover"; var buttons={}
var deployment_type=-1
var deployment_message=""
var card_buttons={}
var box=Rect2(); var start=Vector2.ZERO; var frame=0; var hud_timer=0.0

func _ready():
	setup(); build_ui()

func setup(seed_value=7):
	deployment_type=-1
	deployment_message=""
	seed(seed_value)
	init_spatial_grid()
	soldiers.clear(); covers.clear(); shots.clear(); selected.clear(); houses.clear(); booms.clear(); impacts.clear()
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

func _process(delta):
	if not paused and winner<0:
		step(min(delta,0.05)*speed)
	hud_timer-=delta
	if info and hud_timer<=0.0:
		hud_timer=0.2
		var deploy_status = "  |  TOCÁ TU SECTOR AZUL PARA DESPLEGAR" if deployment_type >= 0 else ("  |  "+deployment_message if not deployment_message.is_empty() else "")
		info.text="FRENTE ROTO   •   AZUL %03d   ROJO %03d    |    FUERZA %d / %d    |    SUMINISTROS %d%s%s" % [score[0],score[1],alive(0),alive(1),res[0],deploy_status,"" if winner<0 else ("    ¡VICTORIA!" if winner==0 else "    DERROTA")]
		update_card_labels()
	queue_redraw()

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

func build_ui():
	var layer=CanvasLayer.new(); add_child(layer)
	var status=PanelContainer.new()
	status.position=Vector2(14,12)
	status.add_theme_stylebox_override("panel",panel_style(Color(0.035,0.055,0.05,0.9),Color(0.48,0.56,0.39,0.9),1,8))
	layer.add_child(status)
	info=Label.new()
	var screen=get_viewport_rect().size
	var row_height=clampf(screen.y*0.067,30.0,44.0)
	info.add_theme_font_size_override("font_size",clampi(int(screen.x/64.0),14,20))
	info.add_theme_color_override("font_color",Color(0.91,0.91,0.78))
	info.add_theme_color_override("font_shadow_color",Color(0,0,0,0.9))
	info.add_theme_constant_override("shadow_offset_x",1)
	info.add_theme_constant_override("shadow_offset_y",2)
	status.add_child(info)
	status.add_theme_constant_override("margin_left",14)
	status.add_theme_constant_override("margin_right",14)
	status.add_theme_constant_override("margin_top",8)
	status.add_theme_constant_override("margin_bottom",8)

	var dock=PanelContainer.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_top=-control_bar_height(); dock.offset_bottom=-5
	dock.add_theme_stylebox_override("panel",panel_style(Color(0.025,0.04,0.035,0.96),Color(0.42,0.5,0.36,0.95),1,10))
	layer.add_child(dock)
	dock.add_theme_constant_override("margin_left",8)
	dock.add_theme_constant_override("margin_right",8)
	dock.add_theme_constant_override("margin_top",6)
	dock.add_theme_constant_override("margin_bottom",6)
	var content=VBoxContainer.new()
	content.add_theme_constant_override("separation",5)
	dock.add_child(content)

	# Órdenes en una banda desplazable: despeja el espacio y evita botones diminutos.
	var command_scroll=ScrollContainer.new()
	command_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	command_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	command_scroll.custom_minimum_size.y=row_height
	content.add_child(command_scroll)
	var commands=HBoxContainer.new()
	commands.add_theme_constant_override("separation",5)
	command_scroll.add_child(commands)
	for n in ["Todos","Ninguno","Caja","Mover","Atacar","Patrullar","Seguir","Defender","Replegar","Pausa","Reiniciar"]:
		var b=Button.new()
		b.text=n; b.focus_mode=Control.FOCUS_NONE
		b.custom_minimum_size=Vector2(78,row_height)
		b.add_theme_font_size_override("font_size",clampi(int(screen.x/78.0),11,15))
		style_button(b)
		b.pressed.connect(press.bind(n,b))
		commands.add_child(b); buttons[n]=b

	# Cartas de despliegue: cada una identifica claramente unidad, función y coste.
	var cards=HBoxContainer.new()
	cards.add_theme_constant_override("separation",7)
	cards.custom_minimum_size.y=clampf(screen.y*0.105,54.0,70.0)
	content.add_child(cards)
	var card_data=[
		["+Fusil","FUSILEROS","5 SOLDADOS  •  150 SUM.",Art.INFANTRY],
		["+MG","APOYO MG","5 SOLDADOS  •  150 SUM.",Art.INFANTRY],
		["+Tanque","TANQUE","1 VEHÍCULO  •  350 SUM.",Art.TANK]
	]
	for item in card_data:
		var b=Button.new()
		b.text=item[1]+"\n"+item[2]
		b.icon=item[3]
		b.icon_max_width=38
		b.expand_icon=true
		b.alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.custom_minimum_size=Vector2(0,clampf(screen.y*0.105,54.0,70.0))
		b.add_theme_font_size_override("font_size",clampi(int(screen.x/74.0),11,15))
		style_button(b)
		b.add_theme_stylebox_override("normal",panel_style(Color(0.13,0.18,0.13,0.98),Color(0.48,0.57,0.36),1,8))
		b.add_theme_stylebox_override("hover",panel_style(Color(0.22,0.30,0.19,0.99),Color(0.73,0.81,0.48),2,8))
		b.add_theme_stylebox_override("pressed",panel_style(Color(0.35,0.43,0.23,1.0),Color(0.91,0.9,0.61),2,8))
		b.pressed.connect(press.bind(item[0],b))
		cards.add_child(b); buttons[item[0]]=b; card_buttons[item[0]]=b
	update_mode_highlight()
	update_card_labels()

func style_button(b):
	b.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	b.add_theme_color_override("font_color",Color(0.9,0.92,0.84))
	b.add_theme_color_override("font_hover_color",Color.WHITE)
	b.add_theme_color_override("font_pressed_color",Color(0.08,0.12,0.08))
	b.add_theme_stylebox_override("normal",panel_style(Color(0.10,0.14,0.11,0.98),Color(0.3,0.39,0.3),1,6))
	b.add_theme_stylebox_override("hover",panel_style(Color(0.2,0.27,0.19,0.98),Color(0.67,0.73,0.46),2,6))
	b.add_theme_stylebox_override("pressed",panel_style(Color(0.72,0.75,0.38,0.98),Color(0.9,0.89,0.62),2,6))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

func update_mode_highlight():
	for n in ["Mover","Atacar","Patrullar","Seguir","Caja"]:
		if buttons.has(n): buttons[n].modulate=Color.YELLOW if n==mode else Color.WHITE
	for n in card_buttons:
		card_buttons[n].modulate=Color(1.0,0.92,0.58) if deployment_type==({"+Fusil":0,"+MG":1,"+Tanque":3}[n]) else Color.WHITE

func update_card_labels():
	if not is_instance_valid(info): return
	var card_types={"+Fusil":0,"+MG":1,"+Tanque":3}
	for key in card_types:
		if not card_buttons.has(key): continue
		var kind=int(card_types[key])
		var cost=350 if kind==3 else 150
		var amount=1 if kind==3 else 5
		var title="FUSILEROS" if kind==0 else ("APOYO MG" if kind==1 else "TANQUE")
		var detail=("1 VEHÍCULO" if kind==3 else "5 SOLDADOS")+"  •  "+str(cost)+" SUM."
		card_buttons[key].text=title+"\n"+detail
		card_buttons[key].disabled=res[0]<cost or alive(0)+amount>45
		card_buttons[key].tooltip_text="Seleccionar para desplegar en tu zona. Coste: %d suministros." % cost
	update_mode_highlight()

func panel_style(background,border,border_width,radius):
	var style=StyleBoxFlat.new()
	style.bg_color=background
	style.border_color=border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left=10
	style.content_margin_right=10
	style.content_margin_top=4
	style.content_margin_bottom=4
	return style

func control_bar_height():
	var screen=get_viewport_rect().size
	var row_height=clampf(screen.y*0.067,30.0,44.0)
	var card_height=clampf(screen.y*0.105,54.0,70.0)
	return row_height+card_height+35

func press(n,b):
	if n not in ["+Fusil","+MG","+Tanque"]:
		deployment_type=-1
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
		"+Fusil":
			deployment_type=0 if deployment_type!=0 else -1
			deployment_message="SELECCIONÁ UN PUNTO EN TU SECTOR AZUL" if deployment_type>=0 else "DESPLIEGUE CANCELADO"
		"+MG":
			deployment_type=1 if deployment_type!=1 else -1
			deployment_message="SELECCIONÁ UN PUNTO EN TU SECTOR AZUL" if deployment_type>=0 else "DESPLIEGUE CANCELADO"
		"+Tanque":
			deployment_type=3 if deployment_type!=3 else -1
			deployment_message="SELECCIONÁ UN PUNTO EN TU SECTOR AZUL" if deployment_type>=0 else "DESPLIEGUE CANCELADO"
		"Reiniciar":
			deployment_type=-1
			setup(randi())
		"Pausa":
			paused=not paused; b.text="Reanudar" if paused else "Pausa"
	update_mode_highlight()
	update_card_labels()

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
	var width=clampf(get_viewport_rect().size.x*0.2,120.0,250.0)
	var size=Vector2(width,width*0.624)
	return Rect2(get_viewport_rect().size.x-width-10,10,size.x,size.y)

func _unhandled_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_at(e.position,1.1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 0.9)
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.y>get_viewport_rect().size.y-control_bar_height(): return
			dragged=not touches.is_empty()
			if not dragged: start=e.position
			touches[e.index]=e.position
		elif touches.has(e.index):
			touches.erase(e.index)
			if box.has_area():
				for s in mine(false):
					if box.abs().has_point(xform()*s.pos): selected[s.squad]=true
				box=Rect2(); mode="Mover"; update_mode_highlight()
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

func can_deploy_at(p):
	if p.x<55.0 or p.x>W.x*0.42 or p.y<65.0 or p.y>W.y-65.0: return false
	for h in houses:
		if h.hp>0 and h.rect.grow(28.0).has_point(p): return false
	return true

func deploy_player(kind,p):
	var cost=350 if kind==3 else 150
	var amount=1 if kind==3 else 5
	if res[0]<cost:
		deployment_message="SUMINISTROS INSUFICIENTES"
		return false
	if alive(0)+amount>45:
		deployment_message="LIMITE DE FUERZAS ALCANZADO"
		return false
	if not can_deploy_at(p):
		deployment_message="ZONA NO DISPONIBLE: DESPLEGÁ EN TU SECTOR AZUL"
		return false
	res[0]-=cost
	var squad=spawn(0,kind,p)
	selected.clear()
	selected[squad]=true
	deployment_type=-1
	deployment_message="UNIDAD DESPLEGADA • ESCUADRA %02d" % (squad+1)
	update_card_labels()
	return true

func tap(p):
	if minimap().has_point(p):
		cam=(p-minimap().position)/minimap().size*W; return
	var w=xform().affine_inverse()*p
	if deployment_type>=0:
		deploy_player(deployment_type,w)
		return
	for s in mine(false):
		if s.pos.distance_to(w)<30/zoom:
			if mode=="Seguir" and not selected.has(s.squad):
				for f in mine(): f.leader=s; f.patrol=[]; f.hold=false
				mode="Mover"; update_mode_highlight()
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

