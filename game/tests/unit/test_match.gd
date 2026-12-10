extends GutTest
## Match rules end to end: referee counts a pin to three and the pinner wins.

var m: Match


func before_each() -> void:
	GameState.match_entrants = [
		{"roster": 0, "control": "cpu", "slot": 0, "difficulty": 0},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 0},
	]
	m = load("res://match/match.tscn").instantiate()
	add_child_autofree(m)
	await wait_physics_frames(3)


## Whatever a test pressed or paused is let go again, even if it failed part-way.
func after_each() -> void:
	for a in ["p1_run", "p1_grapple"]:
		Input.action_release(a)
	get_tree().paused = false
	Settings.entrances = false


func test_three_count_wins_the_match() -> void:
	var a := m.wrestlers[0]
	var b := m.wrestlers[1]
	a.global_position = Vector3(0, Ring.canvas_height(), 0)
	b.global_position = Vector3(0.6, Ring.canvas_height(), 0)
	b.infinite_health = false
	b.health = 0.0
	b._go_down(30.0)
	await wait_physics_frames(2)
	a._start_paired("cover", b)
	var counts: Array[int] = []
	m.referee.counted.connect(func(n: int) -> void: counts.append(n))
	for i in 600:
		await wait_physics_frames(1)
		if m.winner:
			break
	assert_eq(counts, [1, 2, 3] as Array[int])
	assert_eq(m.winner, a)
	assert_eq(a.state, Wrestler.State.CELEBRATE)


func test_pin_near_ropes_is_broken() -> void:
	var a := m.wrestlers[0]
	var b := m.wrestlers[1]
	var edge := float(Ring.spec()["post_half"]) - Wrestler.ROPE_MARGIN
	b.global_position = Vector3(edge, Ring.canvas_height(), 0)
	b.rotation.y = -PI / 2      # head toward the ropes
	b.health = 0.0
	b.infinite_health = false
	b._go_down(30.0)
	a.global_position = Vector3(edge - 1.0, Ring.canvas_height(), 0)
	await wait_physics_frames(2)
	a._start_paired("cover", b)
	for i in 400:
		await wait_physics_frames(1)
		if b.state == Wrestler.State.KICKOUT or m.winner:
			break
	assert_null(m.winner, "no win from a pin under the ropes")
	assert_eq(b.state, Wrestler.State.KICKOUT)


func _wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await wait_physics_frames(1)
	return cond.call()


## Pausing the match mid-entrance must freeze the walk in place (posing, aisle walk and
## ring entry), resume must continue it, and pause menu input must not skip it (issue #18).
func test_entrance_freezes_while_paused() -> void:
	# a real entrance: difficulty 0 CPUs are dummies (no entrance), and headless runs
	# start with entrances switched off
	GameState.match_entrants = [
		{"roster": 0, "control": "cpu", "slot": 0, "difficulty": 1},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 1},
	]
	var saved := Settings.entrances
	Settings.entrances = true
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(1)
	var w: Wrestler = mm.wrestlers[1]      # the challenger's side comes out first
	var p2: Wrestler = mm.wrestlers[0]
	var ent: Entrance = null
	for c in mm.get_children():
		if c is Entrance:
			ent = c
	assert_not_null(ent, "the match starts with an entrance")
	if ent == null:
		Settings.entrances = saved
		return
	# pose: pausing must not burn the pose timer (a 3 s pause is longer than it)
	assert_true(await _wait_until(func() -> bool: return w.global_position.y > 0.5, 240), "on stage")
	mm._toggle_pause()
	assert_true(get_tree().paused)
	await wait_physics_frames(180)
	assert_true(w.global_position.z <= -12.0, "the pose does not advance while paused: z=%.2f" % w.global_position.z)
	assert_false(ent._skipped, "pausing and the pause menu do not skip the entrance")
	mm._toggle_pause()
	# aisle walk: the walk stops exactly where it is and resumes afterwards
	assert_true(await _wait_until(func() -> bool: return w.global_position.z > -11.6, 900), "walking down")
	var p0: Vector3 = w.global_position
	mm._toggle_pause()
	await wait_physics_frames(120)
	assert_eq(w.global_position, p0, "the walk is frozen while paused")
	mm._toggle_pause()
	assert_true(await _wait_until(func() -> bool: return w.global_position != p0, 300), "the walk resumes")
	# ring entry: the roll-in holds and the next side stays backstage while paused
	assert_true(await _wait_until(func() -> bool: return w.state == Wrestler.State.ENTER_RING, 900), "rolling in")
	var q0: Vector3 = w.global_position
	mm._toggle_pause()
	await wait_physics_frames(150)
	assert_eq(w.state, Wrestler.State.ENTER_RING, "the roll-in holds while paused")
	assert_eq(w.global_position, q0, "the roll-in position is frozen while paused")
	assert_lt(p2.global_position.z, -15.0, "the next side is still backstage")
	mm._toggle_pause()
	assert_true(await _wait_until(func() -> bool: return w.state == Wrestler.State.IDLE, 600), "the roll-in finishes")
	assert_true(await _wait_until(func() -> bool: return not mm.intro, 1500), "the whole entrance finishes after the pauses")
	if get_tree().paused:
		mm._toggle_pause()
	Settings.entrances = saved


