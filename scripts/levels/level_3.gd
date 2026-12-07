extends LevelBase
## NIVEL 3 - El Templo Antiguo
## Misión: leer las 3 estatuas (jaguar = 2, tucán = 3, rana dorada = 4), resolver
## la suma y la resta del altar con esas pistas y abrir la gran puerta con 9-2.

const STATUES := {"jaguar": Vector2(210, 450), "toucan": Vector2(470, 660), "frog": Vector2(1070, 480)}
const ALTAR_POS := Vector2(700, 520)

var lola: Npc
var gate: Gate
var clues := {}
var solved := false
var talked := false
var _gem_glow: Sprite2D
var _statue_glows := {}


func _init() -> void:
	level_index = 2
	music = "temple"
	helper_name = "Lola"
	start_pos = Vector2(120, 620)


# Arma el templo y ubica las estatuas, el altar, a Lola y la puerta de salida.
func build_level() -> void:
	ground.texture = Art.tex("stone_floor")
	ground.add_rect(Rect2(0, 0, 1280, 250), Color("#8d7a5c"))
	for y in range(20, 250, 46):
		ground.add_rect(Rect2(0, y, 1280, 4), Color("#6f5f46"))
		for x in range(((y / 46) % 2) * 60, 1280, 120):
			ground.add_rect(Rect2(x, y - 42, 4, 42), Color("#6f5f46"))
	for p in [Vector2(80, 300), Vector2(1200, 640), Vector2(640, 700), Vector2(380, 330)]:
		ground.add_circle(p, 34, Color(0.42, 0.6, 0.3, 0.45))
	# Muro superior con columnas y la gran puerta del templo
	add_wall(Rect2(0, 0, 540, 245))
	add_wall(Rect2(740, 0, 540, 245))
	for x in [70, 200, 330, 460, 820, 950, 1080, 1210]:
		add_prop("pillar", Vector2(x, 244), Vector2.ZERO, 30.0)
	for x in [135, 395, 885, 1145]:
		world.add_child(Props.torch(Vector2(x, 236)))
	gate = add_gate("temple", Vector2(640, 262))
	gate.area.interacted.connect(func(_by): _on_gate())
	# Estatuas con tablillas de puntos
	for animal in STATUES:
		_add_statue(animal, STATUES[animal])
	# Altar central con gema brillante
	var altar := add_prop("altar", ALTAR_POS, Vector2(150, 34), 70.0)
	_gem_glow = Sprite2D.new()
	_gem_glow.texture = Art.glow_texture(200, Color(0.4, 0.95, 1.0))
	_gem_glow.position = Vector2(0, -92)
	_gem_glow.modulate.a = 0.35
	altar.add_child(_gem_glow)
	var pulse := _gem_glow.create_tween().set_loops()
	pulse.tween_property(_gem_glow, "scale", Vector2(1.15, 1.15), 1.0).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_gem_glow, "scale", Vector2(0.9, 0.9), 1.0).set_trans(Tween.TRANS_SINE)
	var altar_area := Interactable.new(80.0, Vector2(0, -150))
	altar_area.position = Vector2(0, 10)
	altar.add_child(altar_area)
	altar_area.interacted.connect(func(_by): _on_altar())
	# Vegetación que invade el templo
	add_rock(Vector2(330, 600), "rock2")
	add_bush(Vector2(1210, 330))
	add_bush(Vector2(900, 690), true)
	for p in [Vector2(560, 330), Vector2(860, 360), Vector2(280, 700), Vector2(1180, 560)]:
		add_deco("fern", p)
	world.add_child(Props.torch(Vector2(560, 640)))
	world.add_child(Props.torch(Vector2(860, 640)))
	lola = add_npc("Lola", Vector2(150, 690))
	lola.area.interacted.connect(func(_by): _on_lola())
	_add_fireflies()


# Crea la estatua con su zona interactiva y asocia la interacción con el animal correspondiente.
func _add_statue(animal: String, pos: Vector2) -> void:
	var st := add_prop("statue_" + animal, pos, Vector2(84, 30), 46.0)
	var dots := Dots.new(AltarPuzzle.CLUES[animal])
	dots.position = Vector2(0, -31)
	st.add_child(dots)
	var glow := Sprite2D.new()
	glow.texture = Art.glow_texture(220, Color(1, 0.9, 0.4))
	glow.position = Vector2(0, -80)
	glow.modulate.a = 0.0
	glow.z_index = -1
	st.add_child(glow)
	_statue_glows[animal] = glow
	var area := Interactable.new(64.0, Vector2(0, -175))
	area.position = Vector2(0, 16)
	st.add_child(area)
	area.interacted.connect(func(_by): _on_statue(animal))


func _add_fireflies() -> void:
	var p := CPUParticles2D.new()
	p.amount = 26
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(640, 260)
	p.position = Vector2(640, 470)
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 4
	p.initial_velocity_max = 18
	p.spread = 180
	p.scale_amount_min = 2
	p.scale_amount_max = 4
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.5, 0.0))
	g.add_point(0.5, Color(1, 1, 0.6, 0.9))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 0.5, 0.0))
	p.color_ramp = g
	p.z_index = 30
	add_child(p)


func update_objective() -> void:
	if not talked:
		hud.set_objective("Escucha a Lola, la guacamaya")
	elif gate and gate.is_open:
		hud.set_objective("¡Entra al corazón del templo!")
	elif solved:
		hud.set_objective("Abre la gran puerta del templo")
	elif clues.size() >= 3:
		hud.set_objective("Resuelve el acertijo del altar")
	else:
		hud.set_objective("Lee las estatuas del templo: %d / 3" % clues.size())


