extends Node
## Autoload "UI": fábrica de controles con el estilo visual del juego
## (botones grandes, bordes redondeados, texto con contorno: pensado para niños).

const INK := Color("#3a2a1e")
const CREAM := Color("#fff6dc")
const GREEN := Color("#5bbf4a")
const ORANGE := Color("#f39c33")
const BLUE := Color("#3d8fd6")
const RED := Color("#e0574b")
const GOLD := Color("#f6c431")


# Centraliza el aspecto de las tarjetas mediante una configuración de estilo reutilizable.
func panel_style(bg := CREAM, radius := 24, border := 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = INK
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 6)
	sb.set_content_margin_all(16)
	return sb


func panel(bg := CREAM, radius := 24) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", panel_style(bg, radius))
	return p


func label(text: String, size := 26, color := INK, outline := 0, outline_color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	return l


# Construye un botón con el estilo del juego. La pantalla que lo crea conecta la acción correspondiente.
func button(text: String, color := GREEN, size := 30, focusable := false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		var c := color
		if state == "hover":
			c = color.lightened(0.18)
		elif state == "pressed":
			c = color.darkened(0.18)
		elif state == "disabled":
			c = color.lerp(Color(0.6, 0.6, 0.6), 0.65)
		sb.bg_color = c
		sb.set_corner_radius_all(20)
		sb.set_border_width_all(4)
		sb.border_color = INK
		sb.content_margin_left = 24
		sb.content_margin_right = 24
		sb.content_margin_top = 8
		sb.content_margin_bottom = 10
		if state == "focus":
			sb.draw_center = false
			sb.border_color = Color.WHITE
			sb.set_border_width_all(3)
			sb.set_expand_margin_all(4)
		else:
			sb.shadow_color = Color(0, 0, 0, 0.25)
			sb.shadow_size = 4
			sb.shadow_offset = Vector2(0, 4)
		b.add_theme_stylebox_override(state, sb)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, Color.WHITE)
	b.add_theme_color_override("font_outline_color", INK)
	b.add_theme_constant_override("outline_size", 7)
	if not focusable:
		b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): Audio.play("click"))
	b.mouse_entered.connect(func(): pop(b, 1.07))
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	return b


## Pequeña animación de "rebote" para dar vida a la interfaz.
# Anima brevemente la escala para destacar un elemento de interfaz.
func pop(c, amount := 1.12, time := 0.18) -> void:
	if not c.is_inside_tree():
		return
	var tw: Tween = c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE * amount, time * 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, time * 0.6).set_trans(Tween.TRANS_SINE)


# Desplaza un elemento de lado a lado para dar retroalimentación visual.
func shake(c, strength := 12.0) -> void:
	if not c.is_inside_tree():
		return
	var base: Vector2 = c.position
	var tw: Tween = c.create_tween()
	for i in 6:
		var off := strength * (1.0 - i / 6.0) * (1.0 if i % 2 == 0 else -1.0)
		tw.tween_property(c, "position", base + Vector2(off, 0), 0.045)
	tw.tween_property(c, "position", base, 0.05)


## Espera ligada a un nodo: si el nodo se libera (cambio de escena), la espera
## se cancela sin errores. Uso: await UI.delay(self, 0.5)
# Devuelve la espera que usan las secuencias para espaciar diálogos y animaciones.
func delay(owner_node: Node, seconds: float) -> Signal:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = maxf(seconds, 0.01)
	owner_node.add_child(t)
	t.start()
	t.timeout.connect(t.queue_free)
	return t.timeout


func tex_rect(tex: Texture2D, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	t.size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
