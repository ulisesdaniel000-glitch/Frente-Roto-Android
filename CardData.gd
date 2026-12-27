extends Resource
class_name CardData
## Datos de una carta. Los tipos coinciden con simulation.spawn(): 0 fusileros, 1 MG, 3 vehículo.

@export var card_id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export_range(0, 9999, 1) var cost: int = 150
@export_range(0.0, 30.0, 0.1) var deploy_time: float = 0.0
@export_range(0, 3, 1) var unit_type: int = 0
@export var unit_scene: PackedScene
@export var icon: Texture2D

static func create(
	p_id: StringName,
	p_name: String,
	p_description: String,
	p_cost: int,
	p_unit_type: int
) -> CardData:
	var card := CardData.new()
	card.card_id = p_id
	card.display_name = p_name
	card.description = p_description
	card.cost = p_cost
	card.unit_type = p_unit_type
	card.deploy_time = 0.0
	return card
