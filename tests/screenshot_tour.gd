extends Node
## Recorrido automático que toma capturas de pantalla de cada parte del juego
## (para la documentación y el material de marketing).
## Ejecutar:  Godot.exe --path . res://tests/screenshot_tour.tscn -- --out=C:/ruta/capturas

var out_dir := "user://capturas"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.save_path = "user://tour_progreso.cfg"
	Game.codes = ["", "", ""]
	Game.hints_used = [0, 0, 0, 0]
	await secs(0.5)
	await _menu()
	await _level_1()
	await _level_2()
	await _level_3()
	await _final()
	await _victory()
	await _flow_scenes()
	print("CAPTURAS LISTAS en ", out_dir)
	get_tree().quit()


func secs(t: float) -> void:
	await get_tree().create_timer(t).timeout


func close_dialogs(lvl) -> void:
	for i in 40:
		if lvl.dialog.is_open:
			lvl.dialog._advance()
		await secs(0.06)


func shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(file_name + ".png"))
	print("  captura: ", file_name)


func spawn(path: String) -> Node:
	var s: Node = load(path).instantiate()
	add_child(s)
	return s


func _menu() -> void:
	var m = spawn(Game.MENU_SCENE)
	await secs(1.2)
	await shot("01_menu_principal")
	m._show(m._howto)
	await secs(0.5)
	await shot("02_como_jugar")
	m._show(m._options)
	await secs(0.5)
	await shot("03_opciones")
	m.queue_free()
	await secs(0.2)


func _level_1() -> void:
	var lvl = spawn(Game.LEVEL_SCENES[0])
	await secs(0.75)
	await shot("04_nivel1_tarjeta_titulo")
	await secs(2.6)
	await shot("05_nivel1_dialogo_intro")
	await close_dialogs(lvl)
	await secs(0.3)
	lvl.talked = true
	lvl.update_objective()
	lvl.nico.position = Vector2(300, 480)
	lvl.nico.facing = "up"
	for b in lvl.bushes:
		b.set_hint(true)
	await secs(0.8)
	await shot("06_nivel1_exploracion")
	lvl.say("Toto", ["¡Hola! Soy Toto. ¡El viento tiró mis 8 frutas por toda la selva!"], lvl.toto)
	await secs(1.6)
	await shot("07_nivel1_dialogo_toto")
	lvl.dialog._advance()
	await secs(0.3)
	lvl.debug_stage("collected")
	var p := FruitSortPuzzle.new()
	lvl.add_child(p)
	await secs(0.6)
	await shot("08_puzzle_frutas_ordenar")
	var n := 0
	for c in p.content.get_children():
		if c is PuzzlePanel.Draggable and n < 8:
			var target = p._baskets[0] if c.data == "banana" else p._baskets[1]
			c.position = target.position + Vector2(100, 100)
			p._on_dropped(c)
			n += 1
	await secs(1.2)
	p._answer(5)
	await secs(0.2)
	await shot("09_puzzle_frutas_contar")
	p._answer(3)
	await secs(1.0)
	await shot("10_puzzle_frutas_codigo")
	p.queue_free()
	lvl.debug_stage("sorted")
	var lock := CodeLock.new("53", lvl.tex_list(["banana", "mango"]), ["Bananas", "Mangos"], "¿Cuántas bananas y cuántos mangos guardaste?")
	lvl.add_child(lock)
	await secs(0.6)
	lock.set_code("53")
	await shot("11_candado_nivel1")
	lock.queue_free()
	lvl.nico.position = Vector2(980, 330)
	lvl.nico.facing = "up"
	lvl.unlock_gate(lvl.gate, "53")
	await secs(1.7)
	await shot("12_nivel1_puerta_abierta")
	lvl.pause_menu.open()
	await secs(0.3)
	await shot("13_menu_pausa")
	lvl.pause_menu.close()
	lvl.queue_free()
	await secs(0.3)


