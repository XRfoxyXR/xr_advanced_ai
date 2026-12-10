# Known issues — XR Advanced AI v0.15.0

| ID | Priority | Status / next step |
|---|---|---|
| XR-01 | Medium | CONTACT/REMEMBERED flicker; compare identical scenarios. |
| XR-02 | High | Interrupted movement; test STUCK and backoff with obstacles. |
| XR-03 | Medium | Individual investigation can precede squad assignment; coordinate during orders development. |
| XR-04 | High | Automatic fixed squad creation verified; manual join/leave not yet verified in game; old templates default to dynamic. |
| XR-05 | Low | Combine stock models lack medical animation. |
| XR-06 | Medium | Load testing with large populations and full module timing pending. |
| XR-07 | Feature | Radio communication not simulated. |
| XR-08 | High | Player affiliation: verify native enemy clearing, respawn, new NPCs, default restoration and interaction with other addons. Source relationship priority restoration is not exact. |
| XR-09 | Medium | Faction-only observer remains neutral; new explicit observer flight/damage protection needs in-game validation. Not a detached spectator camera. |
| XR-10 | Medium | Allied player footsteps can trigger investigation; sound source affiliation filtering pending. |
| XR-11 | High | Player squad membership, roster synchronization and faction-change cleanup require in-game testing. Basic membership and faction-change cleanup tested; respawn and network tests pending. |

| XR-12 | High | Dedicated/listen server and multi-client tests pending. Verify order isolation, permissions, disconnect cleanup, bandwidth and simultaneous responses. |
| XR-13 | Medium | Player order testing pending. Only regroup has automatic completion; other duties use self-reported completion. Investigation goes to NPC scout when available; otherwise player may receive an investigation task (manual report). |

| XR-14 | Medium | Same-semantic player order replacement addressed; game verification pending. |
| XR-15 | Medium | Terminal orders no longer cancelled on removal; game verification pending. |
| XR-16 | Low | HUD scaling added; game verification pending. |
| XR-17 | Feature | Optional key binds added; game verification pending. |
| XR-18 | High | Player command authority and NPC acting-leader integration require game and multi-client tests. Hold is a watch bias, not forced station keeping. |

Critical regressions block releases; high priority issues affecting the next stage must be resolved first. Keep confirmed fixes and game-test evidence in changelog.

| XR-19 | High | Regroup slot separation implemented; validate actual endpoints, collisions and timeout behaviour in game. |
| XR-20 | High | Observer permissions, damage/input protection, return position, command leases and dedicated server tests pending. |

- XR-21: POI progress measures presence only; persistence, capture/defense, path reliability and multiplayer validation pending.
- XR-19: regroup arrival tolerance and retry handling adjusted in 0.8.5; test in game.
- XR-22: RTS world-space marker hit testing, cursor/focus, projection, screen resize and multi-client permissions require in-game validation. Single selection only; no detached camera, box selection or direct NPC model picking yet.
- XR-23: MOVE is a distinct command intent but reuses REGROUP execution; small POIs and large squads may have crowded slots. Native Source pathing, route completion and strict holding remain limitations.

- XR-24: Adaptive movement deadlines and RETARGETED handling added in 0.8.7; test long routes, replacement and cancellation in game. Native path planning still limits reachable routes.
- XR-25: RTS camera uses observer noclip, not independent camera; test keyboard/wheel focus, context menu, projection and HUD restoration. POI radius is horizontal, not terrain-conforming. Multi-selection deferred.

- XR-26: RTS marker label shadowing regression fixed in 0.8.8; protected rendering and fallback squad picker added. Verify projection, click selection, menus and camera focus in-game.
- XR-27: Secure/hold_here use positional maintenance, not actual fortification or cover tactics. Native combat can override the task; test return to assigned area, repeated drift, unreachable slots and multiplayer authority. Queued orders and multi-selection deferred.

- XR-26: HUDPaint projection change in 0.8.9; verify markers, click hitboxes and camera in game. Root cause not conclusively confirmed.
- XR-28: Pace controls use native walk/run schedules; verify animations, route completion, mixed clients and server authority. Formation/queue and learning deferred.

- XR-29: Environment sensing is sampled local geometry, not complete map reconstruction, path reachability, cover tactics or learning. Verify slopes, props, occlusion, crowded maps, load and memory sharing in game.
- XR-30: Environment self-tests are non-destructive unit/invariant checks; automated spawn/movement scenarios and real multi-client tests remain pending.