func test_referee_keeps_a_few_paces_from_the_action_anywhere() -> void:
	# he used to stand by the back rope and stay there when the wrestlers came to him
	var a := m.wrestlers[0]
	var b := m.wrestlers[1]
	var h := Ring.canvas_height()
	for spot in [Vector3(0, h, -2.0), Vector3(2.0, h, -2.0), Vector3(-2.0, h, 0.5), Vector3(0, h, 2.0), Vector3(0, h, 0)]:
		a.global_position = spot + Vector3(-0.5, 0, 0)
		b.global_position = spot + Vector3(0.5, 0, 0)
		await wait_physics_frames(300)
		for w in [a, b]:
			var d := Vector2(m.referee.global_position.x - w.global_position.x, m.referee.global_position.z - w.global_position.z).length()
			assert_gt(d, 1.8, "action at %s: ref %.1f m from %s" % [spot, d, w.display_name])


func test_referee_stands_still_at_the_ropes_during_a_count_out() -> void:
	var b := m.wrestlers[1]
	b.global_position = Vector3(Ring.canvas_half() + 1.0, 0.02, 0.5)
	b.outside = true
	b.infinite_health = false
	b.health = 0.0
	b._go_down(30.0)
	m.referee.watch_outside(b)
	var last := Vector3.INF
	var still := 0
	for i in 600:
		still = still + 1 if m.referee.global_position.is_equal_approx(last) else 0
		last = m.referee.global_position
		if still >= 20:
			break
		await wait_physics_frames(1)
	assert_gte(still, 20, "the referee reached the ropes")
	assert_eq(m.referee.mode, Referee.Mode.WATCH_OUTSIDE)
	assert_eq(m.referee._anim, "idle", "and stands there, not walking on the spot")


## Count-out time passes one physics step at a time here, straight through Match._count_out,
## so the test (not the frame rate) decides how long someone is outside.
func _outside_for(seconds: float) -> void:
	var step := 1.0 / 64.0      # exact in binary, so whole seconds add up exactly
	var t := 0.0
	while t < seconds - 0.0001:
		m._count_out(step)
		t += step


func test_getting_back_in_before_the_first_count_resets_it() -> void:
	var b := m.wrestlers[1]
	b.outside = true
	_outside_for(0.75)
	assert_eq(m.referee.mode, Referee.Mode.WATCH_OUTSIDE, "the referee went to watch")
	assert_eq(m.outside_count(), 0)
	b.outside = false
	m._count_out(1.0 / 64.0)
	assert_eq(m.referee.mode, Referee.Mode.FOLLOW, "and goes back to the action once he's in")
	b.outside = true
	_outside_for(0.5)
	assert_eq(m.outside_count(), 0, "the next trip out starts from a whole second away")
	_outside_for(0.5)
	assert_eq(m.outside_count(), 1)


