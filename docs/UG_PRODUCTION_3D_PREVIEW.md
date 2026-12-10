# UG production 3D integration preview

This is deliberately **not** a new character renderer or a primitive-mesh mock-up.
It starts the existing production match scene with two CPU-controlled roster fighters.

## Reused directly from the open-source game project

- `game/match/match.tscn` and `match.gd`: real match setup, arena, ring, broadcast camera, referee, HUD and rules.
- `game/wrestler/wrestler.gd`: real fighter state machine, physics, hit/grapple/pin logic and animation triggers.
- `game/wrestler/wrestler_model.gd`: real rigged GLB, Skeleton3D, AnimationPlayer, materials and look application.
- `game/wrestler/wrestler_look.gd` and roster entries: body proportions, face blend shapes, hair, masks, skin, gear and colours.
- `game/wrestler/cpu_controller.gd`: existing CPU opponent behaviour.
- `game/assets/generated/wrestler.glb` and `wrestler.json`: source character asset and animation manifest (GLB is stored via Git LFS).

## Run

From the repository root:

```sh
godot --path game res://dev/ug_combat_preview.tscn
```

The preview selects Thunder Mack vs Bruno Kessler and runs a normal CPU-vs-CPU match.
No crowd work is added here; audience dressing is intentionally deferred.

## Validation boundary

The scene is wired to production systems, but that does not by itself prove the visual quality.
CI import/headless startup and automated match tests must pass first; then inspect a rendered capture
for animation transitions, hit contact, grapple pairing, knockdowns, get-ups and pin sequences.
A Steam Deck/manual visual pass remains separate and must not be reported as completed by CI.
