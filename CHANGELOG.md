## 0.13.3 — NextBot player-model locomotion blend fix

- Fix a likely cause of sliding on the experimental Combine player model: explicitly set nine-way move_x/move_y pose parameters before obtaining sequence ground speed; use measured horizontal velocity and a bounded playback rate with a 120-unit/s fallback for zero ground speed. Advance exactly once per BodyUpdate. Resolve jump sequences when airborne, with a cached ground-sequence fallback. Keep the rebel animation path and agent navigation/decision code unchanged. Add animation cycle, playback rate, speed, ground speed, grounded state, blend inputs and update count to inspect and telemetry. Real rendered playback still requires in-game verification.

## 0.13.2 — NextBot inspector output hotfix

- Split inspector JSON into console TextMsg payloads of at most 200 bytes, preserving UTF-8 code point boundaries and reporting encoding failure. No changes to locomotion, cognition, animation or legacy NPCs. Actual client console output requires GMod verification.

## 0.13.1 — NextBot Combine animation hotfix

- Use the stock Combine player model for experimental agents; keep the rebel NPC model and base animation handling. Select valid player locomotion sequences with activity/name fallbacks; reject reference/ragdoll and invalid IDs. Apply after model initialization through BodyUpdate, cache valid selections, synchronize animation with movement, and include model/sequence in inspect and telemetry. This is a visual hotfix only; no change to legacy NPCs or agent decisions. Actual model playback must be verified in GMod.

## 0.13.0 — Experimental NextBot locomotion and cognition

- Preserve the standard NPC implementation, existing sandbox and RTS. Add an independent, admin-spawnable `xr_ai_agent` NextBot entity and separate registry, with Combine/rebel visual models (not faction membership). Limit 16 experimental agents per server; server-authoritative actions; any administrator may select one. The entity does not yet implement weapon use, tactical combat, squad membership, flag capture or RTS integration. Avoid mixing this prototype with existing automated scenarios.
- Reuse the portable `agent_core.lua` state and experience functions. Separate bounded area-visit memory, curiosity-based local goal selection, independently executed navmesh paths, observation and outcome phases, bounded retry delay, failed-route memory, neutral cancellations, adaptive exploration interval. Manual MOVE/HOLD/AUTO commands use server-validated targets. No automatic navmesh generation or teleportation. Missing navmesh is a visible state. Perception is limited to directly visible nearby navigation-area samples; this is not full object or enemy perception.
- Existing compact observer HUD and telemetry include experimental entities, using distinct `nextagent` and `nextagent_snapshot` records. Experimental counts separate from legacy decision totals. New `xr_ai_test nextagent` suite with 15 pure checks. 77 Lua files compile under Lua 5.4; mocked registered suite 174 PASS / 0 FAIL / 7 SKIP; mocked NextBot adapter lifecycle, movement, observation, learning, pause, cancellation, failure, missing-nav and cleanup pass. No actual GMod or multiplayer test.

## 0.12.0 — Sandbox control-point prototype

- Add an optional server-owned game mode with up to 32 non-overlapping logical bases and control flags. An admin observer places markers on suitable world floor, edits while stopped, starts/stops and resets the match. Bases are markers only. Flags switch owner after five uncontested one-second NPC occupancy samples, with progress reset on absence/contest; owned flags earn one point per update. No carried flag, physical entity, generator, resources, win condition or persistence yet.
- Idle uncommanded squads may receive the first unowned public game flag by ID as a game objective, using the existing REGROUP movement adapter. No combat decision changes; contact, remembered contact, medical priorities, player orders and existing collective tasks retain priority. Public flags are scenario information, not hidden enemy knowledge. Objective identity and capture events appear in telemetry. Compact HUD displays the game objective reason.
- Add Q > Utilities > XR Advanced AI > Игровая песочница; admin-observer HUD markers and score; server-side permissions, rate limits and cleanup. Automatic scenario, stress and combat tests suppress sandbox goals/scoring during their runs. Add xr_ai_test sandbox and ten pure rule checks. Local Lua 5.4 syntax and mocked checks only; GMod runtime/network validation pending.

