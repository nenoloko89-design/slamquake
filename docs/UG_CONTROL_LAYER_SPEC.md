# UG — Scene Control Layer Specification

Status: partially implemented. Runtime status and outstanding validation are recorded below; this document is not a completion claim.

## Purpose

Define how the player can transfer direct control between eligible characters already present in a live match scene, without resetting their state or stopping the simulation.

## Eligibility

The scene exposes an explicit list of control candidates. A candidate is eligible only when all of the following are true:

- The character has a live instance in the current match scene.
- The character belongs to the player's side/corner, or has the special referee role.
- The character is not an opponent or a member of the opposing corner.
- The character's role permits the requested actions in the current context.

Being on the promotion roster is not sufficient to become selectable. Off-screen roster members are never candidates.

Initial supported roles:
- Player-side active wrestler.
- Player-side tag partner / corner wrestler physically present.
- Player-side manager or cornerman physically present.
- Match referee, as a separate role exception.

## Control ownership

Introduce a scene-level ControlCoordinator that owns the current player-controlled actor and the eligible candidate registry.

The coordinator must not own combat decisions. It only routes player intent to the selected actor and updates control ownership.

Each actor retains its own controller object and simulation state. On selection:
1. Validate candidate identity, scene presence, side and role.
2. Ask the outgoing actor to release transient player inputs.
3. Replace only the outgoing actor's input source with its autonomous controller, preserving its current state, target, position, health, stamina, animation and ongoing action where safe.
4. Attach the player input source to the incoming actor.
5. Emit a control-transfer event containing old actor, new actor, timestamp and reason.

No actor is despawned, recreated, teleported, healed, reset or removed from the simulation by switching.

## Controller contract

Keep the existing WrestlerController intent interface for wrestlers. Add a common scene-actor control adapter rather than forcing the referee to inherit from Wrestler or duplicating the wrestler combat state machine.

The referee remains a Referee Node3D with its own officiating state machine. Player input may request role-appropriate referee actions, but the referee's autonomous officiating continues when the player is not controlling it.

Referee control must not directly decide match outcomes. It may issue permitted officiating intents (move position, begin/stop/continue a count where rules allow, warn, inspect, signal, or respond to a protest). The match rules validate these intents and record the actual outcome. The player cannot use the referee controller to directly award a win or erase a valid result.

## Role permissions

Permissions are contextual and data-driven:
- Wrestler: movement, legal combat actions, rule-dependent interference.
- Corner member / manager: movement at ringside, distraction, verbal provocation, assistance or interference only where the rules and scene allow.
- Referee: movement, count/inspection/communication/disciplinary intents; no wrestler attacks as a default action set.

Attempted actions and successful outcomes are distinct events.

## AI handoff

The outgoing actor resumes autonomous behaviour on the next simulation update. It should receive a short handoff context (current opponent/target, current threat, role and match phase) but retain its own personality/AI state.

The AI must not be reinitialized on every switch. If an actor is in a locked animation or paired grapple, switching must not cancel the move or break paired-state invariants. Input ownership changes immediately; the ongoing simulation action completes under normal engine rules.

## Event and consequence record

Every switch and intervention should create a structured event with:
- match/event ID and simulation time;
- actor and previous/new controller identity;
- actor role and side;
- action attempted and target;
- whether the action was legal under current rules;
- whether it was detected, by whom, and confidence/evidence;
- outcome and any referee response.

The manager/Nemesis layer consumes these facts later to update memories, trust, loyalty, grudges, reputation, disciplinary records and post-match reactions. It must not infer that an unseen action was witnessed.

## Acceptance tests

1. Switch player wrestler -> eligible own corner member -> referee -> wrestler without pausing or restarting the match.
2. Outgoing actor continues under AI with unchanged health, stamina, position, match state and current paired action.
3. Repeated switching does not create duplicate controllers, duplicate input, stale input or leaked nodes.
4. Opponent and opposing-corner characters never appear in the candidate list and cannot be selected by forged IDs.
5. Off-screen roster members never become candidates.
6. Referee remains autonomous when not selected and resumes autonomy after handoff.
7. Referee player intents are checked by match rules; they cannot directly set winner or bypass count rules.
8. Manager/corner actions are role- and rules-gated.
9. Attempts, witnesses, evidence and outcomes are recorded separately.
10. CPU-vs-CPU matches and existing human-vs-CPU matches behave identically when no switch is requested.

## Implementation order

1. Add candidate identity/side/role metadata to scene entrants and referee.
2. Implement coordinator and controller handoff for wrestler-to-wrestler switching only.
3. Add lifecycle and regression tests; run existing full suite and soak test.
4. Validate referee positioning adapter and add constrained officiating intents only after the positioning role is stable.
5. Add corner/manager role adapters and intervention intents.
6. Connect event records to UG's shared simulation contract.

Do not implement social consequences inside the 3D presentation layer. The combat scene records observable facts; the shared simulation decides persistent consequences.


## Implementation status (2026-12-09)

