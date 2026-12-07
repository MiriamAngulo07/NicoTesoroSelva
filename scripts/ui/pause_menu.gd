class_name PauseMenu
extends CanvasLayer
## Menú de pausa: Continuar, Reiniciar nivel y Salir al menú principal.

signal resumed
signal restart_requested
signal quit_requested

var _root: Control


# Construye las opciones y conecta las acciones de la pausa.
func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.06, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.panel_style(UI.CREAM, 30, 6))
	card.position = Vector2(440, 150)
	card.custom_minimum_size = Vector2(400, 0)
	_root.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)
	var title := UI.label("Pausa", 48, UI.ORANGE, 10, UI.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var b1 := UI.button("Continuar", UI.GREEN, 32, true)
	b1.pressed.connect(close)
	vb.add_child(b1)
	var b2 := UI.button("Reiniciar nivel", UI.ORANGE, 32, true)
	b2.pressed.connect(func(): restart_requested.emit())
	vb.add_child(b2)
	var b3 := UI.button("Salir al menú", UI.RED, 32, true)
	b3.pressed.connect(func(): quit_requested.emit())
	vb.add_child(b3)
	_root.visible = false


func is_open() -> bool:
	return _root.visible


# Muestra el panel que permite continuar, reiniciar o regresar al menú.
func open() -> void:
	_root.visible = true
	get_tree().paused = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.15)


# Cierra el panel de pausa para que pueda continuar la partida.
func close() -> void:
	_root.visible = false
	get_tree().paused = false
	resumed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _root.visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
