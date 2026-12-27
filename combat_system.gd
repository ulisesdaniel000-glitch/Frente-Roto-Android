extends RefCounted
## Resolución centralizada de disparos, cobertura, daño y explosiones.

const MAX_EFFECTS := 64
var simulation: Variant

func configure(owner: Variant) -> void:
	simulation = owner

func cover_of(target: Variant, source_position: Vector2) -> Variant:
	for cover in simulation.covers:
		if cover.pos.distance_to(target.pos) < 36.0 and (source_position-cover.pos).dot(target.pos-cover.pos) < 0.0:
			return cover
	return null

func fire(shooter: Variant, target: Variant, moving: bool) -> void:
	shooter.cd = (3.0 if shooter.veh else (0.18 if shooter.mg else 0.7)) + randf()*0.2
	shooter.flash = 0.1
	if not moving:
		shooter.face = shooter.pos.direction_to(target.pos)
	simulation.shots.append([shooter.pos,target.pos,0.08,shooter.team])
	if shooter.veh or (shooter.at and target.veh):
		if shooter.at:
			shooter.reload = 6.0
		var impact_position: Vector2 = target.pos + Vector2(randf_range(-30.0,30.0),randf_range(-30.0,30.0))
		explode(impact_position,shooter.team,shooter.pos)
		return
	shooter.ammo -= 1
	if shooter.ammo <= 0:
		shooter.reload = 5.0 if shooter.mg else (6.0 if shooter.at else 2.5)
	target.supp = minf(100.0,target.supp + (14.0 if shooter.mg else 8.0))
	if target.veh:
		return
	var chance: float = 0.35 + minf(shooter.xp,10.0)*0.02
	if moving:
		chance *= 0.5
	if shooter.supp > 40.0:
		chance *= 0.6
	var cover: Variant = cover_of(target,shooter.pos)
	if cover != null:
		chance *= [0.55,0.35,0.25][cover.kind]
		cover.hp -= 4.0
		if cover.hp <= 0.0:
			simulation.covers.erase(cover)
	if randf() > chance:
		return
	hurt(target,14.0 if shooter.mg else 22.0,shooter.pos)
	if target.down:
		shooter.xp += 1.0
		shooter.target = null

func explode(position: Vector2, team: int, source_position: Vector2 = Vector2.INF) -> void:
	if simulation.booms.size() < MAX_EFFECTS:
		simulation.booms.append([position,0.6])
	for target in simulation.soldiers:
		if not target.active() or target.pos.distance_to(position) >= 75.0:
			continue
		if target.team != team:
			var damage := 110.0 if target.veh else (30.0 if cover_of(target,position) != null else 60.0)
			hurt(target,damage,source_position)
		target.supp = 100.0
		if not target.veh and not target.hold:
			target.dest = simulation.cover_spot(target,target.pos,160.0)
	for house in simulation.houses:
		if house.hp > 0.0 and house.rect.grow(20.0).has_point(position):
			house.hp -= 60.0
			if house.hp <= 0.0:
				simulation.set_solid(house.rect,false)
				simulation.covers.assign(simulation.covers.filter(func(cover): return cover.get("house") != house))

func hurt(target: Variant, raw_damage: float, source_position: Vector2 = Vector2.INF) -> void:
	var damage := raw_damage
	if target.veh and source_position != Vector2.INF:
		damage *= _vehicle_damage_multiplier(target,source_position)
	target.hp -= damage
	target.morale -= 12.0
	target.hit = 0.24
	if simulation.impacts.size() < MAX_EFFECTS:
		simulation.impacts.append([target.pos,0.22,target.team])
	if target.hp > 0.0:
		return
	target.hp = 0.0
	target.down = true
	target.bleed = 0.6 if target.veh else 20.0
	if target.veh and simulation.booms.size() < MAX_EFFECTS:
		simulation.booms.append([target.pos,0.9])
	for ally in simulation.soldiers:
		if ally.team == target.team and ally.pos.distance_to(target.pos) < 150.0:
			ally.morale -= 15.0

func _vehicle_damage_multiplier(target: Variant, source_position: Vector2) -> float:
	var facing: Vector2 = target.face
	if facing.length_squared() < 0.001:
		return target.armor_side
	var incoming: Vector2 = target.pos.direction_to(source_position)
	var alignment := facing.normalized().dot(incoming)
	if alignment >= 0.5:
		return target.armor_front
	if alignment <= -0.5:
		return target.armor_rear
	return target.armor_side
