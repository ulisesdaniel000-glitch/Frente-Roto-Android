extends RefCounted

const GROUND = preload("res://assets/ground_tile.svg")
const INFANTRY = preload("res://assets/infantry.svg")
const TANK = preload("res://assets/tank.svg")
const COVER_PROPS = preload("res://assets/cover_props.svg")
const HOUSE = preload("res://assets/house.svg")
const HOUSE_RUINS = preload("res://assets/house_ruins.svg")
static func rect(g,x,y,w,h,c): g.draw_rect(Rect2(x,y,w,h),c)

static func oval(g,center,size,color):
	var points=PackedVector2Array()
	for i in 16:
		var angle=float(i)*TAU/16.0
		points.append(center+Vector2(cos(angle)*size.x*0.5,sin(angle)*size.y*0.5))
	g.draw_colored_polygon(points,color)

static func world(g):
	var t=g.xform()
	var view=Rect2(Vector2.ZERO,g.get_viewport_rect().size).grow(150)
	g.draw_set_transform_matrix(t)
	g.draw_texture_rect(GROUND,Rect2(Vector2.ZERO,g.W),true)
	for i in range(120):
		var x=float((i*547+89)%2400); var y=float((i*311+47)%1500)
		var r=14.0+float((i*29)%42)
		oval(g,Vector2(x,y),Vector2(r*2,r*0.76),Color(0.24,0.31,0.19,0.18))
	for r in [Rect2(0,715,2400,70),Rect2(1165,0,70,1500)]:
		g.draw_rect(r.grow(14),Color(0.43,0.4,0.29))
		g.draw_rect(r.grow(7),Color(0.55,0.49,0.34))
		g.draw_rect(r,Color(0.2,0.23,0.22))
		g.draw_rect(r.grow(-4),Color(0.25,0.27,0.26))
	for x in range(20,2400,80):
		rect(g,x,748,39,4,Color(0.83,0.78,0.53,0.85))
		rect(g,x,754,39,1,Color(0.1,0.12,0.12,0.35))
	for y in range(18,1500,80):
		rect(g,1197,y,4,39,Color(0.83,0.78,0.53,0.85))
	for i in range(32):
		var x=float((i*227+117)%2400); var y=float((i*383+29)%1500)
		oval(g,Vector2(x+7,y+3),Vector2(12+(i%5)*3,5+(i%3)*2),Color(0.12,0.15,0.15,0.48))
		g.draw_arc(Vector2(x+8,y+2),5,PI,TAU,8,Color(0.63,0.59,0.44,0.38),1.2)
	for p in [Vector2(20,550),Vector2(2180,550)]:
		g.draw_rect(Rect2(p,Vector2(200,400)),Color(0.42,0.37,0.25))
		g.draw_rect(Rect2(p+Vector2(8,8),Vector2(184,384)),Color(0.46,0.42,0.29))
		for i in 14:
			var x=p.x+14+(i*41)%170; var y=p.y+18+(i*67)%360
			oval(g,Vector2(x+3,y+1.5),Vector2(7,3),Color(0.66,0.58,0.39,0.42))
	oval(g,g.POINT,Vector2(356,56),Color(0.08,0.13,0.12,0.2))
	g.draw_arc(g.POINT,150,0,TAU,64,Color(0.95,0.83,0.2,0.32),9)
	g.draw_arc(g.POINT,150,0,TAU,64,Color(1.0,0.91,0.3),3)
	var items=[]
	for c in g.covers:
		if not c.has("house") and view.has_point(t*c.pos): items.append([c.pos.y,0,c])
	for h in g.houses:
		if view.has_point(t*h.rect.get_center()): items.append([h.rect.end.y,1,h])
	for s in g.soldiers:
		if view.has_point(t*s.pos): items.append([s.pos.y-(1000.0 if s.down or s.dead else 0.0),2,s])
	items.sort_custom(func(a,b): return a[0]<b[0])
	for it in items:
		var o=it[2]
		var at=t*(o.rect.get_center() if it[1]==1 else o.pos)
		g.draw_set_transform(at,0,Vector2.ONE*g.zoom)
		if it[1]==0: prop(g,o)
		elif it[1]==1: house(g,o)
		elif o.veh: tank(g,o,at)
		else: soldier(g,o,at)
	g.draw_set_transform_matrix(t)
	for s in g.shots:
		g.draw_line(s[0]+Vector2(0,-18),s[1]+Vector2(0,-14),Color(0.08,0.1,0.08,0.45),3)
		g.draw_line(s[0]+Vector2(0,-20),s[1]+Vector2(0,-15),Color(1.0,0.78,0.38,0.95),1.6)
	for b in g.booms:
		var age=1.0-clamp(b[1]/0.9,0.0,1.0)
		var radius=24+age*62
		g.draw_circle(b[0],radius,Color(0.92,0.3,0.08,(1.0-age)*0.72))
		g.draw_circle(b[0],radius*0.58,Color(1.0,0.72,0.25,(1.0-age)*0.88))
		g.draw_arc(b[0],radius*(0.45+age),0,TAU,32,Color(1.0,0.85,0.44,(1.0-age)*0.82),3)
		for i in 8:
			var a=float(i)*TAU/8.0+age*2.2
			var direction=Vector2.RIGHT.rotated(a)
			g.draw_line(b[0]+direction*radius*0.55,b[0]+direction*(radius+14),Color(1.0,0.62,0.2,(1.0-age)*0.85),2)
		g.draw_circle(b[0]+Vector2(-12,-22)*age,23+age*17,Color(0.18,0.19,0.17,b[1]*0.42))
		g.draw_circle(b[0]+Vector2(17,-34)*age,18+age*13,Color(0.27,0.27,0.23,b[1]*0.3))
	# Identidad táctica: sectores de control y etiquetas legibles sobre las escuadras.
	tactical_overlay(g,t)
	for hit in g.impacts:
		var progress=1.0-hit[1]/0.22
		var radius=6+progress*18
		g.draw_arc(hit[0],radius,0,TAU,16,Color(1.0,0.73,0.37,1.0-progress),2.2)
		g.draw_circle(hit[0],3+progress*4,Color(0.8,0.22,0.12,1.0-progress))
	g.draw_set_transform_matrix(Transform2D.IDENTITY)
	if g.box.has_area():
		g.draw_rect(g.box.abs(),Color(0.35,0.7,1.0,0.13),true)
		g.draw_rect(g.box.abs(),Color(0.72,0.87,1.0,0.9),false,2)
	var m=g.minimap()
	g.draw_rect(m.grow(3),Color(0.66,0.69,0.51,0.85))
	g.draw_rect(m,Color(0.035,0.055,0.045,0.92))
	g.draw_rect(Rect2(m.position+Vector2(5,5),m.size-Vector2(10,10)),Color(0.16,0.21,0.15,0.55))
	g.draw_rect(Rect2(m.position+Vector2(4,5),Vector2(m.size.x-8,2)),Color(0.75,0.78,0.58,0.55))
	g.draw_rect(Rect2(m.position+Vector2(5,4),Vector2(2,m.size.y-8)),Color(0.75,0.78,0.58,0.4))
	for h in g.houses:
		g.draw_rect(Rect2(m.position+h.rect.position/g.W*m.size,h.rect.size/g.W*m.size),Color(0.73,0.65,0.45))
	g.draw_arc(m.position+g.POINT/g.W*m.size,12,0,TAU,24,Color(1.0,0.88,0.18),2)
	for s in g.soldiers:
		if s.active() and (s.team==0 or s.seen):
			g.draw_circle(m.position+s.pos/g.W*m.size,5 if s.veh else 3,g.COL[s.team])
		if s.team==1 and g.frame%60==0: s.seen=false


