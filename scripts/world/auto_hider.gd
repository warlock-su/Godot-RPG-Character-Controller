extends CSGBox3D

const BACKGROUND_MASK := 1
const FOREGROUND_MASK := 2


func _process(_delta: float) -> void:
	if not is_instance_valid(GameManager.player):
		return

	var camera_side := GameManager.player.global_position.x > global_position.x
	var next_layers := BACKGROUND_MASK if camera_side else FOREGROUND_MASK
	if layers != next_layers:
		layers = next_layers
