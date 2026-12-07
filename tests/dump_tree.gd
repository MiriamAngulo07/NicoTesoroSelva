extends Node
## Escribe el árbol de nodos de cada escena tal como queda al ejecutarse
## (las escenas se construyen por código, así que el árbol real solo existe en
## tiempo de ejecución). Se usa para la documentación ("Organización de la escena").
## Ejecutar:  Godot_console.exe --headless --path . res://tests/dump_tree.tscn -- --out=C:/ruta/arboles

const MAX_DEPTH := 4
const MAX_SAME := 3

var out_dir := "user://arboles"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.save_path = "user://tree_progreso.cfg"
	var scenes := {
		"menu": Game.MENU_SCENE, "carga": Game.LOADING_SCENE, "nivel1": Game.LEVEL_SCENES[0],
		"transicion": Game.TRANSITION_SCENE, "nivel2": Game.LEVEL_SCENES[1], "nivel3": Game.LEVEL_SCENES[2],
		"sala_final": Game.LEVEL_SCENES[3], "victoria": Game.VICTORY_SCENE, "creditos": Game.CREDITS_SCENE,
	}
	for key in scenes:
		Game.current_level = 0
		var s: Node = load(scenes[key]).instantiate()
		add_child(s)
		for i in 6:
			await get_tree().process_frame
		var lines: PackedStringArray = []
		_walk(s, 0, lines)
		var f := FileAccess.open(out_dir.path_join(key + ".txt"), FileAccess.WRITE)
		f.store_string("\n".join(lines) + "\n")
		f.close()
		s.queue_free()
		await get_tree().process_frame
	print("ARBOLES LISTOS")
	get_tree().quit()


func _label(n: Node) -> String:
	var t := n.get_class()
	var scr: Script = n.get_script()
	if scr and scr.get_global_name() != &"":
		t = String(scr.get_global_name())
	var nm := String(n.name)
	if nm.begins_with("@"):
		return t
	return nm + " (" + t + ")" if nm != t else t


func _walk(n: Node, depth: int, lines: PackedStringArray) -> void:
	lines.append("  ".repeat(depth) + ("└ " if depth > 0 else "") + _label(n))
	if depth >= MAX_DEPTH:
		if n.get_child_count() > 0:
			lines.append("  ".repeat(depth + 1) + "└ … (%d nodos hijos)" % n.get_child_count())
		return
	# Agrupa hijos repetidos del mismo tipo para que el árbol sea legible.
	var groups := {}
	var order: Array = []
	for c in n.get_children():
		var k := _label(c).get_slice(" (", 1) if " (" in _label(c) else _label(c)
		if not groups.has(k):
			groups[k] = []
			order.append(k)
		groups[k].append(c)
	for k in order:
		var list: Array = groups[k]
		for i in mini(list.size(), MAX_SAME):
			_walk(list[i], depth + 1, lines)
		if list.size() > MAX_SAME:
			lines.append("  ".repeat(depth + 1) + "└ … y %d más del mismo tipo" % (list.size() - MAX_SAME))
