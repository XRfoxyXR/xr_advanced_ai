## 0.15.0 — Advanced Intelligence (experimental)

- Extend the existing server-authoritative Utility AI with five selectable game combat actions: COVER, RELOAD, ENGAGE, APPROACH, REPOSITION, plus NATIVE fallback. Use supported Source schedules and engine conditions; require current direct XR visibility, matching hostile engine target, supported NPC class, enabled control and valid game state for new requests. Preserve existing perception, navigation, medical, group, faction, sandbox and player systems. No health, damage, weapon proficiency or accuracy modifications.
- Rank eligible actions using health, damage shock, pressure, readiness, weapon/ammo state, personality, training, specialization, nearby group support and difficulty. Difficulty 3 retains cover; level 4 adds reload, engage and approach; level 5/6 add reposition, low-ammo policy, bounded nearby visible peer coordination and local geometry confidence. Recent local walkable/blocked observations bias movement preferences only; they do not prove cover or route reachability. Existing Source remains responsible for actual movement and animation.
- Introduce bounded action monitoring, individual cooldowns, conservative engine-priority gates and a short cover-to-reload follow-up when observed cover proxies and ammo state allow it. No repeated request while the same schedule is already running. A different target, scripted state, pause, control/feature disable, or priority engine condition cancels the tracked action. Natural schedule completion/timeout relinquishes monitoring without forcibly clearing Source. No new attack target selection or hidden enemy tracking.
- Review actual observed health change, movement, line-of-sight change, clip change, distance change, cancellation, and schedule match. These are observational proxies, not causal proof. Keep at most 16 recent results per NPC and bounded individual action biases after at least two nonzero-reward observations, scaled by class learning. Learning is optional, session-local and never enables ineligible actions. Compact labels, inspector, and JSONL combat_action request/review events expose plans, reasons, observed outcomes and scores.
- Extend the admin-only single-player benchmark with `xr_ai_test_combat paired`: four 5v5 stages, matched per-side/slot personalities and paired spawn layouts, with one faction using XR combat and the other delegating combat; swap sides and mirror positions. Global settings remain unchanged; the benchmark aborts if monitored settings change. Other XR systems remain active, and engine randomness, world-state history and NPC native variation are not eliminated. Report includes starting HP, fixture parameters, survivors, remaining HP, action requests and reviewed results. Existing `xr_ai_test_combat` and `stop` remain available.
- Local LuaTeX validation: all 54 registered combat/benchmark-policy/audit checks and 12 mocked combat-adapter assertions passed (66 total); all 86 Lua files parsed successfully. ZIP integrity verified after packaging. Expected full in-game registry: 304 checks (250 existing non-combat + 54 combat); not executed locally. Actual GMod execution, paired benchmark, full regression, dedicated/listen-server/multi-client behavior and load performance require in-game testing.
- Prior v0.14.0 user-provided in-game combat report: 17 PASS, 0 FAIL, 0 SKIP. Full v0.14.0 regression report was not provided. v0.13.0 full baseline was 250 PASS.

## 0.14.0 — Combat Intelligence (experimental)

- Add a bounded server-side COVER utility action for difficulty 3–6. On direct XR visibility and matching hostile Source enemy, low health or (difficulty 4+) damage/pressure can request the native Source cover schedule. Character survival preference affects the health threshold. One request per eight simulation seconds, tracked for up to three seconds; no repeated schedule forcing. Native combat remains the fallback. No target, health, accuracy or damage changes.
- Add xr_ai_combat (default 1), admin Q-menu toggle, agent HUD goal/reason, telemetry and diagnostic combat schedule classification. Pause/control/feature disable release matching tracked schedules; schedule matching is not proof of actual cover. No custom cover geometry or retreat path planning yet.
- 17 new policy/audit tests passed locally under LuaTeX; syntax checked all 85 Lua files. Actual Source scheduling, full regression (expected 267 registered tests), multiplayer and dedicated server not yet tested for this version.
- Previous 0.13.0 baseline: user-provided in-game all report on gm_devtown_day: 250 PASS, 0 FAIL, 0 SKIP.

## 0.13.0 — Modular kernel (F1, experimental)

- Add a server-side dependency registry and synchronous event bus, both engine-independent Lua modules. Validate missing dependencies and cycles before loading; stop on a thrown loader error. Existing modules load through a compatibility manifest in exactly their previous order. The dependency chain represents legacy initialization order, not an audited semantic dependency graph.
- Add admin/server console `xr_ai_modules` and `xr_ai_test kernel`. Publish a kernel.ready notification after successful startup. No changes to existing NPC logic, client initialization, networking, schedules or settings defaults. Scheduler, agent registry and engine adapter migration remain deferred.
- Local checks: 11 new kernel tests passed under LuaTeX; syntax checked all 83 Lua files; mock bootstrap verified legacy include order. Full regression, actual Garry's Mod and multiplayer not tested. No rollback of side effects from partially loaded legacy modules.

## 0.12.6 — Faction Knowledge

