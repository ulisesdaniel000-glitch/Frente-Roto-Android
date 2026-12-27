extends RefCounted

const GROUND = preload("res://assets/ground_tile.svg")
const INFANTRY = preload("res://assets/infantry.svg")
const TANK = preload("res://assets/tank.svg")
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
		if not c.has("house"): items.append([c.pos.y,0,c])
	for h in g.houses: items.append([h.rect.end.y,1,h])
	for s in g.soldiers: items.append([s.pos.y-(1000.0 if s.down or s.dead else 0.0),2,s])
	items.sort_custom(func(a,b): return a[0]<b[0])
	for it in items:
		var o=it[2]
		var at=t*(o.rect.get_center() if it[1]==1 else o.pos)
		if not view.has_point(at): continue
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

static func prop(g,c):
	if c.kind==0:
		oval(g,Vector2(6,10),Vector2(52,24),Color(0.08,0.13,0.08,0.34))
		g.draw_colored_polygon(PackedVector2Array([Vector2(-5,8),Vector2(-3,-23),Vector2(4,-34),Vector2(9,-18),Vector2(7,10)]),Color(0.31,0.22,0.13))
		g.draw_colored_polygon(PackedVector2Array([Vector2(-1,1),Vector2(1,-23),Vector2(5,-28),Vector2(6,3)]),Color(0.48,0.34,0.19))
		g.draw_circle(Vector2.ZERO,28,Color(0.045,0.16,0.08))
		g.draw_circle(Vector2(-13,-9),17,Color(0.075,0.25,0.1))
		g.draw_circle(Vector2(13,-10),18,Color(0.055,0.22,0.09))
		g.draw_circle(Vector2(-1,-24),18,Color(0.07,0.28,0.1))
		g.draw_circle(Vector2(1,-13),20,Color(0.09,0.32,0.12))
		g.draw_circle(Vector2(-8,-28),9,Color(0.18,0.4,0.15))
		g.draw_circle(Vector2(9,-17),8,Color(0.15,0.36,0.13))
		g.draw_circle(Vector2(-20,-11),7,Color(0.13,0.34,0.12))
		g.draw_arc(Vector2(-1,-16),19,3.5,5.4,16,Color(0.32,0.52,0.2,0.72),2.2)
		for i in 6:
			var d=Vector2(float((i*13)%27-13),float(-31+(i*11)%26))
			g.draw_circle(d,1.7,Color(0.55,0.63,0.32,0.8))
	elif c.kind==1:
		oval(g,Vector2(2,7),Vector2(59,22),Color(0.07,0.1,0.08,0.3))
		g.draw_line(Vector2(-29,8),Vector2(29,8),Color(0.24,0.18,0.12),5)
		for i in 5:
			var x=-25+i*12
			var y=-3 if i%2==0 else 7
			g.draw_circle(Vector2(x,y),7,Color(0.63,0.56,0.39))
			g.draw_line(Vector2(x-4,y-5),Vector2(x+3,y-5),Color(0.86,0.77,0.54,0.8),1.5)
		g.draw_line(Vector2(-28,-11),Vector2(27,-11),Color(0.45,0.37,0.26),2)
		g.draw_line(Vector2(-29,-14),Vector2(29,-14),Color(0.7,0.63,0.44,0.7),1)
	else:
		oval(g,Vector2(0,8),Vector2(70,28),Color(0.07,0.1,0.07,0.35))
		g.draw_colored_polygon(PackedVector2Array([Vector2(-34,0),Vector2(-27,-13),Vector2(-12,-17),Vector2(1,-11),Vector2(20,-17),Vector2(34,-5),Vector2(30,10),Vector2(-30,12)]),Color(0.37,0.29,0.18))
		g.draw_colored_polygon(PackedVector2Array([Vector2(-29,-2),Vector2(-20,-10),Vector2(-7,-12),Vector2(5,-7),Vector2(19,-12),Vector2(29,-3),Vector2(24,5),Vector2(-23,6)]),Color(0.13,0.17,0.14))
		g.draw_line(Vector2(-28,-7),Vector2(25,-7),Color(0.73,0.61,0.4),3)
		for i in 5:
			var x=-24+i*12
			g.draw_circle(Vector2(x,-9),4.3,Color(0.67,0.58,0.4))
			g.draw_arc(Vector2(x-0.5,-10),3.5,3.3,5.8,8,Color(0.9,0.78,0.55,0.8),1)
		g.draw_line(Vector2(-18,7),Vector2(-15,16),Color(0.28,0.2,0.12),2)
		g.draw_line(Vector2(17,6),Vector2(20,15),Color(0.28,0.2,0.12),2)