static func tactical_overlay(g,t):
	# Zonas operativas translúcidas, dibujadas en coordenadas del mundo.
	var friendly=PackedVector2Array([Vector2(760,570),Vector2(930,520),Vector2(1110,610),Vector2(1040,790),Vector2(830,820),Vector2(700,690)])
	var hostile=PackedVector2Array([Vector2(1290,360),Vector2(1510,300),Vector2(1690,420),Vector2(1600,590),Vector2(1370,570),Vector2(1240,470)])
	g.draw_colored_polygon(friendly,Color(0.12,0.62,0.83,0.105))
	var friendly_line=friendly.duplicate()\n\tfriendly_line.append(friendly[0])\n\tg.draw_polyline(friendly_line,Color(0.20,0.82,1.0,0.82),3.0)
	g.draw_colored_polygon(hostile,Color(0.78,0.18,0.15,0.075))
	var hostile_line=hostile.duplicate()\n\thostile_line.append(hostile[0])\n\tg.draw_polyline(hostile_line,Color(0.95,0.30,0.24,0.72),3.0)
	# Agrupar unidades por equipo y escuadra para no saturar el mapa.
	var groups={}
	for s in g.soldiers:
		if s.dead: continue
		if s.team==1 and not s.seen: continue
		var k="%d:%d" % [s.team,s.squad]
		if not groups.has(k): groups[k]={"team":s.team,"squad":s.squad,"pos":Vector2.ZERO,"count":0,"active":0}
		groups[k].pos+=s.pos
		groups[k].count+=1
		if s.active(): groups[k].active+=1
	var font=ThemeDB.fallback_font
	for k in groups:
		var item=groups[k]
		if item.count<=0: continue
		var center=item.pos/float(item.count)
		var screen=t*center+Vector2(0,-38*g.zoom)
		var team=int(item.team)
		var label=("ALFA" if team==0 else "HOSTIL")+" %02d  ·  %d" % [int(item.squad)+1,int(item.active)]
		var color=Color(0.26,0.78,0.98,0.96) if team==0 else Color(1.0,0.35,0.28,0.96)
		var width=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+18
		var rect=Rect2(screen-Vector2(width*0.5,12),Vector2(width,24))
		g.draw_set_transform_matrix(Transform2D.IDENTITY)
		g.draw_rect(rect,Color(0.025,0.07,0.09,0.88) if team==0 else Color(0.12,0.035,0.035,0.9))
		g.draw_rect(Rect2(rect.position,Vector2(3,rect.size.y)),color)
		g.draw_string(font,rect.position+Vector2(9,17),label,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(0.91,0.96,0.96))
		g.draw_set_transform_matrix(t)

