extends Node
func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("e:/godot/MyGame/3d_grid.png")
	print("SCREENSHOT_CAPTURED")
	get_tree().quit()