func test_getting_back_in_after_the_count_started_resets_it() -> void:
	var b := m.wrestlers[1]
	b.outside = true
	_outside_for(2.5)
	assert_eq(m.outside_count(), 2)
	b.outside = false
	m._count_out(1.0 / 64.0)
	assert_eq(m.outside_count(), 0)
	assert_eq(m.hud._count_label.text, "", "the count leaves the screen")
	assert_eq(m.referee.mode, Referee.Mode.FOLLOW)
	b.outside = true
	_outside_for(0.75)
	assert_eq(m.outside_count(), 0, "no half-second carried over")
	_outside_for(0.25)
	assert_eq(m.outside_count(), 1)


func _pad_b() -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.device = 0
	ev.button_index = JOY_BUTTON_B
	ev.pressed = true
	return ev


func test_the_button_that_closes_the_pause_menu_is_not_a_move() -> void:
	# pad B backs out of menus and is also "run"
	var w := m.wrestlers[0]
	w.controller = PlayerController.new(0)
	m._toggle_pause()
	assert_true(get_tree().paused)
	Input.action_press("p1_run")
	m._unhandled_input(_pad_b())
	assert_false(get_tree().paused, "B closes the pause menu")
	for i in 20:
		await wait_physics_frames(1)
		assert_ne(w.state, Wrestler.State.RUN, "and the wrestler does not sprint off")
	# let go and press again: now it is the run button
	Input.action_release("p1_run")
	await wait_physics_frames(2)
	Input.action_press("p1_run")
	await wait_physics_frames(3)
	assert_eq(w.state, Wrestler.State.RUN)
	Input.action_release("p1_run")


func test_cpu_drops_the_chair_when_the_opponent_is_down() -> void:
	var w := m.wrestlers[0]
	var t := m.wrestlers[1]
	var cpu := CpuController.new(1)
	t.infinite_health = false
	t.health = 0.0
	t._go_down(30.0)
	w.held_item = m.chairs[0]
	cpu._think = 0.5        # still thinking about its last decision when it gets here
	var asked := false
	for i in 120:           # two seconds of decisions
		cpu.update(w, 1.0 / 60.0)
		asked = asked or cpu.grapple
	w.held_item = null
	assert_true(asked, "it lets go of the chair to get on with the ground game")



func test_player_can_switch_to_live_partner_and_back_without_resetting_either_fighter() -> void:
	var a: Wrestler = m.wrestlers[0]
	var b: Wrestler = m.wrestlers[1]
	m.tag_mode = true
	a.team = 0
	b.team = 0
	a.teammate = b
	b.teammate = a
	a.controller = PlayerController.new(0)
	b.controller = CpuController.new(3, 123, "technician")
	var b_cpu: WrestlerController = b.controller
	m._player_actor_by_slot[0] = a
	m._cpu_controller_by_actor[b.get_instance_id()] = b.controller
	a.global_position = Vector3(-1.0, Ring.canvas_height(), 0.0)
	b.global_position = Vector3(1.0, Ring.canvas_height(), 0.0)
	var a_position := a.global_position
	var b_position := b.global_position
	var a_health := a.health
	var b_health := b.health

	assert_true(m._switch_player_actor(0), "the partner on the player's side is selectable")
	assert_eq(m._player_actor_by_slot[0], b)
	assert_true(b.controller is PlayerController)
	assert_true(a.controller is CpuController, "the abandoned fighter resumes CPU control")
	assert_eq(a.global_position, a_position, "switching does not teleport the outgoing fighter")
	assert_eq(b.global_position, b_position, "switching does not teleport the incoming fighter")
	assert_eq(a.health, a_health, "switching does not heal the outgoing fighter")
	assert_eq(b.health, b_health, "switching does not heal the incoming fighter")

	assert_true(m._switch_player_actor(0), "the player can switch back")
	assert_eq(m._player_actor_by_slot[0], a)
	assert_true(a.controller is PlayerController)
	assert_true(b.controller is CpuController)
	assert_eq(b.controller, b_cpu, "the partner's existing CPU controller is restored")
	assert_eq(m.control_events.size(), 2, "both handoffs are recorded as factual events")
	assert_eq(m.control_events[0]["type"], "control_transfer")
	assert_eq(m.control_events[0]["from_actor"], a.display_name)
	assert_eq(m.control_events[0]["to_actor"], b.display_name)
	assert_eq(m.control_events[0]["from_controller_after"], "cpu")
	assert_eq(m.control_events[0]["to_controller"], "player")



