class_name FruitSortPuzzle
extends PuzzlePanel
## Nivel 1 - "Ordena y cuenta": el niño arrastra cada fruta a su cesta
## (clasificación) y luego cuenta cuántas hay en cada una (conteo).
## Las dos cantidades forman el código de la puerta 1.

const FRUITS := ["banana", "mango", "banana", "banana", "mango", "banana", "mango", "banana"]
const ORDER := ["banana", "mango"]

var _baskets: Array[Basket] = []
var _placed := 0
var _phase := "sort"
var _ask_index := 0
var _numpad: HBoxContainer
var _wrong_counts := 0


func _init() -> void:
	title_text = "Ordena y cuenta las frutas de Toto"
	card_size = Vector2(1000, 620)


# Cuenta cuántas piezas de un tipo hay en FRUITS, la lista que usa el acertijo.
static func count_of(kind: String) -> int:
	var n := 0
	for f in FRUITS:
		if f == kind:
			n += 1
	return n


# Forma la clave con el número de bananas seguido del número de mangos.
static func expected_code() -> String:
	return str(count_of("banana")) + str(count_of("mango"))


func build_content() -> void:
	var pile := Panel.new()
	pile.add_theme_stylebox_override("panel", UI.panel_style(Color("#cfe9b0"), 22, 4))
	pile.position = Vector2(60, 0)
	pile.size = Vector2(880, 150)
	content.add_child(pile)
	for i in 2:
		var b := Basket.new(ORDER[i])
		b.position = Vector2(140 + i * 420, 190)
		content.add_child(b)
		_baskets.append(b)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in FRUITS.size():
		var d := PuzzlePanel.Draggable.new(Art.tex(FRUITS[i]), Vector2(76, 76), FRUITS[i])
		d.home = Vector2(90 + i * 104 + rng.randf_range(-8, 8), 34 + rng.randf_range(-14, 14))
		d.position = d.home
		d.rotation = rng.randf_range(-0.3, 0.3)
		d.dropped.connect(_on_dropped)
		content.add_child(d)
	say("Arrastra cada fruta a su cesta con el mouse.")


# Comprueba la cesta en la que se soltó la pieza y solo registra la colocación si corresponde a su tipo.
func _on_dropped(item: PuzzlePanel.Draggable) -> void:
	for b in _baskets:
		if b.get_rect().has_point(item.center()):
			if b.kind == item.data:
				item.rotation = 0.0
				item.snap_to(b.position + b.slot_position(b.items))
				b.items += 1
				_placed += 1
				Audio.play("pickup", -4.0)
				if _placed == FRUITS.size():
					_start_counting()
				else:
					say("¡Bien! Sigue así.", "good")
			else:
				item.go_home()
				wrong("¡Ups! Esa fruta va en la otra cesta. Mira su forma y color.")
			return
	item.go_home()


# Al completar la clasificación, prepara el teclado numérico y empieza las preguntas de conteo.
func _start_counting() -> void:
	_phase = "count"
	Audio.play("correct")
	await UI.delay(self, 0.6)
	_numpad = HBoxContainer.new()
	_numpad.add_theme_constant_override("separation", 10)
	_numpad.position = Vector2(150, 20)
	content.add_child(_numpad)
	for n in range(1, 10):
		var b := UI.button(str(n), UI.BLUE, 32)
		b.custom_minimum_size = Vector2(68, 66)
		b.pressed.connect(_answer.bind(n))
		_numpad.add_child(b)
	_ask()


func _ask() -> void:
	var kind: String = ORDER[_ask_index]
	_baskets[_ask_index].highlight(true)
	if kind == "banana":
		say("¿Cuántas bananas hay en la cesta? Cuéntalas y elige el número.")
	else:
		say("¿Cuántos mangos hay en la cesta? Cuéntalos y elige el número.")


