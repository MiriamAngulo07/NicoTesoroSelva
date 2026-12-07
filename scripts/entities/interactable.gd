class_name Interactable
extends Area2D
## Zona con la que Nico puede interactuar (tecla E / Espacio).
## Muestra una burbuja animada con la tecla cuando Nico está cerca.

signal interacted(by: Node)

var enabled := true
var prompt_offset := Vector2(0, -100)
var prompt_text := "E"
var _bubble: Control


func _init(radius := 46.0, offset := Vector2(0, -100)) -> void:
	prompt_offset = offset
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	cs.shape = shape
	add_child(cs)


# Indica si este objeto puede ser elegido por el detector de Nico.
func is_enabled() -> bool:
	return enabled and is_visible_in_tree()


# Notifica mediante una señal que Nico actuó sobre el objeto. El nivel decide la respuesta.
func interact(by: Node) -> void:
	if enabled:
		interacted.emit(by)


# Controla si aparece la indicación de interacción junto al objeto.
func show_prompt(on: bool) -> void:
	if on and _bubble == null:
		_bubble = _make_bubble()
		add_child(_bubble)
	if _bubble:
		_bubble.visible = on
		if on:
			UI.pop(_bubble, 1.25, 0.25)


func _make_bubble() -> Control:
	var p := PanelContainer.new()
	var sb := UI.panel_style(Color.WHITE, 14, 4)
	sb.set_content_margin_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.shadow_size = 4
	p.add_theme_stylebox_override("panel", sb)
	var l := UI.label(prompt_text, 26, UI.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.z_index = 50
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = prompt_offset - Vector2(20, 22)
	p.resized.connect(func(): p.pivot_offset = p.size / 2.0)
	var tw := create_tween().set_loops()
	tw.tween_property(p, "position:y", prompt_offset.y - 22 - 6, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(p, "position:y", prompt_offset.y - 22, 0.45).set_trans(Tween.TRANS_SINE)
	return p
