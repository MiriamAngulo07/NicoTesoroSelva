extends Control
## Pantalla de victoria: cofre abierto, estrellas por nivel (según pistas usadas),
## tiempo total, mensaje educativo y opciones para volver a jugar.

# Construye la pantalla final con el resultado de la partida y conecta los botones de reinicio, créditos y regreso al menú.
func _ready() -> void:
	Audio.play_music("jungle")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ShapeLayer.new()
	bg.texture = Art.tex("cave_floor")
	bg.texture_tint = Color(1.0, 0.86, 0.6)
	add_child(bg)
	var glow := Sprite2D.new()
	glow.texture = Art.glow_texture(512, Color(1, 0.85, 0.35))
	glow.position = Vector2(640, 140)
	glow.scale = Vector2(1.5, 1.0)
	add_child(glow)
	var spin := glow.create_tween().set_loops()
	spin.tween_property(glow, "modulate:a", 0.6, 1.2).set_trans(Tween.TRANS_SINE)
	spin.tween_property(glow, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	var chest := Sprite2D.new()
	chest.texture = Art.tex("chest_open")
	chest.position = Vector2(640, 128)
	chest.scale = Vector2(1.15, 1.15)
	add_child(chest)
	var shine := Art.sparkles(10, Color(1, 0.95, 0.5), false)
	shine.position = Vector2(640, 110)
	shine.emitting = true
	add_child(shine)
	_add_character(Art.nico_frames(), "idle_down", Vector2(170, 330), -42)
	_add_character(Art.toto_frames(), "cheer", Vector2(1080, 330), -44)
	_add_character(Art.lola_frames(), "talk", Vector2(1190, 320), -36)
	var title := UI.label("¡Encontraste el Tesoro!", 54, UI.GOLD, 14, UI.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(1280, 80)
	title.position = Vector2(0, 212)
	add_child(title)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel_style(UI.CREAM, 28, 5))
	card.position = Vector2(230, 300)
	card.custom_minimum_size = Vector2(820, 0)
	add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)
	var delay := 0.6
	for i in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var name_l := UI.label(Game.LEVEL_NAMES[i], 24, UI.INK)
		name_l.custom_minimum_size = Vector2(380, 0)
		row.add_child(name_l)
		var stars := Game.level_stars(i)
		for s in 3:
			var st := UI.tex_rect(Art.tex("star_full" if s < stars else "star_empty"), Vector2(40, 40))
			st.pivot_offset = Vector2(20, 20)
			st.scale = Vector2.ZERO
			row.add_child(st)
			var tw := st.create_tween()
			tw.tween_interval(delay)
			if s < stars:
				tw.tween_callback(func(): Audio.play("dial"))
			tw.tween_property(st, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			delay += 0.15
		vb.add_child(row)
	var secs := int(Game.total_time())
	var hints := 0
	for h in Game.hints_used:
		hints += h
	var info := UI.label("Tiempo total: %d:%02d   ·   Pistas usadas: %d" % [secs / 60, secs % 60, hints], 22, Color("#6b4a2b"))
	vb.add_child(info)
	var msg := UI.label("El verdadero tesoro es aprender a contar, descubrir patrones y resolver problemas.", 19, UI.INK)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(780, 0)
	vb.add_child(msg)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.position = Vector2(0, 640)
	buttons.size = Vector2(1280, 0)
	add_child(buttons)
	var again := UI.button("Jugar otra vez", UI.GREEN, 28, true)
	again.pressed.connect(Game.new_game)
	buttons.add_child(again)
	var credits := UI.button("Créditos", UI.ORANGE, 28, true)
	credits.pressed.connect(Game.show_credits)
	buttons.add_child(credits)
	var menu := UI.button("Menú principal", UI.BLUE, 28, true)
	menu.pressed.connect(Game.go_to_menu)
	buttons.add_child(menu)
	var confetti := CPUParticles2D.new()
	confetti.amount = 80
	confetti.lifetime = 4.0
	confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	confetti.emission_rect_extents = Vector2(660, 4)
	confetti.position = Vector2(640, -10)
	confetti.gravity = Vector2(0, 120)
	confetti.initial_velocity_max = 60
	confetti.angular_velocity_min = -200
	confetti.angular_velocity_max = 200
	confetti.scale_amount_min = 5
	confetti.scale_amount_max = 9
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.35, 0.4))
	g.add_point(0.33, Color(1, 0.85, 0.2))
	g.add_point(0.66, Color(0.3, 0.8, 0.4))
	g.set_color(g.get_point_count() - 1, Color(0.3, 0.6, 1))
	confetti.color_initial_ramp = g
	add_child(confetti)


func _add_character(frames: SpriteFrames, anim: String, pos: Vector2, off: float) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.offset = Vector2(0, off)
	s.scale = Vector2(1.5, 1.5)
	s.position = pos
	add_child(s)
	s.play(anim)
