class_name Shadow
extends Node2D
## Sombra elíptica suave bajo personajes y objetos (da sensación de volumen).

var rx := 24.0
var ry := 8.0
var alpha := 0.22


func _init(radius_x := 24.0, radius_y := 8.0) -> void:
	rx = radius_x
	ry = radius_y
	z_index = -1


# Dibuja la sombra del objeto dentro de su nodo de apoyo.
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, ry / rx))
	draw_circle(Vector2.ZERO, rx, Color(0, 0, 0, alpha))
	draw_circle(Vector2.ZERO, rx * 0.7, Color(0, 0, 0, alpha * 0.6))
