extends Node
## Medición de rendimiento para la sección de resultados del trabajo escrito.
## Para cada escena mide: tiempo de carga e instanciación, número de nodos,
## FPS promedio y mínimo (sin sincronización vertical, para ver el margen real),
## tiempo de proceso por cuadro, llamadas de dibujo y memoria.
## Ejecutar:  Godot.exe --path . res://tests/benchmark.tscn -- --out=C:/ruta/benchmark.csv

const SECONDS_PER_SCENE := 4.0

var out_path := "user://benchmark.csv"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	Game.save_path = "user://bench_progreso.cfg"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(0.5).timeout
	var rows: PackedStringArray = []
	rows.append("escena,carga_ms,nodos,fps_promedio,fps_minimo,proceso_ms,llamadas_dibujo,memoria_mb")
	var scenes := [
		["Menú principal", Game.MENU_SCENE],
		["Carga", Game.LOADING_SCENE],
		["Nivel 1", Game.LEVEL_SCENES[0]],
		["Transición", Game.TRANSITION_SCENE],
		["Nivel 2", Game.LEVEL_SCENES[1]],
		["Nivel 3", Game.LEVEL_SCENES[2]],
		["Sala final", Game.LEVEL_SCENES[3]],
		["Victoria", Game.VICTORY_SCENE],
		["Créditos", Game.CREDITS_SCENE],
	]
	for s in scenes:
		rows.append(await _measure(s[0], s[1]))
	var info := "equipo,%s | %s | %s | Godot %s" % [OS.get_name(), OS.get_processor_name(),
			RenderingServer.get_video_adapter_name(), Engine.get_version_info().string]
	rows.append(info)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	f.close()
	print("\n".join(rows))
	get_tree().quit()


func _measure(label: String, path: String) -> String:
	Game.current_level = 0
	var t0 := Time.get_ticks_usec()
	var packed: PackedScene = load(path)
	var scene := packed.instantiate()
	add_child(scene)
	await get_tree().process_frame
	var load_ms := (Time.get_ticks_usec() - t0) / 1000.0
	await get_tree().create_timer(0.5).timeout
	var frames := 0
	var worst := 0.0
	var proc_sum := 0.0
	var draw_sum := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	while (Time.get_ticks_usec() - start) / 1000000.0 < SECONDS_PER_SCENE:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000000.0)
		last = now
		frames += 1
		proc_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		draw_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var elapsed := (Time.get_ticks_usec() - start) / 1000000.0
	var nodes := _count(scene)
	var mem := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	scene.queue_free()
	await get_tree().create_timer(0.3).timeout
	return "%s,%.1f,%d,%.0f,%.0f,%.2f,%.0f,%.1f" % [label, load_ms, nodes, frames / elapsed,
			1.0 / maxf(worst, 0.0001), proc_sum / frames, draw_sum / frames, mem]


func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count(ch)
	return c
