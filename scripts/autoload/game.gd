extends Node
## Autoload "Game": estado global de la partida, progreso, códigos obtenidos,
## pistas usadas (estrellas), ajustes, guardado y transiciones entre escenas.

signal code_revealed(level: int, code: String)

const LEVEL_SCENES := [
	"res://scenes/levels/level_1.tscn",
	"res://scenes/levels/level_2.tscn",
	"res://scenes/levels/level_3.tscn",
	"res://scenes/levels/final_room.tscn",
]
const LEVEL_NAMES := ["La Entrada de la Selva", "El Río de los Puentes", "El Templo Antiguo", "La Sala del Tesoro"]
## Lo que el niño practica en cada nivel (se muestra en las escenas de carga y transición).
const LEVEL_SKILLS := [
	"Contar y clasificar objetos por su tipo",
	"Descubrir patrones en secuencias numéricas",
	"Resolver sumas y restas sencillas",
	"Unir los tres códigos en el orden correcto",
]
## Icono de cada nivel (los mismos del HUD) y el cofre para la sala final.
const LEVEL_ICONS := ["icon_leaf", "icon_wave", "icon_temple", "chest_closed"]
## Código de 2 dígitos que entrega cada nivel (puertas 1, 2 y 3).
const SOLUTIONS := ["53", "85", "92"]
const MENU_SCENE := "res://scenes/main_menu.tscn"
const VICTORY_SCENE := "res://scenes/victory.tscn"
const LOADING_SCENE := "res://scenes/loading.tscn"
const TRANSITION_SCENE := "res://scenes/transition.tscn"
const CREDITS_SCENE := "res://scenes/credits.tscn"
const SAVE_PATH := "user://progreso.cfg"

var codes: Array[String] = ["", "", ""]
var hints_used: Array[int] = [0, 0, 0, 0]
var level_times: Array[float] = [0.0, 0.0, 0.0, 0.0]
var current_level := 0
var unlocked_level := 0
var best_stars: Array[int] = [0, 0, 0, 0]
var games_completed := 0
var music_volume := 0.7
var sfx_volume := 0.9
var fullscreen := false

## Ruta de guardado (las pruebas automáticas usan otra para no tocar la partida real).
var save_path := SAVE_PATH
var _level_start_ms := 0
var _fade_layer: CanvasLayer
var _fade: ColorRect
var _changing := false


# Prepara las acciones, el fundido y el guardado antes de que el jugador use el menú.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()
	_build_fade()
	load_data()
	apply_settings()


## Libera cachés estáticas al cerrar (evita avisos de recursos retenidos).
func _exit_tree() -> void:
	Art.clear_cache()
	LevelBase.clear_cache()


# InputMap relaciona los nombres de acciones con las teclas. Nico consulta las acciones, por lo que aquí se pueden modificar los controles.
func _register_inputs() -> void:
	var map := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"interact": [KEY_E, KEY_SPACE], "pause": [KEY_ESCAPE, KEY_P], "hint": [KEY_H],
		"fullscreen": [KEY_F11],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


## F11 cambia entre ventana y pantalla completa en cualquier momento.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		fullscreen = not fullscreen
		apply_settings()
		save_data()
		get_viewport().set_input_as_handled()


## Dentro del editor de Godot el juego corre incrustado y no puede ponerse en
## pantalla completa; en el ejecutable (.exe) sí funciona.
func is_embedded() -> bool:
	return Engine.has_method("is_embedded_in_editor") and bool(Engine.call("is_embedded_in_editor"))


# La capa de fundido cubre la pantalla durante los cambios de escena.
func _build_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color("#1d3b22")
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade)


# ------------------------------------------------------------------ PROGRESO
# Transforma la cantidad de pistas en estrellas: cero da tres, una o dos dan dos y desde tres se da una.
func stars_for(hints: int) -> int:
	if hints <= 0:
		return 3
	if hints <= 2:
		return 2
	return 1


func level_stars(level: int) -> int:
	return stars_for(hints_used[level])


# Concatena las soluciones de los tres niveles en su orden original para obtener los seis dígitos de la sala final.
func final_code() -> String:
	return "".join(SOLUTIONS)


func use_hint() -> void:
	hints_used[current_level] += 1


# Reinicia los datos de la partida, guarda ese estado y solicita la carga del primer nivel, cuyo índice es cero.
func new_game() -> void:
	codes = ["", "", ""]
	hints_used = [0, 0, 0, 0]
	level_times = [0.0, 0.0, 0.0, 0.0]
	unlocked_level = 0
	save_data()
	goto_level(0)


# Acota el nivel desbloqueado a un índice válido antes de retomar la partida.
func continue_game() -> void:
	goto_level(clampi(unlocked_level, 0, LEVEL_SCENES.size() - 1))


