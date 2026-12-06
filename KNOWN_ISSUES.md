# Experimental NextBot v0.13.3 limitations

- XR-NB-01 (high): actual GMod NextBot locomotion, model walk/idle animations, spawn-menu behavior, pause/resume and navmesh coverage unverified. No navmesh means no automatic movement; some large areas have no nearby visible center. Route validity must be confirmed in game.
- XR-NB-02 (feature): experimental entity has no weapon or combat implementation, enemy perception, faction membership, squad/RTS/flag integration. Visual model is cosmetic only. Standard NPC code and sandbox are still available.
- XR-NB-03 (high): multi-client permissions, simultaneous administrator orders and performance pending; all admins can command experimental agents, most recent command wins. Remove experimental agents before running legacy automatic scenarios to avoid physical interference.
- XR-NB-04 (feature): visited-area memory and exploration experience are session-local; no persistent learning. Repeated valid observations are fresh measurements, not guaranteed new unique knowledge.

# Known issues — XR Advanced AI v0.8.5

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

- XR-NB-05: user observed Combine T-pose in 0.13.0 while rebels animated normally. Player-model animation adapter added in 0.13.1; actual playback and movement synchronization pending in-game confirmation.

- XR-NB-06: v0.13.1 inspector exceeded TextMsg size limit; 0.13.2 splits output into short console messages. Verify in GMod.
- XR-NB-07: v0.13.1 live log shows Rebel failed to reach an area center 48 units above its feet and recovered by selecting a different goal. Vertical navmesh traversal remains open. Combine uses valid idle/walk sequences in telemetry; smooth rendered playback still needs confirmation.

- XR-NB-05 update: v0.13.2 user reports Combine slides in a static pose despite correct sequence selection. v0.13.3 explicitly updates the player-model locomotion blend, playback and airborne animation; actual visual result pending. Inspector size fix confirmed by the user.
