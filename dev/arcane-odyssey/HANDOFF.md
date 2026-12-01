# Axiomus · Arcane Odyssey module — HANDOFF

Status snapshot for continuing on a second account. AO = Arcane Odyssey.
**place 12604352060 · universe 1180269832** (AO is universe-routed → router must map the universe, not just one placeId).

## How to resume
1. Connect to the Real executor, game open on AO (character in actual gameplay place, not char-creation).
2. `build-script-index` (force) for the current place, then inject **`AxiomAO_core.luau`** (this folder) — installs every feature below into `getgenv()`.
3. The dev UI is on the test machine at `Scripts/MCP/AxiomAO_UI.luau` (bespoke). **Next big task: replace it with the real hub framework UI (see "UI port" below) so AO matches Criminality.**

## WORKING features (confirmed live)
| Feature | getgenv flag / fn | Notes |
|---|---|---|
| No Fall Damage | `AxiomAO_nofall` (bool) | __namecall hook blocks `Combat.FallDamage:FireServer` |
| No Stamina Drain | `AxiomAO_nostam` (bool) | blocks `Combat.StaminaCost:FireServer` + pins `LP.bin.Stamina` |
| Player/Enemy ESP | `AxiomAO_ESP_on`, `_players`, `_enemies`, `AxiomAO_MAXD`, `AxiomAO_ESP_maxTargets` | corner boxes, name, dist, HP bar. Targets capped (nearest 45) for FPS. `workspace.Enemies` holds mobs; HP in `Attributes.Health/.MaxHealth` |
| Chest ESP | `AxiomAO_Chest_on`, `AxiomAO_Chest_maxd` | gold Highlight. Chests live per-island in `workspace.Map.<island>.Chests` / `.TempChests` (shallow scan — do NOT GetDescendants the whole Map, it wedges the VM) |
| Noclip tween fly | `AxiomAO_FlyTo(pos,offset)`, `AxiomAO_FlySpeed`, `AxiomAO_StopFly()` | lerp HRP + CanCollide=false loop. ~200-stud teleports hold, no server rubber-band observed |
| Fly to nearest chest | `AxiomAO_FlyToNearestChest()` | |
| TP to quest | `AxiomAO_TPQuest()` | segmented 150-stud hops to `workspace.CurrentCamera.StoryMarker1` |
| Auto-collect chests | `AxiomAO_StartCollect(limit?)`, `AxiomAO_StopCollect()`, `AxiomAO_AutoCollect` | fly→open→verify→skip. **Sped up** (FlySpeed 340, tight waits) |
| Anti-AFK | `AxiomAO_antiafk` | VirtualUser on LP.Idled |

### Chest opening — the real mechanism (important)
- Open remote: **`ReplicatedStorage.RS.Remotes.Misc.OpenChest:FireServer(chestModel)`** (found via find-remote-callers in `Modules.Inventory`). The client also parents a transient `BoolValue "Open"` to the chest first.
- **Success signal:** `Remotes.UI.Notification.OnClientEvent` fires with a string containing **"Treasure Collected"** (or Galleons/Drachma for money). The chest's ProximityPrompt does **NOT** disappear on open — do not use that as a signal (early wrong assumption).
- Confirmed working: opened a fresh chest → got "Dark Leather Helmet".
- `fireproximityprompt` alone does NOT loot (AO uses the custom remote, not stock prompt). Already-looted / sealed / "Private Storage" chests correctly return "fail" → skipped.
- Chest needs the character grounded & server-close; auto-collect waits for `FloorMaterial~=Air` briefly before firing.

## Remotes / internals discovered
- Combat (client-reported): `Combat.FallDamage`, `Combat.StaminaCost`, `Combat.DealDamageBoat2`, `Combat.DealDamageBoatSW`, `Magic.DealDamageBoat` (boat weapons — client fires, args v1..v7, in `Modules.AttackClient`).
- `Misc.OpenChest`, `Misc.Dig`, `Misc.ChestSetup`, `Misc.PromptInteraction`, `Misc.PaymentInteract`, `Misc.TradeInteraction`.
- `Magic.EndCharge`, `Combat.EndWeaponCharge`, `Combat.SuperCharge`, `Boats.Castaway`.
- Player char name example: "Everette Buren (PhamhuyuBNi8)". Currency = Galleons (a UI stat, **no world pickup** → "money ESP" has nothing to highlight).
- Boat (spawned): `workspace.Boats.<Username>Boat`. Rowboat. Movers on `Center`: `SailV`(BodyVelocity speed), `TurnG`(BodyGyro turn), `FloatP`(BodyPosition). `SteerSeat`(VehicleSeat) MaxSpeed 30 / TurnSpeed 2. `BoatHandler` is a **server** Script (RunContext server) — speed boost likely needs client-owned physics override of SailV while steering; **untested** (needs someone in the seat).

## HONEST server-side limits (never advertise as working)
AO health/damage/stats are **server-authoritative**. NOT deliverable client-side:
- Damage multiplier / one-shot (client only reports *who* was hit, server computes damage from stats)
- God mode / infinite health (server kills you regardless of client HP pin)
- Modify armor / weapon stats (server data store)
- Infinite Magic Energy (energy deducted server-side on cast; no client cost remote)
- No boat sink / infinite Dura (server-owned IntValue)
Discover-all-islands = client map visual only, does NOT persist (server `DiscoveredAreas`).

## UI port — make AO use the hub UI (not a bespoke one)
King's requirement: AO must use the SAME in-hub UI framework as the other modules, so every game looks identical. The framework is the shared one already used by the existing modules — reuse it, build AO's own tabs on it, and wire each toggle/slider/button to the `AxiomAO_*` flags/functions listed above. Keep the bespoke dev UI only as a stopgap for testing. (Framework internals and the build/packaging pipeline are intentionally kept out of this public repo — see the private build notes / local working copy on the dev machine.)

## NEXT backlog (from ideas agent, value-ranked)
1. **Auto-Fishing** ⭐ — #1 AO farm. Find bite→reel remotes/minigame, auto-complete.
2. **Boat speed + turn** — boat spawned; override `Center.SailV`/`TurnG` while steering (test for rubber-band).
3. **Boat kill magic/melee** — `Magic.DealDamageBoat` / `Combat.DealDamageBoat2` are client-fired (needs boat cannons + args mapped).
4. Ship / Sea-Monster / NPC ESP — trivial extension of chest-ESP highlight loop.
5. Auto-Dig (`Misc.Dig`), Server-hop, Fullbright/No-Fog, Camera FOV.

## Files in this folder
- `AxiomAO_core.luau` — one-shot install of all working features (authoritative latest source).
- `HANDOFF.md` — this file.
- Bespoke dev UI lives on the test machine `Scripts/MCP/AxiomAO_UI.luau` (read-file it; to be replaced by the hub framework port).
