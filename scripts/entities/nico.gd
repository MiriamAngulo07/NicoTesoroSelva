class_name Nico
extends CharacterBody2D
## Protagonista. Movimiento top-down con teclado (WASD / flechas), animación por
## dirección (idle/caminar en 3 vistas, el lado izquierdo se obtiene volteando)
## e interacción con el objeto más cercano (E / Espacio).

const SPEED := 235.0

var can_move := true
var facing := "down"
var sprite: AnimatedSprite2D
var _zone: Area2D
var _step_timer := 0.0
var _prompt_target: Interactable = null


# Monta el cuerpo del personaje, su animación y el área que detecta objetos cercanos.
func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("player")
	add_child(Shadow.new(22, 8))
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = Art.nico_frames()
	sprite.offset = Vector2(0, -42)
	add_child(sprite)
	sprite.play("idle_down")
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	col.shape = shape
	col.position = Vector2(0, -6)
	add_child(col)
	_zone = Area2D.new()
	_zone.collision_layer = 0
	_zone.collision_mask = 2
	var zc := CollisionShape2D.new()
	var zs := CircleShape2D.new()
	zs.radius = 40.0
	zc.shape = zs
	zc.position = Vector2(0, -16)
	_zone.add_child(zc)
	add_child(_zone)


# Parte con dirección cero. Si can_move lo permite, lee las cuatro acciones, multiplica la dirección por SPEED y mueve el cuerpo con sus colisiones.
func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if can_move:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * SPEED
	move_and_slide()
	_animate(dir, delta)
	_update_prompt()


# Usa la dirección para elegir la orientación y la animación de caminar o reposo. delta permite medir el intervalo entre pasos.
func _animate(dir: Vector2, delta: float) -> void:
	if dir.length() > 0.1:
		if absf(dir.x) > absf(dir.y):
			facing = "side"
			sprite.flip_h = dir.x < 0.0
		else:
			facing = "down" if dir.y > 0.0 else "up"
		_play("walk_" + facing)
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.3
			Audio.play("step", -12.0, true)
	else:
		_play("idle_" + facing)


func _play(anim: String) -> void:
	if sprite.animation != anim:
		sprite.play(anim)


# Cuando llega la acción interact y Nico tiene el control, entrega la interacción al objeto habilitado más cercano.
func _unhandled_input(event: InputEvent) -> void:
	if not can_move:
		return
	if event.is_action_pressed("interact"):
		var t := nearest_interactable()
		if t:
			get_viewport().set_input_as_handled()
			t.interact(self)


# Recorre las áreas superpuestas, filtra los objetos interactivos habilitados y conserva el de menor distancia. Devuelve null si no encuentra ninguno.
func nearest_interactable() -> Interactable:
	var best: Interactable = null
	var best_d := INF
	for a in _zone.get_overlapping_areas():
		if a is Interactable and a.is_enabled():
			var d := a.global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				best = a
	return best


# Actualiza qué objeto muestra el aviso de interacción según la posición actual de Nico.
func _update_prompt() -> void:
	var t: Interactable = nearest_interactable() if can_move else null
	if t != _prompt_target:
		if _prompt_target and is_instance_valid(_prompt_target):
			_prompt_target.show_prompt(false)
		_prompt_target = t
		if t:
			t.show_prompt(true)


## Celebración breve (saltito) al lograr algo.
func celebrate() -> void:
	var tw := create_tween()
	tw.tween_property(sprite, "position:y", -22.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position:y", -14.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Camina automáticamente hasta un punto (usado al cruzar puertas).
# Mueve al personaje hacia una posición durante una secuencia controlada por el juego.
func walk_to(target: Vector2, speed := 160.0) -> void:
	can_move = false
	var dir := (target - position).normalized()
	_animate(dir, 0.0)
	var tw := create_tween()
	tw.tween_property(self, "position", target, position.distance_to(target) / speed)
	await tw.finished
	_play("idle_up")