- XR-31: Spatial classification and confidence are heuristic; open_sample does not prove a region is open, boundary does not prove cover, and geometric quality does not prove route reachability. Verify on varied maps. No behavioral integration yet.

- XR-31 update: remembered alternative selection only when requested geometry fails; bounded to 160 units and 48 vertical units. Actual route feasibility and impact on squad arrival require in-game checks. Unseen fallback search remains executor-only, not perception memory.
- XR-32: common test runner is non-destructive; full automated spawning, asynchronous scenario cleanup, client UI, stress and multi-client tests are not implemented. Mocked permission checks cover invalid actors only, not real player conflicts.

- XR-33: Reservations cover selected REGROUP destinations within a current squad task, not routes, formations, or all entities. A valid requested point can be rejected due to another member's reservation. Verify separation, retries, narrow spaces, task transitions and disabled feature behavior in game. Group spatial summaries are diagnostic only.
- XR-34: First asynchronous scenario runner requires an empty map with usable Source NPC navigation, one administrator in observer mode, and a clear flat area. Memory is seeded deliberately for controlled geometry tests; natural observation-to-selection remains unverified. Cleanup reports removed or marked-for-deletion entities. Actual game scenario execution, load and multi-client tests pending.

- XR-35: Stress tests measure idle allied NPC squads only, not combat or concurrent movement, and do not impose a universal performance threshold. Lua memory is whole server Lua heap, not addon-only memory. Stage preparation may skip on uneven/crowded maps. Actual runtime, load and multi-client validation pending. Natural-memory scenario validates selection against real geometry but does not execute the selected remembered destination; full autonomous end-to-end movement and large-squad reservation distribution remain pending.

- XR-35 update: v0.9.4 user reports validate 10 and 50 idle NPC load stages and 68 ordinary/scenario checks on gm_flatgrass, including natural-memory selection. 25/100 load stages skipped for floor space; combat load, actual movement to natural-memory alternative and multi-client tests remain pending.
- XR-36: Tactical state/pressure/readiness are experimental diagnostic heuristics, not combat effectiveness or instructions to Source. Contact may persist briefly after visibility loss (existing contact grace plus tactical hold). Tactical state does not modify schedules or Utility scores. Validate transitions with live opposing NPCs, damage, sounds and task changes. Cover and position behavior deferred.

- XR-37: Contact reports use local last-observed coordinates, not engine enemy assignment. Test actual ally reaction, expiry, order precedence, and movement on maps with obstacles. Native enemies still take priority. No multi-client validation.
- XR-38: Bullet emissions and applied damage events are not matched per projectile. Native weapon hook coverage is unverified; do not derive accuracy by dividing event counts. Automated comparison benchmark and faction balancing pending.

- XR-39: Director mode retains Sandbox permissions and blocks direct observer damage; indirect prop/map/tool effects can still affect simulation. Passive mode is not a security sandbox for privileged admins. RTS overlay captures mouse; close it for ordinary interactions. Verify use, tools and multiplayer in game.
- XR-40: Combat benchmark is experimental: four trials, not statistically conclusive. Native health, weapon internals and class behavior differ; control=0 disables XR execution but does not unload the addon. Hook counts cannot be interpreted as exact accuracy. Verify actual spawning, weapon assignment, timeout, cleanup and reports in GMod. No 10v10 yet. Contact response diagnostics distinguish reasons but do not modify decision scoring.

- XR-41: v0.11.0 is a first integrated agent prototype, not full autonomous tactical/strategic AI. Plan phases describe existing actions and feedback; no multi-step HTN, dynamic formations, persistent or collective learning, or full world model yet. Source retains native combat. Experience is session-local and applies only to autonomous SEARCH/INVESTIGATE movement scores; it may not improve actual behavior until tested. Goal keys quantize position, not unique event identity. Verify plan revision attribution, completion, learning toggles and effect on existing decisions.
- XR-42: compact thought HUD is admin-observer only and shows bounded actual state labels, not generated internal monologue. Verify projection, overlap, network traffic, debug toggle, observer exit, and dedicated-server permissions; no real client testing yet.
- XR-43: combat benchmark remains experimental; first actual reports on gm_devtown_day did not produce comparable engagements. Preflight and no-activity cutoff are not a fix for native NPC combat. Unified comparison, collective contact response ENGINE_ENEMY, friendly damage diagnostics, and height navigation remain pending. Use flat open game test map; no exact shot accuracy inference.

