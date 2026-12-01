class_name TileFaces extends Mod

const PREFIX = "better_tile_face:"

var was_pressed = false


func _process(float) -> void:
	var is_pressed = Input.is_key_pressed(KEY_SHIFT)
	if is_pressed and not was_pressed:
		Globals.tileThingEnabled = not Globals.tileThingEnabled
		AudioManager.play_sound(Sounds.TILE.CRIT)
		
	was_pressed = is_pressed
