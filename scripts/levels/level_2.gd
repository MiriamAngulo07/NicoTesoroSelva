extends LevelBase
## NIVEL 2 - El Río de los Puentes
## Misión: encontrar 5 piedras numeradas, completar las secuencias del puente
## (+2 y -5), cruzar el río y abrir la puerta con el código 8-5.

const TOTAL_STONES := 5
const RIVER := Rect2(560, 0, 180, 720)
const BRIDGE_Y := 470.0

var lola: Npc
var gate: Gate
var bushes: Array[HidingBush] = []
var talked := false
var stones: Array = []
var repaired := false
var _gap_wall: StaticBody2D
var _planks: Array[Sprite2D] = []
var _bridge_area: Interactable


func _init() -> void:
	level_index = 1
	music = "jungle"
	helper_name = "Lola"
	start_pos = Vector2(100, 500)


# Dibuja el río y coloca las cinco piedras, a Lola, la puerta y el puente.
func build_level() -> void:
	ground.texture = Art.tex("grass")
	ground.add_rect(Rect2(RIVER.position.x - 16, 0, RIVER.size.x + 32, 720), Color("#d9c48f"))
	ground.add_dirt_path(PackedVector2Array([Vector2(-20, 500), Vector2(260, 480), Vector2(520, BRIDGE_Y)]), 64.0)
	ground.add_dirt_path(PackedVector2Array([Vector2(780, BRIDGE_Y), Vector2(900, 400), Vector2(980, 300)]), 64.0)
	add_water(RIVER, Vector2(0, 34))
	for y in range(0, 740, 26):
		overlay.add_circle(Vector2(RIVER.position.x - 4 + randf_range(-3, 3), y), 9, Color("#c9b27a"))
		overlay.add_circle(Vector2(RIVER.end.x + 4 + randf_range(-3, 3), y), 9, Color("#c9b27a"))
	# Muros: borde superior, río (con hueco del puente que se cierra hasta repararlo)
	add_jungle_border(232, 40, 520, 120, 5)
	add_jungle_border(232, 780, 860, 120, 6)
	add_jungle_border(232, 1130, 1260, 120, 9)
	add_wall(Rect2(0, 0, 880, 240))
	add_wall(Rect2(1080, 0, 200, 240))
	add_wall(Rect2(RIVER.position.x, 0, RIVER.size.x, BRIDGE_Y - 32))
	add_wall(Rect2(RIVER.position.x, BRIDGE_Y + 32, RIVER.size.x, 720))
	_gap_wall = add_wall(Rect2(RIVER.position.x, BRIDGE_Y - 32, RIVER.size.x, 64))
	_build_bridge()
	gate = add_gate("jungle", Vector2(980, 262))
	gate.area.interacted.connect(func(_by): _on_gate())
	# Vida del río
	var turtle := Props.Turtle.new()
	turtle.position = Vector2(650, 120)
	turtle.top = 40
	turtle.bottom = 690
	turtle.z_index = 1
	water_layer.add_child(turtle)
	for p in [Vector2(600, 150), Vector2(700, 640), Vector2(615, 330), Vector2(705, 260)]:
		var lily := Sprite2D.new()
		lily.texture = Art.tex("lily")
		lily.position = p
		lily.z_index = 1
		water_layer.add_child(lily)
	# Vegetación y obstáculos
	add_tree(Vector2(330, 360), "tree_big")
	add_tree(Vector2(860, 650), "tree_palm")
	add_tree(Vector2(1180, 520), "tree_big2")
	add_rock(Vector2(170, 700))
	add_rock(Vector2(1000, 600), "rock2")
	for p in [Vector2(120, 400), Vector2(450, 600), Vector2(900, 520), Vector2(1100, 400)]:
		add_deco("flowers", p)
	for p in [Vector2(250, 600), Vector2(820, 330), Vector2(1220, 690)]:
		add_deco("fern", p)
	# Lola en su rama junto al puente
	lola = add_npc("Lola", Vector2(470, 380))
	lola.area.interacted.connect(func(_by): _on_lola())
	# Piedras numeradas: 3, 5 y 7 a la vista; 8 y 9 escondidas
	add_pickup("stone", Vector2(200, 330), 3)
	add_pickup("stone", Vector2(390, 540), 5)
	add_pickup("stone", Vector2(480, 660), 7)
	bushes.append(add_hiding_bush(Vector2(150, 260 + 60), "stone", 8, true))
	bushes.append(add_hiding_bush(Vector2(300, 690), "stone", 9))
	bushes.append(add_hiding_bush(Vector2(70, 640)))
	add_butterflies(3, Rect2(100, 300, 1000, 300))


# Arma el puente y configura la zona del hueco que mantiene bloqueado el paso.
func _build_bridge() -> void:
	var x0 := RIVER.position.x - 16
	var x1 := RIVER.end.x + 16
	for x in [x0, x1]:
		for y in [BRIDGE_Y - 40, BRIDGE_Y + 34]:
			overlay.add_rect(Rect2(x - 7, y - 10, 14, 26), Color("#7c4f2a"))
	overlay.add_path(PackedVector2Array([Vector2(x0, BRIDGE_Y - 44), Vector2((x0 + x1) / 2, BRIDGE_Y - 36), Vector2(x1, BRIDGE_Y - 44)]), 3.0, Color("#6b4a2b"))
	overlay.add_path(PackedVector2Array([Vector2(x0, BRIDGE_Y + 30), Vector2((x0 + x1) / 2, BRIDGE_Y + 38), Vector2(x1, BRIDGE_Y + 30)]), 3.0, Color("#6b4a2b"))
	var count := int((x1 - x0) / 22.0)
	for i in count:
		var s := Sprite2D.new()
		s.texture = Art.tex("plank")
		s.position = Vector2(x0 + 11 + i * 22, BRIDGE_Y)
		overlay.add_child(s)
		_planks.append(s)
		if i >= 2 and i < count - 2:
			s.visible = false
	_bridge_area = Interactable.new(50.0, Vector2(0, -90))
	_bridge_area.position = Vector2(x0 - 30, BRIDGE_Y)
	add_child(_bridge_area)
	_bridge_area.interacted.connect(func(_by): _on_bridge())


