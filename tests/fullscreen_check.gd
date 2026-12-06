extends Node
## Comprueba que la opción de pantalla completa cambia el modo de la ventana.
func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	Game.fullscreen = true
	Game.apply_settings()
	await get_tree().create_timer(0.8).timeout
	print("FULLSCREEN modo=", get_window().mode, " esperado=", Window.MODE_FULLSCREEN, " embebido=", Game.is_embedded())
	Game.fullscreen = false
	Game.apply_settings()
	await get_tree().create_timer(0.6).timeout
	print("VENTANA modo=", get_window().mode, " esperado=", Window.MODE_WINDOWED)
	get_tree().quit()