func test_character_switch_is_rejected_outside_tag_matches() -> void:
	var a: Wrestler = m.wrestlers[0]
	a.controller = PlayerController.new(0)
	m._player_actor_by_slot[0] = a
	assert_false(m._switch_player_actor(0), "1v1 does not expose a nonexistent partner")
	assert_eq(m._player_actor_by_slot[0], a)
	assert_true(a.controller is PlayerController)


func test_character_switch_never_selects_an_opponent() -> void:
	var a: Wrestler = m.wrestlers[0]
	var opponent: Wrestler = m.wrestlers[1]
	m.tag_mode = true
	a.team = 0
	opponent.team = 1
	a.controller = PlayerController.new(0)
	opponent.controller = CpuController.new(2)
	m._player_actor_by_slot[0] = a
	assert_false(m._switch_player_actor(0), "opponents are not valid candidates")
	assert_eq(m._player_actor_by_slot[0], a)
	assert_true(opponent.controller is CpuController)


func test_character_switch_rejects_a_finished_partner() -> void:
	var a: Wrestler = m.wrestlers[0]
	var b: Wrestler = m.wrestlers[1]
	m.tag_mode = true
	a.team = 0
	b.team = 0
	a.controller = PlayerController.new(0)
	b.match_over = true
	m._player_actor_by_slot[0] = a
	assert_false(m._switch_player_actor(0), "finished actors cannot receive player input")
	assert_eq(m._player_actor_by_slot[0], a)



func test_referee_player_adapter_only_moves_and_returns_control_to_fighter() -> void:
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var fighter: Wrestler = mm._player_actor_by_slot[0]
	assert_true(mm._enter_referee_control(0), "player can temporarily control referee positioning")
	assert_true(mm.referee.player_controlled)
	assert_true(fighter.controller is CpuController, "fighter continues under AI")
	var before := mm.referee.global_position
	mm.referee.set_manual_direction(Vector3.RIGHT)
	mm.referee._physics_process(0.25)
	assert_ne(mm.referee.global_position, before, "referee responds to movement input")
	assert_eq(mm.referee.mode, Referee.Mode.FOLLOW, "manual positioning does not alter officiating state")
	mm._exit_referee_control()
	assert_false(mm.referee.player_controlled)
	assert_true(fighter.controller is PlayerController, "control returns to the wrestler")
	assert_eq(mm.control_events.size(), 2, "both role transitions are recorded")
	assert_eq(mm.control_events[0]["type"], "enter_referee_control")
	assert_eq(mm.control_events[1]["type"], "return_to_wrestler")


func test_referee_rejects_player_control_during_a_pin_count() -> void:
	var defender: Wrestler = m.wrestlers[1]
	m.referee.start_count(defender)
	assert_false(m.referee.set_player_controlled(true), "player cannot interrupt or falsify a count")
	assert_false(m.referee.player_controlled)



func test_player_can_select_own_ringside_manager_and_return_to_wrestler() -> void:
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var fighter: Wrestler = mm._player_actor_by_slot[0]
	var own_manager := mm._ringside_actor_for_slot(0)
	assert_not_null(own_manager, "a manager is present on the player's side")
	assert_eq(own_manager.team, fighter.team)
	assert_true(mm._enter_ringside_control(0), "player can take control of their manager")
	assert_true(own_manager.player_controlled)
	assert_true(fighter.controller is CpuController, "wrestler continues under CPU control")
	var before := own_manager.global_position
	own_manager.set_manual_direction(Vector3.RIGHT)
	own_manager._physics_process(0.25)
	assert_ne(own_manager.global_position, before, "manager responds to movement input")
	assert_true(mm.control_events.back()["type"] == "enter_manager_control")
	mm._exit_ringside_control()
	assert_false(own_manager.player_controlled)
	assert_true(fighter.controller is PlayerController, "control returns to wrestler")
	assert_eq(mm.control_events.back()["type"], "return_to_wrestler")


