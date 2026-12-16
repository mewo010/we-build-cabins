# Studio test checklist

Roblox Studio was not available while this project was built. Use this list for the first play test and note any red error from the Output window (script name + line number).

## 1. Install
- [ ] New Baseplate → paste `install/StudioInstall.lua` into the Command Bar → Enter.
- [ ] Output shows `[We Build Cabins] Installed 8 files ... plus Remotes ... Missing: 0. Failed: 0.`, then `[We Build Cabins] Map built in this place (... parts)` and `[We Build Cabins] Map ready: ... parts, ... build steps OK.`
- [ ] The forest, lake, camp and plots are visible in the Studio viewport right after install (edit mode), not only after Play.
- [ ] Run the installer a second time. Output still says 8 files and `Map ready`; no duplicate scripts, RemoteEvents or `WeBuildCabinsWorld` folders appear in Explorer.
- [ ] Explorer shows `ReplicatedStorage/Shared/Config`, `UI`; `ReplicatedStorage/Remotes` with 10 RemoteEvents; `ServerScriptService/Bootstrap` (Script), `MapBuilder`, `CabinModel`, `GameService` (ModuleScripts); `StarterPlayer/StarterPlayerScripts/ClientMain` (LocalScript); `StarterGui/MainMenu` (LocalScript).
- [ ] Optional: test the plugin button and the `.rbxmx` import path too.

## 2. Main menu
- [ ] Press Play. Output shows `[We Build Cabins] Server starting...`, `[We Build Cabins] Map ready: ... parts, ... build steps OK.`, then `[We Build Cabins] Server ready. Click PLAY on the main menu.`
- [ ] The menu shows **WE BUILD CABINS**, a slowly rotating view of the forest/camp/lake, and the buttons Play, Controls, Settings, Credits.
- [ ] Controls, Settings and Credits panels open and close with BACK.
- [ ] Settings sliders drag with mouse; music toggle changes label; sensitivity changes mouse look after Play.
- [ ] Invite friends hint is visible.
- [ ] Click PLAY. Menu closes, camera is first person, HUD appears, character can move.
- [ ] No third-person view is reachable during gameplay.

## 3. Map
- [ ] Spawn is on the stone pad facing the Order Board and welcome arch.
- [ ] Lake is blue, flat at ground level (not a tall water dome) with a dock and shore; mountains with snow are visible in the distance.
- [ ] Workshop has workbench, tool rack, saw mill and shop stall with awning.
- [ ] Lumber yard, campfire with seat logs and guitar, tent, sauna, mushrooms and berry bushes exist.
- [ ] Four stone plots exist. Plot 2 shows the LOCKED board. Plots 3 and 4 show glowing blue blueprint previews.
- [ ] Pine trees look layered and green; lighting is bright and cheerful.
- [ ] Walk into the invisible world edge; you cannot leave the map.

## 4. Order flow (solo)
- [ ] HUD compass points to the Order Board. Press E there. The Order Board lists Small Log Cabin as available and the other three as locked.
- [ ] Accept Small Log Cabin. Blueprint ghosts appear on Plot 1 with labels and costs; HUD shows `0/11 parts`.
- [ ] Compass points to a pine. Select slot 1 (Axe), face a tree, click / USE. Swing animation plays, wood chips appear, tree takes 4 hits.
- [ ] On the last hit the tree falls, dust appears, and two raw log pickups appear.
- [ ] Pick up a log (E). HUD carried line shows `1 Raw Log (1/1)`; Logs counter rises by 1.
- [ ] Try to pick up a second log with base carry 1: warning toast appears.
- [ ] Workbench E strips the log with a progress bar, bark chips, +1 Stripped, +1 Bark, Logs goes down by 1.
- [ ] Workbench R takes the stripped log. Carry it to a wall ghost and press E. If the spot costs 2, the ghost label shows `1/2`; bring a second log to finish it.
- [ ] Saw Mill E with a stripped log makes 2 planks after a progress bar. R takes planks. Deliver planks to a plank spot.
- [ ] Hammer slot 3: click near a blueprint spot to deliver/build without pressing E.
- [ ] Workbench F stores carried items and frees your hands.
- [ ] Build all 11 parts. The cabin has walls, corners, open door, floor, roof, ridge? (Small has no ridge), warm lights, porch lantern, smoking chimney and a bed inside.
- [ ] Walk inside the cabin (door is open). Bed prompt sleeps until morning and gives Well Rested.
- [ ] Compass points to Order Board. Press R there (or use Deliver in the board). Money increases by $260, orders completed becomes 1, Family Cabin unlocks.
- [ ] Accept a new order on Plot 1. The old delivered cabin is removed and replaced by the new blueprint.

