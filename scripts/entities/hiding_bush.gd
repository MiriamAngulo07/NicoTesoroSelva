class_name HidingBush
extends StaticBody2D
## Arbusto que se puede sacudir. Puede esconder un objeto (fruta o piedra).

signal revealed(item: Pickup)

var hidden_kind := ""
var hidden_value := 0
var searched := false
var sprite: Sprite2D
var area: Interactable
var _hint_fx: CPUParticles2D
## Devuelve un mensaje si todavía no se puede sacudir (misión no recibida).
var gate_check := Callable()


func _init(kind := "", value := 0, flowers := false) -> void:
	hidden_kind = kind
	hidden_value = value
	sprite = Art.sprite("bush_flowers" if flowers else "bush")


func _ready() -> void:
	add_child(Shadow.new(40, 10))
	add_child(sprite)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(70, 22)
	cs.shape = shape
	cs.position = Vector2(0, -10)
	add_child(cs)
	area = Interactable.new(56.0, Vector2(0, -92))
	area.position = Vector2(0, -10)
	add_child(area)
	area.interacted.connect(func(_by): _on_interact())
	Art.add_sway(sprite, 0.02, 2.2)


# Inicia la respuesta del arbusto cuando Nico interactúa con su área.
func _on_interact() -> void:
	if gate_check.is_valid():
		var msg: String = gate_check.call()
		if msg != "":
			Audio.play("wrong", -8.0)
			_float_text(msg)
			return
	shake()


func has_item() -> bool:
	return hidden_kind != "" and not searched


# Ejecuta la animación del arbusto y, si hay un objeto oculto disponible, lo revela.
func shake() -> void:
	Audio.play("bush")
	var tw := create_tween()
	for i in 4:
		tw.tween_property(sprite, "rotation", 0.12 * (1.0 if i % 2 == 0 else -1.0), 0.06)
	tw.tween_property(sprite, "rotation", 0.0, 0.08)
	var leaves := Art.sparkles(10, Color(0.4, 0.8, 0.3))
	leaves.position = Vector2(0, -40)
	add_child(leaves)
	if has_item():
		searched = true
		set_hint(false)
		var p := Pickup.new(hidden_kind, hidden_value)
		get_parent().add_child(p)
		var side := 1.0 if randf() < 0.5 else -1.0
		p.pop_from(position + Vector2(0, -6), position + Vector2(side * 64, 26))
		revealed.emit(p)
	elif not searched:
		searched = true
		_float_text("¡Nada aquí!")
	else:
		_float_text("¡Ya lo revisaste!")


## Destello que delata el arbusto (lo usa el sistema de pistas).
func set_hint(on: bool) -> void:
	if on and has_item():
		if _hint_fx == null:
			_hint_fx = Art.sparkles(10, Color(1, 0.95, 0.4), false)
			_hint_fx.position = Vector2(0, -50)
			_hint_fx.lifetime = 1.2
			_hint_fx.gravity = Vector2(0, -40)
			_hint_fx.initial_velocity_max = 80
			add_child(_hint_fx)
		_hint_fx.emitting = true
	elif _hint_fx:
		_hint_fx.emitting = false


func _float_text(t: String) -> void:
	var l := UI.label(t, 22, Color.WHITE, 7, UI.INK)
	l.position = Vector2(-150, -110)
	l.size = Vector2(300, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 60
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", -150.0, 1.0)
	tw.tween_property(l, "modulate:a", 0.0, 1.0).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)
