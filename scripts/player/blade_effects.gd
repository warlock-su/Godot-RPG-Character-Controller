extends Node3D

const BLADE_MATERIAL := preload("res://assets/effects/blade_material.tres")
const HIT_SPARKS := preload("res://scenes/player/hit_sparks.tscn")

@onready var arcs: Array[Node3D] = [$Slash1, $Slash2, $Slash3]
var blade_material: ShaderMaterial
var swing: Node3D


func _ready() -> void:
	blade_material = BLADE_MATERIAL.duplicate()
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = blade_material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func select_swing(stage: int) -> void:
	end_swing()
	swing = arcs[stage]


func set_offset(offset: float) -> void:
	if swing:
		swing.visible = offset > -2.99
		blade_material.set_shader_parameter(&"Offset", offset)


func end_swing() -> void:
	if swing:
		swing.hide()
		swing = null


func play_impact(point: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var sparks: GPUParticles3D = HIT_SPARKS.instantiate()
	get_tree().current_scene.add_child(sparks)
	sparks.global_position = point
	var afterglow: GPUParticles3D = sparks.get_node("GPUParticles3D")
	sparks.get_tree().create_timer(sparks.lifetime + afterglow.lifetime).timeout.connect(sparks.queue_free)
	sparks.restart()
