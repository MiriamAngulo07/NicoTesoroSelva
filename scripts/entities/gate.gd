class_name Gate
extends Node2D
## Puerta de piedra con candado numérico. Al abrirse, sus hojas giran sobre las
## bisagras (animación de escala), se levanta polvo y queda libre el paso.

signal entered

var style := "jungle"
var k := 1.0
var is_open := false
var area: Interactable
var inside: Node2D
var _visual: Node2D
var _leaves: Array[Sprite2D] = []
var _blocker: CollisionShape2D
var _exit: Area2D


func _init(style_name := "jungle", scale_k := 1.0) -> void:
	style = style_name
	k = scale_k


# Prepara el sprite, las colisiones y las áreas de interacción de la puerta.
func _ready() -> void:
	_visual = Node2D.new()
	_visual.scale = Vector2(k, k)
	add_child(_visual)
	var frame_name := {"jungle": "gate_jungle", "temple": "gate_temple", "gold": "gate_gold"}[style] as String
	var leaf_name := {"jungle": "leaf_wood", "temple": "leaf_stone", "gold": "leaf_gold"}[style] as String
	var frame := Art.sprite(frame_name)
	_visual.add_child(frame)
	inside = Node2D.new()
	inside.position = Vector2(0, -2)
	_visual.add_child(inside)
	for i in 2:
		var leaf := Sprite2D.new()
		leaf.texture = Art.tex(leaf_name)
		leaf.centered = false
		if i == 0:
			leaf.offset = Vector2(0, -172)
			leaf.position = Vector2(-62, -2)
		else:
			leaf.flip_h = true
			leaf.offset = Vector2(-64, -172)
			leaf.position = Vector2(62, -2)
		_visual.add_child(leaf)
		_leaves.append(leaf)
	var body := StaticBody2D.new()
	add_child(body)
	_add_rect(body, Vector2(-81, -12), Vector2(42, 24))
	_add_rect(body, Vector2(81, -12), Vector2(42, 24))
	_add_rect(body, Vector2(-66, -40), Vector2(8, 70))
	_add_rect(body, Vector2(66, -40), Vector2(8, 70))
	_add_rect(body, Vector2(0, -80), Vector2(124, 10))
	_blocker = _add_rect(body, Vector2(0, -12), Vector2(124, 24))
	_exit = Area2D.new()
	_exit.collision_layer = 0
	_exit.collision_mask = 1
	_exit.monitoring = false
	_add_rect(_exit, Vector2(0, -50), Vector2(100, 30))
	add_child(_exit)
	_exit.body_entered.connect(func(b): if b is Nico and is_open: entered.emit())
	area = Interactable.new(62.0, Vector2(0, -150 * k))
	area.position = Vector2(0, 14)
	add_child(area)


func _add_rect(parent: Node, center: Vector2, size: Vector2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size * k
	cs.shape = shape
	cs.position = center * k
	parent.add_child(cs)
	return cs


# Actualiza el estado de la puerta y ejecuta la apertura para permitir el paso.
func open(instant := false) -> void:
	if is_open:
		return
	is_open = true
	area.enabled = false
	area.show_prompt(false)
	_blocker.set_deferred("disabled", true)
	_exit.set_deferred("monitoring", true)
	if instant:
		for leaf in _leaves:
			leaf.scale.x = 0.12
		return
	Audio.play("door")
	var dust := Art.sparkles(26, Color(0.85, 0.78, 0.62))
	dust.position = Vector2(0, -6)
	dust.gravity = Vector2(0, -30)
	dust.initial_velocity_max = 140
	add_child(dust)
	var tw := create_tween().set_parallel(true)
	for leaf in _leaves:
		tw.tween_property(leaf, "scale:x", 0.12, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(leaf, "modulate", Color(0.7, 0.7, 0.7), 1.3)
	await tw.finished
