extends Node3D

# Underground Gladiators — standalone visual prototype.
# Built from original primitive geometry; no SLAMQUAKE scenes, models or scripts are used.
# Preview captures use a deterministic demo path so the recorded clip shows live actions.
# Recording output is written to the CI workspace preview folder.
# CI forces Mesa llvmpipe to render the original 3D scene.
# The capture pipeline checks frame brightness before publishing the clip.
# Runtime smoke tests fail the workflow on any GDScript errors.

const RING_HALF := 4.0
const PLAYER_SPEED := 3.2
const AI_SPEED := 2.25

var player: Dictionary
var rival: Dictionary
var manager: Dictionary
var referee: Dictionary
var player_hp := 100.0
var rival_hp := 100.0
var player_momentum := 18.0
var rival_momentum := 12.0
var elapsed := 0.0
var player_attack := 0.0
var rival_attack := 0.0
var player_hit := 0.0
var rival_hit := 0.0
var manager_rally := 0.0
var message_time := 0.0
var message_text := "WASD: moverse   ESPACIO: golpear   Q: arenga del mánager"
var hud_player: Label
var hud_rival: Label
var hud_message: Label
var hud_controls: Label
var preview_mode := false
var preview_attack_done := false
var preview_rally_done := false

func _ready() -> void:
    preview_mode = OS.has_environment("UG_PREVIEW")
    _build_arena()
    player = _make_fighter("Vega", Color(0.10, 0.48, 0.92), Vector3(-1.25, 0.42, 0.55), true)
    rival = _make_fighter("Brutus", Color(0.78, 0.16, 0.12), Vector3(1.25, 0.42, -0.55), false)
    manager = _make_support_actor("MÁNAGER", Color(0.12, 0.16, 0.22), Vector3(-4.65, 0.42, 0.4))
    referee = _make_support_actor("ÁRBITRO", Color(0.88, 0.88, 0.82), Vector3(0.0, 0.42, -2.35))
    _build_hud()
    _say("UG — PROTOTIPO DE COMBATE 3D")

func _process(delta: float) -> void:
    elapsed += delta
    player_attack = maxf(0.0, player_attack - delta)
    rival_attack = maxf(0.0, rival_attack - delta)
    player_hit = maxf(0.0, player_hit - delta)
    rival_hit = maxf(0.0, rival_hit - delta)
    manager_rally = maxf(0.0, manager_rally - delta)
    message_time = maxf(0.0, message_time - delta)

    if preview_mode:
        _run_preview()
    _move_player(delta)
    _update_rival(delta)
    _animate_fighter(player, delta, player_attack, player_hit, true)
    _animate_fighter(rival, delta, rival_attack, rival_hit, false)
    _animate_support(manager, delta, manager_rally > 0.0)
    _animate_support(referee, delta, false)
    _update_hud()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_SPACE:
            _try_player_attack()
        elif event.keycode == KEY_Q:
            _manager_rally()

func _move_player(delta: float) -> void:
    if preview_mode:
        var demo_target := Vector3(0.25, 0.42, 0.35)
        if elapsed < 3.8:
            player.root.position = player.root.position.move_toward(demo_target, PLAYER_SPEED * delta)
            player.walking = true
        else:
            player.walking = false
        _face(player.root, rival.root.position)
        return
    var direction := Vector3.ZERO
    if Input.is_key_pressed(KEY_A): direction.x -= 1.0
    if Input.is_key_pressed(KEY_D): direction.x += 1.0
    if Input.is_key_pressed(KEY_W): direction.z -= 1.0
    if Input.is_key_pressed(KEY_S): direction.z += 1.0
    if direction.length() > 0.01:
        direction = direction.normalized()
        player.root.position += direction * PLAYER_SPEED * delta
        player.root.position.x = clampf(player.root.position.x, -3.25, 3.25)
        player.root.position.z = clampf(player.root.position.z, -3.15, 3.15)
        _face(player.root, rival.root.position)
        player.walking = true
    else:
        player.walking = false
        _face(player.root, rival.root.position)

