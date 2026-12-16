--!nonstrict
-- Server startup: build the map, ensure Remotes exist, start the game service.
-- Every stage uses pcall so one failure cannot stop the whole game. Read the
-- Output window for lines that start with [We Build Cabins].

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

print("[We Build Cabins] Server starting...")

-- First person is forced for every player.
StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
pcall(function()
	StarterPlayer.CameraMinZoomDistance = 0.5
	StarterPlayer.CameraMaxZoomDistance = 0.5
end)

-- Ensure every RemoteEvent exists before any server or client script uses it.
-- Existing events are kept, so the installer can pre-create them safely.
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes or not remotes:IsA("Folder") then
	if remotes then
		remotes:Destroy()
	end
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end
local eventNames = {
	-- Client -> server
	"PlayerReady",
	"SetTool",
	"PrimaryAction",
	"AcceptOrder",
	"Deliver",
	"BuyUpgrade",
	"PlayNote",
	-- Server -> client
	"State",
	"Notify",
	"Fx",
}
for _, name in ipairs(eventNames) do
	local existing = remotes:FindFirstChild(name)
	if not existing or not existing:IsA("RemoteEvent") then
		if existing then
			existing:Destroy()
		end
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = remotes
	end
end

-- 1. Build the map. MapBuilder.Build() already wraps each build step in pcall
-- and prints the exact failing step. This pcall catches module load errors.
local MapBuilder = nil
local loadOk, loadResult = pcall(function()
	return require(script.Parent:WaitForChild("MapBuilder"))
end)
if loadOk then
	MapBuilder = loadResult
else
	warn("[We Build Cabins] Could not load MapBuilder: " .. tostring(loadResult))
end

local world = nil
if MapBuilder then
	local mapOk, mapResult = pcall(function()
		return MapBuilder.Build()
	end)
	if mapOk and mapResult then
		world = mapResult
	else
		warn("[We Build Cabins] MapBuilder.Build() stopped with an error: " .. tostring(mapResult))
		warn("[We Build Cabins] Building a simple fallback camp on the baseplate instead...")
		local fallbackOk, fallbackWorld = pcall(function()
			return MapBuilder.BuildFallback()
		end)
		if fallbackOk and fallbackWorld then
			world = fallbackWorld
			print("[We Build Cabins] Fallback camp is ready on the baseplate. Some map props may be missing.")
		else
			warn("[We Build Cabins] Fallback camp failed: " .. tostring(fallbackWorld))
		end
	end
end

if not world then
	-- Last resort: an empty folder so the player can still walk on the baseplate.
	local existing = workspace:FindFirstChild("WeBuildCabinsWorld")
	if existing and existing:IsA("Folder") then
		world = existing
	else
		world = Instance.new("Folder")
		world.Name = "WeBuildCabinsWorld"
		world.Parent = workspace
	end
	for _, name in ipairs({ "Stations", "Props", "Pickups", "Plots", "Trees", "Forage" }) do
		if not world:FindFirstChild(name) then
			local folder = Instance.new("Folder")
			folder.Name = name
			folder.Parent = world
		end
	end
end

-- 2. Start the game logic. If this fails, the HUD and building are off, but the
-- player can still walk around and the error is readable in Output.
local gameOk, gameErr = pcall(function()
	local GameService = require(script.Parent:WaitForChild("GameService"))
	GameService.Start(world)
end)
if gameOk then
	print("[We Build Cabins] Server ready. Click PLAY on the main menu.")
else
	warn("[We Build Cabins] Game logic failed to start: " .. tostring(gameErr))
	warn("[We Build Cabins] You can still walk around, but orders and building are off. Read the lines above for the cause.")
end
