extends Control

const GAME_SCENE := "res://main.tscn"
const CONFIG_PATH := "user://frente_roto.cfg"
const BG := Color(0.035, 0.047, 0.041, 1.0)
const PANEL := Color(0.075, 0.091, 0.075, 0.97)
const TEXT := Color(0.92, 0.93, 0.83)
const MUTED := Color(0.66, 0.72, 0.63)
const ACCENT := Color(0.76, 0.81, 0.53)

var settings := {"master_volume": 0.8, "camera_sensitivity": 1.0, "show_tutorial": true}
var content: VBoxContainer
var page_title: Label
var page_hint: Label

func _ready() -> void:
	_load_settings()
	_build_shell()
	_show_main()

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		settings.master_volume = float(cfg.get_value("audio", "master_volume", 0.8))
		settings.camera_sensitivity = float(cfg.get_value("gameplay", "camera_sensitivity", 1.0))
		settings.show_tutorial = bool(cfg.get_value("gameplay", "show_tutorial", true))
	_apply_audio()

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", settings.master_volume)
	cfg.set_value("gameplay", "camera_sensitivity", settings.camera_sensitivity)
	cfg.set_value("gameplay", "show_tutorial", settings.show_tutorial)
	cfg.save(CONFIG_PATH)

func _apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		var volume := float(settings.master_volume)
		AudioServer.set_bus_mute(bus, volume <= 0.001)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.001)))