- XR-44: Random specializations are weighted independent draws, not a balanced squad composition generator. Native medic is preserved on automatic/random selection; manual assignment can override as before. Most specialization labels do not yet imply unique executable abilities. Test actual spawn and constructor assignment, saved templates, manual override and live game role behavior. Command selection unchanged.
- XR-45: Scenario site discovery is bounded and verifies local geometry only; no guarantee of Source NPC path reachability or finding a site anywhere on a complex map. Existing props may affect trials; baseline scenario is not a full obstacle-course test. Use gm_flatgrass for repeatable baseline and an NPC-navigable object-rich map for separate observation. Height navigation, ENGINE_ENEMY and comparative benchmark issues remain open.

- XR-46: Quiet exploration selects only recent directly sensed local geometry; valid samples do not imply route reachability. Completion requires proximity and a new valid local observation, not full area coverage. Bounded cell avoidance is session-local and conflates visited/failed cells for cooldown purposes; it is not reinforcement learning or persistent experience. Existing automated scenarios intentionally suppress the new autonomous task; real movement, interrupted tasks, scan completion and multiplayer require gameplay verification. General HTN, formations, expanded communication and specialization actions remain pending.
- XR-44 update: builder now offers diversity-balanced random assignment; independent random spawning remains unchanged. Manual and saved choices retain priority. In mixed rosters without available balanced slots no medic guarantee is made. Actual builder network and saved-template behavior need validation.

- XR-47: Optional explicit free MOVE layouts are destination grids/lines, not continuous synchronized formations. Geometry fallback can distort the shape; native routes and interruptions still apply. Legacy scenario layout is preserved. Validate travel, setting changes, roster changes, obstructed targets and multiplayer in game. No changes to native combat or combat effectiveness.
- XR-46 update: quiet exploration avoids concurrent peer targets and records full task outcomes with bounded cooldown adaptation; learning is session-local and applies only to exploration. Verify successful and failed tasks, cancellations, peer separation and actual gameplay effect.

- XR-48: Sandbox v0.12.0 is a logical control-point prototype, not a physical flag or CTF implementation. Bases have no gameplay effects yet. No reinforcements, resources, win conditions, scenario saving, player occupancy, or client access outside admin-observer mode. Capture and scoring use periodic one-second samples, not exact continuous time. Goal selection is a deterministic public game rule (first non-owned flag by ID), not strategic planning. Existing Source behavior can interrupt or prevent movement. Squads may converge on the same target; blocked routes, resumption, occupancy boundaries, actual HUD/net behavior and multiplayer require gameplay testing. Native combat remains unchanged.

- XR-49: Control audit v0.12.1 is observational only. A matching schedule can also originate from Source/other addons; a mismatch does not prove rejection. Sampling may miss brief transitions, and active action counts include passive cognition. Movement outcomes and schedule observations must be interpreted separately. No gameplay or multiplayer verification yet.

- XR-50: Persistent tasks v0.12.2 cover automatic collection and public game objectives only. Short interruptions are resumable while the same assignment remains relevant; the existing group planner can still replace or end an assignment. The new state is not a persistent save system, not a radio simulation, and does not change native combat. The commander summary is diagnostic only. A task may fail due to Source schedules, map topology or navigation adjustment; repeated new assignments can still occur if goals/anchors change. Verify collection, interruption/resume, actual point capture, retry delays, manual authority, map cleanup, toggles, and mixed-client dedicated/listen servers in game. Summary counts represent transitions, and completion means actual proximity to the assigned target, not a full scenario victory. Full regression and multiplayer validation pending.

- XR-UI: Consolidated Q pages, nested DForm layouts, control synchronization, dropdowns and observer/RTS navigation require actual GMod visual and multiplayer checks. The local mock does not simulate Derma layout or network delivery. Old menu entries may remain during hot reload; restart the game or server after replacing the addon.
- XR-Tasks: v0.12.2 in-game report passed all 18 targeted tests. Telemetry confirms 12 completed rally assignments but no completed persistent objective assignments in this session, despite three sandbox capture events. Objective cancellation/arrival accounting needs further validation; captures are not equivalent to completed personal tasks.

