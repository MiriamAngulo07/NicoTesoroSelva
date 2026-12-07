extends LevelBase
## NIVEL 1 - La Entrada de la Selva
## Misión: encontrar las 8 frutas de Toto (algunas escondidas en arbustos),
## ordenarlas y contarlas (puzzle) y abrir la puerta con el código 5-3.

const TOTAL_FRUITS := 8

var toto: Npc
var gate: Gate
var bushes: Array[HidingBush] = []
var talked := false
var fruits := 0
var sorted := false


# Define los datos propios de la selva antes de que LevelBase monte la escena.
func _init() -> void:
	level_index = 0
	music = "jungle"
	helper_name = "Toto"
	start_pos = Vector2(110, 560)


# Construye el sendero y los límites, coloca a Toto y reparte las ocho frutas entre el mapa y los arbustos.
func build_level() -> void:
	ground.texture = Art.tex("grass")
	ground.add_dirt_path(PackedVector2Array([Vector2(-20, 560), Vector2(220, 545), Vector2(420, 470),
			Vector2(640, 500), Vector2(820, 420), Vector2(980, 300)]), 74.0)
	for p in [Vector2(300, 620), Vector2(860, 610), Vector2(1100, 470)]:
		ground.add_circle(p, 46, Color(0.36, 0.62, 0.27, 0.35))
	# Borde superior de selva y muro invisible (deja libre la puerta)
	add_jungle_border(232, 40, 840, 125, 3)
	add_jungle_border(232, 1130, 1260, 120, 8)
	add_wall(Rect2(0, 0, 880, 240))
	add_wall(Rect2(1080, 0, 200, 240))
	gate = add_gate("jungle", Vector2(980, 262))
	gate.area.interacted.connect(func(_by): _on_gate())
	# Borde inferior (decorativo, en primer plano)
	for x in range(30, 1280, 150):
		add_deco("fern" if (x / 150) % 2 == 0 else "flowers", Vector2(x + 40, 716))
	# Obstáculos
	add_tree(Vector2(600, 345), "tree_big2")
	add_tree(Vector2(1185, 430), "tree_palm")
	add_tree(Vector2(800, 660), "tree_big")
	add_rock(Vector2(440, 650))
	add_rock(Vector2(1070, 560), "rock2")
	add_bush(Vector2(160, 330), true)
	for p in [Vector2(340, 520), Vector2(700, 560), Vector2(940, 470), Vector2(520, 400), Vector2(1150, 680)]:
		add_deco("flowers", p)
	for p in [Vector2(260, 450), Vector2(880, 520)]:
		add_deco("fern", p)
	# Personajes
	toto = add_npc("Toto", Vector2(300, 410))
	toto.area.interacted.connect(func(_by): _on_toto())
	# Frutas a la vista (3 bananas + 1 mango)
	add_pickup("banana", Vector2(470, 575))
	add_pickup("banana", Vector2(880, 340))
	add_pickup("banana", Vector2(690, 625))
	add_pickup("mango", Vector2(1185, 600))
	# Frutas escondidas (2 bananas + 2 mangos) y arbustos vacíos
	bushes.append(add_hiding_bush(Vector2(230, 668), "banana"))
	bushes.append(add_hiding_bush(Vector2(760, 300), "mango", 0, true))
	bushes.append(add_hiding_bush(Vector2(1150, 330), "mango"))
	bushes.append(add_hiding_bush(Vector2(580, 690), "banana", 0, true))
	bushes.append(add_hiding_bush(Vector2(400, 300)))
	bushes.append(add_hiding_bush(Vector2(960, 590), "", 0, true))
	add_butterflies(4, Rect2(150, 300, 1000, 350))


func on_level_start() -> void:
	await UI.delay(self, 2.6)
	if not talked and is_inside_tree():
		await say("Nico", ["¡Llegué a la selva! El abuelo me contó que el tesoro está detrás de tres puertas con candados.",
				"Ese monito parece preocupado. ¡Voy a hablar con él!"])


