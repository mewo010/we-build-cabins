# Install We Build Cabins in Roblox Studio

**Repository:** https://github.com/mewo010/we-build-cabins

## Fastest way: Command Bar (about 2 minutes)

1. Open **Roblox Studio** → **New** → **Baseplate**.
2. Click **View** → turn on **Command Bar**.
3. Open this link in your browser:
   https://raw.githubusercontent.com/mewo010/we-build-cabins/main/install/StudioInstall.lua
4. Select all (**Ctrl+A**) and copy (**Ctrl+C**).
5. Click the Studio **Command Bar**, paste (**Ctrl+V**) and press **Enter**.
6. Wait for the Output message:
   `[We Build Cabins] Installed 8 files ... plus Remotes ...`
7. Press **Play** (F5). Click **PLAY** on the main menu.
8. Invite friends from the Roblox menu. They join the same server and help build.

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
- **World is missing or flat:** make sure `Bootstrap` is a **Script** in `ServerScriptService` and `MapBuilder`, `CabinModel`, `GameService` are **ModuleScripts** there.
- **Plugin does nothing:** the plugin needs internet for GitHub updates, but it still installs from its built-in copy. Check the Output window for `[We Build Cabins]`.
- **No sound:** this is normal. Add your own audio IDs in `Config.Sounds` (see README).

Test checklist: [docs/TESTING.md](docs/TESTING.md).