## 0.11.3 — Game movement layouts and exploration feedback

- Add optional stable destination layouts for explicit observer/RTS free MOVE orders outside existing scenario runs: 0 legacy ring, 1 line, 2 rectangular grid (default). Server setting xr_ai_move_layout, Q settings slider. Assign distinct game destination slots to sorted member IDs, keep orientation fixed for the same order and roster, and revalidate geometry using the existing navigation adapter. POI radius, secure/regroup, and native combat behavior are unchanged. This is destination layout, not synchronized formation travel or a combat planner. Source can interrupt travel or adjust obstructed destinations.
- Avoid overlapping ongoing quiet exploration destinations within the same squad, without adding knowledge to NPC memory. Record actual completed/failed exploration tasks in individual agent experience; mere arrival and cancellations do not change exploration experience. Two or more results affect the next exploration cooldown (4–12 seconds); existing SEARCH/INVESTIGATE score adjustment unchanged. Experience stays session-local. Detailed inspector includes EXPLORE experience; compact HUD shows game movement layout and recent completed exploration.
- Add 18 registered checks; 156 ordinary plus 10 existing game scenario checks. Lua 5.4 syntax validation: 67 files; mocked suite 149 PASS, 0 FAIL, 7 SKIP; previous navigation, reservation and exploration adapter checks and new mocked layout/learning adapter checks pass. No real GMod or multiplayer runtime verification. No change to combat decisions, weapons, damage, HP, or accuracy.

## 0.11.2 — Autonomous environment exploration and balanced game roles

- Add an optional multi-stage quiet-world exploration task (xr_ai_exploration 1): select a fresh directly observed walkable sample, travel through Source navigation, remain near the target and obtain a new valid local observation before marking the task complete. No omniscient map access. The scout specialization lowers the curiosity threshold; other NPCs may explore according to individual curiosity. Commands, medical tasks, fatigue, known threats and existing events retain priority; interruptions are neutral. Bounded visited/failed cell memory avoids repeated attempts for a limited time. Exploration is disabled during existing automated scenario, stress and combat benchmark runs to preserve their baselines.
- Include actual exploration phase, counts and outcomes in telemetry and detailed inspector. Two-line HUD no longer repeats Source twice and shows travel, observation or review. No claims of a general-purpose planner or combat learning. Existing learning remains unchanged; exploration adapts only by visited/failed cell memory and cooldown.
- Builder adds balanced random specialization, default for new rows, with server-side resolution. Honor explicit assignments, existing templates, class-default and independent random slots; prefer least represented roles in balanced slots and ensure a medic for rosters of at least four when a balanced slot is available and no medic was selected. No automatic weapon/stat or leadership changes.
- Add 20 standard tests (15 exploration, 5 balanced composition). 138 ordinary + 10 scenario checks registered. Lua 5.4 syntax validation: 65 files. Mocked suite 131 PASS, 0 FAIL, 7 SKIP; ten previous navigation/reservation and six exploration adapter assertions pass. Actual Garry's Mod, networked UI and multiplayer not tested here.

## 0.11.1 — Random game specializations and test-site discovery

- Assign weighted random specializations once on ordinary NPC registration by default (xr_ai_random_specialization 1). Existing NPCs are not continuously rerolled. Native rebel medics remain medics when randomized; explicit manual assignments and the class-default option remain available. New constructor entries use random specialization by default; existing templates retain their saved choices. Command roles are unchanged and still use existing leadership selection. No automatic weapon, health, damage or accuracy changes. Existing game specializations are not all distinct executable skill sets yet.
- Keep scenario, stress and comparative test NPCs on class-default specializations for reproducibility. Add an admin-only random selection button and console option. Include random-specialization setting and assignment source in telemetry.
- Scenario startup now searches around the aimed world surface and a downward world trace from the observer, with at most 66 candidate sites. Validate floor, NPC clearance, distance from player and a clear baseline movement corridor. Report rejection categories on failure and record accepted site and attempt count in successful scenario reports. Props and map geometry are not deleted by the search. Existing scenario prerequisites (one admin observer, no existing NPCs, enabled modules) still apply. This is not a full map navigation or nodegraph validator.
- Add 9 regression checks (5 random specialization, 4 bounded site search). 118 standard checks + 10 scenario checks registered. Lua 5.4 syntax checked: 62 files. Mocked suite 111 PASS, 0 FAIL, 7 SKIP; ten previous mock navigation/reservation assertions pass. Actual Garry's Mod, complex-map search and multiplayer not tested in this environment.

