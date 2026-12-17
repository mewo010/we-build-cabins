--!nonstrict
-- We Build Cabins - client: HUD, viewmodel, shop, order board, fishing, guitar and effects.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Config"))
local UI = require(shared:WaitForChild("UI"))

local remotes = ReplicatedStorage:WaitForChild("Remotes", 45)
if not remotes then
	warn("[We Build Cabins] Remotes folder did not appear. The server script may not be installed correctly.")
	return
end
local stateRemote = remotes:WaitForChild("State")
local notifyRemote = remotes:WaitForChild("Notify")
local fxRemote = remotes:WaitForChild("Fx")
local setToolRemote = remotes:WaitForChild("SetTool")
local primaryActionRemote = remotes:WaitForChild("PrimaryAction")
local acceptOrderRemote = remotes:WaitForChild("AcceptOrder")
local deliverRemote = remotes:WaitForChild("Deliver")
local buyUpgradeRemote = remotes:WaitForChild("BuyUpgrade")
local playNoteRemote = remotes:WaitForChild("PlayNote")

-- Client state ---------------------------------------------------------------
local myState = nil
local myInfo = nil
local inGame = player:GetAttribute("WBC_InGame") == true
local selectedTool = "Axe"
local lastToolClick = -10
local modal = nil
local guitarMode = false
local guitarToken = 0
local fishingActive = false
local fishingToken = 0
local toasts = {}

-- Forward declarations for functions and viewmodel state used by early button callbacks.
local updateHotbarSelection
local rebuildViewModel
local setModal
local setFishingPhase
local viewKey = ""
local toolModel = nil
local swingStart = -1
local swingDuration = 0.36
local currentSwingX = -68
local DebrisAdd

local function getMyInfo()
	return myInfo
end

local function getTeam()
	if myState and myState.team then
		return myState.team
	end
	return { logs = 0, bark = 0, stripped = 0, planks = 0, money = 0 }
end

local function getUpgrades()
	if myState and myState.upgrades then
		return myState.upgrades
	end
	return Config.NewUpgrades()
end

-- Settings and optional sounds -------------------------------------------------
local function getMusicVolume()
	return player:GetAttribute("WBC_MusicVolume") or Config.DefaultSettings.MusicVolume
end
local function getSfxVolume()
	return player:GetAttribute("WBC_SfxVolume") or Config.DefaultSettings.SfxVolume
end

local musicSound = nil
local function refreshMusic()
	local id = Config.Sounds.Music
	local volume = getMusicVolume()
	if type(id) ~= "string" or id == "" or volume <= 0.001 then
		if musicSound then
			musicSound:Destroy()
			musicSound = nil
		end
		return
	end
	if not musicSound then
		musicSound = Instance.new("Sound")
		musicSound.Name = "WBC_Music"
		musicSound.Looped = true
		musicSound.SoundId = id
		musicSound.Parent = SoundService
		musicSound:Play()
	end
	musicSound.Volume = math.clamp(volume * 0.6, 0, 10)
end

local function playSfx(name, volumeScale)
	local id = Config.Sounds[name]
	if type(id) ~= "string" or id == "" then
		return
	end
	local volume = getSfxVolume() * (volumeScale or 1)
	if volume <= 0.001 then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = math.clamp(volume, 0, 10)
	sound.PlaybackSpeed = (Config.SoundPitch and Config.SoundPitch[name]) or 1
	sound.Parent = SoundService
	sound:Play()
	task.delay(8, function()
		if sound then
			sound:Destroy()
		end
	end)
end

UserInputService.MouseDeltaSensitivity = math.clamp(player:GetAttribute("WBC_Sensitivity") or 1, 0.2, 3)
player:GetAttributeChangedSignal("WBC_Sensitivity"):Connect(function()
	UserInputService.MouseDeltaSensitivity = math.clamp(player:GetAttribute("WBC_Sensitivity") or 1, 0.2, 3)
end)
player:GetAttributeChangedSignal("WBC_MusicVolume"):Connect(refreshMusic)
refreshMusic()

-- HUD --------------------------------------------------------------------------
local hudGui = Instance.new("ScreenGui")
hudGui.Name = "WBC_HUD"
hudGui.ResetOnSpawn = false
hudGui.IgnoreGuiInset = true
hudGui.DisplayOrder = 10
hudGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hudGui.Enabled = inGame
hudGui.Parent = playerGui

-- Top left: team money and orders.
local topLeft = UI.Panel(hudGui, {
	Name = "TopLeft",
	Position = UDim2.fromOffset(16, 16),
	Size = UDim2.fromOffset(346, 206),
	BackgroundTransparency = 0.1,
})
local moneyLabel = UI.Label(topLeft, {
	Name = "Money",
	Position = UDim2.fromOffset(16, 10),
	Size = UDim2.new(1, -32, 0, 34),
	Text = "TEAM FUNDS   $0",
	Font = UI.Fonts.Title,
	TextSize = 26,
	TextColor3 = UI.Colors.Amber,
})
local ordersCountLabel = UI.Label(topLeft, {
	Name = "OrdersCount",
	Position = UDim2.fromOffset(16, 44),
	Size = UDim2.new(1, -32, 0, 20),
	Text = "Orders completed: 0",
	Font = UI.Fonts.Body,
	TextSize = 14,
	TextColor3 = UI.Colors.Muted,
})
local orderRows = {}
for i = 1, 2 do
	local row = UI.Panel(topLeft, {
		Name = "OrderRow" .. tostring(i),
		Position = UDim2.fromOffset(12, 70 + (i - 1) * 62),
		Size = UDim2.new(1, -24, 0, 56),
		BackgroundColor3 = UI.Colors.PanelLight,
		BackgroundTransparency = 0.2,
		Visible = false,
	})
	local title = UI.Label(row, {
		Name = "Title",
		Position = UDim2.fromOffset(10, 5),
		Size = UDim2.new(1, -20, 0, 24),
		Text = "",
		Font = UI.Fonts.Heading,
		TextSize = 14,
		TextColor3 = UI.Colors.Cream,
	})
	local bar = UI.ProgressBar(row, {
		Name = "Bar",
		Position = UDim2.fromOffset(10, 34),
		Size = UDim2.new(1, -20, 0, 11),
		FillColor = UI.Colors.Leaf,
	})
	orderRows[i] = { row = row, title = title, bar = bar }
end

-- Top center: compass and objective.
local compass = UI.Panel(hudGui, {
	Name = "Compass",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.fromOffset(410, 68),
	BackgroundTransparency = 0.12,
})
local compassArrow = UI.Label(compass, {
	Name = "Arrow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(40, 34),
	Size = UDim2.fromOffset(52, 52),
	Text = "▲",
	Font = UI.Fonts.Heading,
	TextSize = 40,
	TextColor3 = UI.Colors.Amber,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Center,
	Rotation = 0,
})
local compassTitle = UI.Label(compass, {
	Name = "Title",
	Position = UDim2.fromOffset(78, 10),
	Size = UDim2.new(1, -92, 0, 26),
	Text = "Loading camp...",
	Font = UI.Fonts.Heading,
	TextSize = 16,
	TextColor3 = UI.Colors.Cream,
	TextTruncate = Enum.TextTruncate.AtEnd,
})
local compassSub = UI.Label(compass, {
	Name = "Sub",
	Position = UDim2.fromOffset(78, 36),
	Size = UDim2.new(1, -92, 0, 22),
	Text = "",
	Font = UI.Fonts.Body,
	TextSize = 14,
	TextColor3 = UI.Colors.Muted,
})

-- Top right: time, day phase, pantry.
local topRight = UI.Panel(hudGui, {
	Name = "TopRight",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 16),
	Size = UDim2.fromOffset(236, 98),
	BackgroundTransparency = 0.12,
})
local clockLabel = UI.Label(topRight, {
	Name = "Clock",
	Position = UDim2.fromOffset(14, 8),
	Size = UDim2.fromOffset(110, 32),
	Text = "10:00",
	Font = UI.Fonts.Heading,
	TextSize = 26,
	TextColor3 = UI.Colors.Cream,
})
local phaseLabel = UI.Label(topRight, {
	Name = "Phase",
	Position = UDim2.fromOffset(124, 15),
	Size = UDim2.new(1, -138, 0, 22),
	Text = "Daytime",
	Font = UI.Fonts.Heading,
	TextSize = 14,
	TextColor3 = UI.Colors.Amber,
	TextXAlignment = Enum.TextXAlignment.Right,
})
local pantryLabel = UI.Label(topRight, {
	Name = "Pantry",
	Position = UDim2.fromOffset(14, 46),
	Size = UDim2.new(1, -28, 0, 44),
	Text = "Pantry: empty",
	Font = UI.Fonts.Body,
	TextSize = 13,
	TextColor3 = UI.Colors.Muted,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
})

