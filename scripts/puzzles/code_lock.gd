class_name CodeLock
extends PuzzlePanel
## Candado de las puertas: diales numéricos que se giran con clic (▲ / ▼).
## Cada grupo de 2 dígitos lleva el ícono de la pista que lo identifica.

var solution := "00"
var group_icons: Array[Texture2D] = []
var group_captions: Array[String] = []
var hint_line := ""
var _digits: Array[int] = []
var _labels: Array[Label] = []
var _dial_box: HBoxContainer


func _init(code: String, icons: Array[Texture2D], captions: Array[String] = [], hint := "") -> void:
	solution = code
	group_icons = icons
	group_captions = captions
	hint_line = hint
	title_text = "Candado de la puerta"
	card_size = Vector2(980 if code.length() > 2 else 820, 580)


# Compara la clave introducida con la solución exacta, incluido el orden de los dígitos.
static func check(entered: String, expected: String) -> bool:
	return entered == expected


# Une las cifras de los diales para construir la cadena que se va a validar.
func current_code() -> String:
	var s := ""
	for d in _digits:
		s += str(d)
	return s


func build_content() -> void:
	_digits.resize(solution.length())
	_digits.fill(0)
	var groups := solution.length() / 2
	# Fila centrada a lo ancho de la tarjeta (los diales siempre quedan al centro)
	_dial_box = HBoxContainer.new()
	_dial_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_dial_box.add_theme_constant_override("separation", 34)
	_dial_box.position = Vector2(0, 0)
	_dial_box.custom_minimum_size = Vector2(card_size.x, 0)
	content.add_child(_dial_box)
	var per_digit := group_icons.size() == solution.length() and solution.length() > groups
	var digit_captions := per_digit and group_captions.size() == solution.length()
	for g in groups:
		var gv := VBoxContainer.new()
		gv.add_theme_constant_override("separation", 6)
		_dial_box.add_child(gv)
		var head := HBoxContainer.new()
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		head.add_theme_constant_override("separation", 10)
		if per_digit:
			for d in 2:
				var col := VBoxContainer.new()
				col.custom_minimum_size = Vector2(84, 0)
				col.alignment = BoxContainer.ALIGNMENT_CENTER
				var icon := UI.tex_rect(group_icons[g * 2 + d], Vector2(60, 52))
				icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				col.add_child(icon)
				if digit_captions:
					var cap := UI.label(group_captions[g * 2 + d], 20, UI.INK)
					cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					col.add_child(cap)
				head.add_child(col)
		else:
			if g < group_icons.size() and group_icons[g]:
				head.add_child(UI.tex_rect(group_icons[g], Vector2(54, 54)))
			if g < group_captions.size() and group_captions[g] != "":
				head.add_child(UI.label(group_captions[g], 22, UI.INK))
		gv.add_child(head)
		var dials := HBoxContainer.new()
		dials.add_theme_constant_override("separation", 10)
		gv.add_child(dials)
		for d in 2:
			dials.add_child(_make_dial(g * 2 + d))
	var open_btn := UI.button("Abrir", UI.GREEN, 34)
	open_btn.custom_minimum_size = Vector2(220, 64)
	open_btn.position = Vector2(card_size.x / 2.0 - 110, content.size.y - 80)
	open_btn.pressed.connect(_try_open)
	content.add_child(open_btn)
	say(hint_line if hint_line != "" else "Gira los números con las flechas y presiona Abrir.")


func _make_dial(i: int) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	var up := _arrow_button(true)
	up.pressed.connect(func(): _turn(i, 1))
	vb.add_child(up)
	var face := PanelContainer.new()
	var sb := UI.panel_style(Color.WHITE, 14, 4)
	sb.set_content_margin_all(0)
	sb.shadow_size = 3
	face.add_theme_stylebox_override("panel", sb)
	face.custom_minimum_size = Vector2(84, 96)
	var l := UI.label("0", 64, UI.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.add_child(l)
	face.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _turn(i, 1))
	face.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	vb.add_child(face)
	_labels.append(l)
	var down := _arrow_button(false)
	down.pressed.connect(func(): _turn(i, -1))
	vb.add_child(down)
	return vb


## Botón con una flecha dibujada (no depende de que la letra tenga el símbolo).
func _arrow_button(up: bool) -> Button:
	var b := UI.button("", UI.BLUE, 24)
	b.custom_minimum_size = Vector2(84, 46)
	var glyph := ArrowGlyph.new()
	glyph.up = up
	glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(glyph)
	return b


class ArrowGlyph extends Control:
	var up := true

	func _draw() -> void:
		var c := size / 2.0
		var w := 15.0
		var h := 11.0
		var pts: PackedVector2Array
		if up:
			pts = PackedVector2Array([c + Vector2(0, -h), c + Vector2(w, h), c + Vector2(-w, h)])
		else:
			pts = PackedVector2Array([c + Vector2(0, h), c + Vector2(-w, -h), c + Vector2(w, -h)])
		draw_colored_polygon(pts, Color.WHITE)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color("#3a2a1e"), 3.0, true)


# Usa posmod con base diez para que el dial vuelva a cero después de nueve y a nueve antes de cero.
func _turn(i: int, delta: int) -> void:
	if is_solved:
		return
	_digits[i] = posmod(_digits[i] + delta, 10)
	_labels[i].text = str(_digits[i])
	_labels[i].pivot_offset = _labels[i].size / 2.0
	UI.pop(_labels[i], 1.2, 0.15)
	Audio.play("dial")


## Atajo usado por las pruebas automáticas.
func set_code(code: String) -> void:
	for i in code.length():
		_digits[i] = int(code[i])
		_labels[i].text = code[i]


# La respuesta correcta emite solved y cierra el panel. La respuesta incorrecta da retroalimentación y deja intentar otra vez.
func _try_open() -> void:
	if is_solved:
		return
	if check(current_code(), solution):
		Audio.play("correct")
		for l in _labels:
			l.add_theme_color_override("font_color", Color("#2e8b3a"))
		say("¡Clic! ¡La puerta se abre!", "good")
		is_solved = true
		await UI.delay(self, 1.0)
		solved.emit()
		close()
	else:
		UI.shake(_dial_box, 14)
		wrong("Ese no es el código. ¡Mira tus pistas e inténtalo otra vez!")
