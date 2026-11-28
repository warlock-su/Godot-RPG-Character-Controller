extends Node3D

const CACHE := "res://.godot/three_gateway/rpg_room"
const WEB_ROOM := "res://preview/room"
const FOREGROUND_MASK := 2
const FOREGROUND_OPACITY := 0.3

@onready var room: Node3D = $map
@onready var wall: CSGBox3D = $map/wall5

var wall_background: Node3D
var wall_foreground: Node3D
const HitBurst := preload("res://preview/hit_burst.gd")
var impacts: Array[HitBurst] = []
var next_impact := 0


func _ready() -> void:
	if not OS.has_feature("web") and DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE)) != OK:
		push_error("Could not create the Three.js room cache.")
		get_tree().quit(1)
		return

	var player_model: Node3D = $player/visuals/player
	player_model.add_to_group(&"gateway_player")

	for child in room.get_children():
		var box := child as CSGBox3D
		if box == null:
			continue
		if box == wall:
			wall_background = _add_box_model(box, false)
			wall_foreground = _add_box_model(box, true)
		else:
			_add_box_model(box, box.layers == FOREGROUND_MASK)

	process_priority = 10
	for i in 3:
		var burst := HitBurst.new()
		add_child(burst)
		impacts.append(burst)
	$player.strike_landed.connect(_on_strike_landed)
	_sync_wall()


func _on_strike_landed(point: Vector3) -> void:
	impacts[next_impact].fire(point)
	next_impact = (next_impact + 1) % impacts.size()


func _process(_delta: float) -> void:
	_sync_wall()


func _sync_wall() -> void:
	if is_instance_valid(wall_background) and is_instance_valid(wall_foreground):
		var foreground := wall.layers == FOREGROUND_MASK
		wall_background.visible = not foreground
		wall_foreground.visible = foreground


func _add_box_model(box: CSGBox3D, foreground: bool) -> Node3D:
	var model_name := String(box.name) + ("_foreground" if foreground else "")
	var path := WEB_ROOM.path_join(model_name + ".glb")
	if not OS.has_feature("web"):
		path = CACHE.path_join(model_name + ".glb")
		if not _bake_box(box, foreground, path):
			push_error("Could not export the Three.js model for " + String(box.name))
			get_tree().quit(1)
			return null

	var proxy := Node3D.new()
	proxy.name = model_name
	proxy.scene_file_path = path
	add_child(proxy)
	proxy.global_transform = box.global_transform
	return proxy


func _bake_box(box: CSGBox3D, foreground: bool, path: String) -> bool:
	var box_mesh := BoxMesh.new()
	box_mesh.size = box.size
	var arrays := box_mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in vertices.size():
		var v := vertices[i]
		var n := normals[i].abs()
		if n.x > 0.5:
			uv[i] = Vector2(v.z, v.y)
		elif n.y > 0.5:
			uv[i] = Vector2(v.x, v.z)
		else:
			uv[i] = Vector2(v.x, v.y)
	arrays[Mesh.ARRAY_TEX_UV] = uv

	var material := box.material.duplicate() as StandardMaterial3D
	material.uv1_triplanar = false
	if foreground:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = FOREGROUND_OPACITY

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	var export_mesh := MeshInstance3D.new()
	export_mesh.mesh = mesh

	var gltf := GLTFDocument.new()
	var state := GLTFState.new()
	var export_error := gltf.append_from_scene(export_mesh, state)
	export_mesh.free()
	if export_error == OK:
		export_error = gltf.write_to_filesystem(state, ProjectSettings.globalize_path(path))
	return export_error == OK
