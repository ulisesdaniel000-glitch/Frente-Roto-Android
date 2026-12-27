extends Control
class_name CardHandHUD
## Mano de cuatro cartas conectada a DeckController y a los suministros de simulation.gd.

var deck: DeckController
var supplies_label: Label
var message_label: Label
var card_buttons: Array[Button] = []
var next_label: Label

func configure(p_deck: DeckController) -> void:
	deck = p_deck
	_build_ui()
	deck.state_changed.connect(refresh)
	refresh()

func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.05, 0.96)
	style.border_color = Color(0.42, 0.51, 0.39, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 2)
	panel.add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	supplies_label = Label.new()
	supplies_label.add_theme_font_size_override("font_size", 12)
	supplies_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.72))
	header.add_child(supplies_label)
	next_label = Label.new()
	next_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	next_label.add_theme_font_size_override("font_size", 10)
	next_label.add_theme_color_override("font_color", Color(0.65, 0.73, 0.63))
	header.add_child(next_label)

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 5)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(cards)
	for index in 4:
		var button := Button.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(_on_card_pressed.bind(index))
		cards.add_child(button)
		card_buttons.append(button)

	message_label = Label.new()
	message_label.add_theme_font_size_override("font_size", 9)
	message_label.add_theme_color_override("font_color", Color(0.78, 0.83, 0.69))
	outer.add_child(message_label)

func _on_card_pressed(index: int) -> void:
	if deck != null:
		deck.select_card(index)

func refresh() -> void:
	if deck == null:
		return
	supplies_label.text = "SUMINISTROS: %d" % deck.get_supplies()
	var next_card := deck.get_next_card()
	next_label.text = "SIGUIENTE: %s" % (next_card.display_name if next_card != null else "—")
	for index in card_buttons.size():
		var button := card_buttons[index]
		if index >= deck.hand.size():
			button.text = "—"
			button.disabled = true
			continue
		var card := deck.hand[index]
		var amount := 1 if card.unit_type == 3 else 5
		button.text = "%s\n%d UNID.\n%d SUM." % [card.display_name, amount, card.cost]
		button.disabled = not deck.can_field_card(card)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.23, 0.31, 0.20, 0.98) if index == deck.selected_index else Color(0.10, 0.15, 0.12, 0.98)
		style.border_color = Color(0.84, 0.86, 0.55) if index == deck.selected_index else Color(0.34, 0.43, 0.32)
		style.set_border_width_all(2 if index == deck.selected_index else 1)
		style.set_corner_radius_all(4)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_stylebox_override("pressed", style)
	message_label.text = deck.last_message
