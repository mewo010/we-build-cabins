# We Build Cabins — Roblox Edition

**Live repository:** https://github.com/mewo010/we-build-cabins

A free, first-person, co-op wilderness cabin builder for Roblox, inspired by the Steam game **We Build Cabins** (Project Zima / Polden Publishing). Fell pines, strip bark, saw planks, raise real log cabins piece by piece, then rest by the campfire, fish at the lake and play guitar with friends.

Everything is built from Luau scripts and Roblox parts. No external models, no images, no paid services, no API keys.

---

## Install in 5 minutes (no coding)

You need Roblox Studio on your PC. A new **Baseplate** place is best.

1. Open **Roblox Studio** and create a new **Baseplate** place.
2. Open the **Command Bar**: click the **View** tab, then turn on **Command Bar**.
3. In your web browser, open this file:
   **https://raw.githubusercontent.com/mewo010/we-build-cabins/main/install/StudioInstall.lua**
4. Press **Ctrl+A** then **Ctrl+C** to copy the whole file.
5. Click inside the Studio **Command Bar**, press **Ctrl+V**, then press **Enter**.
6. Wait for the Output window to show these lines:
   `[We Build Cabins] Installed 8 files ... plus Remotes ...`
   `[We Build Cabins] Map built in this place (... parts). Press Play (F5) to start.`
   `[We Build Cabins] Map ready: ... parts, ... build steps OK.`
   The forest, lake and camp now appear in the Studio view. Save the place if you want to keep them.
7. Press **Play** (F5). The server builds the map again in the running game and prints `[We Build Cabins] Server ready.` The main menu appears with a live forest camera. Click **PLAY**.
8. Invite friends: open the **Roblox menu → Invite Friends** (or Share). Friends who join your server build the same cabins with you.

**One-line option:** if `loadstring` works in your Studio, paste this in the Command Bar instead of steps 3–5:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/mewo010/we-build-cabins/main/install/StudioInstall.lua"))()
```

If that line errors, use the copy-paste steps above. Copy-paste always works without HTTP.

### Optional: the Plugins-tab installer

The plugin adds a button named **Install / Update We Build Cabins** in the **Plugins** tab. It fetches the latest files from GitHub raw and falls back to a built-in copy when there is no internet.

1. Download **https://github.com/mewo010/we-build-cabins/raw/main/plugin/WeBuildCabinsInstaller.rbxmx**
2. In Studio, open the **Plugins** tab, right-click the **Plugins Folder** button and choose **Open Plugins Folder**.
3. Copy `WeBuildCabinsInstaller.rbxmx` into that folder.
4. Restart Studio. Open your Baseplate and click **Install / Update We Build Cabins** in the **Plugins** tab.
5. Press **Play**.

The plugin source is in `plugin/WeBuildCabinsInstaller.lua`. It tries `install/manifest.json` and the Luau files from `https://raw.githubusercontent.com/mewo010/we-build-cabins/main/...` with `HttpService`. If HTTP is off or offline, it uses the hardcoded file list and built-in sources. Re-running it updates files in place, never duplicates them, and builds the map in the place right away. To update an existing place, run the installer again (paste `install/StudioInstall.lua` or click the plugin button) in the same place; your scripts are replaced in place, and the `WeBuildCabinsWorld` folder is rebuilt without duplicates.

### Optional: offline `.rbxmx` import (no HTTP)

`install/WeBuildCabins.rbxmx` contains all scripts inside the right services. In Studio, right-click **Workspace → Insert from File…** and pick the file. If your Studio nests the imported services in a folder, drag each script into the matching service (`ReplicatedStorage`, `ServerScriptService`, `StarterPlayer → StarterPlayerScripts`, `StarterGui`). The command-bar method above is more reliable and is the recommended way.

More help: [INSTALL.md](INSTALL.md). Studio test checklist: [docs/TESTING.md](docs/TESTING.md).

---

## Controls