-- Bottom resource pill, carried label and progress bar.
local resourcePill = UI.Panel(hudGui, {
	Name = "ResourcePill",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -134),
	Size = UDim2.fromOffset(580, 38),
	BackgroundTransparency = 0.12,
})
local resourceLabels = {}
for i, info in ipairs({
	{ key = "logs", label = "Logs", color = Color3.fromRGB(232, 190, 132) },
	{ key = "stripped", label = "Stripped", color = Color3.fromRGB(250, 222, 168) },
	{ key = "planks", label = "Planks", color = Color3.fromRGB(214, 176, 122) },
	{ key = "bark", label = "Bark", color = Color3.fromRGB(172, 132, 100) },
}) do
	local lbl = UI.Label(resourcePill, {
		Name = info.key,
		Position = UDim2.new((i - 1) / 4, 0, 0, 0),
		Size = UDim2.new(1 / 4, 0, 1, 0),
		Text = info.label .. " 0",
		Font = UI.Fonts.Heading,
		TextSize = 15,
		TextColor3 = info.color,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	resourceLabels[info.key] = lbl
end

local carriedLabel = UI.Label(hudGui, {
	Name = "Carried",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -98),
	Size = UDim2.fromOffset(600, 26),
	Text = "Carrying: nothing (0/1)",
	Font = UI.Fonts.Heading,
	TextSize = 16,
	TextColor3 = UI.Colors.Cream,
	TextXAlignment = Enum.TextXAlignment.Center,
})
UI.Stroke(carriedLabel, Color3.fromRGB(20, 14, 10), 2, 0.35)

-- Hotbar.
local hotbarHolder = UI.Create("Frame", {
	Name = "Hotbar",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.fromOffset(296, 78),
	Parent = hudGui,
})
local hotbarSlots = {}

local function drawSlotIcon(iconFrame, toolId)
	if toolId == "Axe" then
		UI.Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(178, 122, 70),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(7, 34),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(26, 20),
			Rotation = 32,
			Parent = iconFrame,
		})
		UI.Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(208, 214, 222),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(26, 12),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(34, 9),
			Rotation = 32,
			Parent = iconFrame,
		})
	elseif toolId == "Hands" then
		for _, dx in ipairs({ 17, 35 }) do
			local palm = UI.Create("Frame", {
				BackgroundColor3 = Color3.fromRGB(238, 202, 162),
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(15, 22),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(dx, 21),
				Parent = iconFrame,
			})
			UI.Corner(palm, 5)
			UI.Create("Frame", {
				BackgroundColor3 = Color3.fromRGB(84, 142, 92),
				BorderSizePixel = 0,
				Size = UDim2.fromOffset(16, 11),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(dx, 35),
				Parent = iconFrame,
			})
		end
	elseif toolId == "Hammer" then
		UI.Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(178, 122, 70),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(7, 34),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(26, 20),
			Rotation = 28,
			Parent = iconFrame,
		})
		UI.Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(196, 202, 210),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(28, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(34, 8),
			Rotation = 28,
			Parent = iconFrame,
		})
	elseif toolId == "Rod" then
		UI.Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(222, 188, 134),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(4, 40),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(28, 20),
			Rotation = 38,
			Parent = iconFrame,
		})
		UI.Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(235, 235, 235),
			BorderSizePixel = 0,
			BackgroundTransparency = 0.25,
			Size = UDim2.fromOffset(2, 18),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(43, 24),
			Parent = iconFrame,
		})
		UI.Create("Frame", {
			BackgroundColor3 = Color3.fromRGB(224, 82, 70),
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(7, 7),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(43, 34),
			Parent = iconFrame,
		})
	end
end

for i, tool in ipairs(Config.Tools) do
	local slot = UI.Button(hotbarHolder, {
		Name = "Slot" .. tostring(i),
		Position = UDim2.fromOffset(4 + (i - 1) * 74, 2),
		Size = UDim2.fromOffset(66, 74),
		BackgroundColor3 = UI.Colors.PanelLight,
		Text = "",
		Radius = 12,
	})
	slot:SetAttribute("Radius", 12)
	local stroke = UI.Stroke(slot, UI.Colors.Wood, 2.5, 0.05)
	local iconFrame = UI.Create("Frame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(56, 44),
		Position = UDim2.fromOffset(5, 6),
		Parent = slot,
	})
	drawSlotIcon(iconFrame, tool.id)
	local keyLabel = UI.Label(slot, {
		Name = "Key",
		Position = UDim2.fromOffset(6, 3),
		Size = UDim2.fromOffset(22, 18),
		Text = tool.key,
		Font = UI.Fonts.Heading,
		TextSize = 13,
		TextColor3 = UI.Colors.Amber,
	})
	local titleLabel = UI.Label(slot, {
		Name = "ToolName",
		Position = UDim2.fromOffset(0, 51),
		Size = UDim2.fromOffset(66, 18),
		Text = tool.name,
		Font = UI.Fonts.Heading,
		TextSize = 12,
		TextColor3 = UI.Colors.Cream,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	hotbarSlots[i] = { button = slot, stroke = stroke, title = titleLabel, key = keyLabel, tool = tool }
	slot.MouseButton1Click:Connect(function()
		if guitarMode or modal then
			return
		end
		lastToolClick = os.clock()
		selectedTool = tool.id
		setToolRemote:FireServer(tool.id)
		viewKey = ""
		rebuildViewModel()
		updateHotbarSelection()
		swingStart = -1
		playSfx("Click", 0.6)
	end)
end

-- USE button (mouse or touch).
local useButton = UI.Button(hudGui, {
	Name = "UseButton",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -26, 1, -24),
	Size = UDim2.fromOffset(126, 92),
	Text = "USE",
	Font = UI.Fonts.Title,
	TextSize = 26,
	BackgroundColor3 = Color3.fromRGB(214, 130, 44),
	Radius = 24,
})
useButton:SetAttribute("Radius", 24)
UI.Stroke(useButton, Color3.fromRGB(255, 214, 140), 2.5, 0.1)
UI.Label(useButton, {
	Name = "Hint",
	Position = UDim2.new(0, 0, 1, -24),
	Size = UDim2.new(1, 0, 0, 18),
	Text = "Swing  •  Reel",
	Font = UI.Fonts.Body,
	TextSize = 12,
	TextColor3 = UI.Colors.Cream,
	TextXAlignment = Enum.TextXAlignment.Center,
})

-- Crosshair dot.
local crosshair = UI.Create("Frame", {
	Name = "Crosshair",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(5, 5),
	BackgroundColor3 = UI.Colors.Cream,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Parent = hudGui,
})
UI.Corner(crosshair, 3)
UI.Stroke(crosshair, Color3.fromRGB(20, 14, 10), 1.5, 0.3)

-- Progress panel.
local progressPanel = UI.Panel(hudGui, {
	Name = "Progress",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -180),
	Size = UDim2.fromOffset(440, 56),
	BackgroundTransparency = 0.08,
	Visible = false,
})
local progressLabel = UI.Label(progressPanel, {
	Name = "Label",
	Position = UDim2.fromOffset(14, 5),
	Size = UDim2.new(1, -28, 0, 22),
	Text = "",
	Font = UI.Fonts.Heading,
	TextSize = 15,
	TextColor3 = UI.Colors.Cream,
	TextXAlignment = Enum.TextXAlignment.Center,
})
local progressBar, progressFill = UI.ProgressBar(progressPanel, {
	Name = "Bar",
	Position = UDim2.fromOffset(16, 32),
	Size = UDim2.new(1, -32, 0, 13),
	FillColor = UI.Colors.Amber,
})

-- Fishing panel.
local fishingPanel = UI.Panel(hudGui, {
	Name = "Fishing",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -180),
	Size = UDim2.fromOffset(470, 50),
	BackgroundColor3 = Color3.fromRGB(26, 54, 74),
	BackgroundTransparency = 0.08,
	Visible = false,
})
local fishingLabel = UI.Label(fishingPanel, {
	Name = "Label",
	Position = UDim2.fromOffset(12, 4),
	Size = UDim2.new(1, -24, 1, -8),
	Text = "",
	Font = UI.Fonts.Heading,
	TextSize = 16,
	TextColor3 = UI.Colors.Cream,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextWrapped = true,
})

-- Guitar panel.
local guitarPanel = UI.Panel(hudGui, {
	Name = "Guitar",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -180),
	Size = UDim2.fromOffset(580, 108),
	BackgroundColor3 = Color3.fromRGB(56, 34, 22),
	BackgroundTransparency = 0.06,
	Visible = false,
})
local guitarTitle = UI.Label(guitarPanel, {
	Name = "Title",
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 0, 24),
	Text = "CAMPFIRE GUITAR  —  tap a note or press 1 2 3 4  (Esc to stop)",
	Font = UI.Fonts.Heading,
	TextSize = 15,
	TextColor3 = UI.Colors.Amber,
	TextXAlignment = Enum.TextXAlignment.Center,
})
local guitarButtons = {}
for i = 1, 4 do
	local noteButton = UI.Button(guitarPanel, {
		Name = "Note" .. tostring(i),
		Position = UDim2.fromOffset(103 + (i - 1) * 96, 42),
		Size = UDim2.fromOffset(88, 52),
		Text = tostring(i) .. "  ♪",
		Font = UI.Fonts.Heading,
		TextSize = 22,
		BackgroundColor3 = UI.Colors.Wood,
		Radius = 12,
	})
	noteButton:SetAttribute("Radius", 12)
	guitarButtons[i] = noteButton
end

-- Round notes popup.
local notePopup = UI.Label(hudGui, {
	Name = "NotePopup",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -296),
	Size = UDim2.fromOffset(440, 36),
	Text = "",
	Font = UI.Fonts.Title,
	TextSize = 28,
	TextColor3 = UI.Colors.Amber,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextTransparency = 1,
})

-- Toast area under the compass.
local toastContainer = UI.Create("Frame", {
	Name = "Toasts",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 90),
	Size = UDim2.fromOffset(560, 220),
	Parent = hudGui,
})

