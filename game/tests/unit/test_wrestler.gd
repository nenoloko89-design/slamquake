extends GutTest
## Wrestler mechanics driven by a scripted controller in a real ring.

class Scripted:
	extends WrestlerController
	var hold_move := Vector3.ZERO
	var hold_run := false
	var hold_block := false
	var press := ""

	func update(_w: Wrestler, _d: float) -> void:
		clear_one_shots()
		move = hold_move
		run_held = hold_run
		block_held = hold_block
		match press:
			"punch": punch = true
			"kick": kick = true
			"mash": mash = true
			"pin": pin = true
		press = ""

var ring: Ring
var a: Wrestler
var b: Wrestler
var ca: Scripted
var cb: Scripted


func before_each() -> void:
	ring = Ring.new()
	add_child_autofree(ring)
	a = _spawn(Vector3(-0.5, 0, 0), PI / 2)
	b = _spawn(Vector3(0.5, 0, 0), -PI / 2)
	ca = a.controller
	cb = b.controller
	a.opponents.append(b)
	b.opponents.append(a)
	await wait_physics_frames(5)


func _spawn(at: Vector3, yaw: float) -> Wrestler:
	var w := Wrestler.new()
	w.ring = ring
	w.controller = Scripted.new()
	add_child_autofree(w)
	w.global_position = at + Vector3.UP * Ring.canvas_height()
	w.rotation.y = yaw
	return w


func test_dedicated_pin_input_starts_a_cover() -> void:
	b.infinite_health = false
	b.health = 0.0
	b._go_down(30.0)
	await wait_physics_frames(2)
	ca.press = "pin"
	assert_true(await _wait_until(func() -> bool: return a.state == Wrestler.State.PINNING and b.state == Wrestler.State.PINNED, 180), "pin input completes the cover animation")


func test_player_pin_button_uses_dedicated_input_action() -> void:
	a.controller = PlayerController.new(0)
	b.infinite_health = false
	b.health = 0.0
	b._go_down(30.0)
	await wait_physics_frames(2)
	Input.action_press("p1_pin")
	await wait_physics_frames(1)
	Input.action_release("p1_pin")
	assert_true(await _wait_until(func() -> bool: return a.state == Wrestler.State.PINNING and b.state == Wrestler.State.PINNED, 180), "the player's dedicated pin action starts a cover")


func test_block_does_not_start_a_cover() -> void:
	b.infinite_health = false
	b.health = 0.0
	b._go_down(30.0)
	await wait_physics_frames(2)
	ca.hold_block = true
	await wait_physics_frames(3)
	assert_eq(a.state, Wrestler.State.BLOCK, "block remains a defensive action")
	assert_eq(b.state, Wrestler.State.DOWN, "the downed opponent is not pinned")


func test_jab_hits_opponent_in_front() -> void:
	ca.press = "punch"
	await wait_physics_frames(20)
	assert_lt(b.health, Wrestler.MAX_HEALTH, "jab landed")
	assert_eq(b.state, Wrestler.State.HITSTUN)


func test_block_negates_damage() -> void:
	cb.hold_block = true
	await wait_physics_frames(3)
	ca.press = "punch"
	await wait_physics_frames(20)
	assert_eq(b.health, Wrestler.MAX_HEALTH)
	assert_eq(b.state, Wrestler.State.BLOCK)


func test_strike_whiffs_out_of_range() -> void:
	b.global_position.x = 2.5
	ca.press = "kick"
	await wait_physics_frames(30)
	assert_eq(b.health, Wrestler.MAX_HEALTH)


func test_combo_ender_knocks_down_then_gets_up() -> void:
	ca.press = "punch"
	await wait_physics_frames(14)
	ca.press = "kick"
	await wait_physics_frames(30)
	assert_true(b.state in [Wrestler.State.KNOCKDOWN, Wrestler.State.DOWN], "kick after jab knocks down")
	# mash to get up; must stand again within a few seconds
	for i in 300:
		cb.press = "mash" if i % 4 == 0 else ""
		await wait_physics_frames(1)
		if b.state == Wrestler.State.IDLE:
			break
	assert_eq(b.state, Wrestler.State.IDLE, "got back up")


func test_running_into_ropes_rebounds_and_reverses() -> void:
	b.global_position = Vector3(0, Ring.canvas_height(), 2.0)  # out of the way
	ca.hold_move = Vector3.RIGHT
	ca.hold_run = true
	var saw_rebound := false
	for i in 120:
		await wait_physics_frames(1)
		if a.state == Wrestler.State.REBOUND:
			saw_rebound = true
		if saw_rebound and a.state == Wrestler.State.RUN:
			break
	assert_true(saw_rebound, "hit the ropes")
	assert_eq(a.state, Wrestler.State.RUN)
	assert_lt(a.facing().x, -0.5, "now running back the other way")


func test_wrestlers_stay_inside_ropes() -> void:
	ca.hold_move = Vector3.BACK
	await wait_physics_frames(150)
	assert_true(Ring.is_inside(a.global_position))
	assert_almost_eq(a.global_position.y, Ring.canvas_height(), 0.05, "standing on the canvas")


func _wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await wait_physics_frames(1)
	return cond.call()


func test_a_stomp_during_the_fall_does_not_cut_the_time_down_short() -> void:
	# the down clock still holds what was left of the last time down (nothing, here); a ground
	# hit that lands before the fall has finished must start it, not just add to the leftovers
	b.infinite_health = false
	b.health = 20.0
	b.receive_strike(a, Strikes.get_move("clothesline"))
	assert_true(await _wait_until(func() -> bool: return b.state == Wrestler.State.KNOCKDOWN and b.state_time > 0.3, 40))
	b.receive_ground_hit(a, 6.0)
	assert_eq(b.state, Wrestler.State.DOWN_HIT)
	assert_true(await _wait_until(func() -> bool: return b.state == Wrestler.State.DOWN, 60), "on the mat")
	assert_gt(b.down_time_left(), Wrestler.DOWN_BASE, "a full time down, plus the stomp")


func test_a_running_attack_gives_up_the_wake_up_protection() -> void:
	b._go_down()
	b._down_left = 0.05
	cb.hold_run = true
	cb.hold_move = Vector3.LEFT
	assert_true(await _wait_until(func() -> bool: return b.state == Wrestler.State.RUN, 240), "up and running")
	assert_gt(b._grace, 0.0, "still protected while only running")
	cb.press = "punch"
	assert_true(await _wait_until(func() -> bool: return b.state == Wrestler.State.STRIKE, 30), "running attack")
	assert_lte(b._grace, 0.0, "protection given up")
	assert_true(b.can_be_hit(), "attacking can be answered")