func has_progress() -> bool:
	return unlocked_level > 0


# Registra qué nivel comienza y toma el instante que servirá para calcular su duración.
func begin_level(level: int) -> void:
	current_level = level
	_level_start_ms = Time.get_ticks_msec()


## Se llama cuando el jugador abre la puerta del nivel con su código.
# Registra el código, calcula el tiempo transcurrido, actualiza el mayor nivel desbloqueado y persiste el avance.
func complete_level(level: int, code: String) -> void:
	if level < codes.size():
		codes[level] = code
		code_revealed.emit(level, code)
	level_times[level] = (Time.get_ticks_msec() - _level_start_ms) / 1000.0
	unlocked_level = maxi(unlocked_level, level + 1)
	save_data()


## Para entrar a un nivel se pasa primero por la escena de carga, que carga el
## nivel en segundo plano y luego cambia a él (ver loading_screen.gd).
# Selecciona el índice que leerá la pantalla de carga para ubicar la escena correspondiente.
func goto_level(level: int) -> void:
	current_level = level
	change_scene(LOADING_SCENE)


## Al cruzar la puerta de un nivel se muestra la escena de transición con el
## código obtenido; desde ahí el botón "Continuar" llama a goto_level(siguiente).
# Abre la pantalla de transición. El índice actual se conserva para que esa pantalla pueda mostrar el resultado del nivel recién completado.
func next_level() -> void:
	change_scene(TRANSITION_SCENE)


# Centraliza el destino de los botones de Créditos del menú y de la victoria.
func show_credits() -> void:
	change_scene(CREDITS_SCENE)


func finish_game() -> void:
	level_times[3] = (Time.get_ticks_msec() - _level_start_ms) / 1000.0
	for i in 4:
		best_stars[i] = maxi(best_stars[i], level_stars(i))
	games_completed += 1
	unlocked_level = 0
	save_data()
	change_scene(VICTORY_SCENE)


func total_time() -> float:
	var t := 0.0
	for v in level_times:
		t += v
	return t


func go_to_menu() -> void:
	change_scene(MENU_SCENE)


## Cambia de escena con un fundido a verde oscuro. "target" puede ser la ruta de
## una escena (String) o una escena ya cargada (PackedScene, la usa la escena de carga).
# La bandera _changing evita cambios simultáneos. Tras oscurecer, se cambia por ruta o por PackedScene y después se retira el fundido.
func change_scene(target: Variant) -> void:
	if _changing:
		return
	_changing = true
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, 0.35)
	await tw.finished
	get_tree().paused = false
	if target is PackedScene:
		get_tree().change_scene_to_packed(target)
	else:
		get_tree().change_scene_to_file(target)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "modulate:a", 0.0, 0.45)
	_changing = false


# ------------------------------------------------------------------ AJUSTES
func apply_settings() -> void:
	Audio.set_volumes(music_volume, sfx_volume)
	if DisplayServer.get_name() != "headless":
		var mode := Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
		var win := get_window()
		if win.mode != mode:
			win.mode = mode


# Serializa el progreso y las preferencias con ConfigFile. Una ruta opcional permite usar un archivo independiente en las pruebas.
func save_data(path := "") -> Error:
	if path == "":
		path = save_path
	var cf := ConfigFile.new()
	cf.set_value("progreso", "codes", codes)
	cf.set_value("progreso", "hints_used", hints_used)
	cf.set_value("progreso", "level_times", level_times)
	cf.set_value("progreso", "unlocked_level", unlocked_level)
	cf.set_value("progreso", "best_stars", best_stars)
	cf.set_value("progreso", "games_completed", games_completed)
	cf.set_value("ajustes", "music_volume", music_volume)
	cf.set_value("ajustes", "sfx_volume", sfx_volume)
	cf.set_value("ajustes", "fullscreen", fullscreen)
	return cf.save(path)


# Recupera los datos persistidos y usa los valores por defecto cuando falta una clave.
func load_data(path := "") -> void:
	if path == "":
		path = save_path
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return
	codes.assign(cf.get_value("progreso", "codes", codes))
	hints_used.assign(cf.get_value("progreso", "hints_used", hints_used))
	level_times.assign(cf.get_value("progreso", "level_times", level_times))
	unlocked_level = cf.get_value("progreso", "unlocked_level", 0)
	best_stars.assign(cf.get_value("progreso", "best_stars", best_stars))
	games_completed = cf.get_value("progreso", "games_completed", 0)
	music_volume = cf.get_value("ajustes", "music_volume", music_volume)
	sfx_volume = cf.get_value("ajustes", "sfx_volume", sfx_volume)
	fullscreen = cf.get_value("ajustes", "fullscreen", fullscreen)