func _update_rival(delta: float) -> void:
    if rival_hp <= 0.0 or player_hp <= 0.0:
        rival.walking = false
        return
    var distance: float = rival.root.position.distance_to(player.root.position)
    if distance > 1.48:
        var direction: Vector3 = (player.root.position - rival.root.position).normalized()
        rival.root.position += direction * AI_SPEED * delta
        rival.root.position.x = clampf(rival.root.position.x, -3.25, 3.25)
        rival.root.position.z = clampf(rival.root.position.z, -3.15, 3.15)
        rival.walking = true
    else:
        rival.walking = false
        if rival_attack <= 0.0 and randf() < delta * 0.72:
            _try_rival_attack()
    _face(rival.root, player.root.position)

func _run_preview() -> void:
    if elapsed > 4.2 and not preview_attack_done:
        preview_attack_done = true
        _try_player_attack()
    if elapsed > 6.4 and not preview_rally_done:
        preview_rally_done = true
        _manager_rally()

func _try_player_attack() -> void:
    if player_hp <= 0.0 or rival_hp <= 0.0 or player_attack > 0.12:
        return
    player_attack = 0.48
    player.right_arm.rotation.x = -1.65
    if player.root.position.distance_to(rival.root.position) <= 1.72:
        rival_hp = maxf(0.0, rival_hp - 8.0)
        rival_hit = 0.38
        rival.root.position += (rival.root.position - player.root.position).normalized() * 0.22
        player_momentum = minf(100.0, player_momentum + 7.0)
        _say("¡Golpe conectado! Brutus pierde 8 de resistencia.")
    else:
        _say("Vega lanza un golpe al aire.")

func _try_rival_attack() -> void:
    rival_attack = 0.62
    if rival.root.position.distance_to(player.root.position) <= 1.58:
        player_hp = maxf(0.0, player_hp - 6.0)
        player_hit = 0.4
        player.root.position += (player.root.position - rival.root.position).normalized() * 0.18
        rival_momentum = minf(100.0, rival_momentum + 5.0)
        _say("Brutus conecta un golpe. Vega pierde resistencia.")

func _manager_rally() -> void:
    if player_hp <= 0.0 or rival_hp <= 0.0:
        return
    player_momentum = minf(100.0, player_momentum + 10.0)
    manager_rally = 1.15
    _say("El mánager anima a Vega: +10 de impulso.")

func _animate_fighter(actor: Dictionary, delta: float, attack: float, hit: float, is_player: bool) -> void:
    var phase := elapsed * (7.0 if actor.walking else 2.0)
    actor.torso.position.y = 1.12 + (sin(phase) * 0.035 if actor.walking else sin(phase) * 0.012)
    actor.left_leg.rotation.x = sin(phase) * (0.48 if actor.walking else 0.025)
    actor.right_leg.rotation.x = -sin(phase) * (0.48 if actor.walking else 0.025)
    actor.left_arm.rotation.x = -sin(phase) * (0.28 if actor.walking else 0.035)
    actor.right_arm.rotation.x = sin(phase) * (0.28 if actor.walking else 0.035)
    if attack > 0.0:
        actor.right_arm.rotation.x = lerpf(actor.right_arm.rotation.x, -1.65, 0.65)
    if hit > 0.0:
        actor.torso.rotation.z = lerpf(actor.torso.rotation.z, 0.22 if is_player else -0.22, 0.35)
    else:
        actor.torso.rotation.z = lerpf(actor.torso.rotation.z, 0.0, 0.2)

func _animate_support(actor: Dictionary, delta: float, active: bool) -> void:
    actor.body.rotation.z = lerpf(actor.body.rotation.z, -0.38 if active else 0.0, 0.12)
    actor.arm.rotation.x = lerpf(actor.arm.rotation.x, -1.2 if active else 0.0, 0.18)
    actor.body.position.y = 1.0 + (sin(elapsed * 8.0) * 0.06 if active else sin(elapsed * 2.0) * 0.012)

