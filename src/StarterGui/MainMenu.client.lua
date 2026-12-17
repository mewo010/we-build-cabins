--!nonstrict
-- Main menu shown on join: title, live orbiting forest camera, Play, Controls, Settings, Credits.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Config"))
local UI = require(shared:WaitForChild("UI"))

-- Settings are stored as local player attributes. ClientMain reads them too.
local function initSetting(name, default)
	if player:GetAttribute(name) == nil then
		player:SetAttribute(name, default)
	end
end
initSetting("WBC_MusicVolume", Config.DefaultSettings.MusicVolume)
initSetting("WBC_SfxVolume", Config.DefaultSettings.SfxVolume)
initSetting("WBC_Sensitivity", Config.DefaultSettings.Sensitivity)

-- If the script runs again after joining, do not show the menu.
if player:GetAttribute("WBC_InGame") == true then
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	return
end

local function playClick()
	local id = Config.Sounds.Click
	if type(id) == "string" and id ~= "" then
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = 0.5 * (player:GetAttribute("WBC_SfxVolume") or 0.8)
		sound.PlaybackSpeed = (Config.SoundPitch and Config.SoundPitch.Click) or 1
		sound.Parent = SoundService
		sound:Play()
		task.delay(2, function()
			if sound then
				sound:Destroy()
			end
		end)
	end
end

-- Orbiting camera behind the menu ------------------------------------------
local orbitConnection = nil
local orbitTime = 0.7

local function startOrbit()
	if orbitConnection then
		return
	end
	orbitConnection = RunService.RenderStepped:Connect(function(dt)
		orbitTime += dt * 0.075
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		local center = Vector3.new(0, 10, 18)
		local radius = 46
		local pos = Vector3.new(
			center.X + math.cos(orbitTime) * radius,
			center.Y + 6.5 + math.sin(orbitTime * 0.7) * 2.2,
			center.Z + math.sin(orbitTime) * radius
		)
		camera.CFrame = CFrame.lookAt(pos, Vector3.new(10, 5.5, -8))
	end)
end

local function stopOrbit()
	if orbitConnection then
		orbitConnection:Disconnect()
		orbitConnection = nil
	end
end

-- Screen GUI -----------------------------------------------------------------
local screen = Instance.new("ScreenGui")
screen.Name = "WBC_MainMenu"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 20
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui

-- Soft dark shades over the live camera so white text stays readable.
local topShade = UI.Create("Frame", {
	Name = "TopShade",
	BackgroundColor3 = Color3.fromRGB(8, 6, 4),
	BorderSizePixel = 0,
	Size = UDim2.new(1, 0, 0.45, 0),
	Position = UDim2.fromScale(0, 0),
	Parent = screen,
})
local topGradient = UI.Create("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.6, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Parent = topShade,
})
do
	local _ = topGradient
end
local bottomShade = UI.Create("Frame", {
	Name = "BottomShade",
	BackgroundColor3 = Color3.fromRGB(8, 6, 4),
	BorderSizePixel = 0,
	Size = UDim2.new(1, 0, 0.42, 0),
	Position = UDim2.fromScale(0, 0.58),
	Parent = screen,
})
UI.Create("UIGradient", {
	Rotation = -90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.55, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Parent = bottomShade,
})

-- Title block.
local titleHolder = UI.Create("Frame", {
	Name = "TitleHolder",
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -40, 0, 150),
	Position = UDim2.new(0, 20, 0, 34),
	Parent = screen,
})
local titleLabel = UI.Label(titleHolder, {
	Name = "Title",
	Size = UDim2.fromScale(1, 0.68),
	Text = "WE BUILD CABINS",
	Font = UI.Fonts.Title,
	TextColor3 = UI.Colors.Cream,
	TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Center,
})
UI.Create("UITextSizeConstraint", {
	MaxTextSize = 100,
	MinTextSize = 34,
	Parent = titleLabel,
})
UI.Stroke(titleLabel, Color3.fromRGB(48, 30, 18), 4, 0.05)
local titleGradient = UI.Create("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 243, 214)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 214, 142)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(242, 166, 72)),
	}),
	Rotation = 90,
	Parent = titleLabel,
})
do
	local _ = titleGradient
end
UI.Label(titleHolder, {
	Name = "Subtitle",
	Size = UDim2.new(1, 0, 0, 30),
	Position = UDim2.new(0, 0, 0.72, 0),
	Text = "First-person cabin building in the Canadian wilderness  •  Play alone or with friends",
	Font = UI.Fonts.Heading,
	TextSize = 19,
	TextColor3 = Color3.fromRGB(248, 224, 186),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextScaled = false,
})

