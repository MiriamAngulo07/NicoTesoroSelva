class_name CreditsScreen
extends Control
## Escena de créditos: los nombres del equipo, sus roles, el profesor, la
## universidad y las herramientas suben por la pantalla sobre la selva.
## Se abre desde el menú principal y desde la pantalla de victoria.
## Esc, el botón "Volver" o el final del desplazamiento regresan al menú.

## Integrantes del grupo y el área que lideró cada uno.
const TEAM := [
	["Joseph, Wanytchy", "Líder de proyecto y diseño de niveles"],
	["Jaén, Diego", "Programación"],
	["Angulo, Miriam", "Arte y animación"],
	["Gutiérrez, Abel", "Sonido y pruebas"],
	["Vallejos, Elbis", "Documentación y marketing"],
]
## Velocidad del desplazamiento (píxeles por segundo).
const SPEED := 55.0

var _roll: VBoxContainer
var _finished := false


# Prepara el fondo y la lista de créditos que se muestra al entrar en la escena.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Audio.play_music("jungle")
	_build_background()
	_build_roll()
	var back := UI.button("Volver", UI.BLUE, 26, true)
	back.position = Vector2(1100, 24)
	back.pressed.connect(_back)
	add_child(back)
	back.grab_focus.call_deferred()


# Actualiza el desplazamiento del contenido durante la reproducción.
func _process(delta: float) -> void:
	if _finished:
		return
	_roll.position.y -= SPEED * delta
	# Cuando el "¡Gracias por jugar!" llega al centro, el desplazamiento se detiene.
	var end_y := 360.0 - _roll.size.y + 60.0
	if _roll.position.y <= end_y:
		_roll.position.y = end_y
		_finished = true
		await UI.delay(self, 4.0)
		_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()


# Vuelve al menú a través del controlador global Game.
func _back() -> void:
	if get_tree().current_scene != self:
		return
	Game.go_to_menu()


# Construye las secciones de texto que forman la lista de créditos.
func _build_roll() -> void:
	_roll = VBoxContainer.new()
	_roll.add_theme_constant_override("separation", 14)
	_roll.custom_minimum_size = Vector2(1280, 0)
	_roll.size = Vector2(1280, 0)
	_roll.position = Vector2(0, 720)
	add_child(_roll)
	var logo := UI.tex_rect(Art.tex("logo"), Vector2(600, 183))
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_roll.add_child(logo)
	_line("Un videojuego educativo de matemáticas para niños de 7 a 9 años", 26, Color.WHITE)
	_gap(30)
	_section("EQUIPO DE DESARROLLO")
	for m in TEAM:
		_line(m[0], 34, Color.WHITE)
		_line(m[1], 24, Color("#d8f0c8"))
		_gap(6)
	_gap(24)
	_section("PROFESOR")
	_line("Ing. Samuel Jiménez", 32, Color.WHITE)
	_gap(24)
	_section("ASIGNATURA")
	_line("Animación y Producción Digital", 30, Color.WHITE)
	_line("Licenciatura en Ingeniería de Software", 24, Color("#d8f0c8"))
	_gap(24)
	_section("UNIVERSIDAD")
	_line("Universidad Tecnológica de Panamá", 30, Color.WHITE)
	_line("Facultad de Ingeniería de Sistemas Computacionales", 24, Color("#d8f0c8"))
	_line("Semestre II, 2026", 24, Color("#d8f0c8"))
	_gap(24)
	_section("PERSONAJES")
	_line("Nico, el explorador", 28, Color.WHITE)
	_line("Toto, el mono tití", 28, Color.WHITE)
	_line("Lola, la guacamaya", 28, Color.WHITE)
	_gap(24)
	_section("HERRAMIENTAS")
	_line("Godot Engine 4.7 · GDScript", 28, Color.WHITE)
	_line("Python: dibujo de sprites y creación de sonidos por código", 24, Color("#d8f0c8"))
	_gap(60)
	_line("¡Gracias por jugar!", 56, UI.GOLD, 14)
	_line("El verdadero tesoro es la curiosidad para aprender.", 26, Color.WHITE)


func _section(text: String) -> void:
	_line(text, 28, UI.GOLD, 8)


func _line(text: String, size: int, color: Color, outline := 8) -> void:
	var l := UI.label(text, size, color, outline, UI.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roll.add_child(l)


func _gap(h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	_roll.add_child(c)


func _build_background() -> void:
	var bg := ShapeLayer.new()
	bg.texture = Art.tex("grass")
	bg.add_dirt_path(PackedVector2Array([Vector2(-20, 690), Vector2(400, 640), Vector2(880, 660), Vector2(1300, 620)]), 80.0)
	add_child(bg)
	var scene := Node2D.new()
	scene.y_sort_enabled = true
	add_child(scene)
	for item in [["tree_big", Vector2(70, 320)], ["tree_palm", Vector2(190, 250)], ["tree_big2", Vector2(1090, 270)],
			["tree_palm", Vector2(1220, 340)], ["bush_flowers", Vector2(120, 540)], ["fern", Vector2(1160, 540)]]:
		var n := Props.prop(item[0], item[1], Vector2.ZERO, 36.0)
		scene.add_child(n)
		Art.add_sway(n.get_node("Sprite"), 0.02)
	# Banda oscura central para que el texto se lea sobre el fondo.
	var band := ColorRect.new()
	band.color = Color(0.06, 0.16, 0.08, 0.72)
	band.position = Vector2(250, 0)
	band.size = Vector2(780, 720)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	_add_character(Art.nico_frames(), "idle_down", Vector2(150, 700), -42)
	_add_character(Art.toto_frames(), "cheer", Vector2(1120, 700), -44)
	_add_character(Art.lola_frames(), "talk", Vector2(1210, 650), -36)


func _add_character(frames: SpriteFrames, anim: String, pos: Vector2, off: float) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.offset = Vector2(0, off)
	s.scale = Vector2(1.4, 1.4)
	s.position = pos
	add_child(s)
	s.play(anim)
