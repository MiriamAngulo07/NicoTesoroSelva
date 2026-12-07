extends Node
## Autoload "Audio": música de fondo con fundido cruzado y efectos de sonido
## reproducidos desde un pool de reproductores (buses "Music" y "SFX").

const SFX_PATH := "res://assets/audio/sfx_%s.wav"
const MUSIC_PATH := "res://assets/audio/music_%s.wav"
const SFX_NAMES := ["step", "pickup", "click", "correct", "wrong", "door", "bush", "hint",
		"dial", "talk", "parrot", "monkey", "chest", "victory"]
const POOL_SIZE := 10

var _sfx := {}
var _pool: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current_music := ""


# Prepara los canales y reproductores que se comparten durante toda la partida.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for n in SFX_NAMES:
		_sfx[n] = load(SFX_PATH % n)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music_a = _make_music_player()
	_music_b = _make_music_player()


## Detiene todo al cerrar para liberar las reproducciones en curso.
func _exit_tree() -> void:
	for p in _pool:
		p.stop()
		p.stream = null
	for m in [_music_a, _music_b]:
		m.stop()
		m.stream = null
	_sfx.clear()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	# Respaldo por si el bucle del recurso no estuviera activo.
	p.finished.connect(func(): if p.volume_db > -60.0: p.play())
	return p


## Reproduce un efecto. volume_db relativo, vary = variación aleatoria de tono.
# Reproduce un efecto identificado por su nombre, como pickup o correct.
func play(sfx_name: String, volume_db := 0.0, vary := false) -> void:
	if not _sfx.has(sfx_name):
		push_warning("SFX inexistente: %s" % sfx_name)
		return
	for p in _pool:
		if not p.playing:
			p.stream = _sfx[sfx_name]
			p.volume_db = volume_db
			p.pitch_scale = randf_range(0.9, 1.1) if vary else 1.0
			p.play()
			return


## Cambia la música con un fundido cruzado de 1 segundo.
# Selecciona la pista asociada con la escena.
func play_music(music_name: String) -> void:
	if music_name == _current_music:
		return
	_current_music = music_name
	var stream: AudioStreamWAV = load(MUSIC_PATH % music_name)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var old := _music_a
	var nw := _music_b
	_music_a = nw
	_music_b = old
	nw.stream = stream
	nw.volume_db = -40.0
	nw.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(nw, "volume_db", 0.0, 1.0)
	tw.tween_property(old, "volume_db", -80.0, 1.0)
	tw.chain().tween_callback(old.stop)


# Aplica los volúmenes de música y efectos a sus canales de audio.
func set_volumes(music_linear: float, sfx_linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(music_linear, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(sfx_linear, 0.0001)))
