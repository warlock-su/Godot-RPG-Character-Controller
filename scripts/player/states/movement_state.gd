@abstract
class_name RPGMovementState
extends RPGPlayerState


func update_transitions(direction: Vector3) -> void:
	if player.is_on_floor() and player.combat_pressed(&"roll"):
		player.change_state(RPGPlayer.State.ROLL)
	elif player.is_on_floor() and player.combat_pressed(&"attack"):
		player.change_state(RPGPlayer.State.ATTACK)
	else:
		player.change_state(player.movement_state(direction))


func physics_update(_delta: float, direction: Vector3) -> void:
	if direction != Vector3.ZERO:
		player.visuals.look_at(player.visuals.global_position + direction)
	player.move_horizontally(direction * RPGPlayer.SPEED)