| Action | PC | Phone / tablet |
| --- | --- | --- |
| Move / look | WASD + mouse | Left stick + drag screen |
| Swing axe / hammer, reel fish | Left click or **USE** button | **USE** button |
| Interact (accept order, strip, build, rest, fish) | **E** | Tap the prompt |
| Second action (take logs/planks, deliver, cook) | **R** | Tap the prompt |
| Store carried items at the Workbench | **F** | Tap the prompt |
| Tools | **1** Axe/Chainsaw, **2** Hands, **3** Hammer, **4** Fishing Rod | Tap the hotbar slots |
| Guitar notes | **1 2 3 4** while guitar mode is on | Tap the note buttons |
| Close a panel / stop guitar | **Esc** | **CLOSE** button |

The camera is locked to **first person** for gameplay. The only non-first-person view is the slow orbiting camera behind the main menu.

---

## What is in the game

### Main menu
- Big **WE BUILD CABINS** title over a live, slowly rotating camera view of the forest, lake and camp.
- **Play**, **Controls**, **Settings** (music volume, sound effects volume, look sensitivity, music on/off), **Credits**.
- A small "Invite friends" hint.
- Warm wooden/forest style, drawn only with Roblox frames and text.

### The map (built by `MapBuilder.lua` at every server start)
- Sunny Canadian pine forest clearing beside **Moose Lake**, with layered pine trees, rocks, a wooden dock, lanterns and a fishing spot.
- Distant rock cliffs and snow-capped mountains to the north.
- **Order Board / delivery sign** at the end of the spawn path.
- **Workshop area**: workbench with bark-stripping stump, tool rack, saw mill with a big circular blade, and the Workshop Shop stall with awning.
- **Lumber yard** with log piles and plank stacks.
- **Four build plots** with stone foundations: Plot 1 is open, Plot 2 unlocks with the Second Plot upgrade, Plots 3 and 4 show glowing blue blueprint previews.
- **Campfire** with stone ring, flames, light, seat logs, a guitar and a cooking prompt.
- **Rest area** with a tent and a small sauna cabin.
- **Forage**: mushrooms and berry bushes in the forest.
- Bright low-poly colours, terrain grass, Atmosphere, Bloom, SunRays, soft shadows and a 12-minute day-night cycle.

`MapBuilder.Build()` is idempotent: it removes the old `WeBuildCabinsWorld` folder and rebuilds everything cleanly. It also runs at install time, so the camp is visible in Studio before you press Play. Each build step runs in its own `pcall`: if one step fails, the Output shows `[We Build Cabins] Map step '<name>' failed: <reason>`, the rest of the camp still loads, and the game falls back to a plain grass ground or spawn pad when Terrain or the spawn fails. `Bootstrap.server.lua` prints `[We Build Cabins] Server ready.` when the game logic starts.

### Core loop
1. **Accept an order** at the Order Board (press **E**). A stone foundation gets glowing blue blueprint outlines for every part.
2. **Fell pine trees** with the Axe. Each tree takes several hits (4 with the basic axe), with a swing animation, wood chips, a falling-tree animation and dust. It drops **2 raw logs**.
3. **Carry logs** to the Workbench. Base carry limit is **1**; upgrades raise it to 3.
4. **Strip bark** at the Workbench (**E**): progress bar, bark chips, +1 Stripped Log and +1 Bark per log.
5. **Take stripped logs** (**R**) and carry them to a blueprint spot, or saw them at the Saw Mill (**E**) into **2 Planks per log**. Take planks with **R**.
6. **Build**: stand at a glowing blueprint spot and press **E** (or click with the Hammer selected). Each spot takes the listed materials. If a spot costs more than you can carry, you can deliver in several trips; the ghost label shows `delivered/cost`. The real log cabin rises piece by piece with hammer effects.
7. When every part is built, the cabin gets warm window lights, a porch lantern, a smoking stone chimney and a bed inside.
8. **Deliver** at the Order Board (**R** or the Deliver button in the board). The team gets the reward and the next orders unlock. The finished cabin stays as a souvenir until that plot is reused.

### Orders

