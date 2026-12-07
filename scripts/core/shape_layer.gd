class_name ShapeLayer
extends Node2D
## Capa de dibujo vectorial del escenario (suelo, caminos, orillas, muros...).
## Se describe con una lista de primitivas para que cada nivel defina su mapa con datos.

var texture: Texture2D = null
var texture_tint := Color.WHITE
var area := Rect2(0, 0, 1280, 720)
## Cada elemento: {"t":"circle","p":Vector2,"r":float,"c":Color}
##                {"t":"path","pts":PackedVector2Array,"w":float,"c":Color}
##                {"t":"rect","r":Rect2,"c":Color}
##                {"t":"poly","pts":PackedVector2Array,"c":Color}
##                {"t":"texrect","r":Rect2,"tex":Texture2D,"c":Color}
var items: Array = []


func add_circle(p: Vector2, r: float, c: Color) -> void:
	items.append({"t": "circle", "p": p, "r": r, "c": c})


func add_path(pts: PackedVector2Array, w: float, c: Color) -> void:
	items.append({"t": "path", "pts": pts, "w": w, "c": c})


func add_rect(r: Rect2, c: Color) -> void:
	items.append({"t": "rect", "r": r, "c": c})


func add_poly(pts: PackedVector2Array, c: Color) -> void:
	items.append({"t": "poly", "pts": pts, "c": c})


func add_texrect(r: Rect2, tex: Texture2D, c := Color.WHITE) -> void:
	items.append({"t": "texrect", "r": r, "tex": tex, "c": c})


## Camino de tierra con borde más oscuro y juntas redondeadas.
# Registra la geometría del sendero para dibujar el terreno del nivel.
func add_dirt_path(pts: PackedVector2Array, w := 70.0) -> void:
	add_path(pts, w + 12.0, Color("#a77b4c"))
	add_path(pts, w, Color("#d8b07a"))
	for i in range(0, pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		for k in 3:
			var p := a.lerp(b, (k + 0.5) / 3.0) + Vector2(randf_range(-w * 0.25, w * 0.25), randf_range(-w * 0.2, w * 0.2))
			add_circle(p, randf_range(2.5, 4.5), Color("#b99062"))


# Dibuja las formas que el nivel registró en esta capa.
func _draw() -> void:
	if texture:
		draw_texture_rect(texture, area, true, texture_tint)
	for it in items:
		match it["t"]:
			"circle":
				draw_circle(it["p"], it["r"], it["c"])
			"path":
				var pts: PackedVector2Array = it["pts"]
				var w: float = it["w"]
				draw_polyline(pts, it["c"], w, true)
				for p in pts:
					draw_circle(p, w / 2.0, it["c"])
			"rect":
				draw_rect(it["r"], it["c"], true)
			"poly":
				draw_colored_polygon(it["pts"], it["c"])
			"texrect":
				draw_texture_rect(it["tex"], it["r"], true, it["c"])
