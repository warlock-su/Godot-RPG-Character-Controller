extends StaticBody3D

@onready var pads: Node3D = $Pads
var recoil: Tween


func take_hit(stage: int, direction: Vector3) -> void:
	if recoil:
		recoil.kill()
	var local_direction := global_basis.inverse() * direction
	var angle := deg_to_rad(10.0 + 5.0 * stage)
	pads.rotation = Vector3(local_direction.z, 0, -local_direction.x) * angle
	recoil = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	recoil.tween_property(pads, "rotation", Vector3.ZERO, 0.32)
