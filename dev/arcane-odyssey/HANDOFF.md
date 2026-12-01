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
| **Damage Multiplier** ✅ | `AxiomAO_dmgMult` (1=off, 1..100), `AxiomAO_setDmgMult(n)` | **CONFIRMED LIVE** — fresh Jaw Pirate one-shot at x5. See mechanism below. |

### NEW this pass
| Feature | flag | status |
|---|---|---|
| **Boat Speed** ✅ | `AxiomAO_boat_speed`, `AxiomAO_boat_speedMul` (×, def 2) | **VERIFIED LIVE** — direct `SailV.Velocity` rescale while driving moved the boat at ~60 (peak 95) vs stock 30; server did not clamp. Only rescales when already moving (keeps steer dir, no runaway, dead stop on release). |
| Boat Rotation | `AxiomAO_boat_turn`, `AxiomAO_boat_turnMul` (def 3) | boosts `Center.TurnG` (BodyGyro) P/torque. Applied; feel-test while steering. |
| **Boat Kill** | `AxiomAO_boatkill`, `AxiomAO_boatkillMult` (def 15) | repeat-fires outgoing boat damage (`DealDamageBoat2`/`DealDamageBoatSW` attacker=arg2, `Magic.DealDamageBoat` attacker=arg1). Same proven repeat mechanism as dmg mult. **Could not verify this session** — see knockback note below; the repeat multiplies a real boat hit, so verify once a real boat hit can be landed. |
| God Mode | `AxiomAO_godmode` (bool) | drops **incoming** Deal* (you are the victim). Covers melee/weapon/magic via the per-remote map below. Built, default off — needs a real NPC hit to confirm AO applies that damage client-side. |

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
- Boat: `workspace.Boats.<Username>Boat` (or match by `Owner` ObjectValue==LP). Movers on `Center`(Part): `SailV`(BodyVelocity speed), `TurnG`(BodyGyro turn), `FloatP`(BodyPosition). Boat also has `SteerSeat`(VehicleSeat, MaxSpeed ~43 on NPC boats), `Speed`(IntValue), `Dura`/`MaxDura`(IntValue hull HP), `Level`, `PlayerShipDamagePercent`. `BoatHandler` is a **server** Script. Boat-speed/turn built against MaxSpeed/Speed/TurnG (not raw SailV.Velocity → avoids runaway); **needs the player's own boat to verify** (none spawned during build).

## Damage model — CORRECTED (earlier note was wrong)
Previous handoff claimed damage is fully server-authoritative and a multiplier is impossible. **That was wrong** — proven live.
- The attacker's client fires `Deal*Damage:FireServer(_, attacker, victim, weapon, action, ...)`. Captured outgoing fist hit (Cobalt):
  `DealStrengthDamage:FireServer(0, LocalPlayer.Character, <target>, Character["Basic Combat"], "Attack", nil, nil)` → **attacker = arg #2, victim = arg #3. No damage number is sent** (server computes magnitude from stats).
- Because the magnitude is server-side, you cannot scale a damage argument — but each `FireServer` is processed as one independent hit. **"Damage multiplier = repeat the damage"**: re-send the exact outgoing call N times → N× damage. Confirmed: fresh 100-HP Jaw Pirate died in one swing at x5.
- **Attacker/victim arg slots differ per remote** (verified in `RS.Modules.AttackClient`) — using a fixed slot would multiply INCOMING magic onto you:
  - `DealStrengthDamage` / `DealWeaponDamage` / `DealSWDamage` → **attacker arg #2, victim arg #3**
  - `DealAttackDamage` (magic) → **attacker arg #1, victim arg #2**
  - boat: `DealDamageBoat2` / `DealDamageBoatSW` → attacker #2 (target boat #3); `Magic.DealDamageBoat` → attacker #1
- The hook refires only when `args[attackerSlot]==LP.Character and args[victimSlot]~=LP.Character` (you are the attacker, not the victim), so incoming NPC/magic damage (NPC in the attacker slot) is never multiplied. AO simulates nearby NPC attacks on the victim's client, which is why incoming reaches the hook at all. `DealSideDamage`/`DealBossDamage` are **excluded** — they have multiple/ambiguous call layouts, not worth the incoming-safety risk.
- **God mode** uses the same channel inverted: drop the incoming Deal* (victim==you). Built, default off, **needs a real NPC hit to confirm** the server honors the client-side block rather than applying damage server-side.

## Session findings to continue with (boat-kill aura + infinite energy)
- **Pirate/NPC ships knock you back**: you cannot swim/approach an enemy ship on foot (a pushback field throws the character back). BUT while **seated on your own boat** next to the enemy ship there is no pushback. So the real feature the user wants is a **passive magic kill-aura that runs while you are in your boat's SteerSeat** and auto-damages nearby enemy boats / NPCs.
- **Why fabricating the cast does not work**: firing `Magic.DealDamageBoat` / `DealAttackDamage` with made-up args does nothing (same as the fist test — server needs the real cast args: magic type, charge, hit position…). So the aura must **capture a real cast and replay it** with the target swapped:
  1. While seated by an enemy boat, have the user cast Explosion Magic AT the boat once. The boatkill+log hook (`dev/arcane-odyssey/_boatkill_test.luau`, prints `[AxAO bk] <remote> | 1=.. 2=.. ...`) records the exact args and which slot holds the target boat instance.
  2. Build the aura: on each real cast (hook `DealAttackDamage`/`DealDamageBoat`), for every enemy boat/NPC within range, re-fire the captured call with the **target slot** swapped to that boat/NPC. This reuses genuine cast data, so the server accepts it.
  3. Gate it on `humanoid.SeatPart == boat.SteerSeat` so it only runs while driving, as the user asked.
