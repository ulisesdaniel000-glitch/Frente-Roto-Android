extends Control

const GAME_SCENE := "res://main.tscn"

var _start_button: Button

func _ready() -> void:
	_build_screen()

func _build_screen() -> void:
	var background := ColorRect.new()
	background.color = Color(0.035, 0.047, 0.041, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var top_rule := ColorRect.new()
	top_rule.color = Color(0.58, 0.62, 0.39, 0.9)
	top_rule.position = Vector2(0, 0)
	top_rule.size = Vector2(0, 4)
	top_rule.anchor_right = 1.0
	add_child(top_rule)

	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 34)
	margins.add_theme_constant_override("margin_right", 34)
	margins.add_theme_constant_override("margin_top", 24)
	margins.add_theme_constant_override("margin_bottom", 20)
	add_child(margins)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margins.add_child(page)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	page.add_child(header)
	var insignia := Label.new()
	insignia.text = "FR"
	insignia.add_theme_font_size_override("font_size", 25)
	insignia.add_theme_color_override("font_color", Color(0.82, 0.83, 0.59))
	insignia.add_theme_constant_override("outline_size", 2)
	insignia.add_theme_color_override("font_outline_color", Color(0.08, 0.11, 0.08))
	header.add_child(insignia)
	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	header.add_child(brand)
	var brand_name := _label("FRENTE ROTO", 16, Color(0.91, 0.92, 0.82), true)
	brand.add_child(brand_name)
	brand.add_child(_label("CENTRO DE MANDO  /  ESTRATEGIA TÁCTICA", 10, Color(0.56, 0.62, 0.51)))

	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_spacer)
	header.add_child(_label("BUILD 0.5  •  ANDROID", 10, Color(0.59, 0.65, 0.53)))

	var upper_space := Control.new()
	upper_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(upper_space)

	var eyebrow := _label("TEATRO DE OPERACIONES  /  MODO CAMPAÑA", 11, Color(0.72, 0.77, 0.56), true)
	page.add_child(eyebrow)
	var title := _label("LA LÍNEA\nNO DEBE CAER.", 42, Color(0.94, 0.93, 0.82), true)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	page.add_child(title)
	var subtitle := _label("Dirigí tus escuadrones. Tomá el sector central. Sobreviví al contraataque.", 15, Color(0.68, 0.72, 0.64))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(subtitle)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.075, 0.091, 0.075, 0.96), Color(0.34, 0.41, 0.29, 0.9)))
	page.add_child(panel)
	var mission := VBoxContainer.new()
	mission.add_theme_constant_override("separation", 8)
	panel.add_child(mission)
	mission.add_child(_label("OPERACIÓN  /  01", 10, Color(0.75, 0.79, 0.55), true))
	mission.add_child(_label("SECTOR CENTRAL", 21, Color(0.91, 0.92, 0.82), true))
	var objective := _label("OBJETIVO PRINCIPAL\nCapturar y mantener la zona de contacto mientras reducís la fuerza enemiga.", 13, Color(0.69, 0.74, 0.65))
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission.add_child(objective)
	var divider := ColorRect.new()
	divider.color = Color(0.27, 0.34, 0.25)
	divider.custom_minimum_size.y = 1
	mission.add_child(divider)
	mission.add_child(_label("FUERZAS DISPONIBLES  •  FUSILEROS  /  APOYO MG  /  BLINDADOS", 10, Color(0.59, 0.66, 0.54)))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	page.add_child(actions)
	_start_button = _button("INICIAR OPERACIÓN", true)
	_start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_button.pressed.connect(_start_operation)
	actions.add_child(_start_button)
	var controls_button := _button("CONTROLES", false)
	controls_button.custom_minimum_size.x = 130
	controls_button.pressed.connect(_show_controls)
	actions.add_child(controls_button)

	var lower_space := Control.new()
	lower_space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(lower_space)

	var footer := HBoxContainer.new()
	page.add_child(footer)
	footer.add_child(_label("FRENTE ROTO  •  PROTOTIPO EN DESARROLLO", 9, Color(0.47, 0.54, 0.46)))
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	var exit_button := Button.new()
	exit_button.text = "SALIR"
	exit_button.flat = true
	exit_button.add_theme_font_size_override("font_size", 10)
	exit_button.add_theme_color_override("font_color", Color(0.65, 0.69, 0.61))
	exit_button.pressed.connect(func() -> void: get_tree().quit())
	footer.add_child(exit_button)

func _label(value: String, font_size: int, color: Color, bold: bool = false) -> Label:
	var result := Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	if bold:
		result.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		result.add_theme_constant_override("shadow_offset_x", 1)
		result.add_theme_constant_override("shadow_offset_y", 2)
	return result

func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 15
	style.content_margin_bottom = 15
	return style

func _button(caption: String, primary: bool) -> Button:
	var result := Button.new()
	result.text = caption
	result.custom_minimum_size.y = 54
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_size_override("font_size", 13)
	result.add_theme_color_override("font_color", Color(0.95, 0.95, 0.84) if primary else Color(0.78, 0.82, 0.72))
	var normal := _panel_style(Color(0.34, 0.40, 0.25) if primary else Color(0.10, 0.14, 0.11), Color(0.69, 0.73, 0.48) if primary else Color(0.34, 0.42, 0.32))
	var hover := _panel_style(Color(0.43, 0.50, 0.30) if primary else Color(0.16, 0.22, 0.16), Color(0.82, 0.85, 0.61))
	var pressed := _panel_style(Color(0.23, 0.29, 0.19), Color(0.82, 0.85, 0.61))
	result.add_theme_stylebox_override("normal", normal)
	result.add_theme_stylebox_override("hover", hover)
	result.add_theme_stylebox_override("pressed", pressed)
	result.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return result

func _start_operation() -> void:
	_start_button.disabled = true
	_start_button.text = "DESPLEGANDO..."
	get_tree().change_scene_to_file(GAME_SCENE)

func _show_controls() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "ÓRDENES DE CAMPO"
	dialog.dialog_text = "SELECCIÓN\nTocá un soldado o tanque azul para seleccionar su escuadrón. Usá TODOS o CAJA para seleccionar varios.\n\nÓRDENES\nMOVER: desplazar escuadrones. ATACAR: asalto directo. PATRULLAR: alternar entre dos posiciones. DEFENDER: buscar cobertura. REPLEGAR: volver a la retaguardia.\n\nCÁMARA\nArrastrá con un dedo para mover el mapa. Usá dos dedos para acercar o alejar. El minimapa permite cambiar rápidamente de sector."
	dialog.confirmed.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(560, 440))