func _face(node: Node3D, target: Vector3) -> void:
    var flat := target - node.global_position
    flat.y = 0.0
    if flat.length() > 0.01:
        node.rotation.y = atan2(flat.x, flat.z)

func _build_arena() -> void:
    var world_env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.018, 0.024, 0.04)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.48, 0.52, 0.62)
    environment.ambient_light_energy = 0.65
    world_env.environment = environment
    add_child(world_env)

    var camera := Camera3D.new()
    camera.position = Vector3(0.0, 8.6, 12.8)
    camera.fov = 48.0
    add_child(camera)
    camera.look_at(Vector3(0.0, 0.7, 0.0), Vector3.UP)
    camera.current = true

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    key_light.light_energy = 1.35
    key_light.shadow_enabled = true
    add_child(key_light)

    _box(self, Vector3(0, -0.25, 0), Vector3(26, 0.5, 24), Color(0.035, 0.045, 0.065))
    _box(self, Vector3(0, 0.18, 0), Vector3(8.7, 0.36, 8.7), Color(0.10, 0.11, 0.14))
    _box(self, Vector3(0, 0.39, 0), Vector3(8.0, 0.08, 8.0), Color(0.72, 0.73, 0.70))
    _box(self, Vector3(0, 0.445, 0), Vector3(3.0, 0.012, 3.0), Color(0.12, 0.15, 0.19))

    for x in [-4.0, 4.0]:
        for z in [-4.0, 4.0]:
            _cylinder(self, Vector3(x, 1.35, z), 0.13, 1.9, Color(0.72, 0.10, 0.12))
    for height in [0.92, 1.42, 1.92]:
        _rope(Vector3(-4.0, height, -4.0), Vector3(4.0, height, -4.0))
        _rope(Vector3(-4.0, height, 4.0), Vector3(4.0, height, 4.0))
        _rope(Vector3(-4.0, height, -4.0), Vector3(-4.0, height, 4.0))
        _rope(Vector3(4.0, height, -4.0), Vector3(4.0, height, 4.0))

    # Simple original crowd blocks establish scale without borrowed game assets.
    for row in range(3):
        for i in range(22):
            var x := -10.0 + float(i) * 0.95
            var z := -6.0 - float(row) * 0.8
            var hue := float((i * 7 + row * 11) % 20) / 20.0
            var color := Color.from_hsv(hue, 0.48, 0.62)
            _box(self, Vector3(x, 0.65 + float((i + row) % 3) * 0.08, z), Vector3(0.42, 0.95, 0.32), color)

    var title := Label3D.new()
    title.text = "UNDERGROUND GLADIATORS"
    title.position = Vector3(0, 3.0, -4.8)
    title.font_size = 42
    title.modulate = Color(0.92, 0.16, 0.12)
    add_child(title)

func _make_fighter(display_name: String, color: Color, at: Vector3, is_player: bool) -> Dictionary:
    var root := Node3D.new()
    root.position = at
    add_child(root)
    var skin := Color(0.72, 0.49, 0.36) if is_player else Color(0.58, 0.38, 0.29)
    var torso := Node3D.new()
    torso.position.y = 1.12
    root.add_child(torso)
    _capsule(torso, Vector3(0, 0, 0), 0.36, 0.88, color)
    _sphere(torso, Vector3(0, 0.66, 0), 0.25, skin)
    _box(torso, Vector3(0, -0.36, 0), Vector3(0.65, 0.24, 0.4), color)
    var left_arm := _limb(torso, Vector3(-0.43, 0.22, 0), skin)
    var right_arm := _limb(torso, Vector3(0.43, 0.22, 0), skin)
    var left_leg := _limb(root, Vector3(-0.19, 0.48, 0), Color(0.10, 0.11, 0.14), true)
    var right_leg := _limb(root, Vector3(0.19, 0.48, 0), Color(0.10, 0.11, 0.14), true)
    var name_tag := Label3D.new()
    name_tag.text = display_name
    name_tag.position = Vector3(0, 2.25, 0)
    name_tag.font_size = 28
    name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    root.add_child(name_tag)
    return {"root": root, "torso": torso, "left_arm": left_arm, "right_arm": right_arm, "left_leg": left_leg, "right_leg": right_leg, "walking": false, "name": display_name}

