extends Node
## Pruebas automáticas del prototipo.
## Ejecutar:  Godot_console.exe --headless --path . res://tests/test_runner.tscn
## Opcional:  -- --report=C:/ruta/reporte.txt

var _ok := 0
var _fail := 0
var _log: PackedStringArray = []


func check(cond: bool, test_name: String) -> void:
	if cond:
		_ok += 1
		_log.append("[OK]    " + test_name)
	else:
		_fail += 1
		_log.append("[FALLA] " + test_name)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func secs(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	Game.save_path = "user://test_progreso.cfg"
	Game.codes = ["", "", ""]
	Game.hints_used = [0, 0, 0, 0]
	Game.unlocked_level = 0
	await frames(2)
	_test_logic()
	await _test_scenes()
	await _test_level_1()
	await _test_level_2()
	await _test_level_3()
	await _test_final_room()
	get_tree().paused = false
	for l in _log:
		print(l)
	var summary := "RESULTADO: %d pruebas correctas, %d fallas" % [_ok, _fail]
	print(summary)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--report="):
			var f := FileAccess.open(a.substr(9), FileAccess.WRITE)
			if f:
				f.store_string("\n".join(_log) + "\n" + summary + "\n")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_progreso.cfg"))
	for p in Audio.get_children():
		if p is AudioStreamPlayer:
			p.stop()
	await secs(0.3)
	get_tree().quit(0 if _fail == 0 else 1)


# --------------------------------------------------------------- LÓGICA
func _test_logic() -> void:
	check(FruitSortPuzzle.count_of("banana") == 5 and FruitSortPuzzle.count_of("mango") == 3,
			"Puzzle 1: hay 5 bananas y 3 mangos para ordenar")
	check(FruitSortPuzzle.expected_code() == Game.SOLUTIONS[0], "Puzzle 1: el conteo produce el código de la puerta 1 (53)")
	check(BridgePuzzle.missing_value(BridgePuzzle.ROWS[0]) == 8, "Puzzle 2: 2, 4, 6, ?, 10 -> falta el 8")
	check(BridgePuzzle.missing_value(BridgePuzzle.ROWS[1]) == 5, "Puzzle 2: 20, 15, 10, ?, 0 -> falta el 5")
	check(BridgePuzzle.missing_value([-1, 3, 5]) == 1, "Puzzle 2: detecta un hueco al inicio de la serie")
	check(BridgePuzzle.expected_code() == Game.SOLUTIONS[1], "Puzzle 2: las piedras doradas forman el código 85")
	check(BridgePuzzle.DEFAULT_STONES.has(8) and BridgePuzzle.DEFAULT_STONES.has(5), "Puzzle 2: las respuestas están entre las piedras del nivel")
	check(BridgePuzzle.step_text(BridgePuzzle.ROWS[0]) == "+2" and BridgePuzzle.step_text(BridgePuzzle.ROWS[1]) == "−5",
			"Puzzle 2: muestra el patrón (+2 y −5)")
	check(AltarPuzzle.evaluate(AltarPuzzle.EQUATIONS[0]) == 9, "Puzzle 3: jaguar + tucán + rana = 2 + 3 + 4 = 9")
	check(AltarPuzzle.evaluate(AltarPuzzle.EQUATIONS[1]) == 2, "Puzzle 3: rana − jaguar = 4 − 2 = 2")
	check(AltarPuzzle.expected_code() == Game.SOLUTIONS[2], "Puzzle 3: el altar produce el código 92")
	check(Game.final_code() == "538592", "Puerta 4: el código completo es 53-85-92")
	check(CodeLock.check("53", "53") and not CodeLock.check("35", "53"), "Candado: acepta solo el código exacto (el orden importa)")
	check(Game.stars_for(0) == 3 and Game.stars_for(1) == 2 and Game.stars_for(2) == 2 and Game.stars_for(5) == 1,
			"Estrellas: 0 pistas = 3, 1-2 pistas = 2, 3+ pistas = 1")
	Game.codes = ["53", "85", ""]
	Game.hints_used = [1, 0, 2, 0]
	Game.unlocked_level = 2
	check(Game.save_data() == OK, "Guardado: escribe el archivo de progreso")
	Game.codes = ["", "", ""]
	Game.unlocked_level = 0
	Game.load_data()
	check(Game.codes[1] == "85" and Game.unlocked_level == 2 and Game.hints_used[2] == 2, "Guardado: recupera códigos, nivel y pistas")
	Game.codes = ["", "", ""]
	Game.hints_used = [0, 0, 0, 0]
	Game.unlocked_level = 0


# --------------------------------------------------------------- ESCENAS
func _test_scenes() -> void:
	var paths := [Game.MENU_SCENE] + Game.LEVEL_SCENES + [Game.VICTORY_SCENE, Game.LOADING_SCENE,
			Game.TRANSITION_SCENE, Game.CREDITS_SCENE]
	for path in paths:
		var packed: PackedScene = load(path)
		check(packed != null, "Escena existe: " + str(path))
		if packed == null:
			continue
		var s := packed.instantiate()
		add_child(s)
		await frames(8)
		check(is_instance_valid(s) and s.is_inside_tree(), "Escena se instancia y corre: " + str(path))
		if s is LevelBase:
			check(s.nico != null and s.hud != null and s.dialog != null and s.pause_menu != null,
					"Nivel tiene Nico, HUD, diálogo y pausa: " + str(path))
		s.queue_free()
		await frames(2)
	await _test_flow_scenes()


## Escenas de carga, transición y créditos (requisitos mínimos del semestral).
func _test_flow_scenes() -> void:
	# Carga: debe cargar el nivel pedido en segundo plano y llenar la barra.
	Game.current_level = 1
	var loading: LoadingScreen = load(Game.LOADING_SCENE).instantiate()
	add_child(loading)
	await frames(2)
	check(loading.target_path == Game.LEVEL_SCENES[1], "Carga: prepara la escena del nivel elegido")
	await secs(LoadingScreen.MIN_TIME + 1.2)
	check(loading._done, "Carga: la barra llega al 100 % y el nivel queda cargado")
	check(loading.loaded_scene != null and loading.loaded_scene.resource_path == Game.LEVEL_SCENES[1], "Carga: el nivel quedó en memoria para entrar sin esperas")
	loading.queue_free()
	await frames(2)
	# Transición: muestra el código del nivel que se acaba de pasar.
	Game.current_level = 0
	var tr: LevelTransition = load(Game.TRANSITION_SCENE).instantiate()
	add_child(tr)
	await frames(4)
	check(tr.level == 0 and _has_text(tr, "¡Nivel 1 superado!"), "Transición: anuncia el nivel superado")
	check(_has_text(tr, "Siguiente: Nivel 2 · " + Game.LEVEL_NAMES[1]), "Transición: anuncia el siguiente nivel")
	check(_has_text(tr, "5") and _has_text(tr, "3"), "Transición: muestra los dígitos del código 53")
	tr.queue_free()
	await frames(2)
	# Créditos: aparecen los cinco integrantes y el profesor.
	var cr: CreditsScreen = load(Game.CREDITS_SCENE).instantiate()
	add_child(cr)
	await frames(4)
	var all_names := true
	for m in CreditsScreen.TEAM:
		all_names = all_names and _has_text(cr, m[0])
	check(all_names and CreditsScreen.TEAM.size() == 5, "Créditos: aparecen los 5 integrantes del equipo")
	check(_has_text(cr, "Ing. Samuel Jiménez"), "Créditos: aparece el profesor")
	var y0: float = cr._roll.position.y
	await secs(0.5)
	check(cr._roll.position.y < y0, "Créditos: el texto sube por la pantalla")
	cr.queue_free()
	await frames(2)
	Game.current_level = 0


func _has_text(root: Node, text: String) -> bool:
	if root is Label and (root as Label).text == text:
		return true
	for c in root.get_children():
		if _has_text(c, text):
			return true
	return false


func _pickups(lvl: LevelBase) -> Array:
	var out: Array = []
	for c in lvl.world.get_children():
		if c is Pickup and not c._taken:
			out.append(c)
	return out


func _bushes_with_items(lvl: LevelBase) -> Array:
	var out: Array = []
	for c in lvl.world.get_children():
		if c is HidingBush and c.has_item():
			out.append(c)
	return out


# --------------------------------------------------------------- NIVEL 1
func _test_level_1() -> void:
	var lvl: LevelBase = load(Game.LEVEL_SCENES[0]).instantiate()
	add_child(lvl)
	await frames(4)
	var visible_items := _pickups(lvl).size()
	var hidden_items := _bushes_with_items(lvl).size()
	check(visible_items == 4 and hidden_items == 4, "Nivel 1: 4 frutas a la vista y 4 escondidas en arbustos")
	var first: Pickup = _pickups(lvl)[0]
	first._on_body_entered(lvl.nico)
	var bush0: HidingBush = _bushes_with_items(lvl)[0]
	bush0._on_interact()
	check(not first._taken and not bush0.searched, "Nivel 1: sin hablar con Toto no se recogen frutas ni se sacuden arbustos")
	lvl.talked = true
	first._on_body_entered(lvl.nico)
	check(first._taken, "Nivel 1: después de hablar con Toto sí se recogen las frutas")
	for p in _pickups(lvl):
		p.collect()
	for b in _bushes_with_items(lvl):
		b.shake()
	await secs(0.8)
	for p in _pickups(lvl):
		p.collect()
	await frames(2)
	check(lvl.fruits == 8, "Nivel 1: al recoger todo se cuentan 8 frutas")
	var puzzle := FruitSortPuzzle.new()
	lvl.add_child(puzzle)
	await frames(3)
	var wrong_done := false
	for c in puzzle.content.get_children():
		if c is PuzzlePanel.Draggable:
			var target: FruitSortPuzzle.Basket = puzzle._baskets[0] if c.data == "banana" else puzzle._baskets[1]
			if not wrong_done:
				var other: FruitSortPuzzle.Basket = puzzle._baskets[1] if c.data == "banana" else puzzle._baskets[0]
				c.position = other.position + Vector2(100, 100)
				puzzle._on_dropped(c)
				check(not c.locked, "Puzzle 1: una fruta en la cesta equivocada no se acepta")
				wrong_done = true
			c.position = target.position + Vector2(100, 100)
			puzzle._on_dropped(c)
	check(puzzle._placed == 8, "Puzzle 1: las 8 frutas quedan clasificadas")
	await secs(0.9)
	puzzle._answer(4)
	check(puzzle._ask_index == 0, "Puzzle 1: contar mal (4 bananas) no avanza")
	puzzle._answer(5)
	puzzle._answer(3)
	check(puzzle._phase == "done", "Puzzle 1: contar bien (5 y 3) completa el puzzle")
	puzzle.queue_free()
	lvl.sorted = true
	await _test_lock(lvl, Game.SOLUTIONS[0], "35")
	await lvl.unlock_gate(lvl.gate, Game.SOLUTIONS[0])
	check(lvl.gate.is_open and Game.codes[0] == "53" and Game.unlocked_level >= 1, "Nivel 1: la puerta se abre y guarda el código 53")
	lvl.queue_free()
	await frames(2)


func _test_lock(lvl: Node, code: String, wrong_code: String) -> void:
	var icons: Array[Texture2D] = []
	var lock := CodeLock.new(code, icons)
	lvl.add_child(lock)
	await frames(4)
	lock.set_code(wrong_code)
	lock._try_open()
	check(not lock.is_solved, "Candado %s: rechaza el código %s" % [code, wrong_code])
	lock.set_code(code)
	lock._try_open()
	check(lock.is_solved, "Candado %s: acepta el código correcto" % code)
	lock.queue_free()
	await frames(2)


# --------------------------------------------------------------- NIVEL 2
func _test_level_2() -> void:
	var lvl: LevelBase = load(Game.LEVEL_SCENES[1]).instantiate()
	add_child(lvl)
	await frames(4)
	check(_pickups(lvl).size() == 3 and _bushes_with_items(lvl).size() == 2, "Nivel 2: 3 piedras a la vista y 2 escondidas")
	var s0: Pickup = _pickups(lvl)[0]
	s0._on_body_entered(lvl.nico)
	lvl._on_bridge()
	await frames(2)
	check(not s0._taken and lvl.puzzle == null, "Nivel 2: sin hablar con Lola no se recogen piedras ni se abre el puente")
	lvl.talked = true
	for p in _pickups(lvl):
		p.collect()
	for b in _bushes_with_items(lvl):
		b.shake()
	await secs(0.8)
	for p in _pickups(lvl):
		p.collect()
	await frames(2)
	var got: Array = lvl.stones.duplicate()
	got.sort()
	check(got == [3, 5, 7, 8, 9], "Nivel 2: se recogen las 5 piedras numeradas (3, 5, 7, 8, 9)")
	var puzzle := BridgePuzzle.new(lvl.stones)
	lvl.add_child(puzzle)
	await frames(3)
	var by_value := {}
	for c in puzzle._candidates:
		by_value[int(c.data)] = c
	var d7: PuzzlePanel.Draggable = by_value[7]
	d7.position = puzzle._slots[0].position
	puzzle._on_dropped(d7)
	check(not puzzle._row_done[0], "Puzzle 2: la piedra 7 no completa 2, 4, 6, ?, 10")
	var d8: PuzzlePanel.Draggable = by_value[8]
	d8.position = puzzle._slots[0].position
	puzzle._on_dropped(d8)
	var d5: PuzzlePanel.Draggable = by_value[5]
	d5.position = puzzle._slots[1].position
	puzzle._on_dropped(d5)
	check(puzzle._row_done[0] and puzzle._row_done[1], "Puzzle 2: las piedras 8 y 5 reparan las dos filas")
	puzzle.queue_free()
	lvl.debug_stage("repaired")
	await frames(3)
	check(not is_instance_valid(lvl._gap_wall) or lvl._gap_wall.is_queued_for_deletion(), "Nivel 2: el puente reparado deja cruzar el río")
	await _test_lock(lvl, Game.SOLUTIONS[1], "58")
	await lvl.unlock_gate(lvl.gate, Game.SOLUTIONS[1])
	check(Game.codes[1] == "85", "Nivel 2: la puerta guarda el código 85")
	lvl.queue_free()
	await frames(2)


# --------------------------------------------------------------- NIVEL 3
func _test_level_3() -> void:
	var lvl: LevelBase = load(Game.LEVEL_SCENES[2]).instantiate()
	add_child(lvl)
	await frames(4)
	lvl._on_statue("jaguar")
	await frames(2)
	check(lvl.clues.is_empty(), "Nivel 3: sin escuchar a Lola no se leen las estatuas")
	lvl.talked = true
	for a in ["jaguar", "toucan", "frog"]:
		lvl._read_statue(a)
		await frames(2)
	check(lvl.clues.size() == 3, "Nivel 3: se leen las 3 estatuas (pistas del escenario)")
	var puzzle := AltarPuzzle.new()
	lvl.add_child(puzzle)
	await frames(3)
	puzzle._select(0)
	puzzle._type(8)
	puzzle._select(1)
	puzzle._type(2)
	puzzle._check()
	check(not puzzle._done[0] and puzzle._done[1], "Puzzle 3: 8 es incorrecto y 2 es correcto (se valida cada casilla)")
	puzzle._select(0)
	puzzle._type(9)
	puzzle._check()
	check(puzzle._done[0] and puzzle._done[1], "Puzzle 3: 9 y 2 resuelven el altar")
	puzzle.queue_free()
	lvl.debug_stage("solved")
	await _test_lock(lvl, Game.SOLUTIONS[2], "29")
	await lvl.unlock_gate(lvl.gate, Game.SOLUTIONS[2])
	check(Game.codes[2] == "92", "Nivel 3: la puerta guarda el código 92")
	lvl.queue_free()
	await frames(2)


# --------------------------------------------------------------- SALA FINAL
func _test_final_room() -> void:
	var lvl: LevelBase = load(Game.LEVEL_SCENES[3]).instantiate()
	add_child(lvl)
	await frames(4)
	lvl._on_gate()
	await frames(2)
	check(lvl.puzzle == null, "Sala final: hay que saludar a Toto y Lola antes de abrir la puerta")
	lvl.talked = true
	await _test_lock(lvl, Game.final_code(), "538529")
	lvl.debug_stage("open")
	await frames(2)
	check(lvl.chest_area.enabled, "Sala final: con la puerta abierta el cofre se puede abrir")
	lvl._open_chest()
	await secs(0.8)
	check(lvl.chest_open and lvl.chest_sprite.texture == Art.tex("chest_open"), "Sala final: el cofre se abre (animación y cambio de sprite)")
	lvl.queue_free()
	await frames(2)
