class_name DialogBox
extends CanvasLayer
## Cuadro de diálogo con retrato, nombre y texto que aparece letra por letra.
## Se avanza con clic, E o Espacio.

signal finished

var _panel: PanelContainer
var _portrait: TextureRect
var _name: Label
var _text: Label
var _arrow: Label
var _lines: Array = []
var _index := 0
var _typing := false
var _tween: Tween
var is_open := false


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UI.panel_style(UI.CREAM, 26, 5))
	_panel.position = Vector2(150, 540)
	_panel.custom_minimum_size = Vector2(980, 160)
	_panel.size = Vector2(980, 160)
	add_child(_panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	_panel.add_child(hb)
	var frame := PanelContainer.new()
	var sb := UI.panel_style(Color("#b8e08f"), 60, 4)
	sb.set_content_margin_all(6)
	sb.shadow_size = 0
	frame.add_theme_stylebox_override("panel", sb)
	hb.add_child(frame)
	_portrait = UI.tex_rect(null, Vector2(110, 110))
	frame.add_child(_portrait)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	_name = UI.label("", 26, UI.ORANGE, 6, UI.INK)
	vb.add_child(_name)
	_text = UI.label("", 26, UI.INK)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(780, 90)
	vb.add_child(_text)
	_arrow = UI.label("▶ clic / E", 18, Color(0.5, 0.4, 0.3))
	_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(_arrow)
	_panel.visible = false


# Recibe un turno de diálogo y prepara las líneas que se mostrarán en orden.
func show_lines(speaker: String, lines: Array) -> void:
	_lines = lines
	_index = 0
	_name.text = speaker
	_portrait.texture = Art.portrait(speaker)
	_panel.visible = true
	is_open = true
	_panel.pivot_offset = Vector2(490, 160)
	_panel.scale = Vector2(0.85, 0.85)
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.15)
	_show_current()


func _show_current() -> void:
	_text.text = String(_lines[_index])
	_text.visible_ratio = 0.0
	_typing = true
	_arrow.modulate.a = 0.0
	Audio.play("parrot" if _name.text == "Lola" and _index == 0 else "talk", -8.0)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_text, "visible_ratio", 1.0, _text.text.length() * 0.025)
	_tween.tween_callback(_done_typing)


func _done_typing() -> void:
	_typing = false
	_arrow.modulate.a = 1.0


# Avanza a la siguiente línea o concluye el diálogo cuando termina la lista.
func _advance() -> void:
	if _typing:
		_tween.kill()
		_text.visible_ratio = 1.0
		_done_typing()
		return
	_index += 1
	if _index >= _lines.size():
		_panel.visible = false
		is_open = false
		finished.emit()
	else:
		_show_current()


# Procesa el control de avance mientras el diálogo está abierto.
func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	var go := event.is_action_pressed("interact")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		go = true
	if go:
		get_viewport().set_input_as_handled()
		_advance()