func update_objective() -> void:
	if gate and gate.is_open:
		hud.set_objective("¡Entra por la puerta abierta!")
	elif sorted:
		hud.set_objective("Abre la puerta de piedra con el código")
	elif fruits >= TOTAL_FRUITS:
		hud.set_objective("¡Lleva las frutas a Toto!")
	elif talked:
		hud.set_objective("Frutas de Toto: %d / %d" % [fruits, TOTAL_FRUITS])
	else:
		hud.set_objective("Habla con Toto, el monito (presiona E)")


func mission_block() -> String:
	return "" if talked else "¡Primero habla con Toto!"


# Suma una fruta y actualiza el objetivo. Al llegar a ocho, Toto reacciona para indicar que puedes volver con él.
func on_pickup(_item: Pickup) -> void:
	fruits += 1
	update_objective()
	if fruits == TOTAL_FRUITS:
		toto.hop()


# Evalúa el progreso de la misión en orden: presentar la tarea, informar cuántas frutas faltan, abrir el acertijo o recordar la clave.
func _on_toto() -> void:
	if not talked:
		talked = true
		toto.hop()
		await say("Toto", ["¡Hola! Soy Toto. ¡El viento tiró mis 8 frutas por toda la selva!",
				"¿Me ayudas a encontrarlas? Algunas se escondieron en los arbustos: acércate y sacúdelos con E.",
				"Si me las traes, te diré un secreto sobre la puerta de piedra."], toto)
		update_objective()
	elif fruits < TOTAL_FRUITS:
		await say("Toto", ["¡Todavía faltan %d frutas! Revisa los arbustos." % (TOTAL_FRUITS - fruits)], toto)
	elif not sorted:
		await say("Toto", ["¡Las encontraste todas! Ahora ayúdame a ordenarlas en mis cestas y a contarlas."], toto)
		var ok: bool = await open_puzzle(FruitSortPuzzle.new())
		if ok:
			_on_sorted()
	else:
		await say("Toto", ["El candado pide primero cuántas bananas y luego cuántos mangos. ¡Tú puedes!"], toto)


# Marca el acertijo como resuelto, anima a los personajes y explica el orden de la clave: bananas y luego mangos.
func _on_sorted() -> void:
	sorted = true
	toto.cheer()
	nico.celebrate()
	update_objective()
	await say("Toto", ["¡Gracias, Nico! Guardamos 5 bananas y 3 mangos.",
			"Los antiguos exploradores usaban frutas como clave: el candado tiene una banana y un mango. ¡Ya sabes qué números poner!"], toto)


# Si el acertijo sigue pendiente, muestra un recordatorio. Una vez resuelto, abre el candado con la primera solución global.
func _on_gate() -> void:
	if not sorted:
		await say("Nico", ["La puerta tiene un candado con dibujos de una banana y un mango...",
				"Mejor primero ayudo a Toto con sus frutas."])
		return
	await open_lock(gate, Game.SOLUTIONS[0], tex_list(["banana", "mango"]), ["Bananas", "Mangos"], "¿Cuántas bananas y cuántos mangos guardaste?")


func get_hint() -> String:
	if not talked:
		return "Acércate a Toto, el monito de la izquierda, y presiona E para hablar."
	if fruits < TOTAL_FRUITS:
		return "Te faltan %d frutas. Algunas se esconden en los arbustos que brillan. ¡Sacúdelos con E!" % (TOTAL_FRUITS - fruits)
	if not sorted:
		return "¡Ya tienes las 8 frutas! Vuelve con Toto para ordenarlas."
	if not gate.is_open:
		return "En el candado: primero cuántas bananas (5) y después cuántos mangos (3)."
	return "¡La puerta está abierta! Camina hacia ella."


func on_hint_shown() -> void:
	for b in bushes:
		b.set_hint(true)
	await UI.delay(self, 6.0)
	for b in bushes:
		if is_instance_valid(b):
			b.set_hint(false)


## Atajo para pruebas: avanza el estado del nivel.
func debug_stage(stage: String) -> void:
	talked = true
	if stage in ["collected", "sorted", "open"]:
		for c in world.get_children():
			if c is Pickup:
				c.collect()
		for b in bushes:
			b.searched = true
		fruits = TOTAL_FRUITS
	if stage in ["sorted", "open"]:
		sorted = true
	if stage == "open":
		gate.open(true)
		Game.complete_level(level_index, Game.SOLUTIONS[0])
		hud.refresh_codes()
	update_objective()
