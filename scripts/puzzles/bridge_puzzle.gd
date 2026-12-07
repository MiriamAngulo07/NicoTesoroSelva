class_name BridgePuzzle
extends PuzzlePanel
## Nivel 2 - "Completa el puente": dos filas de piedras siguen un patrón numérico
## (sumar 2, restar 5). El niño arrastra la piedra que falta en cada fila.
## Las dos piedras doradas forman el código de la puerta 2.

const ROWS := [[2, 4, 6, -1, 10], [20, 15, 10, -1, 0]]
const DEFAULT_STONES := [3, 5, 7, 8, 9]

var stones: Array = DEFAULT_STONES.duplicate()
var _slots: Array[Rect2] = []
var _row_done: Array[bool] = [false, false]
var _candidates: Array = []


func _init(collected_values: Array = []) -> void:
	title_text = "Completa el puente con la piedra correcta"
	card_size = Vector2(1000, 620)
	if not collected_values.is_empty():
		stones = collected_values.duplicate()
		stones.sort()


# Busca el hueco marcado con -1 y calcula la diferencia entre dos valores conocidos adyacentes. Aplica esa diferencia al vecino del hueco.
static func missing_value(row: Array) -> int:
	var idx := row.find(-1)
	var diff := 0
	for i in row.size() - 1:
		if int(row[i]) != -1 and int(row[i + 1]) != -1:
			diff = int(row[i + 1]) - int(row[i])
			break
	if idx > 0:
		return int(row[idx - 1]) + diff
	return int(row[idx + 1]) - diff


# Une la respuesta de la primera fila con la de la segunda, en ese orden.
static func expected_code() -> String:
	return str(missing_value(ROWS[0])) + str(missing_value(ROWS[1]))


static func step_text(row: Array) -> String:
	var d: int = int(row[1]) - int(row[0])
	return ("+%d" % d) if d >= 0 else ("−%d" % absi(d))


func build_content() -> void:
	var river := Panel.new()
	var sb := UI.panel_style(Color("#6fb8e8"), 26, 4)
	sb.shadow_size = 0
	river.add_theme_stylebox_override("panel", sb)
	river.position = Vector2(40, 0)
	river.size = Vector2(920, 260)
	content.add_child(river)
	for r in ROWS.size():
		var row: Array = ROWS[r]
		for i in row.size():
			var p := Vector2(150 + i * 150, 22 + r * 118)
			var v: int = row[i]
			var tr := UI.tex_rect(Art.tex("stone_num"), Vector2(104, 76))
			tr.position = p
			content.add_child(tr)
			var l := UI.label("?" if v < 0 else str(v), 38, Color.WHITE, 10, UI.INK)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.size = Vector2(104, 70)
			l.position = p
			content.add_child(l)
			if v < 0:
				tr.modulate = Color(1, 1, 1, 0.35)
				_slots.append(Rect2(p, Vector2(104, 76)))
	for i in stones.size():
		var v: int = stones[i]
		var d := PuzzlePanel.Draggable.new(Art.tex("stone_num"), Vector2(104, 76), v, str(v))
		d.home = Vector2(180 + i * 135, 300)
		d.position = d.home
		d.dropped.connect(_on_dropped)
		content.add_child(d)
		_candidates.append(d)
	say("Arrastra la piedra que falta en cada fila del puente.")


# Comprueba la fila donde se soltó la piedra y compara su número con el valor calculado para el hueco.
func _on_dropped(item: PuzzlePanel.Draggable) -> void:
	for r in _slots.size():
		if _row_done[r]:
			continue
		if _slots[r].grow(24).has_point(item.center()):
			if int(item.data) == missing_value(ROWS[r]):
				_row_done[r] = true
				item.snap_to(_slots[r].position)
				item.modulate = Color(1, 0.86, 0.35)
				Audio.play("correct")
				_show_steps(r)
				if _row_done[0] and _row_done[1]:
					_finish()
				else:
					say("¡Muy bien! Esa piedra encaja perfecto.", "good")
			else:
				item.go_home()
				if r == 0:
					wrong("¡Casi! Mira cuánto aumenta cada piedra: 2, 4, 6...")
				else:
					wrong("¡Casi! Aquí los números bajan. ¿Cuánto bajan cada vez?")
			return
	item.go_home()


# Explica el salto numérico de la fila que se acaba de completar.
func _show_steps(r: int) -> void:
	var txt := step_text(ROWS[r])
	for i in 4:
		var l := UI.label(txt, 24, UI.GOLD, 7, UI.INK)
		l.position = Vector2(150 + i * 150 + 108, 2 + r * 118)
		content.add_child(l)
		l.modulate.a = 0.0
		l.create_tween().tween_property(l, "modulate:a", 1.0, 0.3).set_delay(i * 0.12)


func _finish() -> void:
	for c in _candidates:
		var d: PuzzlePanel.Draggable = c
		if not d.locked:
			d.create_tween().tween_property(d, "modulate:a", 0.0, 0.3)
			d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	say("¡Puente reparado! Las piedras doradas son 8 y 5.", "good")
	await UI.delay(self, 0.4)
	show_code_reward(expected_code(), "¡Piedras doradas!", Vector2(250, 290))