- **Infinite magic energy** (user asked): energy lives at **`LP.bin.Energy`** and **`LP.bin.TempEnergy`** (IntValue, ~58 here) — pinnable each Heartbeat exactly like Stamina (section 1). BUT magic cost is likely deducted **server-side** on cast (no client cost remote found), so pinning may only fix the UI. Test: pin both, cast repeatedly; if the server still blocks at 0, search for the energy-cost path / an `EndCharge`-adjacent check. Player currently has **Explosion Magic** (`bin.PouchItems` → "ToolSlot_Explosion Magic").
- Useful live state: `bin.Region`="The Stepstones", `bin.Boat`="Rowboat", `bin.Stats`=[2,2,3,3], `bin.Energy`/`MaxStamina` as above.

## Still genuinely limited / needs RE (do not advertise as working)
- Modify armor / weapon stats — **RE'd: server-authoritative.** No `ArmorStats`/client stat module exists; total stats are computed server-side from equipped gear. A client edit only changes local display, not real combat values. If a rival hub shows "armor stats," it is almost certainly cosmetic/visual — do not advertise as a real buff without proof of a client-trusted stat remote.
- Infinite Magic Energy — energy deducted server-side on cast; no client cost remote found yet.
- No boat sink / infinite Dura — server-owned IntValue.
- Discover-all-islands — **RE'd: no client discover remote.** `Remotes.UI.UpdateDiscoveredAreas` is receive-only (server→client); each area holds a server `Discoverers` list. Discovery fires server-side when you physically enter an island's zone. The only real implementation is an **auto-tour**: iterate island positions in `workspace.Map`, `AxiomAO_FlyTo` each, pause for the server to register, next. Heavy + untested (mass travel may flag) — build + verify with the player present. A pure client map-reveal would be fake (won't persist, won't count for rewards).
- **Boat kill (magic/melee)** — `Magic.DealDamageBoat` / `Combat.DealDamageBoat2` / `Combat.DealDamageBoatSW` are client-fired but arg layout (which arg is the target boat / the Dura hit) is **not captured**. Capture it exactly like the fist hit: spy the remote while attacking an enemy boat, then feed it into the same refire path.
- **Auto-wash** — user says "can be spied from a brig"; the wash remote/flow is not yet captured. Needs a spy while the action is performed.
- **Arcanium / money ESP** — **RE'd: not a world item.** Galleons are a UI currency; "Arcanium" (Arcanium1/Arcanium2) is a **ship-crafting material/currency** shown in Shipyard/InvFrame (`Basic.FFCD(..., "Arcanium1")`), not a pickup in `workspace`. No Drops/Money folder exists. There is nothing in the world to highlight — ESP does not apply. (Chest ESP already covers lootable containers.)

## UI port — make AO use the hub UI (not a bespoke one)
King's requirement: AO must use the SAME in-hub UI framework as the other modules, so every game looks identical. The framework is the shared one already used by the existing modules — reuse it, build AO's own tabs on it, and wire each toggle/slider/button to the `AxiomAO_*` flags/functions listed above. Keep the bespoke dev UI only as a stopgap for testing. (Framework internals and the build/packaging pipeline are intentionally kept out of this public repo — see the private build notes / local working copy on the dev machine.)

## NEXT backlog (value-ranked)
1. **Verify on a clean client** — reload the session hooks got stacked during RE this pass (test teleport is AC-reset; combat-feature verify needs a real NPC hit). Rejoin, inject core fresh, then: confirm god mode (take an NPC hit with it on), boat speed/turn (spawn your boat, steer), damage mult incoming-safety (take a hit with mult on — should be 1x).
2. **Boat-kill magic aura** (user's actual ask) — build the passive, seated-only aura per "Session findings" above: capture one real Explosion-Magic boat hit, then replay at nearby boats/NPCs while in the SteerSeat. `AxiomAO_boatkill` repeat-fire is already in; the aura is the missing piece.
3. **Infinite magic energy** — pin `bin.Energy`/`bin.TempEnergy`; confirm whether casts are server-gated (see findings).
3. **Discover all islands** — spy the discovery remote on entering a new area; fire it per island so it persists in `DiscoveredAreas`.
4. **Auto-wash** — spy the wash flow from a brig; replay it.
5. **Armor stat edit** — spy equip/stat remotes; only ship if a client-trusted path exists.
6. **Auto-Fishing** ⭐ — #1 AO farm. Find bite→reel remotes/minigame, auto-complete.
7. Ship / Sea-Monster / NPC ESP — trivial extension of chest-ESP highlight loop.
8. Auto-Dig (`Misc.Dig`), Server-hop, Fullbright/No-Fog, Camera FOV.

## Files in this folder
- `AxiomAO_core.luau` — one-shot install of all working features (authoritative latest source).
- `HANDOFF.md` — this file.
- Bespoke dev UI lives on the test machine `Scripts/MCP/AxiomAO_UI.luau` (read-file it; to be replaced by the hub framework port).
