class_name LevelBase
extends Node2D
## Base de todos los niveles. Construye las capas (suelo, agua, orillas, mundo
## ordenado por Y), coloca a Nico, el HUD, el diálogo y la pausa, y ofrece
## utilidades para diálogos, puzzles, pistas, puertas y transiciones.

const WATER_SHADER := """
shader_type canvas_item;
uniform vec2 size = vec2(200.0, 720.0);
uniform vec4 deep : source_color = vec4(0.17, 0.53, 0.80, 1.0);
uniform vec4 shallow : source_color = vec4(0.42, 0.77, 0.94, 1.0);
uniform vec2 flow = vec2(0.0, 30.0);
void fragment() {
	vec2 p = UV * size;
	vec2 q = p - flow * TIME;
	float w = sin(q.y * 0.045 + sin(q.x * 0.06) * 1.5) * 0.5 + 0.5;
	float w2 = sin(q.y * 0.08 - q.x * 0.03 + TIME * 0.8) * 0.5 + 0.5;
	vec4 col = mix(deep, shallow, w * 0.55 + w2 * 0.25);
	float s = smoothstep(0.92, 1.0, sin(q.y * 0.12 + sin(q.x * 0.1) * 2.0) * sin(q.x * 0.05 + 1.3));
	col.rgb += s * 0.35;
	float e = min(UV.x, 1.0 - UV.x) * size.x;
	col.rgb *= mix(0.8, 1.0, smoothstep(0.0, 26.0, e));
	COLOR = col;
}
"""

var level_index := 0
var music := "jungle"
var helper_name := "Lola"
var start_pos := Vector2(120, 560)

var ground: ShapeLayer
var water_layer: Node2D
var overlay: ShapeLayer
var world: Node2D
var nico: Nico
var hud: Hud
var dialog: DialogBox
var pause_menu: PauseMenu
var puzzle: PuzzlePanel = null
var busy := false
var _exiting := false
static var _water_shader: Shader


# Inicializa las capas, a Nico y la interfaz compartida. Luego llama a build_level(), que cada nivel implementa para colocar sus propios objetos.
func _ready() -> void:
	Game.begin_level(level_index)
	Audio.play_music(music)
	# Nombres en español para que el árbol de nodos se lea fácil en el depurador.
	ground = ShapeLayer.new()
	ground.name = "Suelo"
	ground.z_index = -20
	add_child(ground)
	water_layer = Node2D.new()
	water_layer.name = "Agua"
	water_layer.z_index = -15
	add_child(water_layer)
	overlay = ShapeLayer.new()
	overlay.name = "Orillas"
	overlay.z_index = -10
	add_child(overlay)
	world = Node2D.new()
	world.name = "Mundo"
	world.y_sort_enabled = true
	add_child(world)
	add_wall(Rect2(-60, -60, 70, 840))
	add_wall(Rect2(1270, -60, 70, 840))
	add_wall(Rect2(-60, 708, 1400, 80))
	nico = Nico.new()
	nico.position = start_pos
	world.add_child(nico)
	hud = Hud.new()
	add_child(hud)
	hud.set_level_name(level_label())
	hud.hint_pressed.connect(request_hint)
	hud.pause_pressed.connect(open_pause)
	dialog = DialogBox.new()
	add_child(dialog)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.restart_requested.connect(func(): Game.change_scene(scene_file_path))
	pause_menu.quit_requested.connect(Game.go_to_menu)
	build_level()
	ground.queue_redraw()
	overlay.queue_redraw()
	update_objective()
	_title_card()
	on_level_start()


static func clear_cache() -> void:
	_water_shader = null


func level_label() -> String:
	if level_index >= 3:
		return "Sala final · " + Game.LEVEL_NAMES[level_index]
	return "Nivel %d · %s" % [level_index + 1, Game.LEVEL_NAMES[level_index]]


# ---------------------------------------------------------------- VIRTUALES
# Punto de extensión donde cada nivel coloca el suelo, obstáculos, guías y objetos de su zona.
func build_level() -> void:
	pass