static func prop(g,c):
	var destination=Rect2(-50,-58,100,116) if c.kind==0 else Rect2(-55,-48,110,96)
	g.draw_texture_rect_region(COVER_PROPS,destination,Rect2(c.kind*128,0,128,128))

static func house(g,h):
	if h.hp<=0:
		g.draw_texture_rect(HOUSE_RUINS,Rect2(-90,-74,180,148),false)
		g.draw_circle(Vector2(1,-6),15,Color(0.12,0.13,0.12,0.65))
		return
	g.draw_texture_rect(HOUSE,Rect2(-90,-74,180,148),false)

static func soldier(g,s,at):
	var col=g.COL[s.team]
	if s.down or s.dead:
		var fall=min(s.fall*2.4,1.0)
		oval(g,Vector2(4,10),Vector2(49,24),Color(0.07,0.1,0.08,0.38))
		g.draw_set_transform(at,s.face.angle()+PI/2+fall*PI/2,Vector2.ONE*g.zoom)
		g.draw_texture_rect(INFANTRY,Rect2(-25,-26,50,50),false,Color(0.55,0.55,0.52,0.92) if s.dead else Color(0.8,0.66,0.58,0.96))
		if not s.dead:
			rect(g,-5,-19,10,4,Color(0.72,0.12,0.08))
			rect(g,-2,-22,4,10,Color(0.72,0.12,0.08))
		return
	if s.team==0 and g.selected.has(s.squad):
		g.draw_arc(Vector2.ZERO,27,0,TAU,28,Color(0.83,0.9,0.67,0.75),1.4)
		g.draw_arc(Vector2.ZERO,30,0,TAU,28,Color(0.1,0.15,0.1,0.5),1)
	var moving=s.pos.distance_to(s.dest)>3
	var stride=sin(s.walk*0.2)*6.0 if moving else 0.0
	var angle=s.face.angle()+PI/2
	var crouch=0.88 if s.supp>55 else 1.0
	g.draw_set_transform(at,angle,Vector2(g.zoom*crouch,g.zoom*crouch))
	g.draw_line(Vector2(-6,2),Vector2(-7+stride,17),Color(0.17,0.22,0.19),5)
	g.draw_line(Vector2(6,2),Vector2(7-stride,17),Color(0.23,0.28,0.23),5)
	g.draw_line(Vector2(-7+stride,16),Vector2(-9+stride,18),Color(0.13,0.17,0.15),4)
	g.draw_line(Vector2(7-stride,16),Vector2(9-stride,18),Color(0.13,0.17,0.15),4)
	var tint=Color(1.0,1.0-s.hit*0.8,1.0-s.hit*0.8,1.0)
	g.draw_texture_rect(INFANTRY,Rect2(-29,-31,58,58),false,tint)
	rect(g,-21,-17,7,4,col.lightened(0.55))
	if s.at: rect(g,13,-9,8,4,Color(0.75,0.22,0.12))
	if s.mg: rect(g,13,-14,7,4,Color(0.8,0.74,0.42))
	if s.flash>0:
		g.draw_colored_polygon(PackedVector2Array([Vector2(-4,-34),Vector2(0,-48),Vector2(4,-35),Vector2(10,-41),Vector2(7,-29),Vector2(-7,-29),Vector2(-10,-40)]),Color(1.0,0.78,0.28,0.92))
		g.draw_circle(Vector2(0,-34),4,Color(1.0,0.96,0.62,0.95))
	g.draw_set_transform(at,0,Vector2.ONE*g.zoom)
	rect(g,-15,-39,30,4,Color(0.08,0.11,0.09,0.85))
	rect(g,-15,-39,30*clamp(s.hp/(600.0 if s.veh else 100.0),0.0,1.0),3,Color(0.35,0.82,0.42) if s.hit<=0 else Color(0.93,0.42,0.23))