func test_player_cannot_select_opposing_manager() -> void:
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var opponent := mm.ringside_actors.filter(func(a: RingsideActor) -> bool: return a.team != mm._player_actor_by_slot[0].team)
	assert_eq(opponent.size(), 1)
	assert_ne(opponent[0], mm._ringside_actor_for_slot(0), "only own-side manager is returned")


func test_ringside_manager_cannot_walk_inside_the_ring_or_through_barricade() -> void:
	var actor := RingsideActor.new()
	actor.team = 0
	add_child_autofree(actor)
	await wait_physics_frames(2)
	actor.global_position = Vector3(4.0, 0.0, 0.0)
	actor.set_player_controlled(true)
	actor.set_manual_direction(Vector3(-1.0, 0.0, 0.0))
	actor._physics_process(0.2)
	assert_true(absf(actor.global_position.x) >= RingsideActor.RING_CLEARANCE
		or absf(actor.global_position.z) >= RingsideActor.RING_CLEARANCE,
		"support actor remains outside the ring ropes")
	assert_true(absf(actor.global_position.x) <= RingsideActor.RINGSIDE_LIMIT
		and absf(actor.global_position.z) <= RingsideActor.RINGSIDE_LIMIT,
		"support actor remains inside the ringside movement bounds")


func test_second_player_cannot_steal_active_manager_or_referee_role() -> void:
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "human", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	assert_true(mm._enter_ringside_control(0))
	assert_false(mm._enter_referee_control(1), "another slot cannot interrupt manager control")
	assert_false(mm._enter_ringside_control(1), "another slot cannot steal manager control")
	assert_eq(mm._ringside_control_slot, 0)
	assert_eq(mm._referee_control_slot, -1)


func test_manager_rally_adds_limited_momentum_and_records_fact() -> void:
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var fighter: Wrestler = mm._player_actor_by_slot[0]
	var actor := mm._ringside_actor_for_slot(0)
	assert_true(mm._enter_ringside_control(0))
	actor.global_position = fighter.global_position + Vector3(0.0, 0.0, 1.0)
	var before := fighter.momentum
	assert_true(mm._try_manager_rally(0))
	assert_almost_eq(fighter.momentum, minf(before + 10.0, Wrestler.MOMENTUM_MAX), 0.01)
	assert_eq(mm.control_events.back()["type"], "manager_rally")
	assert_false(mm._try_manager_rally(0), "rally is on cooldown")
	assert_almost_eq(fighter.momentum, minf(before + 10.0, Wrestler.MOMENTUM_MAX), 0.01)


func test_manager_rally_cooldown_is_independent_for_each_corner() -> void:
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "human", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var fighter_a: Wrestler = mm._player_actor_by_slot[0]
	var manager_a := mm._ringside_actor_for_slot(0)
	assert_true(mm._enter_ringside_control(0))
	manager_a.global_position = fighter_a.global_position + Vector3(0.0, 0.0, 1.0)
	assert_true(mm._try_manager_rally(0))
	mm._exit_ringside_control()
	var fighter_b: Wrestler = mm._player_actor_by_slot[1]
	var manager_b := mm._ringside_actor_for_slot(1)
	assert_ne(manager_a.team, manager_b.team)
	assert_true(mm._enter_ringside_control(1))
	manager_b.global_position = fighter_b.global_position + Vector3(0.0, 0.0, 1.0)
	assert_true(mm._try_manager_rally(1), "the opposing corner has its own cooldown")

func test_manager_rally_is_rejected_when_too_far() -> void:
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var fighter: Wrestler = mm._player_actor_by_slot[0]
	assert_true(mm._enter_ringside_control(0))
	var actor := mm._ringside_actor_for_slot(0)
	actor.global_position = Vector3(20.0, 0.0, 20.0)
	var before := fighter.momentum
	assert_false(mm._try_manager_rally(0), "manager begins too far from the fighter")
	assert_eq(fighter.momentum, before)
	assert_true(mm.control_events.all(func(e: Dictionary) -> bool: return e["type"] != "manager_rally"))



