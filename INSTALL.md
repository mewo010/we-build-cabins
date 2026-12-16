# Install We Build Cabins in Roblox Studio

**Repository:** https://github.com/mewo010/we-build-cabins

## Fastest way: Command Bar (about 2 minutes)

1. Open **Roblox Studio** → **New** → **Baseplate**.
2. Click **View** → turn on **Command Bar**.
3. Open this link in your browser:
   https://raw.githubusercontent.com/mewo010/we-build-cabins/main/install/StudioInstall.lua
4. Select all (**Ctrl+A**) and copy (**Ctrl+C**).
5. Click the Studio **Command Bar**, paste (**Ctrl+V**) and press **Enter**.
6. Wait for the Output messages:
   `[We Build Cabins] Installed 8 files ... plus Remotes ...`
   `[We Build Cabins] Map built in this place (... parts). Press Play (F5) to start.`
   `[We Build Cabins] Map ready: ... parts, ... build steps OK.`
   The camp (forest, lake, workshop, plots) now appears in the Studio view. Save the place to keep it.
7. Press **Play** (F5). The server builds the map again in the running game (the Output shows `[We Build Cabins] Server ready.`). Click **PLAY** on the main menu.
8. Invite friends from the Roblox menu. They join the same server and help build.

## Update an existing place (for example, after a fix)

Do **not** delete scripts by hand. Just run the installer again in the same place:

1. Copy `install/StudioInstall.lua` again (Ctrl+A, Ctrl+C) — or click the plugin button **Install / Update We Build Cabins** if you use the plugin.
2. Paste it into the Command Bar and press **Enter**.
3. The installer replaces the 8 scripts in place (same names, same services), recreates `Remotes`, and rebuilds the `WeBuildCabinsWorld` folder. No duplicates are created. The rest of your place is not touched; Terrain is refilled with the grass plateau, lake and water.
4. Press **Play** (F5). The Output must show `[We Build Cabins] Server ready.` before you click **PLAY**.

One-line alternative (only if `loadstring` works in your Studio):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/mewo010/we-build-cabins/main/install/StudioInstall.lua"))()
```

If the one-line version errors, use the copy-paste steps.

## Optional: Plugins-tab button

1. Download https://github.com/mewo010/we-build-cabins/raw/main/plugin/WeBuildCabinsInstaller.rbxmx
2. In Studio: **Plugins** tab → right-click **Plugins Folder** → **Open Plugins Folder**.
3. Copy `WeBuildCabinsInstaller.rbxmx` into that folder.
4. Restart Studio, open your Baseplate, and click **Install / Update We Build Cabins** in the **Plugins** tab.
5. Press **Play**.

The plugin fetches the latest files from GitHub raw. If HTTP is off or you are offline, it uses its built-in copy. Run it again any time to update; it replaces files instead of duplicating them.

## Optional: offline `.rbxmx`

1. Download https://github.com/mewo010/we-build-cabins/raw/main/install/WeBuildCabins.rbxmx
2. In Studio, right-click **Workspace** → **Insert from File…** → choose the file.
3. If the services arrive inside a folder, move the scripts into the matching services:
   - `ReplicatedStorage/Shared/Config`, `UI`
   - `ServerScriptService/Bootstrap`, `MapBuilder`, `CabinModel`, `GameService`
   - `StarterPlayer/StarterPlayerScripts/ClientMain`
   - `StarterGui/MainMenu`
4. Press **Play**.

## If something goes wrong

- **No Output message:** make sure the whole `StudioInstall.lua` file was pasted, then press Enter in the Command Bar again.
- **Menu does not appear:** check the Output window for a red error. Make sure `MainMenu` is a **LocalScript** in `StarterGui`.
- **World is missing or flat:** re-run the installer (see "Update an existing place" above). It now builds the map at install time and prints `Map ready` or `Map step '<name>' failed: <reason>`. Press Play and check Output for `[We Build Cabins] Server ready.` If a build step fails, the rest of the camp still loads on a simpler layout, with a plain grass ground and stone spawn pad as fallbacks.
- **Menu appears but PLAY does nothing:** the server did not finish starting. Open the Output window and read the red error and the `[We Build Cabins]` lines; send them to the developer.
- **Plugin does nothing:** the plugin needs internet for GitHub updates, but it still installs from its built-in copy. Check the Output window for `[We Build Cabins]`.
- **No sound:** this is normal. Add your own audio IDs in `Config.Sounds` (see README).

Test checklist: [docs/TESTING.md](docs/TESTING.md).