# Comprueba el número elegido para el tipo actual. Al completar ambos conteos muestra la clave y da el acertijo por resuelto.
func _answer(n: int) -> void:
	if _phase != "count":
		return
	var basket := _baskets[_ask_index]
	if n == count_of(basket.kind):
		Audio.play("correct")
		basket.show_count(n)
		basket.highlight(false)
		_ask_index += 1
		_wrong_counts = 0
		if _ask_index >= ORDER.size():
			_phase = "done"
			_numpad.queue_free()
			say("¡Excelente! Hay 5 bananas y 3 mangos.", "good")
			show_code_reward(expected_code())
		else:
			_ask()
	else:
		_wrong_counts += 1
		wrong("¡Casi! Cuenta otra vez, una por una.")
		if _wrong_counts >= 2:
			basket.count_along()


## Atajo para pruebas automáticas: resuelve el puzzle completo.
func auto_solve() -> void:
	succeed()


class Basket extends Control:
	var kind := "banana"
	var items := 0
	var _count_label: Label
	var _glow := false

	func _init(fruit_kind: String) -> void:
		kind = fruit_kind
		size = Vector2(300, 220)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.texture = Art.tex(kind)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.size = Vector2(56, 56)
		icon.position = Vector2(122, 150)
		add_child(icon)
		_count_label = Label.new()
		_count_label.add_theme_font_size_override("font_size", 64)
		_count_label.add_theme_color_override("font_color", Color.WHITE)
		_count_label.add_theme_constant_override("outline_size", 14)
		_count_label.add_theme_color_override("font_outline_color", Color("#3a2a1e"))
		_count_label.position = Vector2(250, -10)
		_count_label.visible = false
		add_child(_count_label)

	func slot_position(i: int) -> Vector2:
		var col := i % 4
		var row := i / 4
		return Vector2(30 + col * 60, 40 + row * 48)

	func highlight(on: bool) -> void:
		_glow = on
		queue_redraw()

	func show_count(n: int) -> void:
		_count_label.text = str(n)
		_count_label.visible = true
		_count_label.pivot_offset = Vector2(20, 40)
		_count_label.scale = Vector2(0.2, 0.2)
		_count_label.create_tween().tween_property(_count_label, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	## Ayuda: resalta las frutas de la cesta una por una para contar juntos.
	func count_along() -> void:
		var fruits: Array = []
		for c in get_parent().get_children():
			if c is PuzzlePanel.Draggable and c.data == kind and c.locked:
				fruits.append(c)
		var tw := create_tween()
		for f in fruits:
			tw.tween_property(f, "scale", Vector2(1.35, 1.35), 0.15)
			tw.tween_callback(func(): Audio.play("dial"))
			tw.tween_property(f, "scale", Vector2.ONE, 0.2)

	func _draw() -> void:
		var ink := Color("#3a2a1e")
		if _glow:
			draw_circle(Vector2(150, 110), 150, Color(1, 0.9, 0.3, 0.35))
		var body := PackedVector2Array([Vector2(10, 60), Vector2(290, 60), Vector2(250, 210), Vector2(50, 210)])
		draw_colored_polygon(body, Color("#c8894a"))
		for i in 6:
			var y := 80.0 + i * 22.0
			var t := (y - 60.0) / 150.0
			draw_line(Vector2(10 + 40 * t, y), Vector2(290 - 40 * t, y), Color("#a86a34"), 4.0)
		for i in 7:
			var x := 40.0 + i * 37.0
			draw_line(Vector2(x, 62), Vector2(150 + (x - 150) * 0.73, 208), Color("#a86a34"), 3.0)
		draw_polyline(PackedVector2Array([Vector2(10, 60), Vector2(290, 60), Vector2(250, 210), Vector2(50, 210), Vector2(10, 60)]), ink, 5.0)
		draw_rect(Rect2(0, 48, 300, 22), Color("#d99a58"))
		draw_rect(Rect2(0, 48, 300, 22), ink, false, 4.0)
		draw_circle(Vector2(150, 178), 34, Color(1, 1, 1, 0.85))