static func tank(g,s,at):
	oval(g,Vector2(7,15),Vector2(116,53),Color(0.05,0.08,0.06,0.46))
	if s.team==0 and g.selected.has(s.squad):
		g.draw_arc(Vector2.ZERO,57,0,TAU,36,Color(0.85,0.91,0.68,0.8),1.8)
	g.draw_set_transform(at,s.face.angle()+PI/2,Vector2.ONE*g.zoom)
	var tint=Color(0.73,0.82,0.9) if s.down or s.dead else Color.WHITE
	g.draw_texture_rect(TANK,Rect2(-57,-40,114,80),false,tint)
	rect(g,-47,9,7,12,g.COL[s.team].lightened(0.1))
	rect(g,40,9,7,12,g.COL[s.team].lightened(0.1))
	if s.flash>0:
		g.draw_colored_polygon(PackedVector2Array([Vector2(-7,-39),Vector2(0,-59),Vector2(7,-39),Vector2(14,-48),Vector2(10,-31),Vector2(-10,-31),Vector2(-14,-48)]),Color(1.0,0.72,0.22,0.96))
	g.draw_set_transform(at,0,Vector2.ONE*g.zoom)
	rect(g,-27,-49,54,5,Color(0.08,0.11,0.09,0.88))
	if s.active(): rect(g,-26,-48,52*clamp(s.hp/600.0,0.0,1.0),3,Color(0.38,0.86,0.4))
