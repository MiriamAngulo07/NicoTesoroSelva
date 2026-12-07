class_name Art
extends RefCounted
## Utilidades de arte: carga de texturas, construcción de SpriteFrames a partir de
## hojas de sprites (animación cuadro a cuadro) y sprites anclados por la base.

const SPR := "res://assets/sprites/%s.png"
static var _frames_cache := {}


static func clear_cache() -> void:
	_frames_cache.clear()


# Obtiene la textura de un recurso y la reutiliza a través de la caché.
static func tex(sprite_name: String) -> Texture2D:
	return load(SPR % sprite_name)


## Sprite2D cuyo origen queda en la base (los pies), ideal para ordenar por Y.
static func sprite(sprite_name: String, scale_factor := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(sprite_name)
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	s.scale = Vector2.ONE * scale_factor
	return s


## anims: nombre -> [fila, columna_inicial, cantidad, fps, bucle]
# Recorta una hoja de sprites y agrupa sus cuadros en animaciones reproducibles.
static func frames_from_sheet(sheet: String, fw: int, fh: int, anims: Dictionary) -> SpriteFrames:
	if _frames_cache.has(sheet):
		return _frames_cache[sheet]
	var t := tex(sheet)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for a in anims:
		var spec: Array = anims[a]
		sf.add_animation(a)
		sf.set_animation_speed(a, spec[3])
		sf.set_animation_loop(a, spec[4])
		for i in int(spec[2]):
			var at := AtlasTexture.new()
			at.atlas = t
			at.region = Rect2((int(spec[1]) + i) * fw, int(spec[0]) * fh, fw, fh)
			sf.add_frame(a, at)
	_frames_cache[sheet] = sf
	return sf


static func nico_frames() -> SpriteFrames:
	return frames_from_sheet("nico_sheet", 72, 96, {
		"idle_down": [0, 0, 4, 3.0, true], "walk_down": [0, 4, 4, 9.0, true],
		"idle_up": [1, 0, 4, 3.0, true], "walk_up": [1, 4, 4, 9.0, true],
		"idle_side": [2, 0, 4, 3.0, true], "walk_side": [2, 4, 4, 9.0, true],
	})


static func toto_frames() -> SpriteFrames:
	return frames_from_sheet("toto_sheet", 88, 96, {"idle": [0, 0, 4, 4.0, true], "cheer": [0, 4, 2, 5.0, true]})


static func lola_frames() -> SpriteFrames:
	return frames_from_sheet("lola_sheet", 68, 80, {"idle": [0, 0, 2, 2.0, true], "talk": [0, 0, 4, 8.0, true]})


static func torch_frames() -> SpriteFrames:
	return frames_from_sheet("torch_sheet", 44, 84, {"burn": [0, 0, 4, 10.0, true]})


static func turtle_frames() -> SpriteFrames:
	return frames_from_sheet("turtle_sheet", 60, 48, {"swim": [0, 0, 2, 3.0, true]})


static func butterfly_frames() -> SpriteFrames:
	return frames_from_sheet("butterfly_sheet", 28, 24, {"fly": [0, 0, 2, 10.0, true]})


## Primer cuadro de una hoja (para retratos de diálogo o íconos).
static func first_frame(sheet: String, fw: int, fh: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = tex(sheet)
	at.region = Rect2(0, 0, fw, fh)
	return at


static func portrait(speaker: String) -> Texture2D:
	match speaker:
		"Toto":
			return first_frame("toto_sheet", 88, 96)
		"Lola":
			return first_frame("lola_sheet", 68, 80)
		_:
			return tex("nico_portrait")


## Movimiento de "vaivén" (viento) para vegetación: sesgo oscilante desde la base.
# Anima una oscilación repetida en un elemento del escenario.
static func add_sway(node: Node2D, amount := 0.035, period := 1.8) -> void:
	if not node.is_inside_tree():
		return
	var tw := node.create_tween().set_loops()
	var p := period + randf() * 0.8
	node.skew = -amount
	tw.tween_property(node, "skew", amount, p).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "skew", -amount, p).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Flotación suave (objetos recogibles, íconos).
static func add_bob(node: Node2D, height := 6.0, period := 0.9) -> void:
	if not node.is_inside_tree():
		return
	var base_y := node.position.y
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "position:y", base_y - height, period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "position:y", base_y, period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# Prepara partículas decorativas para reforzar una animación o recompensa.
static func sparkles(amount := 16, color := Color(1, 0.9, 0.4), one_shot := true) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.one_shot = one_shot
	p.explosiveness = 0.85 if one_shot else 0.0
	p.lifetime = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, 160)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 220.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = g
	p.emitting = one_shot
	return p


## Textura radial suave para brillos y luces.
static func glow_texture(size := 256, color := Color(1, 0.9, 0.5)) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(color.r, color.g, color.b, 0.85))
	g.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = size
	gt.height = size
	return gt