The first runtime increment is implemented in `game/match/match.gd` and `game/core/input_router.gd`:

- In 2v2 tag matches, a player can transfer control between their own live wrestlers.
- The outgoing wrestler receives autonomous CPU control; the incoming wrestler receives the player's input.
- Existing CPU controller instances are retained and restored on handoff back.
- Opponents are filtered by team; finished or out-of-scene wrestlers are rejected.
- The dedicated switch input is R3 on a gamepad; keyboard P1 uses P and keyboard P2 uses keypad 7.
- Each successful handoff appends a session-local `control_transfer` event and emits `control_event_recorded(record)`. It includes simulation time, input slot, team, actor/roster identities and controller ownership before/after.

Important limitations:
- The event list is currently in-memory and match-local. It is not yet persisted or forwarded to the manager/Nemesis system.
- Managers/cornermen are not yet selectable.
- The referee can now be temporarily selected as a distinct role. The player can steer only its position inside the ring; the referee's pin counts, count-outs, DQ and match result remain controlled by the autonomous rules state machine.
- Referee selection uses Back/Select on a gamepad, semicolon for keyboard player 1 and keypad 9 for player 2. R3 remains the wrestler-to-wrestler switch in tag matches. Selecting the referee hands the active wrestler to CPU; selecting back returns direct control to that wrestler.
- Referee control is rejected outside the FOLLOW state and is automatically relinquished when a pin or count-out begins or the match ends.
- Entering/leaving referee control emits session-local control events. These are not yet persisted or forwarded to the manager/Nemesis layer.
- The handoff has automated unit coverage, but still needs a visual/manual test and Steam Deck input/performance validation.

Do not mark the whole scene control layer complete until all acceptance tests above are implemented and audited.


## Ringside manager actor increment (2026-12-09)

- A separate `RingsideActor` Node3D now represents a non-combat manager. It uses the generated character rig but has no Wrestler health, move set, pin state, opponent list or authority over match outcomes.
- One manager is spawned physically at ringside for each team, with team-coloured staff attire.
- Keyboard player 1 selects the manager with M; keyboard player 2 uses keypad 8; gamepad uses Guide. Back/Select remains referee control; R3 remains the tag partner switch.
- While controlling the manager, the active wrestler continues under CPU control. Movement is constrained to the ringside floor and cannot enter the ring or pass beyond the configured perimeter. Selecting the manager control again or returning to the wrestler restores player control.
- The manager role handoff is recorded in the same session-local factual event stream.
- Managers on the opposing side are not returned as selectable candidates.
- The manager actor currently has a generic identity/look; manager/cornerman are not yet separate character rosters. Rally and referee distraction are implemented below, but corner advice, physical interference, attacks and protests are not.
- Automated tests cover own-side selection, movement, return to wrestler, opposing-side exclusion and movement bounds. Visual/manual and Steam Deck validation remain outstanding.


## Manager rally action

- While controlling the own-side manager, pressing the taunt button triggers a corner rally if the manager is within 9 world units of the player's active fighter.
- A successful rally grants +10 momentum, plays the staff taunt animation and has an 18-second cooldown. It cannot change health, damage, count state, disqualification or match outcome directly.
- Each rally is recorded as a `manager_rally` factual event with time, team, fighter and momentum amount.
- Tests verify the momentum grant, cooldown, event record and distance rejection.


## Manager distraction action

- While controlling the manager, pressing Punch requests a ringside distraction of the referee.
- The referee only accepts it while in its normal FOLLOW state, not while approaching/counting a pin, watching a count-out or signaling a finish. It also rejects requests while player-controlled, already distracted, or more than 5.5 world units from the manager.
- An accepted distraction makes the referee turn toward the manager briefly (1.35 seconds) while remaining in FOLLOW; it never pauses or alters a count, DQ check or match result.
- Under Normal rules, each accepted distraction adds a referee warning level. Under No-DQ rules, it can still draw attention but does not add a rules warning. The event records whether a warning was applied and the resulting warning level. A 24-second manager cooldown prevents spam.
- Automated tests cover accepted distraction/warning/cooldown, range rejection, No-DQ behavior, escalation to final warning and rejection during a pin count. The current CI run must pass before this increment is considered validated.

- Warning escalation: the first accepted distraction under Normal rules is an official warning; the second is a final warning. This is recorded and shown in the HUD. It does not automatically award a DQ: any further enforcement must be a separate rules/official decision.


## Per-corner action cooldown audit (2026-12-10)

- The rally and distraction cooldowns are now stored by manager team rather than as one match-global timer. An action by one corner no longer blocks the opposing corner from using its own manager action.
- The cooldown timers are advanced independently during active match simulation. The referee still has its own short shared distraction-reaction lock, which is separate from the manager cooldown and prevents overlapping referee reactions.
- Regression tests cover both corners using rally independently and both corners using distraction independently after the referee has completed the first reaction.
- This increment is committed but remains unvalidated until the full Godot unit suite and CPU-vs-CPU soak complete.