-- Center menu holder.
local menuHolder = UI.Create("Frame", {
	Name = "MenuHolder",
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 1, 0),
	Parent = screen,
})

-- Small footer.
local footer = UI.Label(menuHolder, {
	Name = "Footer",
	Size = UDim2.new(1, -40, 0, 26),
	Position = UDim2.new(0, 20, 1, -38),
	Text = "Inspired by We Build Cabins  •  Roblox edition by Mewo010  •  Press Play to enter the camp",
	Font = UI.Fonts.Body,
	TextSize = 14,
	TextColor3 = Color3.fromRGB(224, 206, 180),
	TextXAlignment = Enum.TextXAlignment.Center,
})
UI.Stroke(footer, Color3.fromRGB(20, 14, 10), 1.5, 0.4)

-- Fade sub-panels in and out.
local function popIn(frame)
	frame.Visible = true
	frame.Size = UDim2.new(0, 470, 0, 440)
	local tween = TweenService:Create(frame, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 520, 0, 486),
	})
	tween:Play()
end

local mainPanel

local function showMainButtons()
	menuHolder.Visible = true
	if mainPanel then
		mainPanel.Visible = true
	end
end

-- Panel builder --------------------------------------------------------------
local function makeSubPanel(name, title, height)
	local panel = UI.Panel(menuHolder, {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.6, 0),
		Size = UDim2.new(0, 520, 0, height or 486),
		BackgroundTransparency = 0.06,
		Visible = false,
		ZIndex = 5,
	})
	UI.Label(panel, {
		Name = "Heading",
		Size = UDim2.new(1, -60, 0, 44),
		Position = UDim2.new(0, 30, 0, 18),
		Text = title,
		Font = UI.Fonts.Title,
		TextSize = 34,
		TextColor3 = UI.Colors.Amber,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	return panel
end

local function addCloseButton(panel, onClose)
	local close = UI.Button(panel, {
		Name = "Close",
		Size = UDim2.new(0, 150, 0, 42),
		Position = UDim2.new(0.5, -75, 1, -58),
		Text = "BACK",
		Font = UI.Fonts.Heading,
		TextSize = 20,
		BackgroundColor3 = UI.Colors.Wood,
		Parent = panel,
	})
	close.MouseButton1Click:Connect(function()
		playClick()
		panel.Visible = false
		if onClose then
			onClose()
		end
		showMainButtons()
	end)
	return close
end

-- Controls panel ---------------------------------------------------------------
local controlsPanel = makeSubPanel("ControlsPanel", "CONTROLS", 520)
UI.Label(controlsPanel, {
	Name = "ControlsText",
	Size = UDim2.new(1, -70, 1, -150),
	Position = UDim2.new(0, 35, 0, 72),
	Text = "PC\nWASD — Move     Mouse — Look around     Left Click / USE — Swing tool\nE — Interact: accept orders, strip, build, rest, fish\nR — Second action: take stripped logs or planks, deliver, cook\nF — Store carried items at the Workbench (frees your hands)\n1 2 3 4 — Axe / Chainsaw  •  Hands  •  Hammer  •  Fishing Rod\n\nPHONE / TABLET\nLeft stick — Move     Drag the screen — Look around\nUSE button — Swing tool / reel in a fish     Tap prompts — Interact\nTap hotbar slots — Change tool\n\nHOW TO PLAY\n1. Open the Order Board (E) and accept a cabin order.\n2. Fell pines with the Axe. Pick up raw logs.\n3. Strip logs at the Workbench (E), take stripped logs (R).\n4. Saw stripped logs at the Saw Mill (E), take planks (R).\n5. Carry materials to a glowing blueprint spot and press E to build.\n6. Deliver the finished cabin at the Order Board (R).\n7. Rest at the campfire, fish at the dock, pick mushrooms and berries.",
	Font = UI.Fonts.Body,
	TextSize = 16,
	TextColor3 = UI.Colors.Cream,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextXAlignment = Enum.TextXAlignment.Left,
	LineHeight = 1.05,
})
local closeControls = addCloseButton(controlsPanel)

-- Settings panel -----------------------------------------------------------------
local settingsPanel = makeSubPanel("SettingsPanel", "SETTINGS", 500)

local musicOn = (player:GetAttribute("WBC_MusicVolume") or 0.6) > 0.001
local lastMusicVolume = musicOn and (player:GetAttribute("WBC_MusicVolume") or 0.6) or 0.6
local musicToggle

local musicSlider = UI.Slider({
	Parent = settingsPanel,
	Position = UDim2.new(0, 40, 0, 82),
	Size = UDim2.new(1, -80, 0, 56),
	Title = "Music volume",
	Min = 0,
	Max = 1,
	Step = 0.01,
	Value = player:GetAttribute("WBC_MusicVolume") or 0.6,
	Format = function(v)
		return tostring(math.floor(v * 100 + 0.5)) .. "%"
	end,
	OnChange = function(v)
		player:SetAttribute("WBC_MusicVolume", v)
		musicOn = v > 0.001
		if musicOn then
			lastMusicVolume = v
		end
		if musicToggle then
			musicToggle.Text = musicOn and "MUSIC: ON" or "MUSIC: OFF"
		end
	end,
})
local sfxSlider = UI.Slider({
	Parent = settingsPanel,
	Position = UDim2.new(0, 40, 0, 148),
	Size = UDim2.new(1, -80, 0, 56),
	Title = "Sound effects volume",
	Min = 0,
	Max = 1,
	Step = 0.01,
	Value = player:GetAttribute("WBC_SfxVolume") or 0.8,
	Accent = UI.Colors.Leaf,
	Format = function(v)
		return tostring(math.floor(v * 100 + 0.5)) .. "%"
	end,
	OnChange = function(v)
		player:SetAttribute("WBC_SfxVolume", v)
	end,
})
local sensSlider = UI.Slider({
	Parent = settingsPanel,
	Position = UDim2.new(0, 40, 0, 214),
	Size = UDim2.new(1, -80, 0, 56),
	Title = "Look sensitivity",
	Min = 0.2,
	Max = 3.0,
	Step = 0.05,
	Value = player:GetAttribute("WBC_Sensitivity") or 1.0,
	Accent = UI.Colors.Sky,
	Format = function(v)
		return string.format("%.2fx", v)
	end,
	OnChange = function(v)
		player:SetAttribute("WBC_Sensitivity", v)
	end,
})
musicToggle = UI.Button(settingsPanel, {
	Name = "MusicToggle",
	Size = UDim2.new(0, 230, 0, 46),
	Position = UDim2.new(0, 40, 0, 288),
	Text = musicOn and "MUSIC: ON" or "MUSIC: OFF",
	Font = UI.Fonts.Heading,
	TextSize = 19,
	BackgroundColor3 = musicOn and UI.Colors.LeafDark or UI.Colors.PanelLight,
})
musicToggle.MouseButton1Click:Connect(function()
	playClick()
	musicOn = not musicOn
	if musicOn then
		local vol = lastMusicVolume > 0.001 and lastMusicVolume or 0.6
		UI.SetSlider(musicSlider, vol, false)
		player:SetAttribute("WBC_MusicVolume", vol)
	else
		local current = player:GetAttribute("WBC_MusicVolume") or 0.6
		if current > 0.001 then
			lastMusicVolume = current
		end
		UI.SetSlider(musicSlider, 0, false)
		player:SetAttribute("WBC_MusicVolume", 0)
	end
	musicToggle.Text = musicOn and "MUSIC: ON" or "MUSIC: OFF"
	UI.SetBaseColor(musicToggle, musicOn and UI.Colors.LeafDark or UI.Colors.PanelLight)
end)
UI.Label(settingsPanel, {
	Name = "SoundHint",
	Size = UDim2.new(1, -80, 0, 50),
	Position = UDim2.new(0, 40, 0, 342),
	Text = "Sound effects are on. Music is still empty: add your own audio ID to Config.Sounds.Music to hear music. Your sliders control both.",
	Font = UI.Fonts.Body,
	TextSize = 14,
	TextColor3 = UI.Colors.Muted,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
})
local closeSettings = addCloseButton(settingsPanel)

-- Credits panel --------------------------------------------------------------------
local creditsPanel = makeSubPanel("CreditsPanel", "CREDITS", 450)
UI.Label(creditsPanel, {
	Name = "CreditsText",
	Size = UDim2.new(1, -70, 1, -140),
	Position = UDim2.new(0, 35, 0, 76),
	Text = "WE BUILD CABINS — Roblox Edition\n\nA free, first-person co-op wilderness cabin builder made in Luau.\n\nInspired by the Steam game \"We Build Cabins\" by Project Zima and Polden Publishing. This is a fan-made Roblox project and is not affiliated with them.\n\nBuilt for Mewo010.\nMap, models, user interface, sounds hooks and game code are generated by scripts inside this project — no external models or images.\n\nThank you for playing. Now go fell some pines!",
	Font = UI.Fonts.Body,
	TextSize = 18,
	TextColor3 = UI.Colors.Cream,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextXAlignment = Enum.TextXAlignment.Center,
})
local closeCredits = addCloseButton(creditsPanel)

-- Main buttons ---------------------------------------------------------------------
mainPanel = UI.Panel(menuHolder, {
	Name = "MainPanel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.62, 0),
	Size = UDim2.new(0, 380, 0, 420),
	BackgroundTransparency = 0.12,
})
UI.Label(mainPanel, {
	Name = "PanelTitle",
	Size = UDim2.new(1, 0, 0, 34),
	Position = UDim2.new(0, 0, 0, 16),
	Text = "CAMP MENU",
	Font = UI.Fonts.Heading,
	TextSize = 18,
	TextColor3 = UI.Colors.Amber,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local function openSubPanel(panel)
	playClick()
	mainPanel.Visible = false
	controlsPanel.Visible = false
	settingsPanel.Visible = false
	creditsPanel.Visible = false
	popIn(panel)
end

local playButton = UI.Button(mainPanel, {
	Name = "PlayButton",
	Size = UDim2.new(1, -56, 0, 72),
	Position = UDim2.new(0, 28, 0, 60),
	Text = "PLAY",
	Font = UI.Fonts.Title,
	TextSize = 34,
	BackgroundColor3 = Color3.fromRGB(220, 132, 42),
})
UI.Stroke(playButton, Color3.fromRGB(255, 214, 140), 2.5, 0.1)
playButton.MouseEnter:Connect(function()
	UI.SetBaseColor(playButton, Color3.fromRGB(240, 156, 58))
end)
playButton.MouseLeave:Connect(function()
	UI.SetBaseColor(playButton, Color3.fromRGB(220, 132, 42))
end)

local function makeMenuButton(text, y, color)
	local btn = UI.Button(mainPanel, {
		Size = UDim2.new(1, -64, 0, 50),
		Position = UDim2.new(0, 32, 0, y),
		Text = text,
		Font = UI.Fonts.Heading,
		TextSize = 22,
		BackgroundColor3 = color or UI.Colors.Wood,
	})
	return btn
end

local controlsButton = makeMenuButton("CONTROLS", 150)
local settingsButton = makeMenuButton("SETTINGS", 212)
local creditsButton = makeMenuButton("CREDITS", 274)

controlsButton.MouseButton1Click:Connect(function()
	openSubPanel(controlsPanel)
end)
settingsButton.MouseButton1Click:Connect(function()
	openSubPanel(settingsPanel)
end)
creditsButton.MouseButton1Click:Connect(function()
	openSubPanel(creditsPanel)
end)

UI.Label(mainPanel, {
	Name = "InviteHint",
	Size = UDim2.new(1, -44, 0, 56),
	Position = UDim2.new(0, 22, 1, -70),
	Text = "Invite friends from the Roblox menu. Everyone on this server builds the same cabins together!",
	Font = UI.Fonts.Body,
	TextSize = 14,
	TextColor3 = Color3.fromRGB(238, 214, 176),
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Center,
})

-- Play flow --------------------------------------------------------------------------
local started = false

local function enterFirstPersonCamera()
	local camera = workspace.CurrentCamera
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	if camera then
		local char = player.Character
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function fireReady()
	local ok = false
	for _ = 1, 120 do
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local readyEvent = remotes and remotes:FindFirstChild("PlayerReady")
		if readyEvent then
			readyEvent:FireServer()
			ok = true
			break
		end
		task.wait(0.1)
	end
	if not ok then
		warn("[We Build Cabins] Could not find PlayerReady RemoteEvent. Press Play again or check the server script.")
	end
end

local function startGame()
	if started then
		return
	end
	started = true
	playClick()
	stopOrbit()
	screen.Enabled = false
	player:SetAttribute("WBC_InGame", true)
	enterFirstPersonCamera()
	fireReady()
	player.CharacterAdded:Connect(function()
		task.wait(0.1)
		enterFirstPersonCamera()
	end)
end

playButton.MouseButton1Click:Connect(startGame)

player.CharacterAdded:Connect(function()
	if started or player:GetAttribute("WBC_InGame") == true then
		task.wait(0.1)
		enterFirstPersonCamera()
	end
end)

-- Start the live camera behind the menu.
startOrbit()
