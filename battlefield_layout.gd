extends RefCounted
## Fuente única de posiciones del escenario y de la simulación.
const MAP_SIZE := Vector2(2400.0, 1500.0)
const HOUSE_ANCHORS := [
	Vector2(620.0,330.0),
	Vector2(880.0,520.0),
	Vector2(760.0,1080.0),
	Vector2(1030.0,260.0),
	Vector2(980.0,1220.0)
]

static func house_centers() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for anchor in HOUSE_ANCHORS:
		result.append(anchor)
		result.append(MAP_SIZE-anchor)
	return result

static func random_cover_data() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var centers := house_centers()
	for i in range(60):
		var p := Vector2(rng.randf_range(300.0,1180.0),rng.randf_range(80.0,1420.0))
		var kind: int = [0,0,1,2][rng.randi_range(0,3)]
		for q in [p,MAP_SIZE-p]:
			var blocked := false
			for center in centers:
				if Rect2(center-Vector2(60,40),Vector2(120,80)).grow(30.0).has_point(q):
					blocked = true
					break
			if not blocked:
				result.append({"pos":q,"kind":kind})
	return result
