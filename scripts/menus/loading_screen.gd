class_name LoadingScreen
extends Control
## Escena de carga: aparece antes de cada nivel. Carga la escena del nivel en
## segundo plano con ResourceLoader (en otro hilo) y, mientras tanto, muestra el
## nombre del nivel, lo que se va a practicar, un dato curioso y una barra de
## progreso con Nico corriendo encima.

## Tiempo mínimo en pantalla (segundos) para que el niño alcance a leer el dato.
const MIN_TIME := 2.2
const BAR_POS := Vector2(260, 612)
const BAR_SIZE := Vector2(760, 34)

## Dos datos por nivel: uno de matemáticas y uno de la naturaleza de Panamá.
const TIPS := [
	["Para contar sin equivocarte, separa primero los objetos por tipo: así no cuentas ninguno dos veces.",
	 "El tucán usa su pico gigante para alcanzar frutas y también para refrescarse cuando hace calor."],
	["Un patrón es una regla que se repite. En 2, 4, 6, 8... la regla es sumar 2.",
	 "El mono tití de Panamá, como Toto, pesa más o menos medio kilo: ¡cabe en dos manos!"],
	["Una resta deshace una suma: si 4 + 3 = 7, entonces 7 − 3 = 4.",
	 "El jaguar es el felino más grande de América y todavía vive en las selvas de Panamá."],
	["El código final junta los tres números de las puertas en orden: primero, segundo y tercero.",
	 "La rana dorada es un símbolo de Panamá: cada 14 de agosto se celebra su día."],
]

var target_path := ""
## Escena ya cargada (queda lista para entrar al nivel sin esperas).
var loaded_scene: PackedScene = null
var level := 0
var _requested := false
var _done := false
var _elapsed := 0.0
## Progreso que se dibuja (0 a 1). Avanza suave hacia el progreso real.
var _shown := 0.0
var _fill: Panel
var _nico: AnimatedSprite2D
var _percent: Label


# Lee el índice guardado en Game, configura la pantalla y solicita la carga en segundo plano de la escena del nivel.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	level = clampi(Game.current_level, 0, Game.LEVEL_SCENES.size() - 1)
	target_path = Game.LEVEL_SCENES[level]
	_build()
	# Pide la carga en segundo plano; la escena sigue animándose mientras tanto.
	_requested = ResourceLoader.load_threaded_request(target_path) == OK


# Consulta el estado de la solicitud de carga y actualiza la barra mientras espera el recurso.
func _process(delta: float) -> void:
	_elapsed += delta
	var real := 1.0
	if _requested:
		var progress := []
		var status := ResourceLoader.load_threaded_get_status(target_path, progress)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			real = progress[0]
	# La barra nunca va más rápido que la carga real ni que el tiempo mínimo.
	var goal := minf(real, clampf(_elapsed / MIN_TIME, 0.0, 1.0))
	_shown = move_toward(_shown, goal, delta * 1.5)
	_draw_progress(_shown)
	if _shown >= 1.0 and not _done:
		_finish()


## Si la escena se cierra antes de terminar (por ejemplo, en las pruebas), se
## recoge la carga pendiente para no dejar trabajo suelto en el otro hilo.
func _exit_tree() -> void:
	if _requested and not _done:
		ResourceLoader.load_threaded_get(target_path)


# Entrega la escena ya cargada a Game para completar el cambio de pantalla.
func _finish() -> void:
	_done = true
	if _requested:
		loaded_scene = ResourceLoader.load_threaded_get(target_path) as PackedScene
	_nico.play("idle_down")
	_percent.text = "¡Listo!"
	# Solo cambia de escena si es la escena principal (en las pruebas automáticas
	# se agrega como hija y no debe reemplazar al probador).
	if get_tree().current_scene != self:
		return
	await UI.delay(self, 0.35)
	Game.change_scene(loaded_scene if loaded_scene != null else target_path)


# Actualiza los elementos visuales que representan el progreso.
func _draw_progress(p: float) -> void:
	_fill.size.x = maxf(BAR_SIZE.x * p, 34.0)
	_nico.position.x = BAR_POS.x + BAR_SIZE.x * p
	if not _done:
		_percent.text = "Cargando...  %d %%" % int(round(p * 100.0))


func _build() -> void:
	var bg := ShapeLayer.new()
	bg.texture = Art.tex("grass")
	bg.texture_tint = Color(0.42, 0.55, 0.42)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.18, 0.1, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_add_leaves()

	var icon := UI.tex_rect(Art.tex(Game.LEVEL_ICONS[level]), Vector2(96, 96))
	icon.position = Vector2(592, 26)
	add_child(icon)
	var bob := icon.create_tween().set_loops()
	bob.tween_property(icon, "position:y", 34.0, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(icon, "position:y", 26.0, 0.6).set_trans(Tween.TRANS_SINE)
	var head := "Sala final" if level == 3 else "Nivel %d" % (level + 1)
	add_child(_centered(UI.label(head, 58, UI.GOLD, 14, UI.INK), 122))
	add_child(_centered(UI.label(Game.LEVEL_NAMES[level], 40, Color.WHITE, 12, UI.INK), 196))

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel_style(UI.CREAM, 26, 5))
	card.custom_minimum_size = Vector2(840, 0)
	card.position = Vector2(220, 282)
	add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)
	var skill := UI.label("Vas a practicar: " + Game.LEVEL_SKILLS[level], 26, UI.GREEN.darkened(0.35))
	skill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(skill)
	var tip_title := UI.label("¿Sabías que...?", 28, UI.ORANGE, 6, UI.INK)
	tip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tip_title)
	var tips: Array = TIPS[level]
	var tip := UI.label(tips[randi() % tips.size()], 24, UI.INK)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(780, 0)
	vb.add_child(tip)

	# Barra de progreso: un fondo oscuro y un relleno verde que crece.
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", _bar_style(Color("#2c4a30")))
	back.position = BAR_POS
	back.size = BAR_SIZE
	add_child(back)
	_fill = Panel.new()
	_fill.add_theme_stylebox_override("panel", _bar_style(UI.GREEN))
	_fill.position = BAR_POS
	_fill.size = Vector2(34, BAR_SIZE.y)
	add_child(_fill)
	_percent = UI.label("Cargando...  0 %", 24, Color.WHITE, 8, UI.INK)
	add_child(_centered(_percent, 656))

	# Nico corre sobre la barra (animación de caminar de lado, más rápida).
	_nico = AnimatedSprite2D.new()
	_nico.sprite_frames = Art.nico_frames()
	_nico.offset = Vector2(0, -42)
	_nico.position = Vector2(BAR_POS.x, BAR_POS.y + 6)
	add_child(_nico)
	_nico.play("walk_side")
	_nico.speed_scale = 1.4


func _bar_style(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(17)
	sb.set_border_width_all(4)
	sb.border_color = UI.INK
	return sb


func _centered(l: Label, y: float) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(1280, 0)
	return l


func _add_leaves() -> void:
	var leaves := CPUParticles2D.new()
	leaves.amount = 14
	leaves.lifetime = 8.0
	leaves.preprocess = 8.0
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
