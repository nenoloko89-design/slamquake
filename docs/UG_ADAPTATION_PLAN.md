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
3. **Player agency during a match:** the player cannot yet switch between eligible members of their own corner and the referee, act as a manager or introduce another roster member as an interference character. The opposing corner is not player-controllable.
4. **Referee agency and accountability:** the referee currently acts as an autonomous match official. UG needs referee personality/competence/reputation, bias or corruption, complaints, replacement requests and consequences. A protest must be a request with an uncertain outcome, not an automatic rule override.
5. **Combat clarity and tempo:** some controls remain context-sensitive (RB blocks, parries and reverses). This UG branch adds a separate pin action (L3 on gamepad; O / keypad 6 on keyboard) so a cover is no longer hidden behind the defensive control. UG should continue to expose clear contextual prompts and teach timing. The current arcade pacing must be play-tested and, if necessary, slowed so exchanges are readable and decisions matter.
6. **Discipline identity:** the existing move system is a useful starting point, but UG needs distinct rules, equipment, move availability and presentation for different combat disciplines. More move names alone are not sufficient; each move needs valid contexts, animation, hit timing, damage, counter windows and readable feedback.
7. **Stats versus personality:** combat attributes should describe physical/technical capability; personality and social traits must remain separate. UG should not compress loyalty, courage, arrogance, impulsivity or ambition into combat stats.

## Target architecture

Keep the responsibilities explicit and connected:

- **UG Simulation Core:** authoritative state for people, promotions, contracts, relationships, memories, injuries, reputation, events, finances and consequences.
- **Combat Engine:** resolves match rules, physical actions, hit/counter outcomes, stamina, damage, referee decisions and match results.
- **Agency / Control Layer:** maps the player to an eligible character in the current scene. When the player switches character, the previous character continues under their own AI.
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
3. **Corner-side character switching:** switch between the player's own eligible corner characters and the referee; the abandoned character remains active under AI. Never offer opposing wrestlers as selectable characters.
4. **Interference and referee agency:** use a controllable manager or corner member to distract, provoke, help or interfere; referee actions and complaints/replacement requests have their own rules and consequences.
5. **Distinct disciplines:** discipline-specific rules, equipment, movesets and event formats.
6. **Simulation integration:** injuries, contracts, permissions, memory, relationships, reputation and unscripted post-match reactions use the same event records as the combat engine.

## Corner-side switching and emergent consequences — UG design decision

The intended reference is the character-switching freedom of MDickie games, with a strict eligibility boundary:

- The player may control their own active wrestler.
- The player may switch to eligible characters physically present in their own corner/side of the scene: a tag partner, manager, cornerman, or another member explicitly present in the event.
- The referee is a separate neutral-role exception and may also be controlled.
- The player may **not** switch to or directly control anyone from the opposing corner. Opposing wrestlers and their entourage remain AI-controlled.
- A character must actually be present in the loaded match scene. Belonging to the player's promotion alone does not teleport them into the event.
- Switching transfers direct input to the selected character without pausing, resetting, despawning or otherwise removing the previous character. The previous character resumes autonomous AI behaviour with their current state, position, intentions and memory intact.
- Control permissions depend on role and scene context. A manager can distract or provoke; a wrestler can enter or interfere where the rules allow; the referee can officiate. The system should not grant every role the same action set.
- The player can attempt distractions, cheating, assistance, intimidation or other interventions, but cannot dictate whether they succeed or how others respond.
- Match facts must record who acted, what they attempted, who was affected, whether it was visible/recognized, and the outcome. Do not equate an attempted distraction with a successful distraction, or an unseen foul with a known foul.
- Reactions are generated from evidence available to each character, personality, relationships, loyalties, grudges, prior memories, match stakes and promotion interests. A rival may protest; a teammate may resent being used; a manager may approve or refuse; a referee may warn, miss or punish misconduct.
- Consequences can include arguments, complaints, demands for a rematch, fines, warnings, loss of trust, retaliation, loyalty changes, rivalries, suspensions or promotion-level disputes. They must be persistent and context-dependent, not a guaranteed scripted chain after every interference.
- The same event record must feed Nemesis/social memory, match reports, promotion decisions and future character behaviour. No disconnected “interference story” that contradicts the actual match.

This is a design specification, not a claim that switching, interference, referee control or social consequences are implemented in the current code.

## Gladiator-promotion rules — Coliseo NeoRomano

The Coliseo NeoRomano's gladiator bouts do **not** use a referee. This is a hard discipline/promotion rule, not a cosmetic change:

- Do not spawn or assign the wrestling referee in Coliseo NeoRomano matches.
- Do not use referee-dependent pin counts, count-outs, rope breaks, warnings or disqualifications as the default gladiator match resolution.
- Gladiator match formats define their own end conditions (for example submission/mercy, incapacitation, surrender, boundary or an explicitly lethal stipulation).
- If a defeated gladiator asks for mercy in a lethal bout, the decision belongs to the authority named by that event's rules (for example the lanista, event organiser, sponsor/guest with delegated authority, or the victor). It is not a referee decision.
- The person with authority may grant or deny mercy; the outcome becomes a persistent match fact and can trigger social, political, financial and reputational consequences.
- Referee control, referee misconduct and referee replacement/protest mechanics apply only to disciplines/events that actually appoint a referee. They must never be imposed on gladiator bouts.

This does not remove the referee from conventional wrestling matches. SLAMQUAKE's existing referee remains useful for those rulesets; the UG match setup must select officials and finish logic by discipline/ruleset rather than assume every match has a referee.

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