func on_level_start() -> void:
	await UI.delay(self, 2.6)
	if clues.is_empty() and is_inside_tree() and not talked:
		talked = true
		update_objective()
		await say("Lola", ["¡Squawk! Este es el templo antiguo. Cada estatua guarda un número secreto.",
				"Lee las tres estatuas y luego resuelve el acertijo del altar del centro."], lola)


func _on_statue(animal: String) -> void:
	if not talked:
		await say("Nico", ["Esta estatua tiene marcas raras... Primero escucharé a Lola, la guacamaya."])
		return
	await _read_statue(animal)


# Registra el valor del animal como pista y actualiza el progreso de la búsqueda.
func _read_statue(animal: String) -> void:
	var first := not clues.has(animal)
	clues[animal] = AltarPuzzle.CLUES[animal]
	var glow: Sprite2D = _statue_glows[animal]
	if first:
		Audio.play("pickup")
		glow.create_tween().tween_property(glow, "modulate:a", 0.6, 0.5)
		update_objective()
	var n: int = AltarPuzzle.CLUES[animal]
	var phrases := {"jaguar": ["La estatua del jaguar", "¡El jaguar"], "toucan": ["La estatua del tucán", "¡El tucán"],
			"frog": ["La estatua de la rana dorada", "¡La rana dorada"]}
	var ph: Array = phrases[animal]
	await say("Nico", ["%s tiene %d marcas: %s %s vale %d!" % [ph[0], n, "● ".repeat(n), ph[1], n]])
	if first and clues.size() == 3:
		await say("Nico", ["¡Ya leí las tres estatuas! Lo anoté todo en mi libreta. Ahora, al altar."])


# Comprueba si el jugador reunió las pistas y abre las operaciones cuando cumple las condiciones.
func _on_altar() -> void:
	if not talked:
		await say("Nico", ["Un altar con dibujos de animales... Primero escucharé a Lola."])
		return
	if solved:
		await say("Nico", ["El altar dijo 9 y 2. ¡A la gran puerta!"])
		return
	if clues.size() < 3:
		await say("Nico", ["El altar tiene dibujos del jaguar, el tucán y la rana dorada...",
				"Primero debo leer las %d estatuas que me faltan." % (3 - clues.size())])
		return
	var ok: bool = await open_puzzle(AltarPuzzle.new())
	if ok:
		solved = true
		Audio.play("door", -6.0)
		_gem_glow.modulate.a = 0.9
		nico.celebrate()
		update_objective()
		lola.cheer(1.5)
		await say("Lola", ["¡Increíble! 2 + 3 + 4 = 9 y 4 − 2 = 2.", "El código de la gran puerta es 9 y 2. ¡Vamos!"], lola)


func _on_lola() -> void:
	if not talked:
		talked = true
		update_objective()
	if clues.size() < 3:
		await say("Lola", ["Cada estatua tiene marcas en su base. Acércate y presiona E para leerlas."], lola)
	elif not solved:
		await say("Lola", ["Usa tu libreta en el altar: suma o resta lo que vale cada animal."], lola)
	else:
		await say("Lola", ["¡Abre la gran puerta con el 9 y el 2!"], lola)


# Comprueba que el altar esté resuelto antes de mostrar el candado del templo.
func _on_gate() -> void:
	if not solved:
		await say("Nico", ["La gran puerta tiene un candado de 2 números... Seguro que el altar tiene la respuesta."])
		return
	await open_lock(gate, Game.SOLUTIONS[2], tex_list(["icon_temple"]), ["Altar"], "Escribe los dos resultados del altar.")


func get_hint() -> String:
	if not talked:
		return "Habla con Lola, la guacamaya que está junto a la entrada (presiona E)."
	if clues.size() < 3:
		var missing: Array = []
		for a in STATUES:
			if not clues.has(a):
				missing.append(AltarPuzzle.CLUE_NAMES[a].to_lower())
		return "Te falta leer: %s. Las marcas de la base dicen cuánto vale cada animal." % ", ".join(PackedStringArray(missing))
	if not solved:
		return "Jaguar 2 + tucán 3 + rana 4 = 9.  Rana 4 − jaguar 2 = 2."
	if not gate.is_open:
		return "La gran puerta se abre con 9 y 2."
	return "¡La puerta está abierta! Entra al templo."


func on_hint_shown() -> void:
	for a in _statue_glows:
		if not clues.has(a):
			var g: Sprite2D = _statue_glows[a]
			var tw := g.create_tween()
			tw.tween_property(g, "modulate:a", 0.8, 0.4)
			tw.tween_interval(4.0)
			tw.tween_property(g, "modulate:a", 0.0, 0.6)


func debug_stage(stage: String) -> void:
	talked = true
	if stage in ["clues", "solved", "open"]:
		for a in STATUES:
			clues[a] = AltarPuzzle.CLUES[a]
	if stage in ["solved", "open"]:
		solved = true
	if stage == "open":
		gate.open(true)
		Game.complete_level(level_index, Game.SOLUTIONS[2])
		hud.refresh_codes()
	update_objective()


## Marcas (puntos) talladas en la tablilla de cada estatua.
class Dots extends Node2D:
	var count := 0

	func _init(n: int) -> void:
		count = n

	func _draw() -> void:
		var w := (count - 1) * 13.0
		for i in count:
			var p := Vector2(-w / 2.0 + i * 13.0, 0)
			draw_circle(p, 5.5, Color("#8a2b1e"))
			draw_circle(p + Vector2(-1.5, -1.5), 1.8, Color(1, 1, 1, 0.5))