## 0.11.0 — Integrated agent prototype

- Add a portable Lua agent core (agent_core.lua returns a module without engine dependencies) and Source adapter. Each NPC keeps an independent goal, plan revision, execution phase, recent outcome history (12 entries), and bounded experience from autonomous exploration/search navigation outcomes. Existing Utility AI still selects actions; experience adjusts eligible nonzero SEARCH/INVESTIGATE scores by at most 8 points, scaled by class learning, after at least two outcomes. No experience adjustment for explicit squad tasks, active contact or ally reports. Cancellations and retargeting do not reward or penalize learning. No persistence or general-purpose HTN planner yet.
- Compact two-line observer HUD derives labels from actual decision reason and plan phase. Admin observer only, server-side distance/visibility filter, nearest 12 labels, client overlap suppression, configurable font size and on/off. Existing detailed inspector and telemetry include agent state. Client/server must use matching versions. No new aim or damage behavior.
- Add independent agent and learning settings. Report exact missing scenario prerequisites. Combat benchmark skips obstructed test layouts and ends no-activity trials early (15 seconds with unchanged health and no recorded activity). Automatic combined comparison remains pending.
- Add 23 agent tests (22 pure, one live invariant). Preserve existing 86 standard and 10 scenario checks. Local Lua 5.4 syntax validation: 61 files. Mocked suite 102 PASS, 0 FAIL, 7 SKIP; previous ten mock integration assertions passed. Actual Garry's Mod, HUD, learning behavior, benchmark and multiplayer unverified.

## 0.10.2

- Administrator observers default to director mode; E and standard physics/tool weapons are allowed. Passive spectator mode remains available. Server toggle xr_ai_observer_director, existing Sandbox permissions and direct damage guard retained. RTS overlay must be closed for normal tool input.
- Record contact response reason (NO_REPORT, PERSONAL_CONTACT, ENGINE_ENEMY, MEDICAL_PRIORITY, MANUAL_ORDER, SELECTED, OTHER_ACTION) and use actual observation time for contact reports. No changes to the reaction scoring policy.
- Applied-damage telemetry includes target NPC/faction, disposition and active weapon at event time. No exact projectile matching.
- Add opt-in combat benchmark on empty maps with one observer administrator: 1v1 and 5v5 mirrored start sides, identical SMG1 weapons, native health, 60-second stage deadline, cleanup and JSON reports. Current control setting recorded; run separately with control off for native execution comparison. No automatic server setting changes.
- 56 Lua files syntax checked; 80 PASS, 0 FAIL, 6 SKIP in mocked standard suite; 10 additional previous navigation/reservation checks passed. New observer input and benchmark runtime unverified.

## 0.10.1

- Add squad contact reports from personal visual observations, bounded to current squad, 700 units and 5 simulation seconds. No shared enemy targets or personal memory injection. Fresh reports can bias existing investigation movement; preserve native enemy handling, medical priority and explicit movement/secure tasks. Toggle xr_ai_contact_reports.
- Record report source and age in snapshots; add bullet emission and post-damage event diagnostics while recording telemetry. No health, accuracy or damage changes.
- Seven contact report helper tests; 81 standard checks total. Lua 5.4 syntax: 55 files; 75 PASS, 6 SKIP; previous ten mock integration assertions pass.
- Automated comparative combat benchmark deferred; actual runtime behavior and hook coverage require testing.

## 0.10.0

