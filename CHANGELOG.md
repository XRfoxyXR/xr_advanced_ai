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