| Order | Unlocks after | Parts | Raw logs needed | Pines (at 2 logs each) | Reward |
| --- | --- | --- | --- | --- | --- |
| Small Log Cabin | 0 orders | 11 | 14 | 7 | $260 |
| Family Cabin | 1 order | 12 | 14 | 7 | $620 |
| Sauna Cabin | 2 orders | 12 | 15 | 8 | $760 |
| Big Lodge | 3 orders | 13 | 25 | 13 | $1,150 |

Parts include floor, loft deck (Big Lodge), log walls, window wall, door wall with an open door, corner posts, two roof slopes and a ridge beam. The first cabin is tuned for about 5–8 minutes solo; bigger cabins and the full upgrade list are a 30–45 minute progression.

### Upgrades (Workshop Shop, press E at the shop counter)

| Upgrade | Price | Effect | Visible change |
| --- | --- | --- | --- |
| Lantern | $120 | Warm light at night | Lantern on the shop counter, belt lantern in your viewmodel, light on your character |
| Better Axe | $150 | 2 damage per chop (2 hits per pine) | Golden axe head in first person and on the shop wall |
| Faster Saw | $160 + $340 | Saw time ×0.55, then ×0.30 | Glowing saw ring at the Saw Mill |
| Bigger Backpack | $180 + $420 | Carry 2, then 3 items | Backpack on the shop counter; more cargo in your arms |
| Second Plot | $500 | Unlocks Plot 2 for a second order at the same time | Plot 2 lock board disappears |
| Chainsaw | $600 | Fells a pine in one hit, faster swing | Chainsaw replaces the axe in first person; prop on the shop wall |
| Log Stripper | $650 | Strips 1 stored raw log every 5 s | Log Stripper machine appears beside the workshop |
| Automated Mill | $900 | Turns 1 stored stripped log into 2 planks every 5.5 s | Automated Mill machine appears beside the saw |

All upgrades cost **$4,020** in total. Each one changes the world or your first-person tool.

### Rest and life
- **Day-night cycle**: 12 real minutes per full day. The HUD shows the time and phase.
- **Campfire**: walk onto a seat log to sit. Press **E** to rest: time jumps forward (to 07:00 if it is evening/night) and you get **Well Rested** for 180 s, which makes chopping faster. Press **R** to cook raw fish and mushrooms.
- **Guitar**: press **E** at the guitar by the fire. Play four notes with **1 2 3 4** or the on-screen buttons. Everyone nearby hears the notes and sees a note popup.
- **Sauna**: press **E** at the sauna for a 120 s Well Rested bonus.
- **Sleeping**: every finished cabin has a bed inside. Press **E** at the bed to sleep until 07:00 and get Well Rested for 200 s.
- **Fishing**: take the Fishing Rod to the dock, press **E** (or click with the Rod). Wait for the bobber to dip, then press **USE / REEL IN** before the fish escapes. Catch fish to cook at the campfire.
- **Foraging**: pick mushrooms and berries in the forest. They grow back after 30–35 s.

### HUD
- Top left: team money, completed orders, and up to two active order rows with part progress bars.
- Top center: compass arrow and objective text that points to the current step (Order Board, nearest pine, Workbench, Saw Mill, blueprint spot, delivery).
- Top right: clock, day phase and pantry (cooked/raw fish, mushrooms, berries).
- Bottom: resource pill (Logs, Stripped, Planks, Bark), carried-items line with Well Rested badge, four-slot hotbar with drawn icons and number keys, and a **USE** button for mouse and touch.
- Subtle crosshair dot, progress bar for stripping/sawing/building, fishing panel, guitar panel and toast messages.

### Multiplayer
- Shared team stock and money on the server, shared tree health, shared blueprint progress, shared order board.
- Each player has their own tool, carried items, position, food, fishing line and Well Rested timer.
- Server-authoritative RemoteEvents with type, range, busy, cooldown and stock checks. Clients only send requests and draw the UI.
- Works alone in a private server or Studio Play Solo, and with friends in the same server.

### Sound
The game ships **silent** on purpose: no random unverified audio IDs. Fill in your own Roblox audio asset IDs in `src/ReplicatedStorage/Shared/Config.lua` under `Config.Sounds` (for example `Swing = "rbxassetid://1234567890"`). Empty slots are skipped safely. The Settings music toggle and volume sliders work as soon as IDs are added. Visual and text feedback works without any sound.

