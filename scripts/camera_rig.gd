extends Node3D

const LENS_PROPERTIES: Array[StringName] = [
	&"projection", &"keep_aspect", &"size", &"fov", &"near", &"far",
	&"frustum_offset", &"h_offset", &"v_offset",
]

@onready var base_camera: Camera3D = $base_camera
@onready var background_camera: Camera3D = $base_camera/background_viewport_container/background_viewport/background_camera
@onready var forground_camera: Camera3D = $base_camera/forground_viewport_container/forground_viewport/forground_camera


func _ready() -> void:
	_update_cameras()


func _process(_delta: float) -> void:
	_update_cameras()


func _update_cameras() -> void:
	if is_instance_valid(GameManager.player):
		var camera_point := GameManager.player.get_node(^"camera_point") as Node3D
		var pose := camera_point.global_transform
		if base_camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			# Extra depth clears nearby walls without changing the orthographic framing.
			pose = pose.translated_local(Vector3.BACK * base_camera.size)
		base_camera.global_transform = pose

	background_camera.global_transform = base_camera.global_transform
	forground_camera.global_transform = base_camera.global_transform
	for property in LENS_PROPERTIES:
		var value: Variant = base_camera.get(property)
		if background_camera.get(property) != value:
			background_camera.set(property, value)
		if forground_camera.get(property) != value:
			forground_camera.set(property, value)
