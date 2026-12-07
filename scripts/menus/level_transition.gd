class_name LevelTransition
extends Control
## Escena de transición: aparece al cruzar la puerta de los niveles 1, 2 y 3.
## Resume lo logrado (código obtenido, estrellas, tiempo y lo que se aprendió),
## muestra cuántos números del código final ya tiene el jugador y anuncia el
## siguiente nivel. El botón "Continuar" lleva a la escena de carga.

## Nivel que se acaba de completar (0, 1 o 2).
var level := 0
var _continue: Button


# Prepara la pantalla con los datos del nivel que el jugador acaba de terminar.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	level = clampi(Game.current_level, 0, 2)
	Audio.play("victory")
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_continue()


# Pide a Game cargar el siguiente nivel cuando el jugador confirma.
func _on_continue() -> void:
	if get_tree().current_scene != self:
		return
	Game.goto_level(level + 1)


# Organiza el título, la información educativa, la clave obtenida y el botón para seguir.
func _build() -> void:
	var bg := ShapeLayer.new()
	bg.texture = Art.tex("grass")
	bg.add_dirt_path(PackedVector2Array([Vector2(-20, 700), Vector2(640, 660), Vector2(1300, 700)]), 90.0)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.18, 0.1, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var title := UI.label("¡Nivel %d superado!" % (level + 1), 56, UI.GOLD, 14, UI.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(1280, 0)
	title.position = Vector2(0, 18)
	title.pivot_offset = Vector2(640, 40)
	add_child(title)
	UI.pop(title, 1.15, 0.5)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel_style(UI.CREAM, 28, 5))
	card.custom_minimum_size = Vector2(760, 0)
	card.position = Vector2(260, 104)
	add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	# Código de la puerta, dígito por dígito (cada uno aparece con un rebote).
	var code_row := HBoxContainer.new()
	code_row.alignment = BoxContainer.ALIGNMENT_CENTER
	code_row.add_theme_constant_override("separation", 12)
	vb.add_child(code_row)
	var code_label := UI.label("Código de la puerta:", 28, UI.INK)
	code_row.add_child(code_label)
	var digits: String = Game.SOLUTIONS[level]
	for i in digits.length():
		var d := _digit_box(digits[i])
		code_row.add_child(d)
		d.scale = Vector2.ZERO
		var tw := d.create_tween()
		tw.tween_interval(0.4 + i * 0.25)
		tw.tween_callback(func(): Audio.play("dial"))
		tw.tween_property(d, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Estrellas del nivel (según las pistas usadas) y tiempo.
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 8)
	vb.add_child(star_row)
	var stars := Game.level_stars(level)
	for s in 3:
		var st := UI.tex_rect(Art.tex("star_full" if s < stars else "star_empty"), Vector2(48, 48))
		st.pivot_offset = Vector2(24, 24)
		st.scale = Vector2.ZERO
		star_row.add_child(st)
		var tw := st.create_tween()
		tw.tween_interval(1.0 + s * 0.18)
		tw.tween_property(st, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var secs := int(Game.level_times[level])
	var info := UI.label("Tiempo: %d:%02d   ·   Pistas usadas: %d" % [secs / 60, secs % 60, Game.hints_used[level]], 22, Color("#6b4a2b"))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(info)
	var learned := UI.label("Aprendiste a: " + Game.LEVEL_SKILLS[level].to_lower(), 24, UI.GREEN.darkened(0.35))
	learned.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	learned.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(learned)

	# Avance hacia el código final: 3 casillas, llenas las que ya se consiguieron.
	var progress_row := HBoxContainer.new()
	progress_row.alignment = BoxContainer.ALIGNMENT_CENTER
	progress_row.add_theme_constant_override("separation", 10)
	vb.add_child(progress_row)
	progress_row.add_child(UI.label("Código final:", 24, UI.INK))
	for i in 3:
		var txt: String = Game.SOLUTIONS[i] if i <= level else "??"
		var slot := UI.label(txt, 26, Color.WHITE if i <= level else Color("#9a8a74"), 6 if i <= level else 0, UI.INK)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", UI.panel_style(UI.GREEN if i <= level else Color("#e8dcc0"), 12, 3))
		box.add_child(slot)
		progress_row.add_child(box)
		if i < 2:
			progress_row.add_child(UI.label("-", 26, UI.INK))

	# Siguiente nivel.
	var next := level + 1
	var next_row := HBoxContainer.new()
	next_row.alignment = BoxContainer.ALIGNMENT_CENTER
	next_row.add_theme_constant_override("separation", 12)
	next_row.position = Vector2(0, 552)
	next_row.size = Vector2(1280, 0)
	add_child(next_row)
	next_row.add_child(UI.tex_rect(Art.tex(Game.LEVEL_ICONS[next]), Vector2(56, 56)))
	var next_name: String = ("Sala final" if next == 3 else "Nivel %d" % (next + 1)) + " · " + Game.LEVEL_NAMES[next]
	next_row.add_child(UI.label("Siguiente: " + next_name, 30, Color.WHITE, 10, UI.INK))

	_continue = UI.button("Continuar", UI.GREEN, 32, true)
	_continue.custom_minimum_size = Vector2(300, 0)
	_continue.position = Vector2(490, 622)
	add_child(_continue)
	_continue.pressed.connect(_on_continue)
	_continue.grab_focus.call_deferred()

	# Nico y Toto celebran a los lados.
	_add_character(Art.nico_frames(), "idle_down", Vector2(130, 560), -42)
	_add_character(Art.toto_frames(), "cheer", Vector2(1150, 560), -44)
	var shine := Art.sparkles(14, Color(1, 0.95, 0.5), false)
	shine.position = Vector2(640, 150)
	shine.emitting = true
	add_child(shine)


func _digit_box(ch: String) -> PanelContainer:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UI.panel_style(UI.GOLD, 14, 4))
	box.custom_minimum_size = Vector2(64, 72)
	var l := UI.label(ch, 46, Color.WHITE, 10, UI.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(l)
	box.resized.connect(func(): box.pivot_offset = box.size / 2.0)
	return box


func _add_character(frames: SpriteFrames, anim: String, pos: Vector2, off: float) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.offset = Vector2(0, off)
	s.scale = Vector2(1.6, 1.6)
	s.position = pos
	add_child(s)
	s.play(anim)
	Art.add_bob(s, 8.0, 0.7)
