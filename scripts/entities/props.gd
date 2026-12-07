class_name Props
extends RefCounted
## Fábrica de elementos del escenario: árboles, rocas, estatuas, antorchas,
## cofre del tesoro y fauna ambiental (mariposas y tortuga).


## Elemento estático con sombra y, opcionalmente, colisión y vaivén.
# Construye un elemento de escenario que LevelBase puede colocar en distintas posiciones.
static func prop(tex_name: String, pos: Vector2, collider := Vector2.ZERO, shadow_w := 0.0, scale_k := 1.0) -> Node2D:
	var root: Node2D = StaticBody2D.new() if collider != Vector2.ZERO else Node2D.new()
	root.position = pos
	if shadow_w > 0.0:
		root.add_child(Shadow.new(shadow_w, shadow_w * 0.3))
	var s := Art.sprite(tex_name, scale_k)
	s.name = "Sprite"
	root.add_child(s)
	if collider != Vector2.ZERO:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = collider
		cs.shape = r
		cs.position = Vector2(0, -collider.y / 2.0)
		root.add_child(cs)
	return root


# Construye la antorcha animada que se usa como decoración.
static func torch(pos: Vector2) -> Node2D:
	var root := Node2D.new()
	root.position = pos
	var glow := Sprite2D.new()
	glow.texture = Art.glow_texture(160, Color(1, 0.7, 0.3))
	glow.position = Vector2(0, -66)
	glow.modulate.a = 0.55
	root.add_child(glow)
	var a := AnimatedSprite2D.new()
	a.sprite_frames = Art.torch_frames()
	a.offset = Vector2(0, -42)
	root.add_child(a)
	a.play("burn")
	a.frame = randi() % 4
	return root


## Animales de ambientación (animación cuadro a cuadro + trayectoria).
class Butterfly extends Node2D:
	var center := Vector2.ZERO
	var radius := Vector2(80, 40)
	var speed := 0.6
	var _t := 0.0
	var _spr: AnimatedSprite2D

	func _ready() -> void:
		center = position
		_t = randf() * TAU
		_spr = AnimatedSprite2D.new()
		_spr.sprite_frames = Art.butterfly_frames()
		_spr.modulate = Color.from_hsv(randf(), 0.45, 1.0)
		add_child(_spr)
		_spr.play("fly")
		z_index = 20

	func _process(delta: float) -> void:
		_t += delta * speed
		var p := center + Vector2(cos(_t) * radius.x, sin(_t * 2.0) * radius.y)
		_spr.flip_h = p.x < position.x
		position = p


class Turtle extends Node2D:
	var top := 0.0
	var bottom := 720.0
	var speed := 40.0
	var _spr: AnimatedSprite2D

	func _ready() -> void:
		_spr = AnimatedSprite2D.new()
		_spr.sprite_frames = Art.turtle_frames()
		add_child(_spr)
		_spr.play("swim")
		z_index = -5

	func _process(delta: float) -> void:
		position.y += speed * delta
		_spr.rotation = PI if speed > 0.0 else 0.0
		if position.y > bottom or position.y < top:
			speed = -speed
			position.y = clampf(position.y, top, bottom)
