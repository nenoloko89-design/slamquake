class_name RingsideActor
extends Node3D
## Non-combat support staff physically present at ringside. This actor has no wrestler
## health, moves, pin logic or authority over match outcomes.

@export var team := 0
@export_enum("manager", "cornerman") var role := "manager"
@export var display_name := "Manager"
@export var team_color := Color("ffd400")

const WALK_SPEED := 2.2
const RING_CLEARANCE := 3.85
const RINGSIDE_LIMIT := 5.75

var model: WrestlerModel
var player_controlled := false
var manual_direction := Vector3.ZERO
var _action_left := 0.0


func _ready() -> void:
	var look := Roster.referee_look().duplicate() as WrestlerLook
	look.shirt = true
	look.shirt_color = team_color
	look.stripes = 0
	look.tights = true
	look.tights_color = Color("171923")
	look.trunks_color = Color("171923")
	look.trim_color = team_color
	look.kneepads = false
	look.wristbands = false
	look.elbowpads = false
	look.hair_style = "slick"
	look.height = 0.98
	model = WrestlerModel.new()
	model.look = look
	add_child(model)
	model.play("idle", 0.0)


func set_player_controlled(enabled: bool) -> bool:
	player_controlled = enabled
	manual_direction = Vector3.ZERO
	return true


func set_manual_direction(direction: Vector3) -> void:
	manual_direction = direction.limit_length(1.0) if player_controlled else Vector3.ZERO


func play_support_action(action: String) -> void:
	if action == "rally":
		_action_left = 1.0
		model.play("taunt", 0.1)


func _physics_process(delta: float) -> void:
	if not player_controlled:
		return
	_action_left = maxf(0.0, _action_left - delta)
	if _action_left > 0.0:
		return
	var direction := manual_direction
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		if model.anim_player.current_animation != "idle":
			model.play("idle")
		return
	var next := global_position + direction.normalized() * WALK_SPEED * delta
	next.x = clampf(next.x, -RINGSIDE_LIMIT, RINGSIDE_LIMIT)
	next.z = clampf(next.z, -RINGSIDE_LIMIT, RINGSIDE_LIMIT)
	# Support staff stay on the floor outside the ring ropes; they cannot enter the canvas.
	if absf(next.x) < RING_CLEARANCE and absf(next.z) < RING_CLEARANCE:
		# Project onto the nearest edge using the attempted destination, not the
		# previous position; this also handles diagonal approaches deterministically.
		if absf(next.x) >= absf(next.z):
			next.x = signf(global_position.x) * (RING_CLEARANCE + 0.02)
		else:
			next.z = signf(global_position.z) * (RING_CLEARANCE + 0.02)
	global_position = next
	rotation.y = atan2(direction.x, direction.z)
	if model.anim_player.current_animation != "walk":
		model.play("walk")


