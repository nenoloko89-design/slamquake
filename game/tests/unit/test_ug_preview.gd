extends GutTest
## Confirms the UG preview is wired to the game's real match and rigged character pipeline.

func before_each() -> void:
	Settings.entrances = false
	GameState.rules = "normal"


func after_each() -> void:
	get_tree().paused = false
	Settings.entrances = false


func test_ug_preview_uses_production_match_and_rigged_roster_models() -> void:
	GameState.match_entrants = [
		{"roster": Roster.find("thunder_mack"), "control": "cpu", "slot": 0, "difficulty": 2},
		{"roster": Roster.find("bruno_kessler"), "control": "cpu", "slot": 1, "difficulty": 2}
	]
	var preview: Node3D = load("res://dev/ug_combat_preview.tscn").instantiate()
	add_child_autofree(preview)
	await wait_physics_frames(3)

	var live_match := preview.get_node_or_null("UGProductionMatch") as Match
	assert_not_null(live_match, "preview instantiates the production Match scene")
	if live_match == null:
		return
	assert_eq(live_match.wrestlers.size(), 2, "two production Wrestler actors are present")
	for fighter in live_match.wrestlers:
		assert_true(fighter.model is WrestlerModel, "fighter uses WrestlerModel")
		assert_not_null(fighter.model.skeleton, "the imported humanoid Skeleton3D is loaded")
		assert_not_null(fighter.model.anim_player, "the imported AnimationPlayer is loaded")
		assert_true(fighter.model.has_animation("idle"), "idle clip exists")
		assert_true(fighter.model.has_animation("walk"), "walk clip exists")
		assert_true(fighter.model.has_animation("punch"), "strike clip exists")
		assert_true(fighter.model.has_animation("body_slam_a"), "attacker grapple clip exists")
		assert_true(fighter.model.has_animation("body_slam_d"), "defender grapple clip exists")
