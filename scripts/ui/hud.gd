class_name Hud
extends CanvasLayer
## HUD: casillas de los códigos obtenidos (agrupadas por nivel con su ícono),
## objetivo actual, botón de pista y botón de pausa. Íconos grandes y texto corto.

signal hint_pressed
signal pause_pressed

const GROUP_ICONS := ["icon_leaf", "icon_wave", "icon_temple"]

var _slots: Array[Label] = []
var _groups: Array[Control] = []
var _objective: Label
var _objective_panel: PanelContainer
var _level_label: Label


# Construye los elementos persistentes del nivel, como el objetivo, los códigos y los botones.
func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# --- Panel de códigos
	var codes_panel := PanelContainer.new()
	codes_panel.add_theme_stylebox_override("panel", UI.panel_style(Color(1, 0.97, 0.86, 0.94), 20, 4))
	codes_panel.position = Vector2(14, 12)
	root.add_child(codes_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	codes_panel.add_child(vb)
	vb.add_child(UI.label("Códigos del tesoro", 18, UI.INK))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	for g in 3:
		var group := HBoxContainer.new()
		group.add_theme_constant_override("separation", 3)
		group.add_child(UI.tex_rect(Art.tex(GROUP_ICONS[g]), Vector2(34, 34)))
		for d in 2:
			var slot := PanelContainer.new()
			var sb := UI.panel_style(Color.WHITE, 8, 3)
			sb.set_content_margin_all(0)
			sb.shadow_size = 0
			slot.add_theme_stylebox_override("panel", sb)
			slot.custom_minimum_size = Vector2(32, 40)
			var l := UI.label("?", 26, Color(0.6, 0.55, 0.5))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slot.add_child(l)
			group.add_child(slot)
			_slots.append(l)
		hb.add_child(group)
		_groups.append(group)
	# --- Objetivo
	_objective_panel = PanelContainer.new()
	_objective_panel.add_theme_stylebox_override("panel", UI.panel_style(Color(0.2, 0.42, 0.24, 0.9), 16, 4))
	_objective_panel.position = Vector2(14, 118)
	root.add_child(_objective_panel)
	_objective = UI.label("", 22, Color.WHITE, 6, UI.INK)
	_objective_panel.add_child(_objective)
	# --- Nombre del nivel
	_level_label = UI.label("", 20, Color.WHITE, 6, UI.INK)
	_level_label.position = Vector2(560, 14)
	_level_label.size = Vector2(500, 30)
	root.add_child(_level_label)
	# --- Botones: pista y pausa
	var hint_btn := UI.button("Pista", UI.GOLD, 24)
	hint_btn.icon = Art.tex("icon_hint")
	hint_btn.expand_icon = true
	hint_btn.add_theme_constant_override("icon_max_width", 34)
	hint_btn.position = Vector2(1000, 14)
	hint_btn.custom_minimum_size = Vector2(150, 58)
	hint_btn.pressed.connect(func(): hint_pressed.emit())
	root.add_child(hint_btn)
	var pause_btn := UI.button("II", UI.BLUE, 28)
	pause_btn.position = Vector2(1170, 14)
	pause_btn.custom_minimum_size = Vector2(92, 58)
	pause_btn.pressed.connect(func(): pause_pressed.emit())
	root.add_child(pause_btn)
	refresh_codes()


func set_level_name(text: String) -> void:
	_level_label.text = text


# Actualiza el texto de la tarea según el estado de la misión.
func set_objective(text: String) -> void:
	if _objective.text == text:
		return
	_objective.text = text
	_objective_panel.pivot_offset = Vector2(20, 20)
	UI.pop(_objective_panel, 1.06, 0.3)


# Vuelve a mostrar los fragmentos de código registrados en el progreso.
func refresh_codes() -> void:
	for g in 3:
		var code: String = Game.codes[g]
		for d in 2:
			var l := _slots[g * 2 + d]
			if code.length() == 2:
				l.text = code[d]
				l.add_theme_color_override("font_color", UI.INK)
			else:
				l.text = "?"
				l.add_theme_color_override("font_color", Color(0.6, 0.55, 0.5))
		_groups[g].modulate = Color.WHITE if (g == Game.current_level or code.length() == 2) else Color(1, 1, 1, 0.6)


## Animación de los dígitos que "vuelan" a sus casillas.
# Actualiza el HUD al revelar el fragmento obtenido en un nivel.
func reveal_code(level: int, code: String) -> void:
	refresh_codes()
	for d in 2:
		var l := _slots[level * 2 + d]
		l.text = code[d]
		l.pivot_offset = l.size / 2.0
		l.scale = Vector2(2.4, 2.4)
		var tw := l.create_tween()
		tw.tween_interval(0.25 * d)
		tw.tween_callback(func(): Audio.play("dial"))
		tw.tween_property(l, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
