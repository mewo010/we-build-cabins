--!nonstrict
-- Server startup: build the map, ensure Remotes exist, start the game service.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local GameService = require(script.Parent:WaitForChild("GameService"))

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

local world = MapBuilder.Build()
GameService.Start(world)
