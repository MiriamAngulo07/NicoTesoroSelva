extends Node
## Tráiler automático del juego (unos 50 s). Se graba con el Movie Maker de Godot:
##   Godot.exe --path . --write-movie trailer.avi --fixed-fps 30 res://tests/trailer.tscn
## Recorre los momentos clave: explorar, ordenar frutas, armar el puente, el altar
## y el cofre del tesoro, con textos animados y la música del juego.

var _layer: CanvasLayer
var _fade: ColorRect
var _caption: PanelContainer
var _caption_label: Label
var _scene: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.save_path = "user://trailer_progreso.cfg"
	Game.codes = ["", "", ""]
	Game.hints_used = [0, 0, 0, 0]
	# El tráiler controla sus propias escenas: se bloquea el cambio automático de
	# escena (por ejemplo, a la pantalla de victoria al abrir el cofre).
	Game._changing = true
	_build_overlay()
	# Seguro: el tráiler nunca debe grabar más de 75 s de juego.
	get_tree().create_timer(75.0).timeout.connect(func(): print("TRAILER: tiempo limite alcanzado"); get_tree().quit())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots(a.substr(8))
	for step in ["_intro", "_nivel1", "_nivel2", "_nivel3", "_final", "_cierre"]:
		print("TRAILER: ", step, " t=", Time.get_ticks_msec())
		await call(step)
	print("TRAILER: fin")
	get_tree().quit()


# ------------------------------------------------------------------ utilidades
## Solo para revisar el tráiler: guarda una captura cada 4,5 s.
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var n := 0
	while true:
		await secs(4.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("t%02d.jpg" % n), 0.8)
		n += 1


func secs(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _build_overlay() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 95
	add_child(_layer)
	_caption = PanelContainer.new()
	var sb := UI.panel_style(UI.GOLD, 34, 6)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 10
	sb.content_margin_bottom = 14
	_caption.add_theme_stylebox_override("panel", sb)
	_caption_label = UI.label("", 46, Color.WHITE, 12, UI.INK)
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_child(_caption_label)
	_caption.modulate.a = 0.0
	_layer.add_child(_caption)
	_fade = ColorRect.new()
	_fade.color = Color("#1d3b22")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 1.0
	_layer.add_child(_fade)


func caption(text: String, y := 598.0) -> void:
	_caption_label.text = text
	await get_tree().process_frame
	_caption.reset_size()
	_caption.position = Vector2((1280 - _caption.size.x) / 2.0, y + 40)
	_caption.pivot_offset = _caption.size / 2.0
	_caption.scale = Vector2(0.8, 0.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_caption, "modulate:a", 1.0, 0.3)
	tw.tween_property(_caption, "position:y", y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_caption, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_caption() -> void:
	create_tween().tween_property(_caption, "modulate:a", 0.0, 0.25)


func fade_in(t := 0.5) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, t)
	await tw.finished


func fade_out(t := 0.45) -> void:
	hide_caption()
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, t)
	await tw.finished


func spawn(path: String) -> Node:
	if _scene and is_instance_valid(_scene):
		_scene.queue_free()
		await get_tree().process_frame
	get_tree().paused = false
	_scene = load(path).instantiate()
	add_child(_scene)
	return _scene


func close_dialogs(lvl) -> void:
	for i in 12:
		if lvl.dialog.is_open:
			lvl.dialog._advance()
		await get_tree().process_frame


## Camina con el teclado simulado: primero en horizontal y luego en vertical.
func walk(nico: Nico, target: Vector2) -> void:
	var dx := target.x - nico.position.x
	if absf(dx) > 4.0:
		var a := "move_right" if dx > 0.0 else "move_left"
		Input.action_press(a)
		await secs(absf(dx) / Nico.SPEED)
		Input.action_release(a)
	var dy := target.y - nico.position.y
	if absf(dy) > 4.0:
		var b := "move_down" if dy > 0.0 else "move_up"
		Input.action_press(b)
		await secs(absf(dy) / Nico.SPEED)
		Input.action_release(b)


