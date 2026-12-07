class_name PuzzlePanel
extends CanvasLayer
## Base de todas las vistas de puzzle point-and-click. Pausa el juego, oscurece
## el fondo, muestra una tarjeta con título, contenido y mensajes de retroalimentación.
## Los errores nunca penalizan: solo se da una pista amable para reintentar.

signal solved
signal closed

var title_text := "Puzzle"
var card_size := Vector2(1000, 610)
var allow_close := true
var card: Panel
var content: Control
var title: Label
var message: Label
var is_solved := false
var _closing := false


# Arma la tarjeta común, conecta el cierre y llama a build_content() para que el acertijo añada sus controles.
func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.1, 0.05, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	card = UI.panel(UI.CREAM, 32)
	card.size = card_size
	card.position = (Vector2(1280, 720) - card_size) / 2.0
	card.pivot_offset = card_size / 2.0
	root.add_child(card)
	title = UI.label(title_text, 34, UI.ORANGE, 10, UI.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 12)
	title.size = Vector2(card_size.x, 52)
	card.add_child(title)
	if allow_close:
		var x := UI.button("X", UI.RED, 26)
		x.position = Vector2(card_size.x - 78, 14)
		x.custom_minimum_size = Vector2(60, 52)
		x.pressed.connect(close)
		card.add_child(x)
	content = Control.new()
	content.position = Vector2(0, 70)
	content.size = Vector2(card_size.x, card_size.y - 138)
	card.add_child(content)
	message = UI.label("", 24, UI.INK)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.position = Vector2(24, card_size.y - 78)
	message.size = Vector2(card_size.x - 48, 68)
	card.add_child(message)
	build_content()
	card.scale = Vector2(0.75, 0.75)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.18)


## Cada puzzle construye aquí su contenido.
# Cada acertijo redefine este método para colocar su contenido en la tarjeta compartida.
func build_content() -> void:
	pass


func say(text: String, mood := "info") -> void:
	message.text = text
	var col := UI.INK
	if mood == "good":
		col = Color("#2e8b3a")
	elif mood == "bad":
		col = Color("#c0392b")
	message.add_theme_color_override("font_color", col)
	message.pivot_offset = message.size / 2.0
	UI.pop(message, 1.08, 0.25)


# Muestra retroalimentación de error sin dar el ejercicio por terminado.
func wrong(text: String) -> void:
	Audio.play("wrong")
	say(text, "bad")


## Muestra el código obtenido en grande y un botón para continuar.
func show_code_reward(code: String, label_text := "¡Código encontrado!", pos := Vector2(-1, -1)) -> void:
	if pos.x < 0.0:
		pos = Vector2(card_size.x / 2.0 - 250, 10)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.panel_style(UI.GOLD, 24, 5))
	box.position = pos
	box.custom_minimum_size = Vector2(380, 110)
	content.add_child(box)
	var vb := VBoxContainer.new()
	box.add_child(vb)
	var l1 := UI.label(label_text, 24, UI.INK)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l1)
	var l2 := UI.label("  ".join(code.split("")), 52, Color.WHITE, 12, UI.INK)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l2)
	box.pivot_offset = Vector2(190, 55)
	box.scale = Vector2(0.2, 0.2)
	box.create_tween().tween_property(box, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var ok := UI.button("¡Listo!", UI.GREEN, 30)
	ok.position = pos + Vector2(400, 24)
	ok.pressed.connect(succeed)
	content.add_child(ok)


# Marca el panel como resuelto y notifica al nivel mediante una señal.
func succeed() -> void:
	if is_solved:
		return
	is_solved = true
	solved.emit()
	close()


# Gestiona el cierre una sola vez y avisa al nivel que puede reanudar la partida.
func close() -> void:
	if _closing:
		return
	_closing = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2(0.8, 0.8), 0.16)
	tw.tween_property(card, "modulate:a", 0.0, 0.16)
	await tw.finished
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if allow_close and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## Elemento que se arrastra con el mouse (frutas, piedras numeradas).
class Draggable extends Control:
	signal dropped(item: Draggable)
	var data: Variant = null
	var home := Vector2.ZERO
	var locked := false
	var _drag := false
	var _grab := Vector2.ZERO

	func _init(tex: Texture2D, item_size: Vector2, item_data: Variant = null, caption := "") -> void:
		data = item_data
		size = item_size
		custom_minimum_size = item_size
		pivot_offset = item_size / 2.0
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var t := TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size = item_size
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
		if caption != "":
			var l := Label.new()
			l.text = caption
			l.add_theme_font_size_override("font_size", int(item_size.y * 0.5))
			l.add_theme_color_override("font_color", Color.WHITE)
			l.add_theme_constant_override("outline_size", 8)
			l.add_theme_color_override("font_outline_color", Color("#3a2a1e"))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.size = item_size
			l.position.y = -item_size.y * 0.06
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(l)

	# Gestiona el inicio, movimiento y fin del arrastre desde los eventos del ratón.
	func _gui_input(event: InputEvent) -> void:
		if locked:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_drag = true
				_grab = get_local_mouse_position()
				move_to_front()
				scale = Vector2(1.15, 1.15)
				Audio.play("click")
				accept_event()
			elif _drag:
				_drag = false
				scale = Vector2.ONE
				accept_event()
				dropped.emit(self)
		elif event is InputEventMouseMotion and _drag:
			position = get_parent().get_local_mouse_position() - _grab
			accept_event()

	func center() -> Vector2:
		return position + size / 2.0

	func go_home() -> void:
		var tw := create_tween()
		tw.tween_property(self, "position", home, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func snap_to(p: Vector2) -> void:
		locked = true
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		var tw := create_tween()
		tw.tween_property(self, "position", p, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2(1.2, 1.2), 0.08)
		tw.tween_property(self, "scale", Vector2.ONE, 0.12)
