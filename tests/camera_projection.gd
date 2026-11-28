extends SceneTree

var errors := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var world: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	var rig = world.get_node("camera_rig")
	var camera: Camera3D = rig.base_camera
	await process_frame
	camera.set_orthogonal(18.0, 0.2, 280.0)
	await check_layers(rig, "orthogonal")
	var bottom_center := root.get_visible_rect().size * Vector2(0.5, 1.0)
	if camera.project_ray_origin(bottom_center).y <= 1.5:
		push_error("Orthographic near plane cuts the top of the arena walls")
		errors += 1
	camera.size = 8.0
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.h_offset = 0.35
	camera.v_offset = -0.2
	root.size = Vector2i(780, 660)
	await check_layers(rig, "orthogonal after zoom, offset and window resize")
	camera.set_frustum(1.8, Vector2(0.2, -0.15), 0.4, 90.0)
	await check_layers(rig, "off-center frustum")
	camera.set_perspective(58.0, 0.1, 170.0)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	await check_layers(rig, "perspective after switching back")
	quit(1 if errors else 0)


func check_layers(rig: Node3D, label: String) -> void:
	await process_frame
	await process_frame
	var base: Camera3D = rig.base_camera
	var layers: Array[Camera3D] = [rig.background_camera, rig.forground_camera]
	for i in layers.size():
		var layer := layers[i]
		if layer.projection != base.projection or layer.keep_aspect != base.keep_aspect \
				or layer.get_viewport().get_visible_rect().size != base.get_viewport().get_visible_rect().size \
				or layer.get_camera_projection() != base.get_camera_projection() \
				or not layer.get_camera_transform().is_equal_approx(base.get_camera_transform()) \
				or layer.cull_mask != 1 << i or base.cull_mask != 0:
			errors += 1
			push_error("%s: %s does not match the base camera or its render layer" % [label, layer.name])
			return
	print("PASS ", label)
