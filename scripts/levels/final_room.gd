extends LevelBase
## SALA FINAL - La Sala del Tesoro
## La 4.ª puerta pide el código completo (los 6 dígitos de los 3 niveles).
## Al abrirla aparece el cofre: al abrirlo termina la aventura.

const GATE_POS := Vector2(640, 330)
const GATE_K := 1.25

var gate: Gate
var toto: Npc
var lola: Npc
var chest_sprite: Sprite2D
var chest_area: Interactable
var chest_open := false
var talked := false
var _glow: Sprite2D


func _init() -> void:
	level_index = 3
	music = "temple"
	helper_name = "Lola"
	start_pos = Vector2(640, 650)


# Coloca la puerta dorada, los guías y el cofre con su zona interactiva.
func build_level() -> void:
	ground.texture = Art.tex("cave_floor")
	ground.add_rect(Rect2(0, 0, 1280, 318), Color("#4a3426"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 70:
		ground.add_circle(Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 310)), rng.randf_range(8, 30), Color("#5c4231"))
	for i in 26:
		ground.add_circle(Vector2(rng.randf_range(0, 1280), rng.randf_range(10, 300)), rng.randf_range(2, 5), Color("#f6c431"))
	for i in 40:
		overlay.add_circle(Vector2(rng.randf_range(40, 1240), rng.randf_range(360, 700)), rng.randf_range(4, 8), Color(0.98, 0.78, 0.2, 0.9))
	add_wall(Rect2(0, 0, 545, 318))
	add_wall(Rect2(735, 0, 545, 318))
	for x in [200, 420, 860, 1080]:
		world.add_child(Props.torch(Vector2(x, 316)))
	for p in [Vector2(80, 330), Vector2(1200, 340), Vector2(60, 690), Vector2(1220, 690)]:
		add_rock(p, "rock2" if p.x > 600 else "rock")
	# Puerta dorada con el cofre dentro
	gate = add_gate("gold", GATE_POS, GATE_K)
	gate.area.interacted.connect(func(_by): _on_gate())
	_glow = Sprite2D.new()
	_glow.texture = Art.glow_texture(240, Color(1, 0.85, 0.3))
	_glow.position = Vector2(0, -60)
	_glow.modulate.a = 0.0
	gate.inside.add_child(_glow)
	chest_sprite = Art.sprite("chest_closed", 0.82)
	chest_sprite.position = Vector2(0, -6)
	gate.inside.add_child(chest_sprite)
	gate.inside.move_child(chest_sprite, 1)
	chest_area = Interactable.new(70.0, Vector2(0, -230))
	chest_area.position = GATE_POS + Vector2(0, 20)
	chest_area.enabled = false
	add_child(chest_area)
	chest_area.interacted.connect(func(_by): _open_chest())
	toto = add_npc("Toto", Vector2(400, 560))
	lola = add_npc("Lola", Vector2(890, 560))
	toto.area.interacted.connect(func(_by): _talk_helpers())
	lola.area.interacted.connect(func(_by): _talk_helpers())
	var dust := CPUParticles2D.new()
	dust.amount = 30
	dust.lifetime = 6.0
	dust.preprocess = 6.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(640, 200)
	dust.position = Vector2(640, 500)
	dust.gravity = Vector2(0, -5)
	dust.initial_velocity_max = 12
	dust.spread = 180
	dust.scale_amount_min = 2
	dust.scale_amount_max = 3
	dust.color = Color(1, 0.9, 0.5, 0.6)
	dust.z_index = 30
	add_child(dust)


func update_objective() -> void:
	if chest_open:
		hud.set_objective("¡Encontraste el tesoro!")
	elif gate and gate.is_open:
		hud.set_objective("¡Abre el cofre del tesoro!")
	else:
		hud.set_objective("Abre la puerta dorada con tus 6 números")