## Arrastra un elemento de puzzle hasta una posición (animación) y lo suelta.
func drag(item: PuzzlePanel.Draggable, target: Vector2, t := 0.35) -> void:
	item.move_to_front()
	item.scale = Vector2(1.15, 1.15)
	var tw := item.create_tween()
	tw.tween_property(item, "position", target, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	item.scale = Vector2.ONE


# ------------------------------------------------------------------ escenas
func _intro() -> void:
	await spawn(Game.MENU_SCENE)
	await fade_in(0.8)
	await secs(0.6)
	caption("¡Ayuda a Nico a encontrar el tesoro del abuelo!")
	await secs(3.6)
	await fade_out()


func _nivel1() -> void:
	var lvl = await spawn(Game.LEVEL_SCENES[0])
	lvl.talked = true
	lvl.update_objective()
	lvl.nico.position = Vector2(600, 430)
	await fade_in()
	await secs(1.2)
	caption("Explora la selva")
	await walk(lvl.nico, Vector2(694, 318))
	await secs(0.2)
	var target: Interactable = lvl.nico.nearest_interactable()
	if target:
		target.interact(lvl.nico)
	await secs(0.9)
	for c in lvl.world.get_children():
		if c is Pickup and not c._taken and c.position.distance_to(lvl.nico.position) < 220.0:
			await walk(lvl.nico, c.position + Vector2(0, 4))
			break
	await secs(0.4)
	lvl.debug_stage("collected")
	caption("Ordena y cuenta las frutas")
	await secs(1.6)
	hide_caption()
	await secs(0.35)
	var p := FruitSortPuzzle.new()
	lvl.add_child(p)
	await secs(0.5)
	var items: Array = []
	for c in p.content.get_children():
		if c is PuzzlePanel.Draggable:
			items.append(c)
	for c in items:
		var b = p._baskets[0] if c.data == "banana" else p._baskets[1]
		await drag(c, b.position + Vector2(100, 100), 0.22)
		p._on_dropped(c)
	await secs(1.0)
	p._answer(5)
	await secs(0.6)
	p._answer(3)
	await secs(1.6)
	p.queue_free()
	hide_caption()
	lvl.nico.position = Vector2(980, 340)
	lvl.nico.facing = "up"
	lvl.unlock_gate(lvl.gate, Game.SOLUTIONS[0])
	await secs(2.2)
	await fade_out()


func _nivel2() -> void:
	var lvl = await spawn(Game.LEVEL_SCENES[1])
	lvl.talked = true
	lvl.debug_stage("collected")
	lvl.nico.position = Vector2(470, 470)
	lvl.nico.facing = "side"
	await fade_in()
	await secs(1.0)
	caption("Descubre el patrón")
	await secs(1.6)
	hide_caption()
	await secs(0.35)
	var p := BridgePuzzle.new(lvl.stones)
	lvl.add_child(p)
	await secs(0.5)
	for c in p._candidates:
		if int(c.data) == 8:
			await drag(c, p._slots[0].position, 0.45)
			p._on_dropped(c)
	await secs(0.8)
	for c in p._candidates:
		if int(c.data) == 5:
			await drag(c, p._slots[1].position, 0.45)
			p._on_dropped(c)
	await secs(1.8)
	p.queue_free()
	caption("¡y arma el puente!")
	lvl._repair_bridge()
	await secs(1.6)
	await close_dialogs(lvl)
	await secs(0.2)
	await walk(lvl.nico, Vector2(800, 470))
	await secs(0.4)
	await fade_out()


func _nivel3() -> void:
	var lvl = await spawn(Game.LEVEL_SCENES[2])
	lvl.debug_stage("clues")
	lvl.nico.position = Vector2(560, 640)
	await fade_in()
	await secs(1.0)
	caption("Usa las pistas del templo")
	await walk(lvl.nico, Vector2(700, 600))
	await secs(0.4)
	caption("Suma y resta con las pistas")
	await secs(1.4)
	hide_caption()
	await secs(0.35)
	var p := AltarPuzzle.new()
	lvl.add_child(p)
	await secs(0.6)
	p._select(0)
	await secs(0.5)
	p._type(9)
	await secs(0.6)
	p._type(2)
	await secs(0.6)
	p._check()
	await secs(2.0)
	p.queue_free()
	await fade_out()


func _final() -> void:
	Game.codes = ["53", "85", "92"]
	var lvl = await spawn(Game.LEVEL_SCENES[3])
	lvl.nico.position = Vector2(640, 600)
	lvl.nico.facing = "up"
	await fade_in()
	caption("Junta los 6 números")
	await secs(2.0)
	await close_dialogs(lvl)
	await secs(0.3)
	await close_dialogs(lvl)
	hide_caption()
	await secs(0.35)
	var lock := CodeLock.new(Game.final_code(), lvl.tex_list(["icon_leaf", "icon_wave", "icon_temple"]),
			["Nivel 1", "Nivel 2", "Nivel 3"], "Copia tus 6 números: hoja, ola y templo.")
	lvl.add_child(lock)
	await secs(0.5)
	var code := Game.final_code()
	for i in code.length():
		for k in int(code[i]):
			lock._turn(i, 1)
			await secs(0.045)
	await secs(0.3)
	lock._try_open()
	await secs(1.4)
	await close_dialogs(lvl)
	hide_caption()
	await lvl.gate.open()
	lvl._glow.modulate.a = 0.9
	lvl.chest_area.enabled = true
	await close_dialogs(lvl)
	lvl.nico.can_move = true
	await walk(lvl.nico, Vector2(640, 420))
	caption("¡Abre el cofre del tesoro!", 560)
	lvl._open_chest()
	await secs(2.4)
	await close_dialogs(lvl)
	await secs(0.6)
	await fade_out()


func _cierre() -> void:
	if _scene and is_instance_valid(_scene):
		_scene.queue_free()
	var card := Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#1f3a25")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(bg)
	var glow := Sprite2D.new()
	glow.texture = Art.glow_texture(512, Color(1, 0.85, 0.35))
	glow.position = Vector2(640, 250)
	glow.scale = Vector2(1.8, 1.0)
	glow.modulate.a = 0.5
	card.add_child(glow)
	var logo := UI.tex_rect(Art.tex("logo"), Vector2(760, 231))
	logo.position = Vector2(260, 120)
	card.add_child(logo)
	var l1 := UI.label("¡Aprende jugando!", 52, UI.GOLD, 12, UI.INK)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.size = Vector2(1280, 70)
	l1.position = Vector2(0, 390)
	card.add_child(l1)
	var l2 := UI.label("Gratis para PC con Windows · itch.io", 34, Color.WHITE, 8, UI.INK)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.size = Vector2(1280, 50)
	l2.position = Vector2(0, 470)
	card.add_child(l2)
	var l3 := UI.label("Proyecto 2 · Animación y Producción Digital · UTP · 2026", 24, Color("#d9e8cf"))
	l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l3.size = Vector2(1280, 40)
	l3.position = Vector2(0, 640)
	card.add_child(l3)
	var cl := CanvasLayer.new()
	cl.layer = 80
	add_child(cl)
	cl.add_child(card)
	for i in 3:
		var a := AnimatedSprite2D.new()
		a.sprite_frames = [Art.nico_frames(), Art.toto_frames(), Art.lola_frames()][i]
		a.offset = Vector2(0, [-42, -44, -36][i])
		a.scale = Vector2(1.5, 1.5)
		a.position = [Vector2(180, 690), Vector2(1080, 690), Vector2(1190, 650)][i]
		card.add_child(a)
		a.play(["walk_down", "cheer", "talk"][i])
	Audio.play("victory")
	await fade_in(0.5)
	UI.pop(logo, 1.08, 0.6)
	await secs(4.5)
	await fade_out(0.8)
	await secs(0.3)