- Add separate, bounded, server-only knowledge stores for Combine (including Metropolice) and Resistance. Publish only fresh local environment samples and completed exploration visits, not relayed samples. Store last observed position/classification, observer identifier, simulation time and linear freshness. Limit each faction to 256 geometry cells, 128 completed visit cells, and 32 sandbox objects. Expire geometry/visits after 90 simulation seconds and game objects after 120 seconds. No disk persistence, enemy tracking, or global navigation map.
- Observe logical sandbox bases/flags only while the scenario runs, with NPC view cone, a range capped at 1400 Source units and an unobstructed trace to the virtual marker. Scan at most two candidates per NPC per simulation second, with a global budget of four NPC scans per engine tick. Ownership is an abstract game-state observation at the marker, not physical flag recognition. No update when hidden; clear object observations when the scenario is edited/reset. Map cleanup or disabling faction knowledge clears all knowledge. The server's public flag allocation rules remain unchanged and do not depend on this knowledge.
- When choosing new quiet exploration destinations, prefer locally observed eligible cells not recently explored by friendly NPCs. Retain fallback to a recently explored friendly cell when no unvisited eligible candidate exists. Do not cancel active exploration tasks or bypass local navigation constraints. Only DONE exploration reports count as completed visits; arrival alone does not count.
- Add server ConVar xr_ai_faction_knowledge (default 1), admin/server-console xr_ai_knowledge, and xr_ai_test faction_knowledge. No new menus or client network messages. Add faction_knowledge events (point_observed and area_visited) plus per-sample and final factionKnowledge summaries to existing JSONL telemetry.
- Local LuaTeX runtime checks: 20 new pure knowledge/exploration tests, 28 existing sandbox tests, 18 existing persistent-task tests; 18 mocked knowledge adapter assertions and 14 existing sandbox adapter assertions passed. All 79 Lua files syntax checked. Actual Garry's Mod behavior, full regression suite, dedicated server/multiplayer and performance at scale not verified.
- v0.12.5 game evidence: 28 sandbox tests passed, three distinct initial friendly flag allocations with otherAssignments=0, three captures and GROUP_GONE release observed. See session 20261209_204528. No controlled performance comparison.

## 0.12.5 — Faction Coordination

- Coordinate public sandbox flag allocations among live autonomous groups of the same faction. Prefer the lowest number of existing friendly assignments, then nearest flag by squared distance, then stable flag ID. Allow sharing when all eligible objectives already have assignments. Opposing factions do not share allocation state. Keep current valid objectives across routine updates and temporary interruptions; do not rebalance existing objectives just because a less busy flag becomes available.
- Refresh the server-side group registry after membership changes and merges, then process group tasks in stable creation order. Release vanished/recreated groups, invalid commanders, manual authority, disabled control, or stale session epochs. Capture, invalidation and full-group failure continue through the existing objective lifecycle. Reallocation is available to groups needing a new objective; existing valid tasks are not forcibly redirected.
- Retain sandbox goal_assigned/goal_released telemetry; assignments now include otherAssignments (number of friendly groups already assigned to that flag at selection), and vanished groups emit GROUP_GONE. No new menu, network messages, combat behavior, hidden enemy knowledge, or persistent faction data.
- Ten new sandbox coordination tests: 28 sandbox and 18 persistent-task pure tests passed under local LuaTeX Lua runtime. Fourteen mock sandbox-adapter checks passed (allocation, sharing, faction isolation, retention, removal, manual authority, invalid commander, epoch reset and disabled control). Syntax checked all 76 Lua files with texluac. Actual GMod group timer integration, navigation, full regression and multiplayer remain unverified.

## 0.12.4 — Autonomous Objectives

- Fix game-objective starvation: the running sandbox assigns a public flag to each autonomous NPC group, including one-member groups. Routine regrouping and group recovery no longer replace the flag task; native contact, remembered contact, sound investigation, individual healing, and manual player/observer authority retain their existing priority. No changes to weapons, health, damage, native combat, or Q-menu layout.
- Select the nearest eligible public flag by squared distance, with stable ID tie-breaking. Keep that choice across ordinary group updates and temporary interruptions, even if another flag becomes closer. Upon capture or invalidation, select the next eligible flag. On full-group persistent-task failure, exclude the failed flag for 45 simulation seconds before it becomes eligible again. This fallback requires persistent tasks enabled. No claim of path reachability from distance alone.
- Distribute distinct requested movement endpoints inside the game flag radius and use the existing Source ground/clearance/reservation validation. The assignment is reused when the same group goal resumes. Stop/start invalidates the previous goal epoch; returning manual authority to NPCs selects a fresh goal. On successful flag ownership change, only members physically inside the flag zone can receive completion credit; remaining outstanding assignments are cancelled with FLAG_CAPTURED rather than counted as completed. Previously terminal task results remain immutable.
- Add goal_assigned and goal_released sandbox telemetry events (CAPTURED, UNREACHABLE, INVALID, PLAYER_AUTHORITY, INACTIVE, SESSION_CHANGED, SQUAD_TASKS_DISABLED). Current game goal is included in the server group summary. No client-controlled goal messages or permission changes.
- Eight new sandbox unit checks, 18 sandbox tests total, and 18 existing persistent-task checks passed in a Lua 5.4 mock runtime. 14 local adapter integration assertions passed: routine collection priority, distinct slots, stable assignment, contact interruption and resumption, utility bias, manual authority, capture and telemetry, failure cooldown and retry, session restart and stop. Syntax checked all 76 Lua files. Full regression suite, actual GMod navigation, and multiplayer not tested here.