local function showToast(text, kind, duration)
	local color = Color3.fromRGB(40, 32, 24)
	if kind == "good" then
		color = Color3.fromRGB(38, 82, 52)
	elseif kind == "warn" then
		color = Color3.fromRGB(96, 46, 34)
	end
	local toast = UI.Panel(toastContainer, {
		Name = "Toast",
		Size = UDim2.new(1, 0, 0, 38),
		Position = UDim2.new(0, 0, 0, #toasts * 42),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.07,
	})
	local label = UI.Label(toast, {
		Size = UDim2.new(1, -22, 1, -4),
		Position = UDim2.fromOffset(11, 2),
		Text = text,
		Font = UI.Fonts.Heading,
		TextSize = 14,
		TextColor3 = UI.Colors.Cream,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true,
	})
	toasts[#toasts + 1] = toast
	while #toasts > 4 do
		local oldest = table.remove(toasts, 1)
		if oldest then
			oldest:Destroy()
		end
	end
	task.delay(duration or 4.2, function()
		if not toast or not toast.Parent then
			return
		end
		TweenService:Create(toast, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		task.wait(0.32)
		local idx = table.find(toasts, toast)
		if idx then
			table.remove(toasts, idx)
		end
		toast:Destroy()
	end)
end

local progressToken = 0
local progressTween = nil
local function showProgress(label, duration)
	progressToken += 1
	local token = progressToken
	progressPanel.Visible = true
	progressLabel.Text = label or "Working..."
	progressFill.Size = UDim2.fromScale(0, 1)
	if progressTween then
		progressTween:Cancel()
	end
	progressTween = TweenService:Create(progressFill, TweenInfo.new(math.max(0.1, duration or 1), Enum.EasingStyle.Linear), {
		Size = UDim2.fromScale(1, 1),
	})
	progressTween:Play()
	task.delay((duration or 1) + 0.3, function()
		if progressToken == token then
			progressPanel.Visible = false
		end
	end)
end

-- Shop and Order Board overlays ------------------------------------------------
local function makeOverlay(name)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.Parent = playerGui

	local backdrop = UI.Create("TextButton", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 5, 4),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = gui,
	})
	local panel = UI.Panel(gui, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -48, 1, -56),
		BackgroundTransparency = 0.03,
	})
	UI.Create("UISizeConstraint", {
		MaxSize = Vector2.new(800, 620),
		MinSize = Vector2.new(320, 260),
		Parent = panel,
	})
	return gui, backdrop, panel
end

-- Shop UI -----------------------------------------------------------------------
local shopGui, shopBackdrop, shopPanel = makeOverlay("WBC_Shop")
do
	local _ = shopBackdrop
end
UI.Label(shopPanel, {
	Name = "Heading",
	Position = UDim2.fromOffset(24, 14),
	Size = UDim2.fromOffset(360, 40),
	Text = "WORKSHOP SHOP",
	Font = UI.Fonts.Title,
	TextSize = 32,
	TextColor3 = UI.Colors.Amber,
})
local shopMoneyLabel = UI.Label(shopPanel, {
	Name = "Funds",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 20),
	Size = UDim2.fromOffset(230, 28),
	Text = "Funds: $0",
	Font = UI.Fonts.Heading,
	TextSize = 20,
	TextColor3 = UI.Colors.Cream,
	TextXAlignment = Enum.TextXAlignment.Right,
})
local shopScroll = Instance.new("ScrollingFrame")
shopScroll.Name = "Upgrades"
shopScroll.BackgroundTransparency = 1
shopScroll.BorderSizePixel = 0
shopScroll.Position = UDim2.new(0, 14, 0, 64)
shopScroll.Size = UDim2.new(1, -28, 1, -132)
shopScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
shopScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
shopScroll.ScrollBarThickness = 8
shopScroll.ScrollBarImageColor3 = UI.Colors.WoodLight
shopScroll.Parent = shopPanel
local shopClose = UI.Button(shopPanel, {
	Name = "Close",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.fromOffset(200, 42),
	Text = "CLOSE",
	Font = UI.Fonts.Heading,
	TextSize = 19,
	BackgroundColor3 = UI.Colors.Wood,
})

-- Order Board UI ------------------------------------------------------------------
local ordersGui, ordersBackdrop, ordersPanel = makeOverlay("WBC_Orders")
do
	local _ = ordersBackdrop
end
UI.Label(ordersPanel, {
	Name = "Heading",
	Position = UDim2.fromOffset(24, 14),
	Size = UDim2.fromOffset(400, 40),
	Text = "ORDER BOARD",
	Font = UI.Fonts.Title,
	TextSize = 32,
	TextColor3 = UI.Colors.Amber,
})
UI.Label(ordersPanel, {
	Name = "Sub",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 22),
	Size = UDim2.fromOffset(260, 26),
	Text = "Accept a cabin order for a free plot",
	Font = UI.Fonts.Body,
	TextSize = 14,
	TextColor3 = UI.Colors.Muted,
	TextXAlignment = Enum.TextXAlignment.Right,
})
local ordersBanner = Instance.new("Frame")
ordersBanner.Name = "DeliverBanner"
ordersBanner.BackgroundTransparency = 1
ordersBanner.Position = UDim2.new(0, 16, 0, 62)
ordersBanner.Size = UDim2.new(1, -32, 0, 50)
ordersBanner.Parent = ordersPanel
local ordersScroll = Instance.new("ScrollingFrame")
ordersScroll.Name = "Orders"
ordersScroll.BackgroundTransparency = 1
ordersScroll.BorderSizePixel = 0
ordersScroll.Position = UDim2.new(0, 14, 0, 118)
ordersScroll.Size = UDim2.new(1, -28, 1, -188)
ordersScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ordersScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ordersScroll.ScrollBarThickness = 8
ordersScroll.ScrollBarImageColor3 = UI.Colors.WoodLight
ordersScroll.Parent = ordersPanel
local ordersClose = UI.Button(ordersPanel, {
	Name = "Close",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.fromOffset(200, 42),
	Text = "CLOSE",
	Font = UI.Fonts.Heading,
	TextSize = 19,
	BackgroundColor3 = UI.Colors.Wood,
})