# Cada nivel redefine este método para mostrar la tarea que corresponde a su estado actual.
func update_objective() -> void:
	pass


func get_hint() -> String:
	return "¡Explora el lugar!"


func on_level_start() -> void:
	pass


func on_hint_shown() -> void:
	pass


# ---------------------------------------------------------------- CONSTRUCCIÓN
# Crea un cuerpo estático con una colisión rectangular que impide que Nico atraviese el límite.
func add_wall(r: Rect2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.name = "Limite"
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.position + r.size / 2.0
	b.add_child(cs)
	add_child(b)
	return b


func add_prop(tex_name: String, pos: Vector2, collider := Vector2.ZERO, shadow_w := 0.0, sway := 0.0, scale_k := 1.0) -> Node2D:
	var n := Props.prop(tex_name, pos, collider, shadow_w, scale_k)
	world.add_child(n)
	if sway > 0.0:
		Art.add_sway(n.get_node("Sprite"), sway)
	return n


func add_tree(pos: Vector2, kind := "tree_big", collide := true) -> Node2D:
	return add_prop(kind, pos, Vector2(34, 18) if collide else Vector2.ZERO, 46.0, 0.018)


func add_rock(pos: Vector2, kind := "rock") -> Node2D:
	return add_prop(kind, pos, Vector2(60, 22), 34.0)


func add_bush(pos: Vector2, flowers := false) -> Node2D:
	return add_prop("bush_flowers" if flowers else "bush", pos, Vector2(64, 18), 38.0, 0.025)


func add_deco(tex_name: String, pos: Vector2) -> Node2D:
	return add_prop(tex_name, pos, Vector2.ZERO, 0.0, 0.03)


func add_npc(who: String, pos: Vector2) -> Npc:
	var n := Npc.new(who)
	n.position = pos
	world.add_child(n)
	return n


# Coloca un objeto coleccionable y conecta su recolección con la lógica del nivel.
func add_pickup(kind: String, pos: Vector2, value := 0) -> Pickup:
	var p := Pickup.new(kind, value)
	p.position = pos
	world.add_child(p)
	p.gate_check = mission_block
	p.collected.connect(on_pickup)
	return p


func add_hiding_bush(pos: Vector2, kind := "", value := 0, flowers := false) -> HidingBush:
	var b := HidingBush.new(kind, value, flowers)
	b.position = pos
	world.add_child(b)
	b.gate_check = mission_block
	b.revealed.connect(func(item: Pickup):
		item.gate_check = mission_block
		item.collected.connect(on_pickup)
	)
	return b


func on_pickup(_item: Pickup) -> void:
	pass


## El animal guía da la misión: mientras no se hable con él, los objetos del
## nivel no se pueden recoger. Devuelve el aviso a mostrar, o "" si ya se puede.
func mission_block() -> String:
	return ""


# Coloca la puerta y conecta el aviso de que el jugador la ha cruzado.
func add_gate(style: String, pos: Vector2, scale_k := 1.0) -> Gate:
	var g := Gate.new(style, scale_k)
	g.position = pos
	world.add_child(g)
	g.entered.connect(_on_gate_entered)
	return g


func add_water(r: Rect2, flow := Vector2(0, 30)) -> ColorRect:
	if _water_shader == null:
		_water_shader = Shader.new()
		_water_shader.code = WATER_SHADER
	var cr := ColorRect.new()
	cr.position = r.position
	cr.size = r.size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = _water_shader
	mat.set_shader_parameter("size", r.size)
	mat.set_shader_parameter("flow", flow)
	cr.material = mat
	water_layer.add_child(cr)
	return cr


func add_butterflies(n: int, area: Rect2) -> void:
	for i in n:
		var b := Props.Butterfly.new()
		b.position = Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))
		b.radius = Vector2(randf_range(50, 110), randf_range(25, 50))
		b.speed = randf_range(0.4, 0.8)
		add_child(b)