static func house(g,h):
	if h.hp<=0:
		oval(g,Vector2(0,11),Vector2(150,70),Color(0.1,0.12,0.1,0.42))
		g.draw_colored_polygon(PackedVector2Array([Vector2(-65,18),Vector2(-53,-21),Vector2(-31,-35),Vector2(4,-22),Vector2(37,-32),Vector2(63,-5),Vector2(54,28),Vector2(-29,31)]),Color(0.31,0.3,0.25))
		for i in 18:
			var x=float((i*37)%108-54); var y=float((i*23)%55-20)
			g.draw_colored_polygon(PackedVector2Array([Vector2(x-9,y+5),Vector2(x-4,y-5),Vector2(x+8,y-3),Vector2(x+12,y+6)]),Color(0.48,0.42,0.31).darkened(float(i%3)*0.08))
		g.draw_circle(Vector2(1,-6),15,Color(0.12,0.13,0.12,0.65))
		return
	oval(g,Vector2(8,16),Vector2(155,72),Color(0.09,0.12,0.09,0.37))
	g.draw_colored_polygon(PackedVector2Array([Vector2(-76,-13),Vector2(-58,-58),Vector2(51,-58),Vector2(73,-16),Vector2(66,30),Vector2(-65,30)]),Color(0.42,0.39,0.3))
	rect(g,-63,-39,126,67,Color(0.57,0.52,0.4))
	rect(g,-59,-35,118,58,Color(0.73,0.67,0.52))
	rect(g,-59,17,118,10,Color(0.5,0.45,0.36))
	for x in [-49,-30,-8,17,39]:
		rect(g,x,-31,1.5,46,Color(0.89,0.81,0.65,0.36))
	for x in [-45,23]:
		rect(g,x-2,-3,28,23,Color(0.28,0.34,0.34))
		rect(g,x,-1,24,19,Color(0.1,0.17,0.21))
		rect(g,x+10,-1,2,19,Color(0.56,0.63,0.57,0.8))
		rect(g,x,-1,24,2,Color(0.56,0.63,0.57,0.8))
	rect(g,-11,0,22,27,Color(0.36,0.23,0.15))
	rect(g,-7,3,14,24,Color(0.51,0.33,0.19))
	g.draw_circle(Vector2(3,15),1.5,Color(0.9,0.73,0.35))
	g.draw_colored_polygon(PackedVector2Array([Vector2(-70,-38),Vector2(-45,-79),Vector2(43,-79),Vector2(70,-38),Vector2(58,-31),Vector2(-58,-31)]),Color(0.43,0.2,0.15) if h.hp>150 else Color(0.29,0.2,0.16))
	for y in [-65,-55,-45]:
		g.draw_line(Vector2(-54,y),Vector2(53,y),Color(0.66,0.39,0.27,0.64),2)
	for x in range(-45,46,18):
		g.draw_line(Vector2(x,-77),Vector2(x+12,-39),Color(0.28,0.17,0.13,0.45),1.2)
	g.draw_colored_polygon(PackedVector2Array([Vector2(-67,-39),Vector2(-58,-42),Vector2(-56,-34),Vector2(-64,-32)]),Color(0.83,0.67,0.46,0.7))
	rect(g,45,-31,14,3,Color(0.33,0.31,0.26))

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