---

## Project layout

```
we-build-cabins/
├── README.md
├── INSTALL.md
├── default.project.json          Rojo-style project map
├── docs/TESTING.md               Studio test checklist
├── src/
│   ├── ReplicatedStorage/Shared/
│   │   ├── Config.lua            Pure data + rules (orders, upgrades, blueprints, prices)
│   │   └── UI.lua                Shared frame/text UI helpers and sliders
│   ├── ServerScriptService/
│   │   ├── Bootstrap.server.lua  Creates Remotes, builds the map, starts the game
│   │   ├── MapBuilder.lua        Idempotent procedural map (terrain, lake, camp, trees, props)
│   │   ├── CabinModel.lua        Blueprint ghosts, real cabin geometry, lights, smoke, bed
│   │   └── GameService.lua       Server-authoritative gameplay and RemoteEvents
│   ├── StarterPlayerScripts/
│   │   └── ClientMain.client.lua HUD, viewmodel, shop, order board, fishing, guitar, FX
│   └── StarterGui/
│       └── MainMenu.client.lua   Main menu, live orbit camera, controls, settings, credits
├── install/
│   ├── StudioInstall.lua         Command-bar installer (generated, self-contained)
│   ├── WeBuildCabins.rbxmx       Offline model with scripts in services (generated)
│   └── manifest.json             File list used by the plugin
├── plugin/
│   ├── WeBuildCabinsInstaller.lua    Studio plugin source (generated, GitHub + fallback)
│   └── WeBuildCabinsInstaller.rbxmx  Plugin file to copy into the Plugins folder
├── scripts/
│   ├── build_installers.mjs      Rebuilds install/ and plugin/ from src/
│   ├── validate_luau.mjs         Compiles all Luau + static checks
│   ├── test_installer.mjs        Runs the installer against a mock Studio tree
│   └── templates/                Installer core and bootstraps
└── tests/
    └── logic_tests.luau          Pure logic tests (orders, prices, carry, upgrades)
```

Server/client split: the server owns all state and world changes. The client never changes team stock, money, tree health or blueprint progress directly. `Config.lua` is shared and free of Roblox APIs so it can be tested with the Luau CLI.

---

## Rebuilding and testing

The generated installers are built from `src/`:

```bash
node scripts/build_installers.mjs
```

Checks used for this release:

```bash
luau tests/logic_tests.luau
LUAU_BIN=/path/to/luau-compile node scripts/validate_luau.mjs
node scripts/test_installer.mjs
python3 scripts/verify_rbxmx.py
```

- `tests/logic_tests.luau`: 556 checks for orders, blueprint part counts, resource totals, carry limits, upgrade prices and purchase rules, axe/saw tuning and unlock rules.
- `scripts/validate_luau.mjs`: compiles every `.lua` file with the official Luau compiler, checks RemoteEvent names, embedded installer copies, required files and first-person settings.
- `scripts/test_installer.mjs`: runs the installer core twice against a mock Studio tree to prove it is idempotent.
- `scripts/verify_rbxmx.py`: parses both `.rbxmx` files as XML and checks the scripts are inside the right services.

---

## What was not tested

Roblox Studio was **not** available while this project was built, so the game was not played in Studio. The Luau compiler, static checks, logic tests, installer mock test and XML checks pass, but these still need a first Studio play test:

- Any Luau runtime error that only appears with real Roblox APIs (for example a property name or service behaviour).
- GUI placement and text fit on different screen sizes, especially phones.
- First-person viewmodel pose, swing feel, camera and physics feel.
- Terrain lake shape, tree placement and lighting look.
- Multiplayer timing with two or more real players.

Use [docs/TESTING.md](docs/TESTING.md) as the checklist. If Studio shows an error, note the script name and line number from the Output window.

---

## Credits

- Inspired by **We Build Cabins** by Project Zima and Polden Publishing (Steam). This is a free fan-made Roblox project and is not affiliated with them.
- Roblox edition built for **Mewo010**.
- All code, map generation, models and UI are original and generated by the scripts in this repository.
