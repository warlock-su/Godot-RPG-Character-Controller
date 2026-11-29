extends Node3D

const RANGES := [3.0, 5.0, 7.0]
const SIZES := [1.0, 2.0, 3.0]
const AIM_COLOR := Color("#54a2fc")
const CANCEL_COLOR := Color("#ff4a00")
# The Three.js preview discovers renderable nodes when the arena opens.
const CUBE_CAPACITY := 24

@export var caster: RPGPlayer
var _aims: Dictionary[int, Vector3] = {}
var _markers: Array[Node3D] = []
var _marker_materials: Array[StandardMaterial3D] = []
var _pending_casts: Array[Dictionary] = []
var _cubes: Array[SpellCube] = []


class SpellCube extends MeshInstance3D:
	var side := 0.0
	var surface: Transform3D
	var angle := 0.0

	func appear(frame: Transform3D, edge: float) -> void:
		surface = frame
		side = edge
		angle = 0.0
		_update_pose()
		show()
		set_physics_process(true)

	func _physics_process(delta: float) -> void:
		side -= 0.3 * delta
		if side <= 0.01:
			hide()
			set_physics_process(false)
			return
		angle += TAU * delta
		_update_pose()

	func _update_pose() -> void:
		var axes := surface.basis * Basis(Vector3.UP, angle)
		global_transform = Transform3D(axes.scaled(Vector3.ONE * side), surface.origin + surface.basis.y * side * 0.5)


func _ready() -> void:
	process_physics_priority = 10
	var mesh := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	mesh.material = material
	for index in CUBE_CAPACITY:
		var cube := SpellCube.new()
		cube.name = "Cube%d" % (index + 1)
		cube.mesh = mesh
		cube.hide()
		$Cubes.add_child(cube)
		cube.set_physics_process(false)
		_cubes.append(cube)
	for index in SIZES.size():
		_add_marker(index, mesh)
	caster.skill_aim_changed.connect(_aim_changed)
	caster.skill_aim_ended.connect(_end_aim)
	caster.skill_requested.connect(_queue_cast)


func _add_marker(index: int, mesh: BoxMesh) -> void:
	var marker := Node3D.new()
	marker.name = "Skill%d" % (index + 1)
	marker.hide()
	$Markers.add_child(marker)
	_markers.append(marker)
	var material := StandardMaterial3D.new()
	material.albedo_color = AIM_COLOR
	_marker_materials.append(material)
	# Outline the initial footprint so a tap at the caster's feet is also visible.
	var side: float = SIZES[index]
	for edge in 4:
		var bar := MeshInstance3D.new()
		bar.mesh = mesh
		bar.material_override = material
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.add_child(bar)
		var outward := Vector3.FORWARD.rotated(Vector3.UP, edge * PI / 2.0)
		bar.position = outward * (side * 0.5 - 0.04) + Vector3.UP * 0.032
		bar.rotation.y = edge * PI / 2.0
		bar.scale = Vector3(side, 0.045, 0.08)


func _aim_changed(slot: int, aim: Vector3, over_cancel: bool) -> void:
	_aims[slot] = aim
	_marker_materials[slot - 1].albedo_color = CANCEL_COLOR if over_cancel else AIM_COLOR


func _end_aim(slot: int) -> void:
	_aims.erase(slot)
	_markers[slot - 1].hide()


func _queue_cast(slot: int, aim: Vector3) -> void:
	if slot >= 1 and slot <= RANGES.size():
		_pending_casts.append({"slot": slot, "point": caster.global_position + aim * float(RANGES[slot - 1])})


func _physics_process(_delta: float) -> void:
	for slot: int in _aims:
		var marker := _markers[slot - 1]
		var hit := _ground_at(caster.global_position + _aims[slot] * float(RANGES[slot - 1]))
		marker.visible = not hit.is_empty()
		if marker.visible:
			marker.global_transform = _surface_frame(hit)
	for cast: Dictionary in _pending_casts:
		var hit := _ground_at(cast.point)
		if not hit.is_empty():
			_available_cube().appear(_surface_frame(hit), SIZES[cast.slot - 1])
	_pending_casts.clear()


func _ground_at(point: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 8, point + Vector3.DOWN * 20, 1, [caster.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray)


func _surface_frame(hit: Dictionary) -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP, hit.normal)), hit.position)


func _available_cube() -> SpellCube:
	var smallest := _cubes[0]
	for cube in _cubes:
		if not cube.visible:
			return cube
		if cube.side < smallest.side:
			smallest = cube
	return smallest