- Add diagnostic tactical assessment with six states: QUIET, TASK, ALERT, ENGAGED, STRAINED and RECOVERY. Use existing perception, motivation, nearby ally reports and current squad assignment; no new sensing or combat control. Record normalized heuristic pressure/readiness and reason, with short contact-loss hold. Toggle via server-authoritative xr_ai_tactical setting.
- Include tactical assessment in NPC inspector and telemetry snapshots and decision-change detection. Add tactical test suite (15 pure checks and one live invariant); 74 ordinary tests total. Existing 10 scenario checks preserved.
- Distinguish active test, unsuitable runtime conditions and nonempty map in stress startup; avoid duplicate scenario/stress messages.
- 53 Lua files compile under Lua 5.4. Mocked test runner: 68 PASS, 0 FAIL, 6 SKIP; previous 10 extra navigation/reservation assertions pass. In-game tactical transitions, gameplay and multiplayer require validation.

## 0.9.4

- Add opt-in idle load benchmark for 10/25/50/100 NPCs, fixed groups of up to five, staged creation, warmup and 15-second measurement per stage. Record measured decision durations, actual Think gaps, scan counts, memory limits, per-NPC update coverage and cleanup. Insufficient floor space skips a stage. Stop command available.
- Add natural-memory selection scenario using real local observations, with SKIP if the required geometry/observation is unavailable; preserve seeded geometry tests. Full scenario mode includes ordinary test results in one JSON report. Verify actual entity removal after a delay.
- Prevent concurrent stress/scenario runs. Reject close ray hits before backing up behind the NPC. Add reservation setting to telemetry.
- 51 Lua files syntax checked; previous 53 mock-compatible tests pass, 5 live checks skip; 10 extra existing mock assertions pass. New asynchronous scenarios and stress benchmark require in-game validation.

## 0.9.3

- Add task-scoped squad destination reservations (64-unit horizontal separation, 48-unit vertical threshold). Validate requested, remembered and fallback destinations against current peer reservations. Toggle: xr_ai_position_reservation.
- Add diagnostic collective spatial summary of fresh locally observed cells; does not inject knowledge into individual NPCs. Existing perception and native combat preserved.
- Add nine reservation checks (58 registered checks total) and opt-in asynchronous scenario runner, restricted to one administrator in observer mode on an empty test map. Scenarios cover registration, command succession, reservation, actual geometry with seeded memory, revalidation, observer movement and cleanup. Unreached cases are SKIP. Stop command available.
- 50 Lua files syntax checked; 53 non-live checks pass in mocked Lua, 5 live checks skip. Actual Garry's Mod scenarios and multiplayer remain unverified.

## 0.9.2

- Use up to four fresh, walkable remembered samples near invalid movement destinations, ranked by quality and distance. Keep a valid original destination unchanged; validate remembered samples again with ground and hull traces, then retain the previous fallback search. Source still plans routes.
- Add xr_ai_spatial_selection toggle, movement selection diagnostics and session settings.
- Common non-destructive test registry and admin test center: all, quick, environment, navigation, regression. Preserve xr_ai_test_environment alias. JSON reports include duration, suite, status and totals.
- 49 registered checks (44 non-live and 5 live); 44 passed in mocked Lua, 5 skipped without NPCs. Five additional mocked destination-validation checks passed. Actual game, load and multi-client tests pending.

## 0.9.1

- Classify observed ground samples as open sample, boundary, incline, steep or blocked; these are local sample labels, not whole-area or path classifications.
- Freshness and source confidence adjust geometric position quality; shared observations receive a 0.75 confidence multiplier. Existing standability score remains unchanged.
- Aggregate classification and quality in telemetry; count rejected probes separately (invalid ray, missing ground, occlusion), without storing unseen positions.
- Extend inspection labels and add eight non-destructive tests. No changes to NPC movement, combat policy or authority.

## 0.9.0

- Bounded local geometry sensing (five horizontal sectors, near/far), visibility checked before recording ground samples, per-NPC spatial memory and local standability score.
- Spatial memory expires after 45 simulation seconds; 48 cells per NPC, maximum four scans per server tick. Nearby visible same-group peers can exchange last direct observations without relaying.
- Navigation diagnostics recorded separately; no global map knowledge or changes to native route planning or combat policy.
- Admin-only environment inspection overlay, compact telemetry and non-destructive self-tests with JSON reports.
- Existing RTS, pace, orders and multiplayer authority preserved. Game runtime verification pending.

