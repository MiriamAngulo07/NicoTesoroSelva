class_name Npc
extends StaticBody2D
## Animal amigable (Toto el mono tití o Lola la guacamaya). No hay enemigos:
## los animales guían a Nico, explican las misiones y dan pistas.

var npc_name := "Toto"
var sprite: AnimatedSprite2D
var area: Interactable


func _init(who := "Toto") -> void:
	npc_name = who


# Configura la presentación y el área mediante la cual Nico puede hablar con el personaje.
func _ready() -> void:
	var is_toto := npc_name == "Toto"
	add_child(Shadow.new(26 if is_toto else 20, 8))
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = Art.toto_frames() if is_toto else Art.lola_frames()
	sprite.offset = Vector2(0, -44 if is_toto else -36)
	add_child(sprite)
	sprite.play("idle")
	sprite.frame = randi() % 2
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 22.0
	col.shape = shape
	col.position = Vector2(0, -8)
	add_child(col)
	area = Interactable.new(58.0, Vector2(0, -118 if is_toto else -100))
	add_child(area)


# Cambia la animación del personaje según el estado de la conversación.
func set_talking(on: bool) -> void:
	if npc_name == "Lola":
		sprite.play("talk" if on else "idle")
	elif on:
		UI.pop(sprite, 1.08, 0.3)


func cheer(seconds := 2.5) -> void:
	if npc_name == "Toto":
		sprite.play("cheer")
		Audio.play("monkey", -4.0)
	else:
		sprite.play("talk")
		Audio.play("parrot", -6.0)
	await UI.delay(self, seconds)
	if is_inside_tree():
		sprite.play("idle")


## Salta de alegría (animación por interpolación).
func hop() -> void:
	var tw := create_tween()
	tw.tween_property(sprite, "position:y", -18.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
