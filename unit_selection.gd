extends RefCounted
## Selección de escuadras proyectada desde entidades lógicas al mundo 3D.

var battlefield: Variant

func configure(owner: Variant) -> void:
	battlefield = owner

func select_at_screen(screen_position: Vector2) -> bool:
	if battlefield == null or battlefield.simulation == null:
		return false
	var closest: Variant = null
	var closest_distance := 30.0
	for soldier in battlefield.simulation.soldiers:
		if soldier.team != 0 or not soldier.active():
			continue
		var projected := _screen_position(soldier)
		var distance := projected.distance_to(screen_position)
		if distance < closest_distance:
			closest_distance = distance
			closest = soldier
	if closest == null:
		return false
	var selected: Dictionary = battlefield.simulation.selected
	if selected.has(closest.squad):
		selected.erase(closest.squad)
	else:
		selected[closest.squad] = true
	return true

func select_in_screen_rect(screen_rect: Rect2, additive: bool = false) -> int:
	if battlefield == null or battlefield.simulation == null:
		return 0
	var selected: Dictionary = battlefield.simulation.selected
	if not additive:
		selected.clear()
	var rect := screen_rect.abs()
	for soldier in battlefield.simulation.soldiers:
		if soldier.team != 0 or not soldier.active():
			continue
		if rect.has_point(_screen_position(soldier)):
			selected[soldier.squad] = true
	return selected.size()

func cycle_nearby(radius: float = 700.0) -> bool:
	if battlefield == null or battlefield.simulation == null:
		return false
	var simulation: Variant = battlefield.simulation
	var centers: Dictionary = {}
	var counts: Dictionary = {}
	for soldier in simulation.soldiers:
		if soldier.team != 0 or not soldier.active():
			continue
		var squad_id := int(soldier.squad)
		centers[squad_id] = centers.get(squad_id,Vector2.ZERO) + soldier.pos
		counts[squad_id] = int(counts.get(squad_id,0)) + 1
	if centers.is_empty():
		return false
	for squad_id in centers.keys():
		centers[squad_id] = centers[squad_id] / float(counts[squad_id])
	var selected: Dictionary = simulation.selected
	var reference := Vector2(battlefield.camera_target.x,battlefield.camera_target.z)
	var selected_sum := Vector2.ZERO
	var selected_count := 0
	for squad_key in selected.keys():
		var squad_id := int(squad_key)
		if centers.has(squad_id):
			selected_sum += centers[squad_id]
			selected_count += 1
	if selected_count > 0:
		reference = selected_sum / float(selected_count)
	var candidates: Array[int] = []
	for squad_key in centers.keys():
		var squad_id := int(squad_key)
		if centers[squad_id].distance_to(reference) <= radius or selected.has(squad_id):
			candidates.append(squad_id)
	if candidates.is_empty():
		for squad_key in centers.keys():
			candidates.append(int(squad_key))
	candidates.sort()
	var current_id := -1
	if selected.size() == 1:
		current_id = int(selected.keys()[0])
	var current_index := candidates.find(current_id)
	var next_index := 0 if current_index < 0 else (current_index + 1) % candidates.size()
	selected.clear()
	selected[candidates[next_index]] = true
	return true

func _screen_position(soldier: Variant) -> Vector2:
	var height: float = battlefield._height_at(soldier.pos.x,soldier.pos.y)
	var vertical_offset := 1.0 if soldier.veh else 2.0
	var world_position := Vector3(soldier.pos.x,height+vertical_offset,soldier.pos.y)
	return battlefield.camera.unproject_position(world_position)
