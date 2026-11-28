extends Node3D

# The gateway streams mesh transforms. Use them for the donor effect's radial sparks.
const COUNT := 18
const DURATION := 0.28
var age := DURATION
var directions: Array[Vector3] = []
var streaks: Array[MeshInstance3D] = []


func _ready() -> void:
	var mesh := BoxMesh.new()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.88, 0.44)
	mesh.material = gold
	for i in COUNT:
		var y := 1.0 - 2.0 * (i + 0.5) / COUNT
		var radius := sqrt(1.0 - y * y)
		var direction := Vector3(cos(i * 2.4) * radius, y, sin(i * 2.4) * radius)
		directions.append(direction)
		var ray := MeshInstance3D.new()
		ray.mesh = mesh
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ray)
		ray.quaternion = Quaternion(Vector3.UP, direction)
		streaks.append(ray)
	hide()
	set_physics_process(false)


func fire(point: Vector3) -> void:
	global_position = point
	rotate_y(1.13)
	age = 0.0
	_update_streaks()
	show()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	age += delta
	if age >= DURATION:
		hide()
		set_physics_process(false)
	else:
		_update_streaks()


func _update_streaks() -> void:
	var remaining := 1.0 - age / DURATION
	for i in COUNT:
		var speed := 3.8 + 0.7 * (i % 5)
		streaks[i].position = directions[i] * (0.1 + speed * age - 2.5 * age * age)
		streaks[i].scale = Vector3(0.027, 0.28 + 0.09 * (i % 4), 0.027) * remaining
