extends Node3D
## UG visual integration scene.
## Runs the production Match scene with the production Wrestler/WrestlerModel rig,
## roster looks, CPU controllers, referee, ring, camera, move animations and match rules.
## Launch with: godot --path game res://dev/ug_combat_preview.tscn

func _ready() -> void:
	Settings.entrances = false
	GameState.rules = "normal"
	GameState.career = null
	GameState.career_card = {}
	GameState.match_entrants = [
		{"roster": Roster.find("thunder_mack"), "control": "cpu", "slot": 0, "difficulty": 2},
		{"roster": Roster.find("bruno_kessler"), "control": "cpu", "slot": 1, "difficulty": 2}
	]
	var match_scene: PackedScene = load("res://match/match.tscn")
	if match_scene == null:
		push_error("UG preview: production match scene could not be loaded.")
		return
	var live_match := match_scene.instantiate()
	live_match.name = "UGProductionMatch"
	add_child(live_match)
