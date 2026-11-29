@abstract
class_name RPGPlayerState
extends Node

var player: RPGPlayer


@abstract func enter() -> void

@abstract func update_transitions(direction: Vector3) -> void

@abstract func physics_update(delta: float, direction: Vector3) -> void


func exit() -> void:
	pass