func test_manager_distraction_turns_referee_and_records_warning() -> void:
	GameState.rules = "normal"
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var fighter: Wrestler = mm._player_actor_by_slot[0]
	var actor := mm._ringside_actor_for_slot(0)
	assert_true(mm._enter_ringside_control(0))
	actor.global_position = mm.referee.global_position + Vector3(0.0, 0.0, 2.0)
	var before := mm.referee.distraction_warnings
	assert_true(mm._try_manager_distraction(0))
	assert_eq(mm.referee.distraction_warnings, before + 1)
	assert_eq(mm.control_events.back()["type"], "manager_distraction")
	assert_true(mm.control_events.back()["warning_applied"])
	assert_false(mm._try_manager_distraction(0), "distraction has a cooldown")


func test_manager_distraction_cooldown_is_independent_for_each_corner() -> void:
	GameState.rules = "normal"
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "human", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var manager_a := mm._ringside_actor_for_slot(0)
	assert_true(mm._enter_ringside_control(0))
	manager_a.global_position = mm.referee.global_position + Vector3(0.0, 0.0, 2.0)
	assert_true(mm._try_manager_distraction(0))
	mm._exit_ringside_control()
	await wait_physics_frames(100, "the referee finishes the first distraction reaction")
	var manager_b := mm._ringside_actor_for_slot(1)
	assert_ne(manager_a.team, manager_b.team)
	assert_true(mm._enter_ringside_control(1))
	manager_b.global_position = mm.referee.global_position + Vector3(0.0, 0.0, 2.0)
	assert_true(mm._try_manager_distraction(1), "the opposing corner has its own cooldown")

func test_manager_distraction_cannot_interrupt_a_pin_count() -> void:
	GameState.rules = "normal"
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var actor := mm._ringside_actor_for_slot(0)
	assert_true(mm._enter_ringside_control(0))
	actor.global_position = mm.referee.global_position + Vector3(0.0, 0.0, 1.0)
	# Exercise the same guarded state without invoking count setup, which also
	# depends on a fully configured pin pair in this isolated control test.
	mm.referee.mode = Referee.Mode.TO_PIN
	assert_false(mm._try_manager_distraction(0), "the count cannot be interrupted")
	assert_eq(mm.referee.mode, Referee.Mode.TO_PIN)
	assert_eq(mm.referee.distraction_warnings, 0)



func test_manager_distraction_under_no_dq_does_not_add_warning() -> void:
	GameState.rules = "nodq"
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var actor := mm._ringside_actor_for_slot(0)
	assert_true(mm._enter_ringside_control(0))
	actor.global_position = mm.referee.global_position + Vector3(0.0, 0.0, 2.0)
	assert_true(mm._try_manager_distraction(0))
	assert_eq(mm.referee.distraction_warnings, 0)
	assert_false(mm.control_events.back()["warning_applied"])
	assert_eq(mm.control_events.back()["type"], "manager_distraction")
	GameState.rules = "normal"


func test_manager_distraction_rejects_referee_out_of_range() -> void:
	GameState.rules = "normal"
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var actor := mm._ringside_actor_for_slot(0)
	assert_true(mm._enter_ringside_control(0))
	actor.global_position = mm.referee.global_position + Vector3(20.0, 0.0, 20.0)
	assert_false(mm._try_manager_distraction(0))
	assert_eq(mm.referee.distraction_warnings, 0)
	assert_true(mm.control_events.all(func(e: Dictionary) -> bool: return e["type"] != "manager_distraction"))
	GameState.rules = "normal"



func test_repeated_manager_distraction_escalates_to_final_warning() -> void:
	GameState.rules = "normal"
	GameState.match_entrants = [
		{"roster": 0, "control": "human", "slot": 0, "difficulty": 2},
		{"roster": 1, "control": "cpu", "slot": 1, "difficulty": 2},
	]
	var mm: Match = load("res://match/match.tscn").instantiate()
	add_child_autofree(mm)
	await wait_physics_frames(3)
	var actor := mm._ringside_actor_for_slot(0)
	assert_true(mm._enter_ringside_control(0))
	actor.global_position = mm.referee.global_position + Vector3(0.0, 0.0, 2.0)
	mm.referee.distraction_warnings = 1
	assert_true(mm._try_manager_distraction(0))
	assert_eq(mm.referee.distraction_warnings, 2)
	assert_eq(mm.control_events.back()["referee_warning"], 2)
	assert_true(mm.control_events.back()["warning_applied"])