## Fila de vegetación decorativa (borde de selva) a lo largo de una línea.
func add_jungle_border(y: float, x0: float, x1: float, step := 120.0, seed_value := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := x0
	while x <= x1:
		var kind: String = ["tree_big", "tree_palm", "tree_big2"][rng.randi() % 3]
		add_prop(kind, Vector2(x + rng.randf_range(-20, 20), y + rng.randf_range(-12, 12)), Vector2.ZERO, 40.0, 0.015)
		x += step + rng.randf_range(-15, 25)


# ---------------------------------------------------------------- FLUJO
## Diálogo bloqueante (usar con await).
# Muestra las líneas del diálogo y espera a que el jugador las cierre antes de continuar la interacción.
func say(speaker: String, lines: Array, npc: Npc = null) -> void:
	busy = true
	nico.can_move = false
	if npc:
		npc.set_talking(true)
	dialog.show_lines(speaker, lines)
	await dialog.finished
	if npc and is_instance_valid(npc):
		npc.set_talking(false)
	await UI.delay(self, 0.15)
	busy = false
	if puzzle == null and not _exiting:
		nico.can_move = true


## Abre un puzzle (pausa el juego). Devuelve true si se resolvió.
# Suspende temporalmente el control de Nico. La señal solved registra el acierto y closed permite reanudar el juego y devolver el resultado.
func open_puzzle(p: PuzzlePanel) -> bool:
	puzzle = p
	busy = true
	nico.can_move = false
	var result := {"ok": false}
	p.solved.connect(func(): result["ok"] = true)
	add_child(p)
	get_tree().paused = true
	await p.closed
	get_tree().paused = false
	puzzle = null
	await UI.delay(self, 0.12)
	busy = false
	if not _exiting:
		nico.can_move = true
	return result["ok"]


# Crea el candado con su solución. Solo un resultado correcto lleva a unlock_gate().
func open_lock(gate: Gate, code: String, icons: Array[Texture2D], captions: Array[String] = [], hint := "") -> void:
	var ok: bool = await open_puzzle(CodeLock.new(code, icons, captions, hint))
	if ok:
		await unlock_gate(gate, code)


# Espera a que se abra la puerta, registra el código en Game, actualiza el HUD y devuelve el control al jugador.
func unlock_gate(gate: Gate, code: String) -> void:
	busy = true
	nico.can_move = false
	await gate.open()
	if level_index < 3:
		Game.complete_level(level_index, code)
		hud.reveal_code(level_index, code)
	nico.celebrate()
	busy = false
	nico.can_move = true
	update_objective()


# Al cruzar una puerta abierta inicia la transición. _exiting evita que se solicite dos veces.
func _on_gate_entered() -> void:
	if _exiting:
		return
	_exiting = true
	nico.can_move = false
	Audio.play("correct")
	Game.next_level()


# Si el nivel está disponible, contabiliza el uso de la pista y muestra el mensaje del guía.
func request_hint() -> void:
	if busy or pause_menu.is_open():
		return
	Game.use_hint()
	Audio.play("hint")
	on_hint_shown()
	await say(helper_name, [get_hint()])


func open_pause() -> void:
	if busy or puzzle != null or dialog.is_open or pause_menu.is_open():
		return
	pause_menu.open()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		open_pause()
	elif event.is_action_pressed("hint"):
		get_viewport().set_input_as_handled()
		request_hint()


func _title_card() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.panel_style(UI.GOLD, 30, 6))
	p.custom_minimum_size = Vector2(560, 0)
	p.position = Vector2(360, -200)
	layer.add_child(p)
	var vb := VBoxContainer.new()
	p.add_child(vb)
	var top := "Sala final" if level_index >= 3 else "Nivel %d" % (level_index + 1)
	var l1 := UI.label(top, 30, UI.INK)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l1)
	var l2 := UI.label(Game.LEVEL_NAMES[level_index], 44, Color.WHITE, 12, UI.INK)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l2)
	var tw := create_tween()
	tw.tween_property(p, "position:y", 220.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	tw.tween_property(p, "position:y", -220.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(layer.queue_free)


## Texturas tipadas para los candados.
func tex_list(names: Array) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for n in names:
		out.append(Art.tex(n))
	return out