- XR-12 / XR-19 / sandbox v0.12.4: autonomous flag tasks now override routine collection and recovery, persist across interruptions at group level and advance after capture. Confirm actual movement, capture, next-flag selection, stop/start and manual control on a map with usable Source NPC navigation. Endpoint validity and distance ranking do not guarantee a path. Existing 30-second individual suspension expiry still applies; group goal can survive while individual task is renewed. Full-group retry cooldown requires all current members to have FAILED on that goal and persistent tasks enabled; dynamic membership and persistent engine priority can still delay completion. Distinct requested slots do not guarantee separation at actual destinations. No claim of autonomous strategic planning or full combat control. Dedicated/listen-server multi-client testing remains pending.

- XR-Coordination (0.12.5): allocation balances the number of groups, not NPC counts or route feasibility; creation order can favor older groups. Existing valid assignments are intentionally retained, so freed flags are not automatically filled by redirecting already assigned groups. Shared objectives remain possible when there are more groups than eligible flags. No defense orders, headquarters or autonomous reinforcement generation yet. Validate assignment/release behavior, group merges and manual authority in Garry's Mod and multiplayer.

## 0.12.6 — Faction knowledge limitations

- The shared knowledge channel is abstract and instantaneous; there is no radio range, message delay, physical scout report, or command hierarchy yet. Freshness measures observation age, not proven truth.
- Sandbox markers are logical points; line-of-sight checks approximate their observability. A visible marker reveals its current gameplay owner. Hidden ownership changes remain unknown until observed again. Public objective selection still uses public game rules, not this memory.
- Geometry samples are local observations, not proof of route connectivity. Shared visits affect only the ranking of eligible new exploration targets; they do not grant navigation access to unseen areas.
- Real GMod execution, performance, full regression and multiplayer remain unverified. All faction knowledge stays server-side; console details are admin-only.

## 0.13.0 — Modular kernel limitations

- XR-Kernel: legacy includes still register hooks/timers directly. Registry cannot roll back partial initialization or detect engine errors that do not propagate as Lua exceptions. Restart game/server after installation or startup failure; hot reload is unsupported. Event bus is synchronous, uses shared payloads and snapshot dispatch; it is not a network or persistence mechanism. Only kernel.ready is published by this migration. Dynamic scheduler, agent registry, engine adapter, semantic dependency audit and game regression testing remain pending.

## 0.14.0 experimental combat

- Native cover requests may be interrupted or unsupported by a given NPC/map; no proof of actual cover arrival. Tracking expires after three seconds; Source can continue its schedule. No custom cover search, flanking, retreat, or combat learning. Native schedule ownership cannot be proven from schedule ID alone.
- In-game regression, comparative benchmark, multiplayer and dedicated server validation pending. Existing movement interruptions are not fixed by this release.


## 0.15.0 — Advanced Intelligence limitations

- XR-Combat: native NPC schedule IDs can be translated, replaced or interrupted by Source, map scripts or other addons. A match is observational, not proof of ownership. The new action set is experimental; engine condition and clip semantics can vary by NPC/weapon. The adapter does not replace native navigation, shooting, animation or target selection. Cover arrival is not conclusively measured: movement plus occlusion and preserved HP is a proxy, and the enemy may also have moved. No custom cover-point solver, general multi-step planner, full squad combat planner, or persistent learning is included.
- XR-Experience: rewards are small, bounded, per NPC and session-only. They are based on observable changes, not a validated estimate of causal benefit. Unconfirmed/cancelled events are neutral, and action evidence never overrides eligibility. The cover-to-reload chain is conditional and short-lived, not arbitrary hierarchical planning. Actual gameplay benefit is unverified.
- XR-Space: only fresh local remembered samples affect movement preference at higher difficulty. A sample is not a path, confirmed cover, or global map. No additional geometry traces are requested by this scoring layer. Existing movement interruptions and Source map navigation limitations remain.
- XR-Benchmark: paired mode compares the combat policy only, not the entire addon against vanilla; other XR features remain active. Four rounds are a smoke comparison, not statistically conclusive. Native randomness, map changes, world-state carryover and differing faction defaults can confound results. Use an empty map with a clear floor and one observer admin; verify report cleanup and SKIP reasons. In-game benchmark execution not yet verified.
- XR-Validation: local checks cover pure policies, audit, fixture layouts and a mocked adapter. They do not execute Source or prove NPC gameplay. Full 304-test in-game regression, varied-map behavior, HUD, performance at scale and multiplayer/dedicated server verification remain outstanding. Use v0.14.0 as rollback if critical failures occur. Restart game/server rather than hot-reloading.
