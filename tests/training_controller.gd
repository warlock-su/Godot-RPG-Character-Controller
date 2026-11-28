extends SceneTree

var player
var world: Node3D
var errors := 0
var contacts: Array[Vector3] = []

func _initialize() -> void:
	var rates := OS.get_cmdline_user_args()
	if rates.size() == 1 and rates[0].is_valid_int():
		Engine.physics_ticks_per_second = maxi(1, rates[0].to_int())
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)
	else:
		print("PASS ", message)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame

func tap(action: StringName) -> void:
	Input.action_press(action)
	await ticks(1)
	Input.action_release(action)

func until(property: StringName, value: Variant, timeout: float = 1.2) -> bool:
	for i in ceili(timeout * Engine.physics_ticks_per_second):
		if player.get(property) == value:
			return true
		await ticks(1)
	return false

func run() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	player = world.get_node("player")
	player.strike_landed.connect(func(point: Vector3): contacts.append(point))
	var target = world.get_node("map/NearTarget")
	await ticks(ceili(.3 * Engine.physics_ticks_per_second))
	check(player.state == player.State.IDLE and player.is_on_floor(), "grounded idle")
	var rig: Skeleton3D = player.get_node("visuals/player/Rig/Skeleton3D")
	for side in ["Left", "Right"]:
		var grip: BoneAttachment3D = rig.get_node(side + "Grip")
		var weapon: Node3D = grip.get_node(side + "Sword")
		check(grip.bone_idx == rig.find_bone(side + "Hand")
			and weapon.global_position.distance_to(grip.global_position) < 0.2, side + " sword is in its hand")
	check(player.animation_player.current_animation == &"combat/armed_idle", "player model plays the armed idle")
	var anim: AnimationPlayer = player.animation_player
	var left_foot := rig.find_bone("LeftFoot")
	var right_foot := rig.find_bone("RightFoot")
	var foot_lead := Vector2.ZERO
	anim.play(&"combat/armed_move", 0)
	for frame in 16:
		anim.seek(anim.current_animation_length * frame / 16.0, true)
		var lead := rig.get_bone_global_pose(left_foot).origin.z - rig.get_bone_global_pose(right_foot).origin.z
		foot_lead = Vector2(minf(foot_lead.x, lead), maxf(foot_lead.y, lead))
	check(foot_lead.x < -0.25 and foot_lead.y > 0.25, "both feet take a full turn leading the run")
	anim.play(&"combat/armed_idle", 0)
	anim.advance(0)
	var direction: Vector3 = -player.global_basis.z.normalized()
	var start: Vector3 = player.position
	Input.action_press("forward")
	await ticks(5)
	check(player.state == player.State.WALK and player.velocity.dot(direction) > 2.99, "original camera-aligned walk")
	Input.action_release("forward")
	await ticks(2)
	Input.action_press("backward")
	await tap("roll")
	check(player.state == player.State.ROLL and player.action_direction.dot(direction) > .999, "roll keeps previous facing even with opposite input")
	Input.action_release("backward")
	var roll_start: Vector3 = player.position
	var highest: float = player.position.y
	for i in Engine.physics_ticks_per_second:
		if player.state != player.State.ROLL:
			break
		highest = maxf(highest, player.position.y)
		await ticks(1)
	check(highest < start.y+.03 and (player.position-roll_start).dot(direction)>1.0, "ground roll advances without jumping")
	player.position = target.position - direction*.78
	player.velocity = Vector3.ZERO
	await ticks(4)
	var pads: Node3D = target.get_node("Pads")
	await tap("attack")
	check(player.state == player.State.ATTACK and not player.hit_window and target.recoil == null, "wind-up cannot hit")
	await tap("attack")
	await until("hit_window",true)
	check(target.recoil != null and not pads.rotation.is_zero_approx(), "active frame hits the dummy")
	check(contacts.size() == 1 and contacts[0].distance_to(target.position + Vector3.UP) < 1.2, "one impact at the target")
	var first_recoil: Tween = target.recoil
	await until("hit_window",false)
	check(first_recoil == target.recoil and player.hit_targets.size()==1, "one hit for the entire window")
	check(await until("state",player.State.IDLE), "premature follow-up does not chain")
	player.position = target.position + direction*.78
	await ticks(3)
	await tap("attack")
	await until("hit_window",true)
	check(player.hit_targets.is_empty(), "target behind the player is outside the strike")
	await until("state",player.State.IDLE)
	player.position = target.position - direction*.78
	await ticks(4)
	await tap("attack")
	for stage in 3:
		check(player.attack_index == stage and player.action_direction.dot(direction)>.999, "combo stage %d keeps facing" % (stage+1))
		check(await until("hit_window",true), "hit window %d opens" % (stage+1))
		check(player.effects.arcs[stage].visible, "matching sword sweep is visible")
		check(player.hit_targets.size()==1, "stage %d connects" % (stage+1))
		if stage < 2:
			check(await until("combo_window",true), "follow-up window %d opens" % (stage+1))
			await tap("attack")
			check(player.attack_index == stage+1, "follow-up starts on the input tick")
		else:
			Input.action_press("attack")
			await until("state",player.State.IDLE)
			await ticks(10)
			check(player.state == player.State.IDLE and not player.hit_window, "holding attack cannot start a fourth strike")
			check(player.effects.swing == null, "sword trail is cleared on recovery")
			Input.action_release("attack")
	player.position = Vector3(-6.5,.51,4.8)
	player.velocity = Vector3.ZERO
	await ticks(4)
	Input.action_press("forward")
	Input.action_press("right")
	var low_deck := false
	for i in ceili(6.5*Engine.physics_ticks_per_second):
		await ticks(1)
		if player.position.z < -.4 and player.position.z > -2.5 and absf(player.position.y-2.) < .04:
			low_deck = true
		if player.position.z < -8.0:
			break
	Input.action_release("forward")
	Input.action_release("right")
	await ticks(2)
	check(low_deck and absf(player.position.y-4.0)<.04 and player.is_on_floor(), "walk up both ramps onto the high deck")
	Input.action_press("right")
	Input.action_press("backward")
	var airborne := false
	var played_fall := false
	for i in ceili(3.0*Engine.physics_ticks_per_second):
		await ticks(1)
		if player.state == player.State.FALL and player.velocity.y < -1.0:
			airborne = true
			played_fall = played_fall or player.animation_player.current_animation == &"combat/fall"
			Input.action_press("roll")
			Input.action_press("attack")
		if airborne and player.is_on_floor():
			break
	Input.action_release("right")
	Input.action_release("backward")
	Input.action_release("roll")
	Input.action_release("attack")
	await ticks(3)
	check(airborne and absf(player.position.y-.5)<.04 and player.state == player.State.IDLE, "fall off the deck and land on the arena floor")
	check(played_fall and player.animation_player.current_animation == &"combat/armed_idle", "falling idle plays off the ledge and recovers on landing")
	var wall := world.get_node("map/wall5") as CSGBox3D
	player.position = start
	await ticks(3)
	check(wall.layers == 2, "foreground wall at spawn")
	Input.action_press("right")
	Input.action_press("backward")
	await ticks(ceili(.65*Engine.physics_ticks_per_second))
	Input.action_release("right")
	Input.action_release("backward")
	await ticks(3)
	check(wall.layers == 1, "foreground switches beyond the opening")
	player.position = Vector3(-0.4, 0.51, -2)
	await ticks(3)
	Input.action_press("right")
	Input.action_press("backward")
	await ticks(Engine.physics_ticks_per_second)
	Input.action_release("right")
	Input.action_release("backward")
	check(player.position.x > 0.1 and player.position.x < 0.25, "wall blocks the player's collider")
	print("RESULT ", Engine.physics_ticks_per_second, " Hz, ", errors, " failure(s)")
	quit(1 if errors else 0)