func update_objective() -> void:
	if gate and gate.is_open:
		hud.set_objective("¡Entra por la puerta abierta!")
	elif repaired:
		hud.set_objective("Cruza el puente y abre la puerta")
	elif stones.size() >= TOTAL_STONES:
		hud.set_objective("¡Repara el puente! (acércate a su orilla)")
	elif talked:
		hud.set_objective("Piedras numeradas: %d / %d" % [stones.size(), TOTAL_STONES])
	else:
		hud.set_objective("Habla con Lola, la guacamaya")


func on_level_start() -> void:
	await UI.delay(self, 2.6)
	if not talked and is_inside_tree():
		await say("Nico", ["¡Un río! Y el puente está roto... Esa guacamaya me está mirando."])


func mission_block() -> String:
	return "" if talked else "¡Primero habla con Lola!"


# Guarda el valor de cada piedra recogida para que pueda usarse como candidata en el acertijo.
func on_pickup(item: Pickup) -> void:
	stones.append(item.value)
	update_objective()
	if stones.size() == TOTAL_STONES:
		lola.cheer(1.5)


func _on_lola() -> void:
	if not talked:
		talked = true
		await say("Lola", ["¡Hola, Nico! Soy Lola. Este puente se rompió con la última lluvia.",
				"Los exploradores dejaron 5 piedras con números en esta orilla. ¡Encuéntralas! Dos están escondidas en arbustos.",
				"Con ellas podrás completar el puente. Pero ojo: ¡cada fila de piedras sigue un patrón!"], lola)
		update_objective()
	elif not repaired:
		if stones.size() < TOTAL_STONES:
			await say("Lola", ["Te faltan %d piedras. ¡Busca bien!" % (TOTAL_STONES - stones.size())], lola)
		else:
			await say("Lola", ["¡Ya tienes las 5 piedras! Ve a la orilla del puente para repararlo."], lola)
	else:
		await say("Lola", ["Recuerda: las piedras doradas del puente fueron el 8 y el 5."], lola)


# Comprueba el avance de la misión antes de abrir el acertijo con las piedras recogidas.
func _on_bridge() -> void:
	if repaired:
		return
	if not talked:
		await say("Nico", ["El puente está roto... Primero debería hablar con Lola, la guacamaya."])
		return
	if stones.size() < TOTAL_STONES:
		await say("Nico", ["Al puente le faltan piedras. Necesito encontrar las %d piedras numeradas." % TOTAL_STONES])
		return
	var ok: bool = await open_puzzle(BridgePuzzle.new(stones))
	if ok:
		await _repair_bridge()


# Actualiza el puente resuelto, sus elementos visuales y la colisión que impedía cruzarlo.
func _repair_bridge() -> void:
	repaired = true
	busy = true
	nico.can_move = false
	_bridge_area.enabled = false
	for s in _planks:
		if not s.visible:
			s.visible = true
			s.position.y -= 40
			s.modulate.a = 0.0
			var tw := create_tween().set_parallel(true)
			tw.tween_property(s, "position:y", BRIDGE_Y, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.tween_property(s, "modulate:a", 1.0, 0.12)
			Audio.play("dial")
			await UI.delay(self, 0.12)
	_gap_wall.queue_free()
	Audio.play("correct")
	nico.celebrate()
	busy = false
	nico.can_move = true
	update_objective()
	lola.cheer(1.5)
	await say("Lola", ["¡Lo lograste! El puente está como nuevo.",
			"Las piedras doradas fueron el 8 y el 5. ¡Ese es el código de la puerta del otro lado!"], lola)


# Abre el candado del río con la solución de las dos secuencias.
func _on_gate() -> void:
	await open_lock(gate, Game.SOLUTIONS[1], tex_list(["stone_gold", "stone_gold"]), ["Arriba", "Abajo"], "¿Qué piedras doradas pusiste en el puente? Primero la de arriba.")


func get_hint() -> String:
	if not talked:
		return "Habla con Lola, la guacamaya que está junto al puente (presiona E)."
	if stones.size() < TOTAL_STONES:
		return "Te faltan %d piedras. ¡Dos están escondidas en arbustos que brillan!" % (TOTAL_STONES - stones.size())
	if not repaired:
		return "Arriba los números suben de 2 en 2 (2, 4, 6...). Abajo bajan de 5 en 5 (20, 15, 10...)."
	if not gate.is_open:
		return "El código son las piedras doradas: primero el 8 y después el 5."
	return "¡La puerta está abierta! Camina hacia ella."


func on_hint_shown() -> void:
	for b in bushes:
		b.set_hint(true)
	await UI.delay(self, 6.0)
	for b in bushes:
		if is_instance_valid(b):
			b.set_hint(false)


func debug_stage(stage: String) -> void:
	talked = true
	if stage in ["collected", "repaired", "open"]:
		for c in world.get_children():
			if c is Pickup:
				c.collect()
		for b in bushes:
			b.searched = true
		stones = [3, 5, 7, 8, 9]
	if stage in ["repaired", "open"]:
		repaired = true
		for s in _planks:
			s.visible = true
		_gap_wall.queue_free()
		_bridge_area.enabled = false
	if stage == "open":
		gate.open(true)
		Game.complete_level(level_index, Game.SOLUTIONS[1])
		hud.refresh_codes()
	update_objective()
