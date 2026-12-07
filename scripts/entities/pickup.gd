class_name Pickup
extends Area2D
## Objeto recogible (fruta o piedra numerada). Flota, brilla y se recoge al tocarlo.

signal collected(item: Pickup)

var kind := "banana"
var value := 0
var _holder: Node2D
var _taken := false
## Devuelve un mensaje si todavía no se puede recoger (misión no recibida).
var gate_check := Callable()
var _last_msg_ms := -10000


func _init(item_kind := "banana", item_value := 0) -> void:
	kind = item_kind
	value = item_value
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 22.0
	cs.shape = shape
	cs.position = Vector2(0, -14)
	add_child(cs)


func _ready() -> void:
	add_child(Shadow.new(16, 6))
	_holder = Node2D.new()
	add_child(_holder)
	var tex_name := kind
	if kind == "stone":
		tex_name = "stone_num"
	var s := Sprite2D.new()
	s.texture = Art.tex(tex_name)
	s.position = Vector2(0, -26)
	if kind == "stone":
		s.scale = Vector2(0.8, 0.8)
	_holder.add_child(s)
	if kind == "stone":
		var l := UI.label(str(value), 30, Color.WHITE, 8, UI.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(60, 40)
		l.position = Vector2(-30, -50)
		_holder.add_child(l)
	Art.add_bob(_holder, 6.0, 0.8 + randf() * 0.3)
	var shine := Art.sparkles(4, Color(1, 1, 0.8), false)
	shine.lifetime = 1.4
	shine.initial_velocity_min = 10
	shine.initial_velocity_max = 30
	shine.gravity = Vector2(0, -10)
	shine.scale_amount_min = 2
	shine.scale_amount_max = 3
	shine.position = Vector2(0, -26)
	shine.emitting = true
	add_child(shine)
	body_entered.connect(_on_body_entered)


# Detecta la llegada del jugador al área del objeto e intenta iniciar la recolección.
func _on_body_entered(body: Node) -> void:
	if body is Nico and not _taken:
		if gate_check.is_valid():
			var msg: String = gate_check.call()
			if msg != "":
				_float_text(msg)
				return
		collect()


func _float_text(t: String) -> void:
	if Time.get_ticks_msec() - _last_msg_ms < 1500:
		return
	_last_msg_ms = Time.get_ticks_msec()
	Audio.play("wrong", -8.0)
	var l := UI.label(t, 22, Color.WHITE, 7, UI.INK)
	l.position = Vector2(-150, -96)
	l.size = Vector2(300, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 60
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", -140.0, 1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.9)
	tw.chain().tween_callback(l.queue_free)


# Gestiona la recolección y notifica al nivel para que actualice el progreso.
func collect() -> void:
	if _taken:
		return
	_taken = true
	set_deferred("monitoring", false)
	Audio.play("pickup")
	var burst := Art.sparkles(14)
	burst.position = Vector2(0, -26)
	add_child(burst)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_holder, "scale", Vector2(1.6, 1.6), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_holder, "position:y", -50.0, 0.35)
	tw.tween_property(_holder, "modulate:a", 0.0, 0.35).set_delay(0.15)
	collected.emit(self)
	await UI.delay(self, 0.9)
	queue_free()


## Aparece saltando desde un arbusto hasta 'target'.
func pop_from(origin: Vector2, target: Vector2) -> void:
	position = origin
	monitoring = false
	scale = Vector2(0.3, 0.3)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:x", target.x, 0.45)
	tw.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	var tv := create_tween()
	tv.tween_property(self, "position:y", minf(origin.y, target.y) - 60.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tv.tween_property(self, "position:y", target.y, 0.23).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tv.finished
	monitoring = true