local function clearScrolling(frame)
	for _, child in ipairs(frame:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function refreshShop()
	if not shopGui.Enabled then
		return
	end
	clearScrolling(shopScroll)
	local team = getTeam()
	local upgrades = getUpgrades()
	shopMoneyLabel.Text = "Funds: $" .. tostring(team.money)
	for i, id in ipairs(Config.UpgradeOrder) do
		local def = Config.Upgrades[id]
		local level = Config.GetUpgradeLevel(upgrades, id)
		local maxed = level >= def.maxLevel
		local cost = Config.GetUpgradeCost(upgrades, id)
		local canBuy = (not maxed) and team.money >= (cost or 0)
		local card = UI.Panel(shopScroll, {
			Name = id,
			Position = UDim2.fromOffset(4, (i - 1) * 98 + 4),
			Size = UDim2.new(1, -14, 0, 90),
			BackgroundColor3 = UI.Colors.PanelLight,
			BackgroundTransparency = 0.08,
		})
		UI.Label(card, {
			Name = "Title",
			Position = UDim2.fromOffset(14, 8),
			Size = UDim2.new(1, -190, 0, 26),
			Text = def.name .. "   (Lv " .. level .. "/" .. def.maxLevel .. ")",
			Font = UI.Fonts.Heading,
			TextSize = 18,
			TextColor3 = maxed and UI.Colors.Green or UI.Colors.Cream,
		})
		UI.Label(card, {
			Name = "Tag",
			Position = UDim2.fromOffset(14, 36),
			Size = UDim2.new(1, -190, 0, 46),
			Text = "[" .. def.tag .. "]  " .. def.desc,
			Font = UI.Fonts.Body,
			TextSize = 13,
			TextColor3 = UI.Colors.Muted,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
		local buy = UI.Button(card, {
			Name = "Buy",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(156, 48),
			Text = maxed and "MAXED" or ("BUY  $" .. tostring(cost)),
			Font = UI.Fonts.Heading,
			TextSize = 17,
			BackgroundColor3 = canBuy and UI.Colors.LeafDark or UI.Colors.Panel,
			Radius = 12,
		})
		buy:SetAttribute("Radius", 12)
		UI.SetEnabled(buy, canBuy)
		buy.MouseButton1Click:Connect(function()
			if canBuy then
				buyUpgradeRemote:FireServer(id)
				playSfx("Click", 0.6)
			end
		end)
	end
end

local function activeFreePlot()
	if not myState then
		return nil
	end
	for _, idx in ipairs(Config.Locations.ActivePlotIndices) do
		if idx == 2 and not myState.secondPlotUnlocked then
			-- Locked until Second Plot is bought.
		elseif myState.plots[idx] and myState.plots[idx].state == "free" then
			return idx
		end
	end
	return nil
end

local function refreshOrders()
	if not ordersGui.Enabled or not myState then
		return
	end
	-- Delivery banner.
	for _, child in ipairs(ordersBanner:GetChildren()) do
		child:Destroy()
	end
	local completePlot = nil
	for _, plot in ipairs(myState.plots) do
		if plot.state == "complete" and plot.orderType then
			completePlot = plot
			break
		end
	end
	if completePlot then
		local def = Config.Orders[completePlot.orderType]
		local banner = UI.Panel(ordersBanner, {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(44, 92, 58),
			BackgroundTransparency = 0.06,
		})
		UI.Label(banner, {
			Position = UDim2.fromOffset(14, 4),
			Size = UDim2.new(1, -190, 1, -8),
			Text = "READY TO DELIVER:  " .. def.name .. "   +$" .. def.reward,
			Font = UI.Fonts.Heading,
			TextSize = 17,
			TextColor3 = UI.Colors.Cream,
			TextYAlignment = Enum.TextYAlignment.Center,
		})
		local deliverBtn = UI.Button(banner, {
			Name = "Deliver",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(156, 38),
			Text = "DELIVER",
			Font = UI.Fonts.Heading,
			TextSize = 17,
			BackgroundColor3 = Color3.fromRGB(218, 132, 42),
			Radius = 10,
		})
		deliverBtn:SetAttribute("Radius", 10)
		deliverBtn.MouseButton1Click:Connect(function()
			deliverRemote:FireServer()
			setModal(nil)
		end)
	end

	clearScrolling(ordersScroll)
	local completed = myState.ordersCompleted or 0
	local freePlot = activeFreePlot()
	for i, id in ipairs(Config.OrderDisplayOrder) do
		local def = Config.Orders[id]
		local stats = Config.GetOrderStats(id)
		local unlock = Config.GetOrderUnlock(completed, id)
		local canAccept = unlock.unlocked and freePlot ~= nil
		local status
		if not unlock.unlocked then
			status = "Locked: complete " .. unlock.required .. " orders first (" .. completed .. "/" .. unlock.required .. ")"
		elseif not freePlot then
			status = "No free plot. Deliver a cabin or buy Second Plot."
		else
			status = "Ready for Plot " .. tostring(freePlot)
		end
		local card = UI.Panel(ordersScroll, {
			Name = id,
			Position = UDim2.fromOffset(4, (i - 1) * 112 + 4),
			Size = UDim2.new(1, -14, 0, 104),
			BackgroundColor3 = UI.Colors.PanelLight,
			BackgroundTransparency = 0.08,
		})
		UI.Label(card, {
			Position = UDim2.fromOffset(14, 8),
			Size = UDim2.new(1, -190, 0, 26),
			Text = def.name .. "   —   $" .. tostring(def.reward),
			Font = UI.Fonts.Heading,
			TextSize = 19,
			TextColor3 = unlock.unlocked and UI.Colors.Amber or UI.Colors.Muted,
		})
		UI.Label(card, {
			Position = UDim2.fromOffset(14, 36),
			Size = UDim2.new(1, -190, 0, 20),
			Text = def.tagline,
			Font = UI.Fonts.Body,
			TextSize = 13,
			TextColor3 = UI.Colors.Cream,
		})
		UI.Label(card, {
			Position = UDim2.fromOffset(14, 58),
			Size = UDim2.new(1, -190, 0, 18),
			Text = tostring(stats.partCount) .. " parts  •  " .. tostring(stats.rawLogsNeeded) .. " raw logs  •  " .. tostring(stats.treesNeeded) .. " pines  •  " .. tostring(def.width) .. " × " .. tostring(def.depth) .. " studs",
			Font = UI.Fonts.Body,
			TextSize = 13,
			TextColor3 = UI.Colors.Muted,
		})
		UI.Label(card, {
			Position = UDim2.fromOffset(14, 78),
			Size = UDim2.new(1, -190, 0, 18),
			Text = status,
			Font = UI.Fonts.Heading,
			TextSize = 13,
			TextColor3 = canAccept and UI.Colors.Green or UI.Colors.Red,
		})
		local accept = UI.Button(card, {
			Name = "Accept",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(156, 48),
			Text = unlock.unlocked and "ACCEPT" or "LOCKED",
			Font = UI.Fonts.Heading,
			TextSize = 18,
			BackgroundColor3 = canAccept and Color3.fromRGB(64, 128, 78) or UI.Colors.Panel,
			Radius = 12,
		})
		accept:SetAttribute("Radius", 12)
		UI.SetEnabled(accept, canAccept)
		accept.MouseButton1Click:Connect(function()
			if canAccept then
				acceptOrderRemote:FireServer(id)
				setModal(nil)
				playSfx("Click", 0.7)
			end
		end)
	end
end

function setModal(name)
	if modal == name then
		if name == nil then
			return
		end
	end
	modal = name
	if name == "shop" then
		shopGui.Enabled = true
		ordersGui.Enabled = false
		refreshShop()
	elseif name == "orders" then
		ordersGui.Enabled = true
		shopGui.Enabled = false
		refreshOrders()
	else
		shopGui.Enabled = false
		ordersGui.Enabled = false
	end
	if name ~= nil then
		-- Free the mouse: a zoom distance of 0.5 keeps Roblox in first person and locks the cursor.
		pcall(function()
			player.CameraMaxZoomDistance = 13
			player.CameraMinZoomDistance = 9
		end)
		player.CameraMode = Enum.CameraMode.Classic
		if workspace.CurrentCamera then
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
		playSfx("Click", 0.5)
	else
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		pcall(function()
			player.CameraMinZoomDistance = 0.5
			player.CameraMaxZoomDistance = 0.5
		end)
		if workspace.CurrentCamera then
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end

shopClose.MouseButton1Click:Connect(function()
	setModal(nil)
end)
ordersClose.MouseButton1Click:Connect(function()
	setModal(nil)
end)

-- HUD update functions -----------------------------------------------------------
function updateHotbarSelection()
	local upgrades = getUpgrades()
	local axeName = Config.GetAxeDisplayName(upgrades)
	for i, slot in ipairs(hotbarSlots) do
		local toolId = slot.tool.id
		if toolId == "Axe" then
			slot.title.Text = axeName
		else
			slot.title.Text = slot.tool.name
		end
		local selected = toolId == selectedTool
		slot.stroke.Color = selected and UI.Colors.Amber or UI.Colors.Wood
		slot.stroke.Thickness = selected and 3.5 or 2
		slot.stroke.Transparency = selected and 0 or 0.2
		slot.button.BackgroundColor3 = selected and Color3.fromRGB(92, 62, 36) or UI.Colors.PanelLight
		UI.SetBaseColor(slot.button, selected and Color3.fromRGB(92, 62, 36) or UI.Colors.PanelLight)
		slot.title.TextColor3 = selected and UI.Colors.Amber or UI.Colors.Cream
	end
end

local function updateHud()
	local team = getTeam()
	moneyLabel.Text = "TEAM FUNDS   $" .. tostring(team.money)
	ordersCountLabel.Text = "Orders completed: " .. tostring(myState and myState.ordersCompleted or 0)
	resourceLabels.logs.Text = "Logs " .. tostring(team.logs)
	resourceLabels.stripped.Text = "Stripped " .. tostring(team.stripped)
	resourceLabels.planks.Text = "Planks " .. tostring(team.planks)
	resourceLabels.bark.Text = "Bark " .. tostring(team.bark)

	for i = 1, 2 do
		local row = orderRows[i]
		local plot = myState and myState.plots[i]
		if plot and plot.state ~= "free" and plot.orderType then
			local def = Config.Orders[plot.orderType]
			local done, total = 0, 0
			for _, part in ipairs(plot.parts or {}) do
				total += 1
				if part.built then
					done += 1
				end
			end
			local suffix = ""
			if plot.state == "complete" then
				suffix = "  •  DELIVER!"
			end
			row.title.Text = "Plot " .. tostring(i) .. ": " .. def.name .. "  " .. done .. "/" .. total .. " parts" .. suffix
			UI.SetFraction(row.bar, total > 0 and done / total or 0)
			row.row.Visible = true
		else
			row.row.Visible = false
		end
	end

	local info = getMyInfo()
	local cap = info and info.carryCap or Config.GetCarryLimit(getUpgrades())
	local carryText = "nothing"
	if info and info.carriedCount and info.carriedCount > 0 and info.carriedType then
		carryText = tostring(info.carriedCount) .. " " .. Config.ResourceLabel(info.carriedType, info.carriedCount)
	end
	local carryPrefix = ""
	if info and info.rested then
		carryPrefix = "WELL RESTED!   •   "
	end
	carriedLabel.Text = carryPrefix .. "Carrying: " .. carryText .. "  (" .. tostring(info and info.carriedCount or 0) .. "/" .. tostring(cap) .. ")"
	carriedLabel.TextColor3 = (info and info.rested) and UI.Colors.Green or UI.Colors.Cream

	local food = info and info.food or { fish = 0, cookedFish = 0, mushrooms = 0, cookedMushrooms = 0, berries = 0 }
	if (food.cookedFish + food.cookedMushrooms + food.berries) == 0 and (food.fish + food.mushrooms) == 0 then
		pantryLabel.Text = "Pantry: empty. Fish at the dock, pick mushrooms and berries."
	else
		pantryLabel.Text = string.format("Pantry: %d cooked fish • %d cooked mushrooms • %d berries\nRaw: %d fish • %d mushrooms", food.cookedFish, food.cookedMushrooms, food.berries, food.fish, food.mushrooms)
	end
	updateHotbarSelection()
end

-- Objective marker logic -----------------------------------------------------------
local markerPos = Vector3.new(0, 3.2, 50.6)
local markerLabel = "Open the Order Board"
local lastObjectiveKey = ""
local nearestTreePosCache = nil

local function locVector(loc)
	return Vector3.new(loc.x, loc.y, loc.z)
end

local function carriedTotalsByType(resourceType)
	local total = 0
	if myState and myState.players then
		for _, p in ipairs(myState.players) do
			if p.carriedType == resourceType then
				total += p.carriedCount or 0
			end
		end
	end
	return total
end

local function findNearestTree()
	local world = workspace:FindFirstChild("WeBuildCabinsWorld")
	local treesFolder = world and world:FindFirstChild("Trees")
	if not treesFolder then
		return nil
	end
	local origin = Vector3.new(0, 0, 0)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		origin = hrp.Position
	end
	local bestPos, bestDist = nil, math.huge
	for _, model in ipairs(treesFolder:GetChildren()) do
		if model:IsA("Model") and model:GetAttribute("Standing") == true then
			local pos = model:GetPivot().Position
			local d = (pos - origin).Magnitude
			if d < bestDist then
				bestDist = d
				bestPos = Vector3.new(pos.X, pos.Y + 3.0, pos.Z)
			end
		end
	end
	return bestPos
end

local function computeObjective()
	if not myState then
		return "Open the Order Board", locVector(Config.Locations.OrderBoard)
	end
	local team = getTeam()
	local info = getMyInfo()
	local carryType = info and info.carriedType or nil
	local carryCount = info and info.carriedCount or 0

	local buildPlot, completePlot = nil, nil
	for _, plot in ipairs(myState.plots or {}) do
		if plot.state == "building" then
			buildPlot = buildPlot or plot
		elseif plot.state == "complete" then
			completePlot = completePlot or plot
		end
	end

	if buildPlot then
		local first = nil
		for _, part in ipairs(buildPlot.parts or {}) do
			if not part.built then
				first = part
				break
			end
		end
		if not first then
			return "Deliver the cabin at the Order Board", locVector(Config.Locations.OrderBoard)
		end
		local delivered = first.delivered or 0
		local remaining = math.max(1, first.cost - delivered)
		local loc = Config.Locations.Plots[buildPlot.index]
		local plotCF = CFrame.new(loc.x, loc.y + Config.FoundationHeight, loc.z) * CFrame.Angles(0, math.rad(loc.yaw or 0), 0)
		local blueprint = Config.BuildBlueprint(buildPlot.orderType)
		local ghostPos = Vector3.new(loc.x, loc.y + 3, loc.z)
		for _, bp in ipairs(blueprint) do
			if bp.id == first.id then
				ghostPos = plotCF * Vector3.new(bp.ghostPos.x, bp.ghostPos.y, bp.ghostPos.z)
				break
			end
		end
		local needType = first.costType
		local wb = locVector(Config.Locations.Workbench)
		local saw = locVector(Config.Locations.SawStation)
		local function treeTarget()
			local treePos = findNearestTree()
			if treePos then
				return "Chop a pine tree (Axe selected, click or USE)", treePos
			end
			return "Fell a pine tree, then bring logs to the Workbench", wb
		end

		if carryType == needType and carryCount > 0 then
			if delivered > 0 then
				return "Deliver to " .. first.label .. " (" .. delivered .. "/" .. first.cost .. ")", ghostPos
			end
			return "Build " .. first.label .. " (" .. first.cost .. " " .. Config.ResourceLabel(first.costType, first.cost) .. ")", ghostPos
		end

		local strippedAvail = math.max(0, team.stripped - carriedTotalsByType("StrippedLog"))
		local plankAvail = math.max(0, team.planks - carriedTotalsByType("Plank"))
		local logAvail = math.max(0, team.logs - carriedTotalsByType("Log"))

		if needType == "StrippedLog" then
			if carryType == "Log" and carryCount > 0 then
				return "Strip your raw logs at the Workbench", wb
			elseif carryCount > 0 then
				return "Store carried items at the Workbench (press F)", wb
			elseif strippedAvail > 0 then
				return "Take stripped logs at the Workbench (press R)", wb
			elseif logAvail > 0 then
				return "Strip stored logs at the Workbench (press E)", wb
			else
				return treeTarget()
			end
		else
			-- Need planks.
			if carryType == "StrippedLog" and carryCount > 0 then
				return "Saw your stripped logs at the Saw Mill (press E)", saw
			elseif carryType == "Log" and carryCount > 0 then
				return "Strip your raw logs at the Workbench", wb
			elseif carryCount > 0 then
				return "Store carried items at the Workbench (press F)", wb
			elseif strippedAvail > 0 then
				return "Saw stripped logs at the Saw Mill (press E)", saw
			elseif plankAvail > 0 then
				return "Take planks at the Saw Mill (press R)", saw
			elseif logAvail > 0 then
				return "Strip logs at the Workbench, then saw planks", wb
			else
				return treeTarget()
			end
		end
	end

	if completePlot then
		local def = Config.Orders[completePlot.orderType]
		return "Deliver " .. def.name .. " at the Order Board  (+$" .. def.reward .. ")", locVector(Config.Locations.OrderBoard)
	end
	return "Accept a cabin order at the Order Board", locVector(Config.Locations.OrderBoard)
end

-- Viewmodel ---------------------------------------------------------------------------
local viewFolder = Instance.new("Folder")
viewFolder.Name = "WBC_ViewModel"
local cargoModel = Instance.new("Model")
cargoModel.Name = "Cargo"
cargoModel.Parent = viewFolder
cargoModel.WorldPivot = CFrame.new()

local function vpart(parent, props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	part.Size = Vector3.new(1, 1, 1)
	for key, value in pairs(props or {}) do
		if key ~= "Parent" then
			part[key] = value
		end
	end
	part.Parent = parent
	return part
end

local VIEW_WOOD = Color3.fromRGB(152, 102, 60)
local VIEW_WOOD_DARK = Color3.fromRGB(94, 62, 40)
local VIEW_SLEEVE = Color3.fromRGB(64, 108, 74)
local VIEW_SKIN = Color3.fromRGB(236, 198, 158)
local VIEW_METAL = Color3.fromRGB(186, 192, 200)
local VIEW_GOLD = Color3.fromRGB(238, 186, 72)

local VIEW_CUFF = Color3.fromRGB(232, 222, 196)
local VIEW_LEATHER = Color3.fromRGB(74, 48, 32)
local VIEW_EDGE = Color3.fromRGB(236, 242, 250)

local function buildArm(model, x, y, z)
	-- Forearm with a rolled sleeve, a light cuff and a hand with a thumb.
	vpart(model, {
		Name = "Arm",
		Size = Vector3.new(0.42, 0.42, 1.05),
		CFrame = CFrame.new(x, y, z + 0.52),
		Color = VIEW_SKIN,
	})
	vpart(model, {
		Name = "Sleeve",
		Size = Vector3.new(0.5, 0.5, 0.66),
		CFrame = CFrame.new(x, y - 0.02, z + 1.14),
		Color = VIEW_SLEEVE,
		Material = Enum.Material.Fabric,
	})
	vpart(model, {
		Name = "Cuff",
		Size = Vector3.new(0.54, 0.54, 0.15),
		CFrame = CFrame.new(x, y - 0.02, z + 0.82),
		Color = VIEW_CUFF,
		Material = Enum.Material.Fabric,
	})
	vpart(model, {
		Name = "Hand",
		Size = Vector3.new(0.46, 0.42, 0.4),
		CFrame = CFrame.new(x, y, z - 0.2),
		Color = VIEW_SKIN,
	})
	vpart(model, {
		Name = "Thumb",
		Size = Vector3.new(0.16, 0.17, 0.34),
		CFrame = CFrame.new(x + (x >= 0 and -0.22 or 0.22), y + 0.13, z - 0.2) * CFrame.Angles(math.rad(-18), 0, 0),
		Color = VIEW_SKIN,
	})
end

local function buildTool(tool, upgrades)
	local model = Instance.new("Model")
	model.Name = "ToolView"
	local hasChainsaw = Config.GetUpgradeLevel(upgrades, "Chainsaw") > 0
	local betterAxe = Config.GetUpgradeLevel(upgrades, "BetterAxe") > 0

	if tool == "Hands" then
		buildArm(model, 0.3, -0.06, 0.0)
		buildArm(model, -0.3, -0.06, 0.0)
		vpart(model, { Name = "RightPalm", Size = Vector3.new(0.46, 0.48, 0.55), CFrame = CFrame.new(0.3, -0.04, -0.4), Color = VIEW_SKIN })
		vpart(model, { Name = "LeftPalm", Size = Vector3.new(0.46, 0.48, 0.55), CFrame = CFrame.new(-0.3, -0.04, -0.4), Color = VIEW_SKIN })
		currentSwingX = -55
		swingDuration = 0.3
	elseif tool == "Rod" then
		buildArm(model, 0.2, -0.36, 0.45)
		vpart(model, { Name = "RodGrip", Size = Vector3.new(0.18, 0.85, 0.18), CFrame = CFrame.new(0, 0.35, 0.1), Color = VIEW_WOOD_DARK })
		vpart(model, { Name = "RodReel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.26, 0.3, 0.3), CFrame = CFrame.new(0.16, 0.25, 0.05) * CFrame.Angles(0, 0, math.pi / 2), Color = VIEW_METAL, Material = Enum.Material.Metal })
		vpart(model, { Name = "Rod", Size = Vector3.new(0.065, 0.065, 4.6), CFrame = CFrame.new(0, 1.55, -2.0) * CFrame.Angles(math.rad(24), 0, 0), Color = Color3.fromRGB(226, 198, 152) })
		vpart(model, { Name = "RodLine", Size = Vector3.new(0.035, 1.8, 0.035), CFrame = CFrame.new(0, 1.25, -4.05), Color = Color3.fromRGB(245, 245, 245), Transparency = 0.25 })
		currentSwingX = -26
		swingDuration = 0.3
	elseif tool == "Hammer" then
		buildArm(model, 0.24, -0.3, 0.62)
		vpart(model, { Name = "Handle", Size = Vector3.new(0.17, 2.3, 0.17), CFrame = CFrame.new(0, 1.05, 0), Color = VIEW_WOOD })
		vpart(model, { Name = "Grip", Size = Vector3.new(0.21, 0.55, 0.21), CFrame = CFrame.new(0, 0.22, 0), Color = VIEW_WOOD_DARK })
		vpart(model, { Name = "GripWrap", Size = Vector3.new(0.23, 0.12, 0.23), CFrame = CFrame.new(0, 0.08, 0), Color = VIEW_LEATHER, Material = Enum.Material.Fabric })
		vpart(model, { Name = "Head", Size = Vector3.new(0.52, 0.56, 0.96), CFrame = CFrame.new(0, 2.05, -0.12), Color = VIEW_METAL, Material = Enum.Material.Metal })
		vpart(model, { Name = "HeadFace", Size = Vector3.new(0.56, 0.48, 0.14), CFrame = CFrame.new(0, 2.05, -0.62), Color = VIEW_EDGE, Material = Enum.Material.Metal })
		vpart(model, { Name = "Claw", Size = Vector3.new(0.46, 0.34, 0.36), CFrame = CFrame.new(0, 1.86, 0.42) * CFrame.Angles(math.rad(24), 0, 0), Color = Color3.fromRGB(144, 150, 160), Material = Enum.Material.Metal })
		currentSwingX = -72
		swingDuration = 0.35
	elseif tool == "Axe" and hasChainsaw then
		buildArm(model, 0.24, -0.3, 0.62)
		vpart(model, { Name = "ChainsawBody", Size = Vector3.new(0.54, 0.78, 1.35), CFrame = CFrame.new(0, 0.45, -0.25), Color = Color3.fromRGB(226, 116, 46) })
		vpart(model, { Name = "ChainsawHandle", Size = Vector3.new(0.6, 0.16, 0.62), CFrame = CFrame.new(0, 0.98, -0.08), Color = VIEW_WOOD_DARK })
		vpart(model, { Name = "ChainsawBlade", Size = Vector3.new(0.16, 0.4, 2.2), CFrame = CFrame.new(0, 0.5, -1.95), Color = VIEW_METAL, Material = Enum.Material.Metal })
		for i = 0, 5 do
			vpart(model, { Name = "Tooth", Size = Vector3.new(0.2, 0.14, 0.2), CFrame = CFrame.new(0, 0.74, -1.1 - i * 0.34), Color = Color3.fromRGB(92, 96, 104), Material = Enum.Material.Metal })
		end
		currentSwingX = -46
		swingDuration = 0.28
	else
		-- Axe (or the upgraded golden axe).
		buildArm(model, 0.24, -0.3, 0.62)
		vpart(model, { Name = "Handle", Size = Vector3.new(0.17, 2.5, 0.17), CFrame = CFrame.new(0, 1.15, 0), Color = VIEW_WOOD })
		vpart(model, { Name = "Grip", Size = Vector3.new(0.21, 0.6, 0.21), CFrame = CFrame.new(0, 0.24, 0), Color = VIEW_WOOD_DARK })
		vpart(model, { Name = "GripWrapA", Size = Vector3.new(0.23, 0.12, 0.23), CFrame = CFrame.new(0, 0.05, 0), Color = VIEW_LEATHER, Material = Enum.Material.Fabric })
		vpart(model, { Name = "GripWrapB", Size = Vector3.new(0.23, 0.12, 0.23), CFrame = CFrame.new(0, 0.42, 0), Color = VIEW_LEATHER, Material = Enum.Material.Fabric })
		vpart(model, { Name = "HeadLash", Size = Vector3.new(0.26, 0.3, 0.26), CFrame = CFrame.new(0, 1.98, 0), Color = VIEW_LEATHER, Material = Enum.Material.Fabric })
		local headColor = betterAxe and VIEW_GOLD or VIEW_METAL
		vpart(model, { Name = "AxeHead", Size = Vector3.new(0.22, 0.62, 0.95), CFrame = CFrame.new(0, 2.25, -0.34), Color = headColor, Material = Enum.Material.Metal })
		vpart(model, { Name = "AxePoll", Size = Vector3.new(0.28, 0.46, 0.26), CFrame = CFrame.new(0, 2.25, 0.26), Color = headColor, Material = Enum.Material.Metal })
		vpart(model, { Name = "AxeBlade", Size = Vector3.new(0.24, 0.74, 0.16), CFrame = CFrame.new(0, 2.25, -0.86), Color = betterAxe and Color3.fromRGB(255, 214, 110) or Color3.fromRGB(200, 208, 220), Material = Enum.Material.Metal })
		vpart(model, { Name = "AxeEdge", Size = Vector3.new(0.26, 0.8, 0.07), CFrame = CFrame.new(0, 2.25, -0.96), Color = betterAxe and Color3.fromRGB(255, 236, 168) or VIEW_EDGE, Material = Enum.Material.Metal })
		currentSwingX = -70
		swingDuration = 0.36
	end

	if Config.GetUpgradeLevel(upgrades, "Lantern") > 0 then
		local lamp = vpart(model, {
			Name = "BeltLantern",
			Size = Vector3.new(0.26, 0.36, 0.26),
			CFrame = CFrame.new(-0.24, 0.05, 0.25),
			Color = Color3.fromRGB(255, 202, 110),
			Material = Enum.Material.Neon,
		})
		local light = Instance.new("PointLight")
		light.Name = "ViewLanternLight"
		light.Color = Color3.fromRGB(255, 196, 110)
		light.Brightness = 2.2
		light.Range = 24
		light.Shadows = false
		light.Parent = lamp
	end

	model.WorldPivot = CFrame.new()
	return model
end

local function buildCargo(info)
	for _, child in ipairs(cargoModel:GetChildren()) do
		child:Destroy()
	end
	if not info or not info.carriedType or (info.carriedCount or 0) <= 0 then
		return
	end
	local count = math.min(info.carriedCount, Config.Carry.MaxLimit)
	if info.carriedType == "Log" or info.carriedType == "StrippedLog" then
		local color = info.carriedType == "Log" and Color3.fromRGB(128, 84, 52) or Color3.fromRGB(226, 190, 134)
		local material = info.carriedType == "Log" and Enum.Material.Wood or Enum.Material.SmoothPlastic
		for i = 0, count - 1 do
			vpart(cargoModel, {
				Name = "CarriedLog",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2.35, 0.62, 0.62),
				CFrame = CFrame.new(0, (i - (count - 1) / 2) * 0.66, 0),
				Color = color,
				Material = material,
			})
		end
	elseif info.carriedType == "Plank" then
		for i = 0, count - 1 do
			vpart(cargoModel, {
				Name = "CarriedPlank",
				Size = Vector3.new(2.2, 0.17, 0.84),
				CFrame = CFrame.new(0, (i - (count - 1) / 2) * 0.22, 0),
				Color = Color3.fromRGB(190, 142, 88),
				Material = Enum.Material.WoodPlanks,
			})
		end
	end
	cargoModel.WorldPivot = CFrame.new()
end

function rebuildViewModel()
	local upgrades = getUpgrades()
	local info = getMyInfo()
	local chainsaw = Config.GetUpgradeLevel(upgrades, "Chainsaw") > 0 and selectedTool == "Axe" and 1 or 0
	local key = table.concat({
		selectedTool,
		tostring(chainsaw),
		tostring(Config.GetUpgradeLevel(upgrades, "BetterAxe")),
		tostring(Config.GetUpgradeLevel(upgrades, "Lantern")),
		tostring(info and info.carriedType or "none"),
		tostring(info and info.carriedCount or 0),
	}, "|")
	if key == viewKey and toolModel then
		return
	end
	viewKey = key
	if toolModel then
		toolModel:Destroy()
	end
	toolModel = buildTool(selectedTool, upgrades)
	toolModel.Parent = viewFolder
	buildCargo(info)
end

rebuildViewModel()

-- A soft warm glow that follows the camera, so night is always easy to see.
local playerGlow = Instance.new("Part")
playerGlow.Name = "WBC_PlayerGlow"
playerGlow.Anchored = true
playerGlow.CanCollide = false
playerGlow.CanTouch = false
playerGlow.CanQuery = false
playerGlow.CastShadow = false
playerGlow.Transparency = 1
playerGlow.Size = Vector3.new(0.2, 0.2, 0.2)
playerGlow.Parent = workspace
local playerGlowLight = Instance.new("PointLight")
playerGlowLight.Name = "Glow"
playerGlowLight.Color = Color3.fromRGB(255, 232, 200)
playerGlowLight.Brightness = 1.6
playerGlowLight.Range = 34
playerGlowLight.Shadows = false
playerGlowLight.Parent = playerGlow

-- Camera look sway for the first-person hands.
local lastLookYaw, lastLookPitch = nil, nil
local swayYaw, swayPitch = 0, 0

-- Tool pose helper.
local function getToolBase(tool)
	local hasChainsaw = Config.GetUpgradeLevel(getUpgrades(), "Chainsaw") > 0
	if tool == "Hands" then
		return Vector3.new(0.0, -0.38, -1.42), Vector3.new(math.rad(-6), 0, 0)
	elseif tool == "Rod" then
		return Vector3.new(0.86, -1.12, -1.28), Vector3.new(math.rad(10), math.rad(-8), math.rad(-6))
	elseif tool == "Hammer" then
		return Vector3.new(0.8, -1.05, -1.45), Vector3.new(math.rad(-24), math.rad(10), math.rad(-12))
	elseif hasChainsaw then
		return Vector3.new(0.72, -1.0, -1.36), Vector3.new(math.rad(-10), math.rad(-8), math.rad(-4))
	end
	return Vector3.new(0.82, -1.0, -1.45), Vector3.new(math.rad(-22), math.rad(10), math.rad(-14))
end

local function triggerSwing()
	if fishingActive then
		return
	end
	swingStart = os.clock()
	playSfx("Swing", 0.55)
end

local function doPrimaryAction()
	if not inGame or modal ~= nil or guitarMode then
		return
	end
	triggerSwing()
	primaryActionRemote:FireServer()
end

-- Settings injection: the menu hides the USE button? No, USE is in the HUD.

-- Fishing and guitar UI --------------------------------------------------------------
function setFishingPhase(phase, extra)
	fishingToken += 1
	local token = fishingToken
	if phase == "cast" then
		fishingActive = true
		fishingPanel.Visible = true
		fishingLabel.Text = "Line cast... wait for the bobber to dip."
		fishingLabel.TextColor3 = UI.Colors.Cream
		useButton.Text = "USE"
		playSfx("FishCast", 0.8)
	elseif phase == "bite" then
		fishingActive = true
		fishingPanel.Visible = true
		fishingLabel.Text = "A FISH IS BITING!  Tap USE / REEL IN now!"
		fishingLabel.TextColor3 = Color3.fromRGB(255, 210, 96)
		useButton.Text = "REEL IN!"
		playSfx("FishBite", 1)
		task.delay(extra and extra.window or Config.Fishing.BiteWindow, function()
			if fishingToken == token and useButton.Text == "REEL IN!" then
				useButton.Text = "USE"
			end
		end)
	elseif phase == "caught" then
		fishingActive = false
		fishingPanel.Visible = true
		fishingLabel.Text = "You caught a fish!  (" .. tostring(extra and extra.fish or 1) .. " raw fish)"
		fishingLabel.TextColor3 = UI.Colors.Green
		useButton.Text = "USE"
		playSfx("FishCatch", 1)
		task.delay(2.2, function()
			if fishingToken == token then
				fishingPanel.Visible = false
			end
		end)
	elseif phase == "missed" then
		fishingActive = false
		fishingPanel.Visible = true
		fishingLabel.Text = "It got away!  Cast again."
		fishingLabel.TextColor3 = UI.Colors.Amber
		useButton.Text = "USE"
		task.delay(2.2, function()
			if fishingToken == token then
				fishingPanel.Visible = false
			end
		end)
	elseif phase == "early" then
		fishingActive = false
		fishingPanel.Visible = true
		fishingLabel.Text = "Too early!  Wait for the bobber to dip."
		fishingLabel.TextColor3 = UI.Colors.Amber
		useButton.Text = "USE"
		task.delay(2.2, function()
			if fishingToken == token then
				fishingPanel.Visible = false
			end
		end)
	else
		fishingActive = false
		fishingPanel.Visible = false
		useButton.Text = "USE"
	end
end

local function endGuitar()
	guitarMode = false
	guitarToken += 1
	guitarPanel.Visible = false
	useButton.Visible = true
end

local function startGuitar(duration)
	guitarMode = true
	guitarToken += 1
	local token = guitarToken
	guitarPanel.Visible = true
	useButton.Visible = false
	task.delay(duration or 8, function()
		if guitarToken == token and guitarMode then
			endGuitar()
		end
	end)
end

local function sendNote(note)
	if not guitarMode then
		return
	end
	playNoteRemote:FireServer(note)
end

local function showNotePopup(note, name)
	local symbols = { "♪", "♫", "♩", "♬" }
	notePopup.Text = (symbols[note] or "♪") .. "  " .. tostring(name or "Friend") .. " played note " .. tostring(note)
	notePopup.TextTransparency = 0
	notePopup.TextColor3 = UI.Colors.Amber
	local token = (notePopup:GetAttribute("Token") or 0) + 1
	notePopup:SetAttribute("Token", token)
	task.delay(0.7, function()
		if notePopup:GetAttribute("Token") == token then
			TweenService:Create(notePopup, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		end
	end)
end

for i, button in ipairs(guitarButtons) do
	button.MouseButton1Click:Connect(function()
		if guitarMode then
			sendNote(i)
		end
	end)
end

-- Toasts and remote events ------------------------------------------------------------
notifyRemote.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	showToast(payload.text or "", payload.kind or "info")
end)

local function spawnChipBurst(pos, color)
	if typeof(pos) ~= "Vector3" then
		return
	end
	for i = 1, 7 do
		local chip = Instance.new("Part")
		chip.Name = "WBC_WoodChip"
		chip.Size = Vector3.new(0.3, 0.12, 0.22)
		chip.Anchored = true
		chip.CanCollide = false
		chip.CanTouch = false
		chip.CanQuery = false
		chip.Material = Enum.Material.Wood
		chip.Color = color or Color3.fromRGB(214, 168, 104)
		chip.CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 1.2) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		chip.Parent = workspace
		local velocity = Vector3.new((math.random() - 0.5) * 14, 7 + math.random() * 7, (math.random() - 0.5) * 14)
		local spin = Vector3.new(math.random() * 12, math.random() * 12, math.random() * 12)
		task.spawn(function()
			local t = 0
			while t < 1.1 and chip.Parent do
				local dt = task.wait(0.045)
				t += dt
				velocity += Vector3.new(0, -26 * dt, 0)
				chip.CFrame = chip.CFrame * CFrame.new(velocity * dt) * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
				if t > 0.8 then
					chip.Transparency = math.clamp((t - 0.8) / 0.3, 0, 1)
				end
			end
			if chip then
				chip:Destroy()
			end
		end)
	end
end

local fxHandlers = {}
fxHandlers.chop = function(payload)
	local pos = payload.pos
	if typeof(pos) == "Vector3" then
		spawnChipBurst(pos, Color3.fromRGB(206, 158, 96))
		playSfx("Chop", 0.9)
	end
end
fxHandlers.fall = function(payload)
	local pos = payload.pos
	if typeof(pos) == "Vector3" then
		spawnChipBurst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(84, 140, 86))
		playSfx("TreeFall", 1)
	end
end
fxHandlers.treeDust = function(payload)
	local pos = payload.pos
	if typeof(pos) == "Vector3" then
		spawnChipBurst(pos + Vector3.new(0, 0.6, 0), Color3.fromRGB(160, 124, 84))
	end
end
fxHandlers.pickup = function()
	playSfx("Pickup", 0.7)
end
fxHandlers.strip = function(payload)
	playSfx("Strip", 0.9)
	if typeof(payload.pos) == "Vector3" then
		task.delay((payload.duration or 1) * 0.7, function()
			spawnChipBurst(payload.pos + Vector3.new(0, 0.4, 0.8), Color3.fromRGB(110, 72, 46))
		end)
	end
end
fxHandlers.bark = function(payload)
	if typeof(payload.pos) == "Vector3" then
		spawnChipBurst(payload.pos + Vector3.new(0, 0.2, 0.8), Color3.fromRGB(128, 86, 54))
	end
end
fxHandlers.saw = function()
	playSfx("Saw", 0.9)
end
fxHandlers.sawdust = function(payload)
	if typeof(payload.pos) == "Vector3" then
		spawnChipBurst(payload.pos + Vector3.new(0, 0.3, 1.0), Color3.fromRGB(236, 214, 174))
	end
end
fxHandlers.buildStart = function(payload)
	playSfx("Hammer", 0.95)
end
fxHandlers.buildDone = function(payload)
	playSfx("Hammer", 0.7)
	if typeof(payload.pos) == "Vector3" then
		spawnChipBurst(payload.pos, Color3.fromRGB(226, 190, 134))
	end
end
fxHandlers.deliverPart = function(payload)
	playSfx("Pickup", 0.7)
	if typeof(payload.pos) == "Vector3" then
		spawnChipBurst(payload.pos, Color3.fromRGB(226, 190, 134))
	end
end
fxHandlers.complete = function()
	playSfx("Complete", 1)
end
fxHandlers.deliver = function()
	playSfx("Deliver", 1)
	showToast("Cabin delivered! The team got paid.", "good", 3.2)
end
fxHandlers.upgrade = function(payload)
	playSfx("Upgrade", 1)
	if payload and payload.upgradeId and Config.Upgrades[payload.upgradeId] then
		showToast("Upgrade bought: " .. Config.Upgrades[payload.upgradeId].name, "good", 3)
	end
end
fxHandlers.orderAccepted = function()
	playSfx("Click", 0.8)
end
fxHandlers.machine = function(payload)
	local pos = payload.pos
	if typeof(pos) == "Vector3" and workspace.CurrentCamera then
		if (workspace.CurrentCamera.CFrame.Position - pos).Magnitude < 40 then
			spawnChipBurst(pos, Color3.fromRGB(226, 190, 134))
		end
	end
end
fxHandlers.splash = function(payload)
	if typeof(payload.pos) == "Vector3" then
		spawnChipBurst(payload.pos + Vector3.new(0, -0.9, 0), Color3.fromRGB(170, 224, 255))
	end
end
fxHandlers.forage = function(payload)
	playSfx("Pickup", 0.8)
	if typeof(payload.pos) == "Vector3" then
		spawnChipBurst(payload.pos, payload.forageType == "Mushroom" and Color3.fromRGB(214, 72, 58) or Color3.fromRGB(208, 52, 70))
	end
end
fxHandlers.cook = function(payload)
	if typeof(payload.pos) == "Vector3" then
		spawnChipBurst(payload.pos + Vector3.new(0, 1.2, 0), Color3.fromRGB(255, 188, 84))
	end
	playSfx("Rest", 0.6)
end
fxHandlers.steam = function(payload)
	if typeof(payload.pos) == "Vector3" then
		spawnChipBurst(payload.pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(238, 244, 250))
	end
end

fxRemote.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	local kind = payload.kind
	if kind == "progress" then
		showProgress(payload.label, payload.duration)
	elseif kind == "openShop" then
		if inGame then
			setModal("shop")
		end
	elseif kind == "openOrders" then
		if inGame then
			setModal("orders")
		end
	elseif kind == "guitarMode" then
		if payload.active then
			startGuitar(payload.duration)
		else
			endGuitar()
		end
	elseif kind == "note" then
		local noteNames = { "Note1", "Note2", "Note3", "Note4" }
		local note = payload.note
		if type(note) == "number" and noteNames[note] then
			playSfx(noteNames[note], 1)
			showNotePopup(note, payload.name)
		end
	elseif kind == "fishing" then
		setFishingPhase(payload.phase, payload)
	elseif kind == "rest" then
		playSfx("Rest", 0.8)
		showToast((payload.label or "Rest") .. ": Well Rested for " .. tostring(payload.seconds or 180) .. "s", "good", 3.4)
	elseif kind == "fade" then
		-- A short dark fade sold as a sleep effect; the camera stays first person.
		local fade = UI.Create("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = 50,
			Parent = hudGui,
		})
		TweenService:Create(fade, TweenInfo.new(payload.duration or 0.6), { BackgroundTransparency = 1 }):Play()
		DebrisAdd(fade, (payload.duration or 0.6) + 0.2)
	elseif fxHandlers[kind] then
		fxHandlers[kind](payload)
	end
end)

-- Helper for temporary GUI items without a Debris dependency.
function DebrisAdd(instance, delay)
	task.delay(delay or 1, function()
		if instance then
			instance:Destroy()
		end
	end)
end

local function onState(newState)
	if type(newState) ~= "table" then
		return
	end
	myState = newState
	myInfo = nil
	for _, p in ipairs(newState.players or {}) do
		if p.userId == player.UserId then
			myInfo = p
			break
		end
	end
	if myInfo and (os.clock() - lastToolClick > 0.8) then
		selectedTool = myInfo.tool or "Axe"
	end
	updateHud()
	if modal == "shop" then
		refreshShop()
	elseif modal == "orders" then
		refreshOrders()
	end
	rebuildViewModel()
end

stateRemote.OnClientEvent:Connect(onState)

-- In-game state switch ---------------------------------------------------------------
local function enterGame()
	inGame = true
	hudGui.Enabled = true
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	if workspace.CurrentCamera then
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	swingStart = -1
end

if inGame then
	enterGame()
end
player:GetAttributeChangedSignal("WBC_InGame"):Connect(function()
	if player:GetAttribute("WBC_InGame") == true then
		enterGame()
	else
		inGame = false
		hudGui.Enabled = false
		setModal(nil)
	end
end)

-- Input ---------------------------------------------------------------------------------
useButton.MouseButton1Click:Connect(function()
	doPrimaryAction()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not inGame then
		return
	end
	if input.KeyCode == Enum.KeyCode.Escape then
		if modal ~= nil then
			setModal(nil)
		elseif guitarMode then
			endGuitar()
		end
		return
	end
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		doPrimaryAction()
		return
	end
	local keyToSlot = {
		[Enum.KeyCode.One] = 1,
		[Enum.KeyCode.Two] = 2,
		[Enum.KeyCode.Three] = 3,
		[Enum.KeyCode.Four] = 4,
	}
	local slot = keyToSlot[input.KeyCode]
	if slot then
		if guitarMode then
			sendNote(slot)
		elseif modal == nil then
			local tool = Config.Tools[slot]
			lastToolClick = os.clock()
			selectedTool = tool.id
			setToolRemote:FireServer(tool.id)
			viewKey = ""
			rebuildViewModel()
			updateHotbarSelection()
			swingStart = -1
			playSfx("Click", 0.6)
		end
	end
end)

-- Loops --------------------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local show = inGame and modal == nil
	if not show then
		if viewFolder.Parent ~= nil then
			viewFolder.Parent = nil
		end
	else
		local camera = workspace.CurrentCamera
		if camera then
			if viewFolder.Parent ~= workspace then
				viewFolder.Parent = workspace
			end
			if toolModel then
				local now = os.clock()
				local speed = 0
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					speed = math.clamp(humanoid.MoveDirection.Magnitude, 0, 1)
				end
				local look = camera.CFrame.LookVector
				local yaw = math.atan2(-look.X, -look.Z)
				local pitch = math.asin(math.clamp(look.Y, -1, 1))
				if lastLookYaw and lastLookPitch then
					local dYaw = yaw - lastLookYaw
					if dYaw > math.pi then
						dYaw -= math.pi * 2
					elseif dYaw < -math.pi then
						dYaw += math.pi * 2
					end
					local dPitch = pitch - lastLookPitch
					swayYaw = swayYaw + (math.clamp(dYaw * 1.4, -0.09, 0.09) - swayYaw) * 0.18
					swayPitch = swayPitch + (math.clamp(dPitch * 1.4, -0.08, 0.08) - swayPitch) * 0.18
				end
				lastLookYaw, lastLookPitch = yaw, pitch
				local bob = math.sin(now * 9.5) * 0.022 * speed + math.sin(now * 1.7) * 0.006
				local strafe = math.cos(now * 4.75) * 0.014 * speed
				local basePos, baseRot = getToolBase(selectedTool)
				local swingCF = CFrame.new()
				local swingAmount = 0
				if swingStart >= 0 then
					local p = (now - swingStart) / swingDuration
					if p >= 1 then
						swingStart = -1
					else
						swingAmount = math.sin(p * math.pi)
						swingCF = CFrame.new(-0.16 * swingAmount, -0.2 * swingAmount, -0.22 * swingAmount) * CFrame.Angles(math.rad(currentSwingX) * swingAmount, math.rad(-12) * swingAmount, math.rad(16) * swingAmount)
					end
				end
				local swayCF = CFrame.new(strafe - swayYaw * 0.5, bob - swayPitch * 0.45, 0) * CFrame.Angles(-swayPitch * 0.9 + math.sin(now * 4.75) * 0.012 * speed, -swayYaw * 1.1, -swayYaw * 0.8 + math.sin(now * 4.75) * 0.01 * speed)
				local target = camera.CFrame * CFrame.new(basePos.X, basePos.Y, basePos.Z) * CFrame.Angles(baseRot.X, baseRot.Y, baseRot.Z) * swayCF * swingCF
				toolModel:PivotTo(target)
				local cargoTarget = camera.CFrame * CFrame.new(-0.36, -1.04 + bob * 0.6 - 0.03 * swingAmount, -1.62) * CFrame.Angles(math.rad(6), math.rad(22), math.rad(7)) * CFrame.Angles(-swayPitch * 0.5, -swayYaw * 0.6, 0)
				cargoModel:PivotTo(cargoTarget)
			end
		end
	end

	-- Compass arrow always points to the current objective.
	local camera = workspace.CurrentCamera
	if camera and inGame then
		playerGlow.CFrame = camera.CFrame
	end
	if camera and inGame and myState then
		local look = camera.CFrame.LookVector
		local camYaw = math.atan2(-look.X, -look.Z)
		local dx = markerPos.X - camera.CFrame.Position.X
		local dz = markerPos.Z - camera.CFrame.Position.Z
		local targetYaw = math.atan2(-dx, -dz)
		compassArrow.Rotation = math.deg(camYaw - targetYaw)
	elseif camera and inGame then
		compassArrow.Rotation = 0
	end
end)