func _make_support_actor(display_name: String, color: Color, at: Vector3) -> Dictionary:
    var root := Node3D.new()
    root.position = at
    add_child(root)
    var body := Node3D.new()
    body.position.y = 1.0
    root.add_child(body)
    _capsule(body, Vector3.ZERO, 0.28, 0.85, color)
    _sphere(body, Vector3(0, 0.62, 0), 0.2, Color(0.72, 0.53, 0.4))
    var arm := _limb(body, Vector3(0.3, 0.2, 0), Color(0.72, 0.53, 0.4))
    var label := Label3D.new()
    label.text = display_name
    label.position = Vector3(0, 2.05, 0)
    label.font_size = 22
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    root.add_child(label)
    return {"root": root, "body": body, "arm": arm}

func _limb(parent: Node3D, at: Vector3, color: Color, leg := false) -> Node3D:
    var pivot := Node3D.new()
    pivot.position = at
    parent.add_child(pivot)
    _cylinder(pivot, Vector3(0, -0.25 if leg else -0.22, 0), 0.13 if leg else 0.105, 0.62 if leg else 0.55, color)
    return pivot

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := ColorRect.new()
    panel.position = Vector2(16, 14)
    panel.size = Vector2(470, 116)
    panel.color = Color(0.015, 0.02, 0.035, 0.82)
    layer.add_child(panel)
    hud_player = _label(layer, Vector2(30, 22), "VEGA  100 / 100", 22, Color(0.35, 0.72, 1.0))
    hud_rival = _label(layer, Vector2(30, 53), "BRUTUS  100 / 100", 22, Color(1.0, 0.42, 0.3))
    hud_message = _label(layer, Vector2(28, 145), message_text, 18, Color(0.95, 0.92, 0.82))
    hud_controls = _label(layer, Vector2(28, 0), "UG  |  PROTOTIPO 3D", 16, Color(0.95, 0.28, 0.2))
    hud_controls.position = Vector2(30, 90)

func _update_hud() -> void:
    hud_player.text = "VEGA   RESISTENCIA %d   IMPULSO %d" % [int(player_hp), int(player_momentum)]
    hud_rival.text = "BRUTUS   RESISTENCIA %d   IMPULSO %d" % [int(rival_hp), int(rival_momentum)]
    if message_time <= 0.0:
        hud_message.text = "WASD mover   ESPACIO golpear   Q arenga del mánager"
    else:
        hud_message.text = message_text
    if rival_hp <= 0.0:
        hud_message.text = "VEGA GANA — combate de prueba finalizado"
    elif player_hp <= 0.0:
        hud_message.text = "BRUTUS GANA — combate de prueba finalizado"

func _say(text: String) -> void:
    message_text = text
    message_time = 2.8

func _label(parent: Node, at: Vector2, text: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.position = at
    label.text = text
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    parent.add_child(label)
    return label

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.82
    return material

func _box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = _material(color)
    instance.position = at
    parent.add_child(instance)
    return instance

func _sphere(parent: Node3D, at: Vector3, radius: float, color: Color) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = _material(color)
    instance.position = at
    parent.add_child(instance)
    return instance

func _capsule(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = _material(color)
    instance.position = at
    parent.add_child(instance)
    return instance

func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = _material(color)
    instance.position = at
    parent.add_child(instance)
    return instance

func _rope(start: Vector3, finish: Vector3) -> void:
    var middle := (start + finish) * 0.5
    var direction := finish - start
    var rope := _cylinder(self, middle, 0.045, direction.length(), Color(0.78, 0.78, 0.76))
    rope.look_at(finish, Vector3.UP)
    rope.rotate_object_local(Vector3.RIGHT, PI * 0.5)