func on_level_start() -> void:
	await UI.delay(self, 2.6)
	if not gate.is_open and is_inside_tree() and not talked:
		talked = true
		toto.cheer(1.2)
		await say("Toto", ["¡Nico! ¡Llegaste a la Sala del Tesoro!"], toto)
		await say("Lola", ["La última puerta pide los 6 números que juntaste en tu aventura.",
				"Míralos arriba a la izquierda: hoja, ola y templo. ¡Ponlos en ese mismo orden!"], lola)


# Registra el saludo a los guías y presenta el objetivo de reunir los seis dígitos.
func _talk_helpers() -> void:
	talked = true
	if gate.is_open:
		await say("Toto", ["¡Ábrelo! ¡Ábrelo! ¡Quiero ver el tesoro!"], toto)
	else:
		await say("Lola", ["Usa tus códigos en orden: primero el de la hoja, luego el de la ola y al final el del templo."], lola)


# Comprueba el saludo y valida la clave completa. Al abrir la puerta habilita la interacción con el cofre.
func _on_gate() -> void:
	if not talked:
		await say("Nico", ["Toto y Lola me están esperando. ¡Primero voy a saludarlos!"])
		return
	var ok: bool = await open_puzzle(CodeLock.new(Game.final_code(), tex_list(["icon_leaf", "icon_wave", "icon_temple"]),
			["Nivel 1", "Nivel 2", "Nivel 3"], "Copia tus 6 números: hoja, ola y templo."))
	if not ok:
		return
	busy = true
	nico.can_move = false
	await gate.open()
	_glow.create_tween().tween_property(_glow, "modulate:a", 0.9, 0.8)
	var rays := Art.sparkles(30, Color(1, 0.9, 0.4))
	rays.position = GATE_POS + Vector2(0, -60)
	add_child(rays)
	chest_area.enabled = true
	busy = false
	nico.can_move = true
	nico.celebrate()
	update_objective()
	await say("Nico", ["¡Ahí está! ¡El cofre del tesoro del abuelo!"])


# Bloquea aperturas repetidas y ejecuta la secuencia de celebración y fin de partida.
func _open_chest() -> void:
	if chest_open:
		return
	chest_open = true
	chest_area.enabled = false
	busy = true
	nico.can_move = false
	Audio.play("chest")
	var tw := create_tween()
	tw.tween_property(chest_sprite, "scale", Vector2(0.95, 0.7), 0.15)
	tw.tween_callback(_swap_chest_texture)
	tw.tween_property(chest_sprite, "scale", Vector2(0.82, 0.95), 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_property(chest_sprite, "scale", Vector2(0.82, 0.82), 0.2)
	for i in 3:
		var burst := Art.sparkles(40, [Color(1, 0.85, 0.2), Color(0.5, 0.9, 1), Color(1, 0.5, 0.7)][i])
		burst.position = GATE_POS + Vector2(0, -70)
		burst.initial_velocity_max = 320
		add_child(burst)
		await UI.delay(self, 0.25)
	toto.cheer(3.0)
	lola.cheer(3.0)
	update_objective()
	await say("Nico", ["¡Monedas de oro... y la brújula dorada del abuelo!",
			"Hay una nota: «Nico, el verdadero tesoro es la curiosidad para aprender: contar, descubrir patrones y resolver problemas»."])
	Audio.play("victory")
	await UI.delay(self, 1.2)
	Game.finish_game()


func _swap_chest_texture() -> void:
	chest_sprite.texture = Art.tex("chest_open")
	chest_sprite.offset = Vector2(0, -chest_sprite.texture.get_height() / 2.0)


func _on_gate_entered() -> void:
	pass


func get_hint() -> String:
	if not gate.is_open:
		return "Copia tus códigos en orden: hoja = %s, ola = %s, templo = %s." % [Game.SOLUTIONS[0], Game.SOLUTIONS[1], Game.SOLUTIONS[2]]
	return "Acércate al cofre dentro de la puerta y presiona E."


func debug_stage(stage: String) -> void:
	talked = true
	if stage == "open":
		gate.open(true)
		_glow.modulate.a = 0.9
		chest_area.enabled = true
	update_objective()