task.spawn(function()
	while true do
		local label, pos = computeObjective()
		markerLabel = label
		if typeof(pos) == "Vector3" then
			markerPos = pos
		end
		compassTitle.Text = label
		local camera = workspace.CurrentCamera
		if camera then
			local dx = markerPos.X - camera.CFrame.Position.X
			local dz = markerPos.Z - camera.CFrame.Position.Z
			local dist = math.sqrt(dx * dx + dz * dz)
			compassSub.Text = string.format("Objective marker  •  %d studs away", math.floor(dist + 0.5))
		end
		task.wait(0.2)
	end
end)

task.spawn(function()
	while true do
		local clock = Lighting.ClockTime
		local hour = math.floor(clock) % 24
		local minute = math.floor((clock - math.floor(clock)) * 60)
		clockLabel.Text = string.format("%02d:%02d", hour, minute)
		if clock >= Config.DayNight.NightStart or clock < Config.DayNight.DayStart then
			phaseLabel.Text = "Night"
			phaseLabel.TextColor3 = Color3.fromRGB(150, 186, 255)
		elseif clock < 8 then
			phaseLabel.Text = "Morning"
			phaseLabel.TextColor3 = UI.Colors.Amber
		elseif clock >= 17.5 then
			phaseLabel.Text = "Evening"
			phaseLabel.TextColor3 = Color3.fromRGB(255, 160, 92)
		else
			phaseLabel.Text = "Daytime"
			phaseLabel.TextColor3 = UI.Colors.Amber
		end
		task.wait(0.25)
	end
end)

updateHud()
updateHotbarSelection()
