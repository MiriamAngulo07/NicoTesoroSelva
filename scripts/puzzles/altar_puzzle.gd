class_name AltarPuzzle
extends PuzzlePanel
## Nivel 3 - "El altar de los animales": cada estatua del templo vale un número
## (pistas del escenario). El niño resuelve una suma y una resta con dibujos.
## Los dos resultados forman el código de la puerta 3.

const CLUES := {"jaguar": 2, "toucan": 3, "frog": 4}
const CLUE_NAMES := {"jaguar": "Jaguar", "toucan": "Tucán", "frog": "Rana dorada"}
const EQUATIONS := [
	{"terms": ["jaguar", "toucan", "frog"], "ops": ["+", "+"]},
	{"terms": ["frog", "jaguar"], "ops": ["-"]},
]

var _answers: Array[int] = [-1, -1]
var _done: Array[bool] = [false, false]
var _boxes: Array[Label] = []
var _box_panels: Array[PanelContainer] = []
var _selected := 0
var _pad: Control


func _init() -> void:
	title_text = "El altar de los animales"
	card_size = Vector2(1060, 630)


# Usa los valores de CLUES y los operadores de la ecuación para obtener el resultado correcto.
static func evaluate(eq: Dictionary) -> int:
	var terms: Array = eq["terms"]
	var ops: Array = eq["ops"]
	var total: int = CLUES[terms[0]]
	for i in ops.size():
		var v: int = CLUES[terms[i + 1]]
		total = total + v if ops[i] == "+" else total - v
	return total


# Une los resultados de las dos operaciones en el orden en que aparecen.
static func expected_code() -> String:
	return str(evaluate(EQUATIONS[0])) + str(evaluate(EQUATIONS[1]))


static func animal_icon(animal: String) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = Art.tex("statue_" + animal)
	at.region = Rect2(0, 0, 108, 100)
	return at


func build_content() -> void:
	# Libreta con las pistas encontradas en el templo
	var book := PanelContainer.new()
	book.add_theme_stylebox_override("panel", UI.panel_style(Color("#f3e2b8"), 18, 4))
	book.position = Vector2(26, 0)
	book.custom_minimum_size = Vector2(280, 400)
	content.add_child(book)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	book.add_child(bv)
	bv.add_child(UI.label("Libreta de Nico", 24, UI.ORANGE, 6, UI.INK))
	for animal in ["jaguar", "toucan", "frog"]:
		var row := HBoxContainer.new()
		row.add_child(UI.tex_rect(animal_icon(animal), Vector2(76, 70)))
		var v: int = CLUES[animal]
		var txt := VBoxContainer.new()
		txt.add_child(UI.label("%s = %d" % [CLUE_NAMES[animal], v], 22, UI.INK))
		txt.add_child(UI.label("● ".repeat(v), 20, Color("#c0392b")))
		row.add_child(txt)
		bv.add_child(row)
	# Ecuaciones con dibujos
	for e in EQUATIONS.size():
		var eq: Dictionary = EQUATIONS[e]
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hb.position = Vector2(340, 4 + e * 118)
		content.add_child(hb)
		var terms: Array = eq["terms"]
		var ops: Array = eq["ops"]
		for i in terms.size():
			hb.add_child(UI.tex_rect(animal_icon(terms[i]), Vector2(92, 86)))
			if i < ops.size():
				hb.add_child(_big("+" if ops[i] == "+" else "−"))
		hb.add_child(_big("="))
		var box := PanelContainer.new()
		box.custom_minimum_size = Vector2(90, 90)
		box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var l := UI.label("?", 56, UI.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(l)
		box.gui_input.connect(_on_box_input.bind(e))
		hb.add_child(box)
		_boxes.append(l)
		_box_panels.append(box)
	# Teclado numérico
	_pad = Control.new()
	_pad.position = Vector2(340, 250)
	content.add_child(_pad)
	for n in 10:
		var b := UI.button(str(n), UI.BLUE, 30)
		b.custom_minimum_size = Vector2(60, 60)
		b.position = Vector2(n * 66, 0)
		b.pressed.connect(_type.bind(n))
		_pad.add_child(b)
	var clear := UI.button("Borrar", UI.ORANGE, 26)
	clear.position = Vector2(0, 78)
	clear.pressed.connect(func(): _type(-1))
	_pad.add_child(clear)
	var check := UI.button("Comprobar", UI.GREEN, 30)
	check.position = Vector2(430, 74)
	check.pressed.connect(_check)
	_pad.add_child(check)
	_select(0)
	say("Mira tu libreta, elige una casilla y escribe el resultado.")


func _big(t: String) -> Label:
	var l := UI.label(t, 54, UI.INK)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(36, 86)
	return l


func _on_box_input(event: InputEvent, e: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(e)


# Cambia la casilla activa para que el teclado numérico escriba en ella.
func _select(e: int) -> void:
	if _done[e]:
		e = 1 - e
	_selected = e
	for i in 2:
		var col := Color.WHITE
		var border := UI.INK
		if _done[i]:
			col = Color("#c9f2b4")
		elif i == _selected:
			col = Color("#fff3b0")
			border = UI.ORANGE
		var sb := UI.panel_style(col, 16, 5)
		sb.border_color = border
		sb.set_content_margin_all(0)
		sb.shadow_size = 3
		_box_panels[i].add_theme_stylebox_override("panel", sb)


# Copia el número seleccionado a la respuesta de la casilla activa.
func _type(n: int) -> void:
	if _done[_selected]:
		return
	_answers[_selected] = n
	_boxes[_selected].text = "?" if n < 0 else str(n)
	if n >= 0:
		Audio.play("dial")
		UI.pop(_boxes[_selected], 1.2)
		if not _done[1 - _selected] and _answers[1 - _selected] < 0:
			_select(1 - _selected)


# Valida cada operación por separado. Conserva los aciertos y permite corregir las casillas incorrectas.
func _check() -> void:
	if _answers[0] < 0 and not _done[0] or _answers[1] < 0 and not _done[1]:
		say("Escribe un número en cada casilla.")
		return
	var all_ok := true
	for e in 2:
		if _done[e]:
			continue
		if _answers[e] == evaluate(EQUATIONS[e]):
			_done[e] = true
			_boxes[e].add_theme_color_override("font_color", Color("#2e8b3a"))
		else:
			all_ok = false
			_answers[e] = -1
			_boxes[e].text = "?"
			UI.shake(_box_panels[e], 10)
	_select(_selected)
	if all_ok:
		Audio.play("correct")
		_pad.queue_free()
		say("¡El altar brilla! Los números son 9 y 2.", "good")
		show_code_reward(expected_code(), "¡Código del altar!", Vector2(400, 260))
	else:
		wrong("Revisa la libreta: suma o resta lo que vale cada animal.")
