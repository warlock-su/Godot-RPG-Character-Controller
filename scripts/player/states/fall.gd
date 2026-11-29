extends RPGMovementState


func enter() -> void:
	player.animation_player.play(&"combat/fall", 0.06)