## 0.8.9

- Move RTS marker projection/drawing from VGUI Paint to HUDPaint; retain fallback picker. Runtime validation pending.
- Per-order auto/walk/run pace, validated by server, supported for ground and POI orders. Auto runs for destinations over 600 units; unassigned autonomous movement unchanged. Native schedules retain combat priority.
- Check arrival even when utility action changes, after squad retarget handling.

## 0.8.8

- Fix RTS marker rendering crash caused by a local string shadowing the task-label function. Guard marker paint, report errors locally and via rate-limited admin-only diagnostics; add a squad dropdown independent of marker picking.
- Ground and POI right-click share a context menu. Add secure (move and maintain assigned area) and hold_here (secure current squad centroid). Secure uses stable regroup slots and reattempts movement if a member drifts out of its assigned tolerance; native combat and healing remain priorities. No cover selection or physical fortification yet.
- Existing server ownership checks and adaptive movement logic retained. Runtime and multi-client validation pending.

## 0.8.7

- Distance-based movement deadline (12–120 s initially, progress extends it up to 180 s total), existing immobility detection retained.
- Cancel obsolete squad destinations before utility evaluation, clear stale cooldown and record RETARGETED separately.
- RTS observer noclip camera movement while mouse mode is active, wheel dolly, optional speed cvar, hide standard combat HUD/viewmodel, Russian task labels and horizontal POI radius visualization.
- Additional faction/world validation for observer and POI commands. Runtime and network verification pending; multi-selection deferred.

## 0.8.6

- Admin observer RTS mouse interface: squad and POI markers, single selection, ground MOVE, POI context menu, target lines and progress.
- Server validates command permissions and traces ground-click directions; POI commands use server-owned IDs.
- MOVE intent uses existing regroup movement executor; radius-aware slots and arrival thresholds for POI collection.
- Optional bind F9 xr_ai_rts; no automatic key reassignment. Runtime and network verification pending.

## 0.8.5

- Server-owned named POIs, radius, markers, observer assignment and progress telemetry.
- Point deletion releases only matching observer intents.
- Regroup arrival tolerance and retry handling adjusted; game validation pending.

# Changelog

## 0.8.4
- Server-owned observer flight, damage and attack protection, restore prior position and faction on exit.
- Observer squad list and independent administrative command leases across factions; member commanders take precedence.
- Distinct radial regroup slots and assignment target telemetry.
- Public observer access disabled by default; server may opt in with xr_ai_observer_public 1.
- In-game and dedicated server verification pending.

## 0.8.3
- Player squad command authority with NPC acting leader retained; claim/release, automatic mode, regroup, watch, investigate.
- Preserve same-semantic orders across task ID changes; terminal orders not cancelled on replacement.
- HUD scale and optional console key binds; server authorization and command lifecycle telemetry.
- In-game and network validation pending.

## 0.8.2
- Individual server-owned player orders derived from squad intent and player distance.
- Accept, decline, report, expiry and verified regroup completion.
- Private HUD and order menu; stale order ID validation and per-player command throttling.
- Cancel on membership changes, death, disabled modules or missing commander.
- Multiplayer logic designed for separate players; real network tests pending.

## 0.8.1
- Player membership in allied fixed squads, joining within 350 units and voluntary departure.
- Roster and nearby NPC count in the My Squad menu; separate player membership registry.
- Membership retained across distance and respawn; cleared on faction change, empty squad or map cleanup.
- Player squad events and snapshots in telemetry.
- README omitted from distribution to preserve the repository owner's document.

## 0.8.0
- Player factions and NPC relationship management; neutral observer mode.
- Known issues register introduced.

## 0.7.4
- Navigation point alternatives, movement diagnostics, contact stabilization and leadership succession fix.

## 0.7.3
- Fixed squads and manual membership management.

## 0.7.2
- Collective squad tasks and assignments.

## 0.7.1
- NPC and squad builder with templates.

## 0.7.0
- Squad leadership and succession.
