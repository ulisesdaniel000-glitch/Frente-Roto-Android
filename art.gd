extends RefCounted
# Dibujo procedural: figuras erguidas sobre un suelo inclinado, sin texturas

static func rect(g,x,y,w,h,c): g.draw_rect(Rect2(x,y,w,h),c)

static func world(g):
	var t=g.xform()
	var view=Rect2(Vector2.ZERO,g.get_viewport_rect().size).grow(150)
	g.draw_set_transform_matrix(t)
	rect(g,0,0,g.W.x,g.W.y,Color(0.27,0.36,0.2))
	for i in 90:
		g.draw_circle(Vector2(i*547%2400,i*311%1500),30+i%40,Color(0.23,0.31,0.17,0.6))
	for r in [Rect2(0,715,2400,70),Rect2(1165,0,70,1500)]:
		g.draw_rect(r.grow(8),Color(0.4,0.35,0.24)); g.draw_rect(r,Color(0.24,0.24,0.25))
	for x in range(20,2400,80): rect(g,x,748,40,4,Color(0.8,0.75,0.5))
	for p in [Vector2(20,550),Vector2(2180,550)]:
		g.draw_rect(Rect2(p,Vector2(200,400)),Color(0.45,0.4,0.28))
	g.draw_arc(g.POINT,150,0,TAU,48,Color.YELLOW,4)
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
		elif o.veh: tank(g,o)
		else: soldier(g,o)
	g.draw_set_transform_matrix(t)
	for s in g.shots: g.draw_line(s[0]+Vector2(0,-18),s[1]+Vector2(0,-14),Color(1,0.9,0.5,0.8),1.5)
	for b in g.booms:
		g.draw_circle(b[0],80*(1-b[1]),Color(1,0.55,0.1,min(b[1]*1.5,1.0)))
		g.draw_circle(b[0]+Vector2(0,-30),40*(1-b[1])+8,Color(0.2,0.2,0.2,b[1]))
	g.draw_set_transform_matrix(Transform2D.IDENTITY)
	if g.box.has_area(): g.draw_rect(g.box.abs(),Color.WHITE,false,2)
	var m=g.minimap()
	g.draw_rect(m,Color(0,0,0,0.6))
	for h in g.houses:
		g.draw_rect(Rect2(m.position+h.rect.position/g.W*m.size,h.rect.size/g.W*m.size),Color.GRAY)
	g.draw_arc(m.position+g.POINT/g.W*m.size,12,0,TAU,16,Color.YELLOW,2)
	for s in g.soldiers:
		if s.active() and (s.team==0 or s.seen):
			g.draw_circle(m.position+s.pos/g.W*m.size,5 if s.veh else 3,g.COL[s.team])
		if s.team==1 and g.frame%60==0: s.seen=false

static func prop(g,c):
	if c.kind==0:
		g.draw_circle(Vector2(4,0),14,Color(0,0,0,0.25))
		rect(g,-3,-22,6,22,Color(0.35,0.22,0.1))
		for d in [Vector2(-9,-26),Vector2(9,-28),Vector2(0,-40)]:
			g.draw_circle(d,14,Color(0.1,0.27,0.11))
			g.draw_circle(d+Vector2(-3,-4),8,Color(0.18,0.4,0.16))
	elif c.kind==1:
		for i in 3: rect(g,-20+i*14,-16+(i%2)*3,13,16-(i%2)*3,Color(0.62,0.6,0.55).darkened(i*0.08))
	else:
		rect(g,-18,-6,36,14,Color(0.2,0.13,0.07))
		for i in 4: g.draw_circle(Vector2(-15+i*10,-6),6,Color(0.65,0.55,0.34))

static func house(g,h):
	if h.hp<=0:
		for i in 14: rect(g,-55+i*37%100,-30+i*23%50,16,10,Color(0.4,0.37,0.34))
		return
	rect(g,-60,-40,120,66,Color(0.72,0.65,0.52))
	for x in [-45,20]: rect(g,x,-4,22,16,Color(0.15,0.2,0.28))
	rect(g,-10,2,20,24,Color(0.32,0.2,0.12))
	g.draw_colored_polygon(PackedVector2Array([Vector2(-68,-36),Vector2(-40,-78),Vector2(40,-78),Vector2(68,-36)]),Color(0.55,0.22,0.16) if h.hp>150 else Color(0.25,0.16,0.14))

static func soldier(g,s):
	var col=g.COL[s.team].darkened(0.15)
	var skin=Color(0.85,0.65,0.5)
	var side=-1.0 if s.face.x<0 else 1.0
	if s.down or s.dead:
		var k=min(s.fall*2.5,1.0)
		g.draw_circle(Vector2(side*-8,0),10*k,Color(0.45,0.05,0.05,0.7))
		var dir=Vector2(0,-1).rotated(-side*k*PI/2)
		g.draw_line(Vector2.ZERO,dir*20,col.darkened(0.5 if s.dead else 0.2),7)
		g.draw_circle(dir*24,4,skin)
		if not s.dead: rect(g,-4,-18,8,3,Color.RED); rect(g,-1.5,-20.5,3,8,Color.RED)
		return
	if s.team==0 and g.selected.has(s.squad): g.draw_arc(Vector2.ZERO,13,0,TAU,20,Color.WHITE,2)
	var low=s.supp>40
	var h=8.0 if low else 0.0
	var step=sin(s.walk*0.25)*5 if s.pos.distance_to(s.dest)>3 else 3.0
	for d in [step,-step]: g.draw_line(Vector2(0,-10+h*0.6),Vector2(d,0),Color(0.18,0.2,0.16),3)
	rect(g,-5,-24+h,10,15,col)
	g.draw_circle(Vector2(0,-28+h),4.5,skin)
	rect(g,-5.5,-34+h,11,5,col.darkened(0.35))
	var gun=Vector2(side*(17 if s.mg else 13),s.face.y*6)
	var hand=Vector2(0,-19+h)
	if s.reload>0: gun=Vector2(side*6,9)
	g.draw_line(hand,hand+gun,Color.BLACK,6 if s.at else (4 if s.mg else 2.5))
	if s.flash>0: g.draw_circle(hand+gun*1.2,5,Color(1,0.85,0.3))
	rect(g,-10,-40+h,20*s.hp/100,3,Color.GREEN)

static func tank(g,s):
	var col=g.COL[s.team].darkened(0.3)
	if s.down or s.dead: col=Color(0.12,0.11,0.1)
	elif s.team==0 and g.selected.has(s.squad): g.draw_arc(Vector2.ZERO,42,0,TAU,28,Color.WHITE,2)
	rect(g,-32,-12,64,22,Color(0.1,0.1,0.1))
	for i in 5: g.draw_circle(Vector2(-24+i*12,4),6,Color(0.3,0.3,0.3))
	rect(g,-28,-24,56,18,col)
	rect(g,-14,-36,28,14,col.lightened(0.15))
	g.draw_line(Vector2(0,-30),Vector2(0,-30)+s.face*38,col.darkened(0.3),6)
	if s.flash>0: g.draw_circle(Vector2(0,-30)+s.face*44,10,Color(1,0.8,0.3))
	if s.active(): rect(g,-25,-46,50*s.hp/600,4,Color.GREEN)
