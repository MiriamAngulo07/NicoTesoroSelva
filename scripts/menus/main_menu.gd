extends Control
## Menú principal: Jugar / Continuar, Cómo jugar, Opciones (volumen y pantalla
## completa) y Salir. Fondo animado con la selva, Nico y sus amigos.

var _menu: VBoxContainer
var _options: PanelContainer
var _howto: PanelContainer


# Al entrar en la escena, inicia la música y construye la pantalla. Los paneles se guardan en variables para alternar su visibilidad.
func _ready() -> void:
	Audio.play_music("jungle")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_logo()
	_build_menu()
	_options = _build_options()
	_howto = _build_howto()
	var footer := UI.label("UTP · FISC · Animación y Producción Digital · Proyecto Semestral · 2026", 16, Color.WHITE, 5, UI.INK)
	footer.position = Vector2(20, 690)
	add_child(footer)


# Coloca la decoración y los personajes que forman el fondo animado del menú.
func _build_background() -> void:
	var bg := ShapeLayer.new()
	bg.texture = Art.tex("grass")
	bg.add_dirt_path(PackedVector2Array([Vector2(-20, 690), Vector2(400, 640), Vector2(880, 660), Vector2(1300, 620)]), 80.0)
	add_child(bg)
	var scene := Node2D.new()
	scene.y_sort_enabled = true
	add_child(scene)
	var layout := [["tree_big", Vector2(80, 300)], ["tree_palm", Vector2(230, 250)], ["tree_big2", Vector2(1060, 260)],
			["tree_palm", Vector2(1210, 330)], ["tree_big", Vector2(380, 200)], ["tree_big2", Vector2(900, 200)],
			["bush_flowers", Vector2(140, 520)], ["bush", Vector2(1150, 540)], ["rock", Vector2(330, 560)],
			["fern", Vector2(980, 520)], ["flowers", Vector2(560, 600)], ["flowers", Vector2(760, 590)]]
	for item in layout:
		var n := Props.prop(item[0], item[1], Vector2.ZERO, 36.0)
		scene.add_child(n)
		Art.add_sway(n.get_node("Sprite"), 0.02)
	var nico := AnimatedSprite2D.new()
	nico.sprite_frames = Art.nico_frames()
	nico.offset = Vector2(0, -42)
	nico.scale = Vector2(1.6, 1.6)
	nico.position = Vector2(250, 700)
	scene.add_child(nico)
	nico.play("idle_down")
	var toto := AnimatedSprite2D.new()
	toto.sprite_frames = Art.toto_frames()
	toto.offset = Vector2(0, -44)
	toto.scale = Vector2(1.3, 1.3)
	toto.position = Vector2(1030, 700)
	scene.add_child(toto)
	toto.play("idle")
	var lola := AnimatedSprite2D.new()
	lola.sprite_frames = Art.lola_frames()
	lola.offset = Vector2(0, -36)
	lola.scale = Vector2(1.3, 1.3)
	lola.position = Vector2(1170, 660)
	scene.add_child(lola)
	lola.play("talk")
	for i in 4:
		var b := Props.Butterfly.new()
		b.position = Vector2(200 + i * 280, 420 + (i % 2) * 120)
		add_child(b)
		b.z_index = 0
	var leaves := CPUParticles2D.new()
	leaves.amount = 18
	leaves.lifetime = 9.0
	leaves.preprocess = 9.0
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(700, 10)
	leaves.position = Vector2(640, -20)
	leaves.gravity = Vector2(10, 30)
	leaves.initial_velocity_min = 10
	leaves.initial_velocity_max = 40
	leaves.angular_velocity_min = -90
	leaves.angular_velocity_max = 90
	leaves.scale_amount_min = 5
	leaves.scale_amount_max = 9
	leaves.color = Color(0.45, 0.78, 0.32)
	add_child(leaves)


