# Underground Gladiators — 3D Foundation and Adaptation Plan

Status: technical assessment and integration plan. This document does **not** claim that the UG systems below are implemented.

## Purpose

Use this repository as the starting point for UG's playable 3D combat layer, not as a replacement for UG's manager or simulation universe. SLAMQUAKE is a useful, already playable wrestling foundation; UG must become a broader promotion-management and emergent-character game whose matches are one expression of a shared simulation.

The adaptation must preserve the original repository's MIT notices and third-party credits. No paid assets, kits, plugins, or tools are part of this plan.

## What is already reusable

The current project provides a substantial Godot 4.7 / GDScript foundation:

- A 3D ring, arena, ropes, corners, apron, ringside space, crowd, entrance ramp and broadcast camera.
- Procedurally generated wrestler meshes, a shared humanoid rig, modular appearance/attire and pose-based animation pipeline in Blender.
- A wrestler state machine with movement, strikes, tie-ups, paired grapples, reversals, knockdowns, recovery, rope rebounds, corner/top-rope actions, pins and weapon interactions.
- Player and CPU controllers, multiple combat styles, stamina/health/momentum, referee logic and match rules.
- 1v1 and 2v2 match structures, tag partner behaviour, entrances, replay and a basic career loop.
- Data-driven move categories and individual wrestler movesets, plus a create-a-wrestler workflow.

These are valuable foundations to extend rather than rebuild from zero. The current roster and presentation are fictional and can be retained as temporary development content while UG's own identity is developed.

## Important gaps against UG

The existing game is an arcade wrestling game, not yet UG's simulation:

1. **Character agency and social simulation:** career rivalries and promo scenes are lightweight/template-driven. UG requires persistent memory, relationships, grievances, loyalty, fear, respect, reputation, independent motives and unscripted reactions.
2. **Promotion layer:** there is no complete multi-promotion ecosystem with temporary roster contracts, appearance permissions, event-only agreements, negotiation, budgets and cross-promotion relationships.
3. **Universal player agency:** the player cannot yet switch freely to any available person during a match, control the referee, act as a manager or introduce another roster member as an interference character.
4. **Referee agency and accountability:** the referee currently acts as an autonomous match official. UG needs referee personality/competence/reputation, bias or corruption, complaints, replacement requests and consequences. A protest must be a request with an uncertain outcome, not an automatic rule override.
5. **Combat clarity and tempo:** some controls remain context-sensitive (RB blocks, parries and reverses). This UG branch adds a separate pin action (L3 on gamepad; O / keypad 6 on keyboard) so a cover is no longer hidden behind the defensive control. UG should continue to expose clear contextual prompts and teach timing. The current arcade pacing must be play-tested and, if necessary, slowed so exchanges are readable and decisions matter.
6. **Discipline identity:** the existing move system is a useful starting point, but UG needs distinct rules, equipment, move availability and presentation for different combat disciplines. More move names alone are not sufficient; each move needs valid contexts, animation, hit timing, damage, counter windows and readable feedback.
7. **Stats versus personality:** combat attributes should describe physical/technical capability; personality and social traits must remain separate. UG should not compress loyalty, courage, arrogance, impulsivity or ambition into combat stats.

## Target architecture

Keep the responsibilities explicit and connected:

- **UG Simulation Core:** authoritative state for people, promotions, contracts, relationships, memories, injuries, reputation, events, finances and consequences.
- **Combat Engine:** resolves match rules, physical actions, hit/counter outcomes, stamina, damage, referee decisions and match results.
- **Agency / Control Layer:** maps the player to a participant, referee, manager or other available character. When the player switches character, the previous character continues under their own AI.
- **Godot 3D Presentation:** renders the actions and state produced by the simulation/combat layers. It must not secretly decide winners or social outcomes independently of the shared state.

The same match facts must be consumed by the manager, combat engine, memory/relationship systems and post-match reactions. Avoid parallel, disconnected versions of the truth.

## First playable UG milestone

Do not begin with a broad feature dump. Establish one complete, repeatable 1v1 match:

- Two visually distinct fictional fighters and one referee in the ring.
- Legible movement, spacing, facing and camera.
- Basic strikes, grapple/tie-up, a small but meaningful set of directional moves, block, timed parry/reversal and recovery.
- Stamina, damage and clear hit feedback.
- CPU opponent with style-aware decisions and readable reaction windows.
- Referee count, legal pin, kick-out and a match result.
- A post-match result record that can be consumed by UG's wider simulation.

Acceptance checks: a human can understand why an attack connected or failed; both sides can win; defence and recovery are viable; match results are deterministic from the actual actions/state rather than preselected; no test-only shortcut decides the winner.

## Subsequent milestones

1. **Combat readability and pacing:** contextual control prompts, short tutorial, consistent hit feedback, tune recovery/stun/attack windows using repeatable tests.
2. **Richer move data:** expand moves by discipline and wrestler style, with explicit animation, hit frame, range, damage, counter window and outcome data.
3. **Universal character switching:** switch to any eligible character present; the abandoned character remains active under AI.
4. **Referee and outside agency:** referee control, manager actions, distractions, legal/illegal interference, protests and replacement requests, with persistent consequences.
5. **Distinct disciplines:** discipline-specific rules, equipment, movesets and event formats.
6. **Simulation integration:** injuries, contracts, permissions, memory, relationships, reputation and unscripted post-match reactions use the same event records as the combat engine.

## Design constraints

- The player runs a promotion; they do not write the lives or predetermine the winners of its fighters.
- A simulated match is resolved by the simulation/AI. A playable match is resolved by the actual player and AI actions. Neither mode should accept a preselected winner as its normal input.
- Switching character never freezes or removes the character left behind; their AI continues.
- Event-only participation agreements remain distinct from roster contracts.
- La Perrera is an inter-promotional event/competition, not a promotion or a permanent roster.
- Modern gladiator promotion is a specialised promotion within UG, with its own rules, equipment, disciplines and events—not a separate game bolted on.
- Preserve upstream attribution and licensing. Keep all adaptation work on UG branches; do not overwrite the upstream creator's repository.


## Work recorded on branch `ug/3d-foundation-audit`

### First combat-readability change

- Added a dedicated `pin` intent to the shared wrestler-controller contract.
- Mapped it to L3 on gamepads, O for keyboard player 1, and keypad 6 for keyboard player 2.
- Kept block as a defensive hold / timed parry / reversal input.
- Routed CPU cover decisions through the new pin intent as well.
- Updated the in-match help and move-list help text.
- Added GUT tests for a scripted cover, the actual player input action, and the guarantee that holding block does not start a cover.

**Validation status:** tests have been authored but are not yet confirmed passing. The original `main` branch has an Actions run in progress, but that run does not include this UG branch. A pull-request synchronization has now been requested so the same workflow can validate this branch. Do not treat this change as engine-verified until the GUT suite and a real match have run.


## Verification discipline

A source-code audit is not a playable test. For each milestone, report separately:
- files changed and commit;
- automated tests and their exact results;
- Godot headless/import/export results;
- actual in-engine play-test status and platform;
- known limitations and unverified behaviour.

Until Godot has completed the project tests and the game has been run, do not claim the adapted build is playable or visually validated.
