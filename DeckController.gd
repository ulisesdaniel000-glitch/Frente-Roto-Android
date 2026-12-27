extends Node
class_name DeckController
## La simulación conserva la autoridad sobre suministros y regeneración.

signal state_changed

const HAND_SIZE := 4
const MAX_FORCE := 45

var simulation: Node
var hand: Array[CardData] = []
var draw_pile: Array[CardData] = []
var selected_index := -1
var last_message := ""

func configure(p_simulation: Node) -> void:
	simulation = p_simulation
	_reset_deck()
	state_changed.emit()

func _reset_deck() -> void:
	hand.clear()
	draw_pile.clear()
	selected_index = -1
	var fusiliers := CardData.create(&"fusiliers", "FUSILEROS", "5 soldados de infantería", 150, 0)
	var machine_gun := CardData.create(&"machine_gun", "APOYO MG", "5 soldados con ametralladora", 150, 1)
	var tank := CardData.create(&"tank", "TANQUE", "1 vehículo blindado", 350, 3)
	# Tres tipos existentes en simulation.gd; las repeticiones dan cuatro espacios jugables.
	var cycle: Array[CardData] = [fusiliers, machine_gun, tank, fusiliers, machine_gun, tank]
	for i in HAND_SIZE:
		hand.append(cycle[i])
	for i in range(HAND_SIZE, cycle.size()):
		draw_pile.append(cycle[i])

func get_next_card() -> CardData:
	return draw_pile[0] if not draw_pile.is_empty() else null

func select_card(index: int) -> void:
	if index < 0 or index >= hand.size():
		selected_index = -1
	else:
		selected_index = -1 if selected_index == index else index
	state_changed.emit()

func get_selected_card() -> CardData:
	if selected_index < 0 or selected_index >= hand.size():
		return null
	return hand[selected_index]

func can_afford(card: CardData) -> bool:
	return card != null and simulation != null and float(simulation.res[0]) >= float(card.cost)

func can_field_card(card: CardData) -> bool:
	if card == null or simulation == null:
		return false
	var squad_size := 1 if card.unit_type == 3 else 5
	return can_afford(card) and simulation.alive(0) + squad_size <= MAX_FORCE

func consume_selected() -> bool:
	var card := get_selected_card()
	if not can_field_card(card):
		last_message = "SUMINISTROS INSUFICIENTES O LÍMITE DE FUERZAS"
		state_changed.emit()
		return false
	simulation.res[0] -= card.cost
	var played_index := selected_index
	var replacement: CardData = get_next_card()
	if replacement == null:
		replacement = hand[played_index]
	if not draw_pile.is_empty():
		draw_pile.pop_front()
	hand[played_index] = replacement
	draw_pile.append(card)
	selected_index = -1
	last_message = "CARTA DESPLEGADA"
	state_changed.emit()
	return true

func notify_message(message: String) -> void:
	last_message = message
	state_changed.emit()

func get_supplies() -> int:
	if simulation == null:
		return 0
	return int(floor(float(simulation.res[0])))