func _build_shell() -> void:
	# Ilustración táctica original a pantalla completa; el velo oscuro mantiene la lectura del menú.
	var battlefield := TextureRect.new()
	battlefield.texture = load("res://assets/menu_battlefield.svg")
	battlefield.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	battlefield.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	battlefield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(battlefield)

	var background := ColorRect.new()
	background.color = Color(0.018, 0.027, 0.022, 0.56)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	# Marco centrado: el menú deja de ocupar todo el ancho de la pantalla.
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_theme_constant_override("margin_left", 18)
	center.add_theme_constant_override("margin_right", 18)
	center.add_theme_constant_override("margin_top", 18)
	center.add_theme_constant_override("margin_bottom", 18)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(520.0, maxf(300.0, get_viewport_rect().size.x - 36.0)), 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.071, 0.058, 0.97), Color(0.31, 0.39, 0.27)))
	center.add_child(panel)

	var margins := MarginContainer.new()
	margins.add_theme_constant_override("margin_left", 26)
	margins.add_theme_constant_override("margin_right", 26)
	margins.add_theme_constant_override("margin_top", 24)
	margins.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margins)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 12)
	margins.add_child(shell)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	shell.add_child(header)
	var insignia := Label.new()
	insignia.text = "FR"
	insignia.add_theme_font_size_override("font_size", 27)
	insignia.add_theme_color_override("font_color", ACCENT)
	header.add_child(insignia)
	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	header.add_child(brand)
	brand.add_child(_label("FRENTE ROTO", 17, TEXT, true))
	brand.add_child(_label("CENTRO DE MANDO  /  ESTRATEGIA TÁCTICA", 9, MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var status := _label("ANDROID  •  v0.6", 9, MUTED)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(status)

	var separator := ColorRect.new()
	separator.color = Color(0.34, 0.42, 0.28, 0.9)
	separator.custom_minimum_size.y = 2
	shell.add_child(separator)

	page_title = _label("", 22, TEXT, true)
	page_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.add_child(page_title)
	page_hint = _label("", 11, MUTED)
	page_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.add_child(page_hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 250
	shell.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)

	var footer_rule := ColorRect.new()
	footer_rule.color = Color(0.20, 0.27, 0.19)
	footer_rule.custom_minimum_size.y = 1
	shell.add_child(footer_rule)
	var footer := HBoxContainer.new()
	shell.add_child(footer)
	var footer_left := _label("FRENTE ROTO  •  PROYECTO EN DESARROLLO", 8, Color(0.47, 0.54, 0.46))
	footer.add_child(footer_left)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	footer.add_child(_label("01 / 06", 8, MUTED))

func _clear_page(title: String, hint: String) -> void:
	for child in content.get_children():
		child.queue_free()
	page_title.text = title
	page_hint.text = hint

func _show_main() -> void:
	_clear_page("LA LÍNEA NO DEBE CAER.", "Dirigí tus escuadrones. Tomá el sector central. Sobreviví al contraataque.")
	_add_spacer(8)
	_add_action("NUEVA PARTIDA", "Comenzar una campaña desde el principio.", _show_campaign, true)
	_add_action("RECONOCIMIENTO 3D  /  PRUEBA VISUAL", "Explorar el nuevo terreno 3D. Prototipo visual; todavía sin combate.", _launch_3d_preview)
	_add_action("CONTINUAR", "Todavía no hay una partida guardada.", _continue_game, false, true)
	_add_action("AJUSTES", "Audio y opciones de juego.", _show_settings)
	_add_action("CRÉDITOS", "Información del proyecto.", _show_credits)
	_add_spacer(4)
	_add_action("SALIR DEL JUEGO", "Cerrar Frente Roto.", func(): get_tree().quit())

func _show_campaign() -> void:
	_clear_page("SELECCIÓN DE CAMPAÑA", "Elegí un teatro de operaciones. Las demás campañas se incorporarán durante el desarrollo.")
	_add_section("CAMPAÑA PRINCIPAL")
	_add_action("01  •  SECTOR CENTRAL", "Disponible  |  Capturá y mantené la zona de contacto.", _show_briefing, true)
	_add_action("02  •  LÍNEA DE SUMINISTROS", "Bloqueada  |  Próximamente.", func(): pass, false, true)
	_add_action("03  •  CONTRAOFENSIVA", "Bloqueada  |  Próximamente.", func(): pass, false, true)
	_add_back()

func _show_briefing() -> void:
	_clear_page("ORDEN DE OPERACIONES  /  01", "SECTOR CENTRAL")
	_add_section("SITUACIÓN")
	_add_paragraph("Las fuerzas enemigas avanzan hacia el cruce central. Tu unidad debe asegurar el sector y sostener la posición frente al contraataque.")
	_add_section("OBJETIVOS")
	_add_paragraph("01  Capturar la zona central.\n02  Mantener el control hasta alcanzar 100 puntos.\n03  Evitar que la fuerza propia sea aniquilada.")
	_add_section("FUERZAS DISPONIBLES")
	_add_paragraph("Fusileros  •  Apoyo de ametralladora  •  Unidad blindada")
	_add_action("DESPLEGAR UNIDADES", "Entrar al campo de batalla.", _launch_game, true)
	_add_back(_show_campaign)

func _show_settings() -> void:
	_clear_page("AJUSTES", "Las opciones se guardan automáticamente en este dispositivo.")
	_add_section("AUDIO")
	var volume_row := HBoxContainer.new()
	content.add_child(volume_row)
	volume_row.add_child(_label("Volumen general", 13, TEXT))
	var volume_value := _label("%d%%" % roundi(float(settings.master_volume) * 100.0), 12, ACCENT, true)
	volume_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume_row.add_child(volume_value)
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = float(settings.master_volume)
	volume.custom_minimum_size.y = 28
	volume.value_changed.connect(func(value: float):
		settings.master_volume = value
		volume_value.text = "%d%%" % roundi(value * 100.0)
		_apply_audio()
		_save_settings()
	)
	content.add_child(volume)
	_add_section("JUGABILIDAD")
	var sensitivity_row := HBoxContainer.new()
	content.add_child(sensitivity_row)
	sensitivity_row.add_child(_label("Sensibilidad de cámara", 13, TEXT))
	var sensitivity_value := _label("%.1fx" % float(settings.camera_sensitivity), 12, ACCENT, true)
	sensitivity_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sensitivity_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sensitivity_row.add_child(sensitivity_value)
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.5
	sensitivity.max_value = 2.0
	sensitivity.step = 0.1
	sensitivity.value = float(settings.camera_sensitivity)
	sensitivity.value_changed.connect(func(value: float):
		settings.camera_sensitivity = value
		sensitivity_value.text = "%.1fx" % value
		_save_settings()
	)
	content.add_child(sensitivity)
	var tutorial := CheckButton.new()
	tutorial.text = "Mostrar ayuda inicial"
	tutorial.button_pressed = bool(settings.show_tutorial)
	tutorial.toggled.connect(func(value: bool):
		settings.show_tutorial = value
		_save_settings()
	)
	content.add_child(tutorial)
	_add_action("RESTABLECER AJUSTES", "Volver a los valores predeterminados.", func():
		settings = {"master_volume": 0.8, "camera_sensitivity": 1.0, "show_tutorial": true}
		_save_settings()
		_apply_audio()
		_show_settings()
	)
	_add_back()

func _show_credits() -> void:
	_clear_page("CRÉDITOS", "FRENTE ROTO  /  ESTRATEGIA TÁCTICA PARA ANDROID")
	_add_paragraph("Proyecto independiente en desarrollo.\n\nMotor: Godot Engine 4.3\nPlataforma objetivo: Android\n\nEsta versión es una base jugable. La campaña, los guardados, las opciones avanzadas y el contenido adicional se desarrollarán por etapas.")
	_add_back()

func _continue_game() -> void:
	_show_main()

func _launch_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)

func _launch_3d_preview() -> void:
	get_tree().change_scene_to_file("res://battlefield_3d.tscn")

func _add_section(value: String) -> void:
	content.add_child(_label(value, 10, ACCENT, true))

func _add_paragraph(value: String) -> void:
	var label := _label(value, 13, MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(label)

func _add_spacer(height: float) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	content.add_child(spacer)

func _add_action(caption: String, description: String, action: Callable, primary: bool = false, disabled: bool = false) -> void:
	var button := Button.new()
	button.text = caption + ("   •   NO DISPONIBLE" if disabled else "")
	button.custom_minimum_size.y = 54
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", TEXT if not disabled else Color(0.43, 0.48, 0.42))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.25, 0.32, 0.21) if primary else PANEL, Color(0.64, 0.71, 0.43) if primary else Color(0.30, 0.38, 0.29)))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.35, 0.43, 0.27), ACCENT))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.18, 0.24, 0.17), ACCENT))
	button.pressed.connect(action)
	content.add_child(button)
	if not description.is_empty():
		var detail := _label(description, 10, MUTED)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.position.x = 8
		content.add_child(detail)

func _add_back(destination: Callable = Callable()) -> void:
	_add_spacer(4)
	var target := destination if destination.is_valid() else Callable(self, "_show_main")
	_add_action("VOLVER", "", target)

func _label(value: String, size: int, color: Color, bold: bool = false) -> Label:
	var result := Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	if bold:
		result.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
		result.add_theme_constant_override("shadow_offset_x", 1)
		result.add_theme_constant_override("shadow_offset_y", 2)
	return result

func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 16
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