# Coloca el logo del juego sobre el fondo.
func _build_logo() -> void:
	var logo := UI.tex_rect(Art.tex("logo"), Vector2(700, 213))
	logo.position = Vector2(290, 8)
	add_child(logo)
	var tw := logo.create_tween().set_loops()
	tw.tween_property(logo, "position:y", 18.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(logo, "position:y", 8.0, 1.6).set_trans(Tween.TRANS_SINE)


# Crea la columna vertical y decide sus botones con Game.has_progress(). Cada señal pressed queda conectada a la función que se ejecutará al pulsar.
func _build_menu() -> void:
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	_menu.position = Vector2(470, 245)
	_menu.custom_minimum_size = Vector2(340, 0)
	add_child(_menu)
	if Game.has_progress():
		var cont := UI.button("Continuar", UI.GREEN, 34, true)
		cont.pressed.connect(Game.continue_game)
		_menu.add_child(cont)
		var newg := UI.button("Nueva partida", UI.ORANGE, 30, true)
		newg.pressed.connect(Game.new_game)
		_menu.add_child(newg)
	else:
		var play := UI.button("Jugar", UI.GREEN, 38, true)
		play.pressed.connect(Game.new_game)
		_menu.add_child(play)
	var how := UI.button("Cómo jugar", UI.BLUE, 30, true)
	how.pressed.connect(func(): _show(_howto))
	_menu.add_child(how)
	var opt := UI.button("Opciones", UI.BLUE, 30, true)
	opt.pressed.connect(func(): _show(_options))
	_menu.add_child(opt)
	# Créditos y Salir van en la misma fila para que el menú no crezca hacia abajo.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_menu.add_child(row)
	var credits := UI.button("Créditos", UI.ORANGE, 26, true)
	credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits.pressed.connect(Game.show_credits)
	row.add_child(credits)
	var quit := UI.button("Salir", UI.RED, 26, true)
	quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit.pressed.connect(func(): get_tree().quit())
	row.add_child(quit)
	_menu.get_child(0).grab_focus.call_deferred()


# Construye la tarjeta común de los paneles y devuelve tanto el panel exterior como la columna donde se colocan sus controles.
func _card(title_text: String) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.panel_style(UI.CREAM, 30, 6))
	p.custom_minimum_size = Vector2(640, 0)
	p.position = Vector2(320, 150)
	p.visible = false
	add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	var t := UI.label(title_text, 40, UI.ORANGE, 10, UI.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	return [p, vb]


# Cada control toma su valor inicial de Game. Los deslizadores y el interruptor notifican sus cambios mediante señales.
func _build_options() -> PanelContainer:
	var parts := _card("Opciones")
	var vb: VBoxContainer = parts[1]
	vb.add_child(_slider_row("Música", Game.music_volume, _on_music))
	vb.add_child(_slider_row("Efectos", Game.sfx_volume, _on_sfx))
	# Interruptor grande y legible (el CheckButton por defecto se veía casi blanco).
	var fs := UI.button("", UI.BLUE, 28, true)
	fs.toggle_mode = true
	fs.button_pressed = Game.fullscreen
	_style_fullscreen(fs)
	fs.toggled.connect(_on_fullscreen_toggled.bind(fs))
	vb.add_child(fs)
	var back := UI.button("Volver", UI.GREEN, 30, true)
	back.pressed.connect(_on_options_back)
	vb.add_child(back)
	return parts[0]


func _on_fullscreen_toggled(on: bool, b: Button) -> void:
	_on_fullscreen(on)
	_style_fullscreen(b)


# Sincroniza el texto del botón con su estado y explica la limitación del juego incrustado en el editor.
func _style_fullscreen(b: Button) -> void:
	b.text = "Pantalla completa: " + ("SÍ" if b.button_pressed else "NO") + "  (F11)"
	if Game.is_embedded():
		b.tooltip_text = "Dentro del editor de Godot no se puede; en el .exe sí funciona."


# Actualiza el volumen global de música y aplica el valor a los canales de audio.
func _on_music(v: float) -> void:
	Game.music_volume = v
	Game.apply_settings()


# Aplica el volumen de efectos y reproduce una muestra para que el jugador escuche el cambio.
func _on_sfx(v: float) -> void:
	Game.sfx_volume = v
	Game.apply_settings()
	Audio.play("pickup")


func _on_fullscreen(on: bool) -> void:
	Game.fullscreen = on
	Game.apply_settings()


# Guarda los ajustes y vuelve a mostrar la columna principal.
func _on_options_back() -> void:
	Game.save_data()
	_show(null)


func _slider_row(text: String, value: float, cb: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	var l := UI.label(text, 28, UI.INK)
	l.custom_minimum_size = Vector2(150, 0)
	hb.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(380, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(cb)
	hb.add_child(s)
	return hb


# Crea la tarjeta que explica los controles de teclado y ratón.
func _build_howto() -> PanelContainer:
	var parts := _card("Cómo jugar")
	var vb: VBoxContainer = parts[1]
	var lines := [
		"Flechas  o  W A S D : mover a Nico",
		"E  o  Espacio : hablar, sacudir arbustos y abrir puertas",
		"Mouse : resolver los puzzles (arrastrar y hacer clic)",
		"Botón Pista (o tecla H) : ayuda de Toto o Lola",
		"Esc : pausa  ·  F11 : pantalla completa",
		"Junta los 3 códigos y abre el cofre del tesoro.",
		"¡Usa pocas pistas para ganar 3 estrellas!",
	]
	for t in lines:
		var l := UI.label(t, 24, UI.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(600, 0)
		vb.add_child(l)
	var back := UI.button("Volver", UI.GREEN, 30, true)
	back.pressed.connect(func(): _show(null))
	vb.add_child(back)
	return parts[0]


# El argumento indica qué tarjeta se muestra. Si es null, oculta ambas tarjetas, muestra el menú y devuelve el foco al primer botón.
func _show(panel: PanelContainer) -> void:
	_options.visible = panel == _options
	_howto.visible = panel == _howto
	_menu.visible = panel == null
	if panel:
		panel.pivot_offset = Vector2(320, 200)
		UI.pop(panel, 1.05, 0.25)
	else:
		_menu.get_child(0).grab_focus()