## 0.12.3 — Interface cleanup

- Consolidate 15 Q-menu pages into seven: Settings, NPC and squads (including the existing constructor), Player and squad, Observer / RTS, Sandbox, Points of interest, and Telemetry.
- Keep everyday settings visible; place advanced server settings and client HUD settings in collapsible sections. Keep the existing server-authoritative settings messages and whitelist. Remove the obsolete v0.11.3 label, console status/dump buttons, separate Environment/Tests and Test Center pages. All diagnostic console commands remain registered.
- Consolidate NPC specialization/command-role/membership actions and player faction/command actions into choice plus apply controls. Preserve the existing player roster, incoming-order responses and observer-mode choices. Keep RTS as the main observer command interface, retain the observer list receiver, and remove the duplicate RTS autonomy button (still in the right-click menu). Existing observer console commands remain available.
- Replace three sandbox creation buttons with an object selector and one Create button; move HUD toggles to Settings. Retain start/stop/reset/delete and recording controls. Existing templates and scenario data formats unchanged.
- UI-only patch: no changes to NPC decision logic, persistent tasks, server permissions, network protocol or game rules. All 76 Lua files syntax-checked with Lua 5.4; local mock UI smoke test verified seven registrations, panel creation with admin/non-admin identities, selected command routing and sandbox type selection. Actual Garry’s Mod rendering and multiplayer validation pending.
- v0.12.2 game evidence: persistent_tasks 18 PASS / 0 FAIL / 0 SKIP; session 20261209_185833 recorded 19 assignments, 12 completions (all rally), 7 cancellations (6 objective), 0 FAILED transitions; three sandbox capture events. Different scenarios prevent a controlled performance comparison with v0.12.1.

## 0.12.2 — Persistent Tasks

- Add an optional server-side lifecycle for automatic squad collection (SPREAD) and the existing public sandbox control-point assignments (GAME_OBJECTIVE). Individual game assignments have a stable ID within each NPC, target, acceptance, schedule requests, suspended/terminal states, and confirmed position-based completion. Short interruptions may preserve the same task and event; a different assignment, membership or authority cancels it. Suspended tasks expire after 30 seconds of simulation time. A completed assignment may be renewed after substantial drift while the same goal remains requested.
- Stabilize automatic collection destinations: the leader anchor is reused until movement is at least 192 units after eight simulation seconds, or 400 units immediately; a new leader resets the anchor. Preserve the 220-unit automatic collection tolerance and hysteresis during temporary interruptions. The game-point radius uses the existing objective assignment tolerance. Navigation remains owned by Source; the update does not guarantee a route or strict formation.
- Bound failed executor outcomes to three per persistent assignment, with an eight-second retry delay. A temporary change of activity is not a hard failure. A fallback navigation endpoint outside the original target tolerance does not count as completion. Old issued schedules cannot complete replacement assignments. A schedule request is counted as an attempt; pre-schedule navigation failures can also consume the failure budget.
- Add task status to the existing inspector, current status counts to group summaries, and persistent_task transitions and IDs to telemetry. Summary counters count transitions, not distinct tasks. No separate communication channel or new commander planning logic. Existing explicit player/observer orders, exploration, health, weapons and native combat policy are unchanged. Existing scenario/stress/combat benchmark runs bypass the new lifecycle.
- Add server setting xr_ai_persistent_tasks (default 1), including the existing admin-only Q settings UI and telemetry. Set to 0 for legacy behavior; old movement schedules may finish or be replaced by normal control on the next update. Tasks are in-memory only, with no cross-session persistence.
- Add 18 targeted pure lifecycle tests (xr_ai_test persistent_tasks). Local Lua 5.4 syntax validation: 76 files. All 18 new pure checks passed; 13 additional local mock integration checks passed (including collection, objective movement, pause/resume, retarget, retry limit, manual authority, and stale result isolation). Full regression suite, real Garry's Mod movement, and multiplayer not tested for this release. v0.12.1 control_audit game report: 17 PASS / 0 FAIL / 0 SKIP.

## 0.12.1 — Actual control audit

- Diagnostic-only update: add per-NPC controlAudit to recorded snapshots, including requested/current Source schedule, matching status, current action, execution state and active mode. Distinguish paused, disabled, passive, delegated, no active schedule and medical states. No changes to NPC behavior or game rules.
- Session summary separates decision-cycle counts from sampled states; includes action/contact-action distributions and movement outcome counts. Paused/disabled cognition is excluded from active distributions. Schedule matching is evidence of a requested schedule being current, not proof of movement or exclusive XR ownership. Counts are not percentages of elapsed time.
- Add 17 targeted control_audit checks (xr_ai_test control_audit). Keep all previous tests. In-game and multiplayer validation pending.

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