func _level_2() -> void:
	var lvl = spawn(Game.LEVEL_SCENES[1])
	await secs(3.4)
	await close_dialogs(lvl)
	lvl.talked = true
	lvl.update_objective()
	lvl.nico.position = Vector2(400, 470)
	lvl.nico.facing = "side"
	await secs(0.5)
	await shot("14_nivel2_rio")
	lvl.debug_stage("collected")
	var p := BridgePuzzle.new(lvl.stones)
	lvl.add_child(p)
	await secs(0.6)
	for c in p._candidates:
		if int(c.data) == 8:
			c.position = p._slots[0].position
			p._on_dropped(c)
	await secs(0.9)
	await shot("15_puzzle_puente")
	p.queue_free()
	lvl.debug_stage("repaired")
	lvl.nico.position = Vector2(650, 470)
	await secs(0.4)
	await shot("16_nivel2_puente_reparado")
	var lock2 := CodeLock.new("85", lvl.tex_list(["stone_gold", "stone_gold"]), ["Arriba", "Abajo"], "¿Qué piedras doradas pusiste en el puente? Primero la de arriba.")
	lvl.add_child(lock2)
	await secs(0.6)
	lock2.set_code("85")
	await shot("16b_candado_nivel2")
	lock2.queue_free()
	lvl.queue_free()
	await secs(0.3)


func _level_3() -> void:
	var lvl = spawn(Game.LEVEL_SCENES[2])
	await secs(3.4)
	await close_dialogs(lvl)
	lvl.nico.position = Vector2(230, 520)
	lvl.nico.facing = "up"
	lvl._read_statue("jaguar")
	await secs(1.8)
	await shot("17_nivel3_estatua")
	await close_dialogs(lvl)
	lvl.debug_stage("clues")
	lvl.nico.position = Vector2(700, 600)
	await secs(0.5)
	await shot("18_nivel3_templo")
	var p := AltarPuzzle.new()
	lvl.add_child(p)
	await secs(0.6)
	p._select(0)
	p._type(9)
	await secs(0.3)
	await shot("19_puzzle_altar")
	p.queue_free()
	lvl.queue_free()
	await secs(0.3)


func _final() -> void:
	Game.codes = ["53", "85", "92"]
	var lvl = spawn(Game.LEVEL_SCENES[3])
	await secs(0.8)
	await shot("20_sala_final_titulo")
	await secs(2.5)
	await close_dialogs(lvl)
	await secs(0.3)
	var lock := CodeLock.new(Game.final_code(), lvl.tex_list(["icon_leaf", "icon_wave", "icon_temple"]),
			["Nivel 1", "Nivel 2", "Nivel 3"], "Copia tus 6 números: hoja, ola y templo.")
	lvl.add_child(lock)
	await secs(0.6)
	lock.set_code("538592")
	await shot("21_candado_final")
	lock.queue_free()
	lvl.debug_stage("open")
	lvl.nico.position = Vector2(640, 430)
	lvl.nico.facing = "up"
	await secs(0.6)
	await shot("22_cofre_revelado")
	lvl._open_chest()
	await secs(1.4)
	await shot("23_cofre_abierto")
	lvl.queue_free()
	await secs(0.3)


func _victory() -> void:
	Game.hints_used = [0, 1, 0, 3]
	Game.level_times = [95.0, 130.0, 160.0, 40.0]
	var v = spawn(Game.VICTORY_SCENE)
	await secs(2.6)
	await shot("24_victoria")
	v.queue_free()


## Escenas de carga, transición y créditos.
func _flow_scenes() -> void:
	seed(7)
	Game.current_level = 0
	var ld = spawn(Game.LOADING_SCENE)
	await secs(1.1)
	await shot("25_carga_nivel1")
	ld.queue_free()
	await secs(0.3)
	Game.current_level = 2
	ld = spawn(Game.LOADING_SCENE)
	await secs(1.6)
	await shot("26_carga_nivel3")
	ld.queue_free()
	await secs(0.3)
	Game.hints_used = [0, 1, 0, 0]
	Game.level_times = [95.0, 130.0, 160.0, 40.0]
	Game.current_level = 0
	var tr = spawn(Game.TRANSITION_SCENE)
	await secs(2.2)
	await shot("27_transicion_nivel1")
	tr.queue_free()
	await secs(0.3)
	Game.current_level = 1
	tr = spawn(Game.TRANSITION_SCENE)
	await secs(2.2)
	await shot("28_transicion_nivel2")
	tr.queue_free()
	await secs(0.3)
	var cr = spawn(Game.CREDITS_SCENE)
	await secs(0.3)
	cr._roll.position.y = 40.0
	await secs(0.2)
	await shot("29_creditos_equipo")
	cr._roll.position.y = -560.0
	await secs(0.2)
	await shot("30_creditos_universidad")
	cr.queue_free()