## 5. Upgrades
- [ ] Open the shop at the shop counter (E). Buy buttons are disabled when money is too low.
- [ ] Buy Better Axe: golden axe in first person; pines fall in 2 hits.
- [ ] Buy Bigger Backpack: carry limit 2, then 3; cargo shows more items.
- [ ] Buy Faster Saw: saw progress is faster; orange glow appears at the saw.
- [ ] Buy Chainsaw: slot 1 shows Chainsaw and the viewmodel becomes a chainsaw; pines fall in 1 hit.
- [ ] Buy Log Stripper: machine appears near the workshop and turns stored raw logs into stripped logs every 5 s.
- [ ] Buy Automated Mill: machine appears beside the saw and turns stored stripped logs into planks every 5.5 s.
- [ ] Buy Second Plot: Plot 2 lock board disappears; two orders can run at once.
- [ ] Buy Lantern: lantern appears on the counter, in your viewmodel, and lights the area around you.
- [ ] Maxed upgrades show MAXED and cannot be bought again.

## 6. Rest and life
- [ ] Walk onto a campfire seat log; you sit facing the fire.
- [ ] Campfire E: time jumps forward, Well Rested appears in HUD, chopping feels faster. Rest again immediately: cooldown message.
- [ ] Campfire R with raw fish/mushrooms: pantry shows cooked food.
- [ ] Guitar E: guitar panel opens; keys 1–4 and on-screen buttons play notes; note popup appears; Esc closes.
- [ ] Dock E with Rod selected (or auto-selected): fishing panel says line cast; wait for bite; USE/REEL IN catches a fish. Reel too early: "Too early" message. Do nothing: fish gets away.
- [ ] Pick a mushroom and berries; they disappear and grow back after about 30–35 s.
- [ ] Sauna E: Well Rested for 120 s.
- [ ] Watch the clock and lighting change over a few minutes. Night gets dark; Lantern helps.

## 7. Multiplayer (use two Studio clients or a published private server)
- [ ] Second player sees the menu, clicks Play, spawns at camp.
- [ ] Both players see the same money, stock, orders, blueprint progress and trees.
- [ ] One player chops while the other strips/saws/builds; all HUDs update.
- [ ] Two players can deliver partial materials to the same spot; it completes once the total is reached.
- [ ] A player leaving while carrying items does not remove team stock; items become available again.
- [ ] Fishing, guitar notes and rest effects show for the right players.
- [ ] Two orders can run in parallel after Second Plot is bought.

## 8. Phone / tablet
- [ ] Main menu buttons and sliders work with touch.
- [ ] Hotbar slots and USE button are tappable and not covered by Roblox mobile controls.
- [ ] Shop and Order Board scroll and buttons work with touch.
- [ ] Proximity prompts are tappable.
- [ ] GUI text is readable in landscape and portrait.

## 9. Performance and cleanup
- [ ] Output has no red errors after 10 minutes of play.
- [ ] Frame rate is acceptable on a mid-range phone.
- [ ] Stop and Play again: map rebuilds cleanly, no duplicate world folders, no duplicate scripts, stock resets to zero.
- [ ] Optional: publish the place to Roblox and join from a second account to confirm online co-op.

## Known things to check first
- Viewmodel pose and swing feel (camera-relative offsets were tuned without Studio).
- Terrain lake shape and shoreline (lake water is a flat cylinder at `Config.WaterLevel` inside a carved basin).
- Map failure fallback: temporarily break one MapBuilder step and confirm the Output shows `Map step '<name>' failed: ...`, the rest of the camp still appears, and `Bootstrap` still prints `Server ready`.
- Sign text fit on the Order Board, shop and station signs.
- Whether `ProximityPrompt` keys E/R/F conflict when several prompts sit on one part (Workbench has E, R and F).
- Whether the `.rbxmx` import places services correctly in your Studio version.
