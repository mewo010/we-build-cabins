--!nonstrict
-- Procedural, idempotent map builder for We Build Cabins.
-- Running MapBuilder.Build() again removes the old world and rebuilds it cleanly.

local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local CabinModel = require(script.Parent:WaitForChild("CabinModel"))

local MapBuilder = {}

local GROUND_Y = Config.GroundY
local WORLD_NAME = "WeBuildCabinsWorld"
local HIDDEN_NAME = "WBC_HiddenUpgrades"

local C = {
	Wood = Color3.fromRGB(128, 82, 45),
	WoodDark = Color3.fromRGB(86, 54, 34),
	WoodLight = Color3.fromRGB(172, 118, 68),
	Plank = Color3.fromRGB(186, 138, 86),
	Cream = Color3.fromRGB(250, 238, 212),
	Stone = Color3.fromRGB(134, 132, 128),
	StoneDark = Color3.fromRGB(104, 102, 100),
	Snow = Color3.fromRGB(242, 246, 250),
	Rock = Color3.fromRGB(118, 118, 124),
	RockDark = Color3.fromRGB(92, 94, 104),
	Gold = Color3.fromRGB(232, 182, 72),
	Leaf = Color3.fromRGB(56, 132, 78),
	LeafDark = Color3.fromRGB(40, 106, 66),
	LeafLight = Color3.fromRGB(78, 158, 94),
	Fire = Color3.fromRGB(255, 132, 38),
	FireHot = Color3.fromRGB(255, 210, 86),
}

local function applyProps(instance, props)
	for key, value in pairs(props or {}) do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	return instance
end

local function newPart(parent, props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.Wood
	part.Color = C.Wood
	part.Size = Vector3.new(1, 1, 1)
	applyProps(part, props)
	part.Parent = parent
	return part
end

local function box(parent, name, size, cf, color, material, extra)
	local props = {
		Name = name,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.Wood,
	}
	if extra then
		for key, value in pairs(extra) do
			props[key] = value
		end
	end
	return newPart(parent, props)
end

local function cylinder(parent, name, length, diameter, cf, color, material, extra)
	local props = {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, diameter, diameter),
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.Wood,
	}
	if extra then
		for key, value in pairs(extra) do
			props[key] = value
		end
	end
	return newPart(parent, props)
end

-- A board whose face looks toward +Z (south, toward the spawn point).
local function signBoard(parent, name, size, cf, text, bgColor, textColor, textSize)
	local board = box(parent, name, size, cf, bgColor or C.WoodDark, Enum.Material.WoodPlanks)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 45
	gui.LightInfluence = 0.15
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = textColor or C.Cream
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = text
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.04, 0)
	padding.PaddingRight = UDim.new(0.04, 0)
	padding.PaddingTop = UDim.new(0.04, 0)
	padding.PaddingBottom = UDim.new(0.04, 0)
	padding.Parent = label
	label.Parent = gui
	do
		local _ = textSize
	end
	return board, label
end

local function boxFrame(parent, name, size, cf, color, material, thickness)
	local part = box(parent, name, size, cf, color, material)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 45
	gui.Parent = part
	local border = Instance.new("Frame")
	border.BackgroundTransparency = 1
	border.Size = UDim2.fromScale(1, 1)
	border.Parent = gui
	for _, side in ipairs({ "Top", "Bottom", "Left", "Right" }) do
		local bar = Instance.new("Frame")
		bar.BackgroundColor3 = color
		bar.BorderSizePixel = 0
		bar.BackgroundTransparency = 0
		if side == "Top" or side == "Bottom" then
			bar.Size = UDim2.new(1, 0, 0, thickness or 0.5)
			bar.Position = (side == "Top") and UDim2.fromScale(0, 0) or UDim2.new(0, 0, 1, -thickness)
		else
			bar.Size = UDim2.new(0, thickness or 0.5, 1, 0)
			bar.Position = (side == "Left") and UDim2.fromScale(0, 0) or UDim2.new(1, -thickness, 0, 0)
		end
		bar.Parent = border
	end
	do
		local _ = material
	end
	return part
end

local function addPrompt(part, actionText, objectText, keyCode, holdDuration)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = keyCode or Enum.KeyCode.E
	prompt.HoldDuration = holdDuration or 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

-- Lighting ---------------------------------------------------------------
local function buildLighting()
	for _, child in ipairs(Lighting:GetChildren()) do
		if string.sub(child.Name, 1, 4) == "WBC_" then
			child:Destroy()
		end
	end
	Lighting.ClockTime = Config.DayNight.StartClockTime
	Lighting.GeographicLatitude = 48
	Lighting.Brightness = 3.2
	Lighting.Ambient = Color3.fromRGB(104, 112, 122)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 164, 178)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.7
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.ShadowSoftness = 0.35

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "WBC_Atmosphere"
	atmosphere.Density = 0.26
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(205, 228, 255)
	atmosphere.Decay = Color3.fromRGB(120, 156, 204)
	atmosphere.Glare = 0.22
	atmosphere.Haze = 1.6
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "WBC_Bloom"
	bloom.Intensity = 0.38
	bloom.Size = 20
	bloom.Threshold = 1.15
	bloom.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Name = "WBC_SunRays"
	sunRays.Intensity = 0.13
	sunRays.Spread = 0.75
	sunRays.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Name = "WBC_ColorCorrection"
	colorCorrection.Brightness = 0.015
	colorCorrection.Contrast = 0.09
	colorCorrection.Saturation = 0.2
	colorCorrection.TintColor = Color3.fromRGB(255, 248, 236)
	colorCorrection.Parent = Lighting
end

-- Terrain and lake ---------------------------------------------------------
local function distToSegment(px, pz, ax, az, bx, bz)
	local abx, abz = bx - ax, bz - az
	local lengthSq = abx * abx + abz * abz
	if lengthSq <= 0.0001 then
		return math.sqrt((px - ax) ^ 2 + (pz - az) ^ 2)
	end
	local t = math.clamp(((px - ax) * abx + (pz - az) * abz) / lengthSq, 0, 1)
	local cx, cz = ax + abx * t, az + abz * t
	return math.sqrt((px - cx) ^ 2 + (pz - cz) ^ 2)
end

local function inLake(x, z, padding)
	for _, lake in ipairs(Config.Locations.Lake) do
		local dx, dz = x - lake.x, z - lake.z
		if dx * dx + dz * dz < (lake.r + (padding or 0)) ^ 2 then
			return true
		end
	end
	return false
end

local function inDockArea(x, z, padding)
	local pad = padding or 0
	return x > 38 - pad and x < 54 + pad and z > -102 - pad and z < -46 + pad
end

local function nearPlot(x, z, padding)
	local pad = padding or 0
	for _, plot in ipairs(Config.Locations.Plots) do
		if math.abs(x - plot.x) < 10.5 + pad and math.abs(z - plot.z) < 8 + pad then
			return true
		end
	end
	return false
end

local function nearPath(x, z, padding)
	local path = Config.Locations.PathToDock
	local d = distToSegment(x, z, path.fromX, path.fromZ, path.toX, path.toZ)
	return d < path.width / 2 + (padding or 0)
end

local TERRAIN_SIZE = 900

local function buildTerrain()
	local terrain = workspace.Terrain
	terrain:Clear()
	-- A big grass plateau. Top surface is at GROUND_Y.
	terrain:FillBlock(CFrame.new(0, -5.0, 0), Vector3.new(TERRAIN_SIZE, 10.8, TERRAIN_SIZE), Enum.Material.Grass)

	-- Soft rolling hills far outside the play area, so the horizon is not flat.
	-- Each hill is a huge grass ball sunk into the ground; only its cap shows.
	for i = 0, 13 do
		local ang = math.rad(i * 26 + 8)
		local dist = 392 + ((i * 47) % 5) * 9
		local r = 128 + ((i * 31) % 4) * 8
		local height = 26 + ((i * 53) % 5) * 6
		local x = math.cos(ang) * dist
		local z = math.sin(ang) * dist
		local centerY = GROUND_Y + height - r
		terrain:FillBall(Vector3.new(x, centerY, z), r, Enum.Material.Grass)
		if i % 3 == 0 and height >= 38 then
			terrain:FillBall(Vector3.new(x, centerY + r - 5, z), r * 0.3, Enum.Material.Snow)
		end
	end

	-- Sand shore and a round lake basin.
	for _, lake in ipairs(Config.Locations.Lake) do
		terrain:FillCylinder(CFrame.new(lake.x, GROUND_Y - 0.06, lake.z), 0.34, lake.r + 4.5, Enum.Material.Sand)
		local basinCenterY = GROUND_Y + 0.15
		terrain:FillBall(Vector3.new(lake.x, basinCenterY, lake.z), lake.r, Enum.Material.Air)
		local bottom = basinCenterY - lake.r
		local waterTop = Config.WaterLevel
		local height = waterTop - bottom
		if height > 0.5 and lake.r > 1 then
			terrain:FillCylinder(CFrame.new(lake.x, (waterTop + bottom) / 2, lake.z), height, math.max(0.5, lake.r - 0.6), Enum.Material.Water)
		end
	end

	-- Real cloud layer in the sky (added in 2021, safe to skip if a place does not allow it).
	pcall(function()
		local clouds = terrain:FindFirstChildOfClass("Clouds")
		if not clouds then
			clouds = Instance.new("Clouds")
			clouds.Parent = terrain
		end
		clouds.Cover = 0.62
		clouds.Density = 0.42
		clouds.Color = Color3.fromRGB(250, 252, 255)
	end)
end

-- Trees --------------------------------------------------------------------
local TREE_PALETTES = {
	{ Color3.fromRGB(30, 84, 58), Color3.fromRGB(42, 110, 70), Color3.fromRGB(58, 134, 84), Color3.fromRGB(84, 160, 102) },
	{ Color3.fromRGB(26, 78, 62), Color3.fromRGB(38, 104, 78), Color3.fromRGB(52, 128, 92), Color3.fromRGB(74, 152, 106) },
	{ Color3.fromRGB(40, 92, 54), Color3.fromRGB(56, 118, 66), Color3.fromRGB(76, 144, 82), Color3.fromRGB(104, 168, 100) },
	{ Color3.fromRGB(34, 88, 74), Color3.fromRGB(48, 114, 90), Color3.fromRGB(64, 140, 106), Color3.fromRGB(92, 166, 122) },
}

-- Rings of round needle clumps, wide at the bottom and narrow at the top.
local TREE_RINGS = {
	{ y = 5.2, ring = 2.55, r = 2.3, count = 5 },
	{ y = 7.25, ring = 2.1, r = 2.05, count = 4 },
	{ y = 9.15, ring = 1.65, r = 1.85, count = 4 },
	{ y = 10.95, ring = 1.25, r = 1.6, count = 3 },
	{ y = 12.55, ring = 0.8, r = 1.35, count = 2 },
	{ y = 14.0, ring = 0, r = 1.25, count = 1 },
}

function MapBuilder.CreatePineTree(parent, position, scale, variant)
	local s = scale or 1
	local v = variant or 1
	local palette = TREE_PALETTES[((v - 1) % #TREE_PALETTES) + 1]
	local rng = Random.new(1000 + v * 97)
	local model = Instance.new("Model")
	model.Name = "PineTree"
	model:SetAttribute("TreeKind", "Pine")
	model:SetAttribute("Standing", true)
	model:SetAttribute("Variant", v)
	model:SetAttribute("Scale", s)

	local base = Vector3.new(position.X, GROUND_Y, position.Z)

	-- Trunk: thick base, thinner top, root flare and bark colour variation.
	local trunkColor = Color3.fromRGB(96, 64, 44):Lerp(Color3.fromRGB(124, 86, 58), rng:NextNumber(0, 1))
	cylinder(model, "TrunkBase", 3.6 * s, 1.7 * s, CFrame.new(base + Vector3.new(0, 1.8 * s, 0)) * CFrame.Angles(0, 0, math.pi / 2), trunkColor, Enum.Material.Wood)
	cylinder(model, "Trunk", 8.8 * s, 1.05 * s, CFrame.new(base + Vector3.new(0, 6.3 * s, 0)) * CFrame.Angles(0, 0, math.pi / 2), trunkColor:Lerp(Color3.fromRGB(140, 98, 66), 0.3), Enum.Material.Wood)
	for i = 0, 2 do
		local ang = (i / 3) * math.pi * 2 + v * 0.4
		local rootCF = CFrame.new(base + Vector3.new(math.cos(ang) * 0.85 * s, 0.35 * s, math.sin(ang) * 0.85 * s)) * CFrame.Angles(0, -ang, math.rad(40)) * CFrame.Angles(0, 0, math.pi / 2)
		cylinder(model, "Root", 1.9 * s, 0.55 * s, rootCF, trunkColor, Enum.Material.Wood)
	end

	-- Foliage: soft round needle clumps, each one slightly different in size and shade.
	for ringIndex, ring in ipairs(TREE_RINGS) do
		local count = ring.count
		for i = 1, count do
			local ang = (i / count) * math.pi * 2 + ringIndex * 0.55 + v
			local jitter = rng:NextNumber(0.88, 1.12)
			local px = math.cos(ang) * ring.ring * s * jitter
			local pz = math.sin(ang) * ring.ring * s * jitter
			local py = ring.y * s + rng:NextNumber(-0.2, 0.2) * s
			local size = ring.r * s * rng:NextNumber(0.9, 1.1)
			local shade = palette[math.clamp(((i + ringIndex + v) % #palette) + 1, 1, #palette)]
			newPart(model, {
				Name = "Needles" .. tostring(ringIndex) .. "_" .. tostring(i),
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(size * 2.15, size * 1.55, size * 2.15),
				CFrame = CFrame.new(base + Vector3.new(px, py, pz)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.3, 0.3)),
				Color = shade,
				Material = Enum.Material.LeafyGrass,
				CanCollide = false,
				CastShadow = true,
			})
			if ringIndex == #TREE_RINGS or (ringIndex == #TREE_RINGS - 1 and (v % 4 == 0)) then
				-- Light snow dusting on the top of some pines.
				newPart(model, {
					Name = "SnowCap",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(size * 1.55, size * 0.7, size * 1.55),
					CFrame = CFrame.new(base + Vector3.new(px, py + size * 0.62, pz)),
					Color = C.Snow,
					Material = Enum.Material.Snow,
					CanCollide = false,
					CastShadow = false,
				})
			end
		end
	end

	model.WorldPivot = CFrame.new(base)
	model.Parent = parent
	return model
end

local function buildForest(world)
	local trees = Instance.new("Folder")
	trees.Name = "Trees"
	trees.Parent = world
	local rng = Random.new(424242)
	local placed = {}
	local attempts = 0
	while #placed < 150 and attempts < 14000 do
		attempts += 1
		local x = rng:NextNumber(-238, 238)
		local z = rng:NextNumber(-238, 238)
		local cx, cz = 0, 24
		local dCenter = math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
		local ok = true
		if dCenter < 62 or dCenter > 238 then
			ok = false
		end
		if ok and (inLake(x, z, 9) or inDockArea(x, z, 5) or nearPlot(x, z, 4) or nearPath(x, z, 7)) then
			ok = false
		end
		if ok then
			for _, other in ipairs(placed) do
				local dx, dz = x - other.x, z - other.z
				local minGap = other.d or 10.5
				if dx * dx + dz * dz < minGap * minGap then
					ok = false
					break
				end
			end
		end
		if ok then
			local scale = rng:NextNumber(0.85, 1.1)
			if dCenter > 120 then
				scale = rng:NextNumber(1.0, 1.4)
			elseif dCenter > 90 then
				scale = rng:NextNumber(0.95, 1.2)
			end
			local variant = rng:NextInteger(1, 8)
			MapBuilder.CreatePineTree(trees, Vector3.new(x, GROUND_Y, z), scale, variant)
			placed[#placed + 1] = { x = x, z = z, d = dCenter < 85 and 9.0 or 11.5 }
		end
	end
	return trees
end

-- Plots and foundations -----------------------------------------------------
local function buildPlotFoundation(plotFolder, plot)
	local plotRoot = Instance.new("Folder")
	plotRoot.Name = "Plot_" .. tostring(plot.index)
	plotRoot.Parent = plotFolder
	local baseCF = CFrame.new(plot.x, GROUND_Y, plot.z) * CFrame.Angles(0, math.rad(plot.yaw or 0), 0)

	-- Stone slab foundation, top at GROUND_Y + FoundationHeight.
	local slabW, slabD = 4.9, 5.55
	for ix = -1, 1 do
		for iz = -1, 1, 2 do
			local posX = ix * 5.0
			local posZ = iz * 2.82
			local shade = C.Stone:Lerp(C.StoneDark, ((ix + 2) * 7 + (iz + 2) * 3) % 5 / 10)
			box(plotRoot, "FoundationStone", Vector3.new(slabW, Config.FoundationHeight, slabD), baseCF * CFrame.new(posX, Config.FoundationHeight / 2, posZ), shade, Enum.Material.Cobblestone, {
				CanCollide = true,
			})
		end
	end
	-- Front step.
	box(plotRoot, "FoundationStep", Vector3.new(4.2, 0.26, 1.3), baseCF * CFrame.new(0, 0.13, 6.55), C.StoneDark, Enum.Material.Cobblestone)

	-- Blueprint previews on the reserved plots (3 and 4).
	if not plot.active and plot.preview then
		local cabinBaseCF = baseCF * CFrame.new(0, Config.FoundationHeight, 0)
		CabinModel.CreateGhostsFolder(plotRoot, cabinBaseCF, plot.preview, true)
		local sign = Instance.new("Model")
		sign.Name = "PreviewSign"
		sign.Parent = plotRoot
		box(sign, "Post", Vector3.new(0.35, 3.2, 0.35), baseCF * CFrame.new(-3.8, 1.6, 6.0), C.WoodDark, Enum.Material.Wood)
		signBoard(sign, "PreviewBoard", Vector3.new(6.2, 1.7, 0.25), baseCF * CFrame.new(0, 3.2, 6.0), "FUTURE PLOT " .. tostring(plot.index) .. "\nBlueprint preview", C.WoodDark, C.Cream, 18)
	end

	-- Plot sign / lock board.
	if plot.index == 2 then
		local lock = Instance.new("Model")
		lock.Name = "PlotLock_2"
		lock.Parent = plotRoot
		box(lock, "PostL", Vector3.new(0.35, 3.6, 0.35), baseCF * CFrame.new(-3.4, 1.8, 6.2), C.WoodDark, Enum.Material.Wood)
		box(lock, "PostR", Vector3.new(0.35, 3.6, 0.35), baseCF * CFrame.new(3.4, 1.8, 6.2), C.WoodDark, Enum.Material.Wood)
		signBoard(lock, "LockBoard", Vector3.new(8.2, 2.7, 0.3), baseCF * CFrame.new(0, 4.5, 6.2), "PLOT 2 LOCKED\nBuy 'Second Plot' at the Workshop Shop", C.WoodDark, C.Cream, 20)
	elseif plot.index == 1 then
		box(plotRoot, "PlotSignPost", Vector3.new(0.35, 3.0, 0.35), baseCF * CFrame.new(-7.2, 1.5, 6.2), C.WoodDark, Enum.Material.Wood)
		signBoard(plotRoot, "PlotSign", Vector3.new(4.6, 1.4, 0.25), baseCF * CFrame.new(-7.2, 3.3, 6.2), "PLOT 1\nOpen for orders", C.WoodDark, C.Cream, 18)
	end
	return plotRoot
end

local function buildPlots(world)
	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = world
	for _, plot in ipairs(Config.Locations.Plots) do
		buildPlotFoundation(plotsFolder, plot)
	end
	return plotsFolder
end

-- Path stones ----------------------------------------------------------------
local function buildPaths(world, props)
	local rng = Random.new(9911)
	local function stone(x, z, size)
		box(props, "PathStone", Vector3.new(size, 0.12, size * 0.8), CFrame.new(x, GROUND_Y + 0.02, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), C.Stone:Lerp(Color3.fromRGB(168, 160, 148), rng:NextNumber(0, 1)), Enum.Material.Slate, {
			CanCollide = false,
		})
	end
	for i = 0, 9 do
		stone(rng:NextNumber(-1.4, 1.4), 65.5 - i * 1.45, rng:NextNumber(2.0, 3.0))
	end
	for i = 0, 8 do
		stone(2.5 + i * 2.2 + rng:NextNumber(-0.4, 0.4), 45.5 - i * 0.5 + rng:NextNumber(-0.6, 1.0), rng:NextNumber(1.7, 2.6))
	end
	-- Path toward the dock.
	local path = Config.Locations.PathToDock
	for i = 1, 22 do
		local t = i / 23
		local x = path.fromX + (path.toX - path.fromX) * t + rng:NextNumber(-2.2, 2.2)
		local z = path.fromZ + (path.toZ - path.fromZ) * t
		if not inLake(x, z, 1) and not inDockArea(x, z, 0) then
			stone(x, z, rng:NextNumber(1.6, 2.6))
		end
	end
end

-- Order board ---------------------------------------------------------------
local function buildOrderBoard(world, interact)
	local stations = world.Stations
	local model = Instance.new("Model")
	model.Name = "OrderBoard"
	model.Parent = stations
	local bx, bz = 0, 50.0
	-- Posts.
	box(model, "PostLeft", Vector3.new(0.55, 8.2, 0.55), CFrame.new(bx - 4.0, GROUND_Y + 4.1, bz - 0.1), C.WoodDark, Enum.Material.Wood)
	box(model, "PostRight", Vector3.new(0.55, 8.2, 0.55), CFrame.new(bx + 4.0, GROUND_Y + 4.1, bz - 0.1), C.WoodDark, Enum.Material.Wood)
	-- Main board.
	signBoard(model, "Board", Vector3.new(9.4, 5.2, 0.42), CFrame.new(bx, GROUND_Y + 5.0, bz), "ORDER BOARD\nAccept cabin orders  •  Deliver finished cabins", Color3.fromRGB(64, 42, 26), C.Cream, 22)
	-- Little roof.
	box(model, "RoofLeft", Vector3.new(5.6, 0.3, 2.2), CFrame.new(bx - 2.3, GROUND_Y + 8.4, bz + 0.35) * CFrame.Angles(0, 0, math.rad(-18)), Color3.fromRGB(122, 72, 44), Enum.Material.WoodPlanks)
	box(model, "RoofRight", Vector3.new(5.6, 0.3, 2.2), CFrame.new(bx + 2.3, GROUND_Y + 8.4, bz + 0.35) * CFrame.Angles(0, 0, math.rad(18)), Color3.fromRGB(112, 64, 40), Enum.Material.WoodPlanks)
	-- Pinned order papers.
	for i = 0, 2 do
		box(model, "Note" .. tostring(i), Vector3.new(1.4, 1.5, 0.06), CFrame.new(bx - 2.8 + i * 2.8, GROUND_Y + 6.2, bz + 0.25), C.Cream, Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	-- Delivery crate with a bright ribbon.
	box(model, "DeliveryCrate", Vector3.new(2.2, 1.6, 2.0), CFrame.new(bx + 6.4, GROUND_Y + 0.8, bz + 1.0), C.WoodLight, Enum.Material.WoodPlanks)
	box(model, "DeliveryRibbon", Vector3.new(2.3, 0.3, 2.1), CFrame.new(bx + 6.4, GROUND_Y + 1.15, bz + 1.0), C.Fire, Enum.Material.SmoothPlastic, { CanCollide = false })

	do
		local _ = interact
	end
end

-- Workshop: workbench, saw, shop, tool rack, upgrade props --------------------
local function buildWorkbench(world)
	local model = Instance.new("Model")
	model.Name = "Workbench"
	model.Parent = world.Stations
	local x, z = 23, 43.8
	local topY = GROUND_Y + 3.0
	box(model, "TableTop", Vector3.new(6.2, 0.36, 2.8), CFrame.new(x, topY, z), C.WoodLight, Enum.Material.WoodPlanks)
	for _, dx in ipairs({ -2.7, 2.7 }) do
		for _, dz in ipairs({ -1.05, 1.05 }) do
			box(model, "Leg", Vector3.new(0.4, 3.0, 0.4), CFrame.new(x + dx, GROUND_Y + 1.5, z + dz), C.WoodDark, Enum.Material.Wood)
		end
	end
	box(model, "LowerShelf", Vector3.new(5.6, 0.24, 2.1), CFrame.new(x, GROUND_Y + 1.0, z), C.Wood, Enum.Material.WoodPlanks)
	box(model, "BackBoard", Vector3.new(6.4, 3.8, 0.28), CFrame.new(x, topY + 2.1, z - 1.3), C.WoodDark, Enum.Material.WoodPlanks)
	-- Vise, mallet, bark pile and tools on the bench.
	box(model, "Vise", Vector3.new(0.9, 0.7, 0.7), CFrame.new(x - 2.2, topY + 0.52, z + 0.7), Color3.fromRGB(104, 108, 116), Enum.Material.Metal)
	box(model, "MalletHead", Vector3.new(1.1, 0.45, 0.5), CFrame.new(x - 0.8, topY + 0.42, z + 0.2), C.WoodDark, Enum.Material.Wood)
	box(model, "MalletHandle", Vector3.new(0.2, 0.2, 1.7), CFrame.new(x - 0.8, topY + 0.42, z - 0.45), C.WoodLight, Enum.Material.Wood)
	box(model, "BarkSheet", Vector3.new(1.8, 0.08, 0.9), CFrame.new(x + 1.4, topY + 0.23, z + 0.55) * CFrame.Angles(0, 0.3, 0), Color3.fromRGB(96, 62, 40), Enum.Material.Wood, { CanCollide = false })
	-- Hanging tools on the back board.
	box(model, "HangingAxeHandle", Vector3.new(0.2, 2.3, 0.2), CFrame.new(x - 2.2, topY + 2.1, z - 1.08), C.WoodLight, Enum.Material.Wood, { CanCollide = false })
	box(model, "HangingAxeHead", Vector3.new(0.25, 0.7, 1.0), CFrame.new(x - 2.2, topY + 3.0, z - 0.75), Color3.fromRGB(176, 182, 190), Enum.Material.Metal, { CanCollide = false })
	box(model, "HangingSaw", Vector3.new(0.16, 2.4, 0.55), CFrame.new(x + 2.1, topY + 2.0, z - 1.08), Color3.fromRGB(198, 204, 212), Enum.Material.Metal, { CanCollide = false })
	-- A big bark-stripping stump beside the bench.
	cylinder(model, "Stump", 1.6, 3.0, CFrame.new(x - 4.4, GROUND_Y + 0.8, z + 0.4) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(112, 78, 52), Enum.Material.Wood)
	cylinder(model, "StumpTop", 0.16, 2.5, CFrame.new(x - 4.4, GROUND_Y + 1.65, z + 0.4) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(200, 158, 106), Enum.Material.WoodPlanks, { CanCollide = false })
	-- Hanging sign above the workbench.
	box(model, "SignPostL", Vector3.new(0.25, 2.2, 0.25), CFrame.new(x - 2.9, topY + 4.6, z - 1.2), C.WoodDark, Enum.Material.Wood, { CanCollide = false })
	box(model, "SignPostR", Vector3.new(0.25, 2.2, 0.25), CFrame.new(x + 2.9, topY + 4.6, z - 1.2), C.WoodDark, Enum.Material.Wood, { CanCollide = false })
	signBoard(model, "WorkbenchSign", Vector3.new(6.2, 1.3, 0.24), CFrame.new(x, topY + 5.25, z - 0.8), "WORKBENCH  •  BARK STRIPPER", Color3.fromRGB(70, 44, 26), C.Cream, 18)
end

local function buildSawStation(world)
	local model = Instance.new("Model")
	model.Name = "SawStation"
	model.Parent = world.Stations
	local x, z = 35, 43.8
	local topY = GROUND_Y + 2.7
	-- Saw table frame.
	box(model, "SawTable", Vector3.new(6.6, 0.4, 3.0), CFrame.new(x, topY, z), C.WoodLight, Enum.Material.WoodPlanks)
	for _, dx in ipairs({ -2.9, 2.9 }) do
		for _, dz in ipairs({ -1.15, 1.15 }) do
			box(model, "SawLeg", Vector3.new(0.42, 2.7, 0.42), CFrame.new(x + dx, GROUND_Y + 1.35, z + dz), C.WoodDark, Enum.Material.Wood)
		end
	end
	-- Big circular blade in a wooden guard. Cylinder axis Z: rotate 90 degrees on Y.
	local bladeCF = CFrame.new(x - 0.4, topY + 1.95, z - 0.15) * CFrame.Angles(0, math.pi / 2, 0)
	cylinder(model, "SawBlade", 0.14, 3.7, bladeCF, Color3.fromRGB(204, 210, 218), Enum.Material.Metal, { CanCollide = false })
	cylinder(model, "SawHub", 0.24, 0.8, bladeCF, Color3.fromRGB(82, 86, 94), Enum.Material.Metal, { CanCollide = false })
	box(model, "SawGuard", Vector3.new(4.2, 0.5, 1.1), CFrame.new(x - 0.4, topY + 4.05, z - 0.15) * CFrame.Angles(0, 0, math.rad(8)), C.WoodDark, Enum.Material.Wood)
	box(model, "SawBack", Vector3.new(0.5, 5.3, 3.0), CFrame.new(x - 3.1, GROUND_Y + 2.65, z), C.Wood, Enum.Material.WoodPlanks)
	-- Log carriage and plank out-feed.
	box(model, "LogCarriage", Vector3.new(2.8, 0.5, 3.4), CFrame.new(x + 1.5, topY + 0.45, z + 0.1), C.Wood, Enum.Material.WoodPlanks)
	cylinder(model, "CarriageLog", 2.8, 0.7, CFrame.new(x + 1.4, topY + 1.05, z + 0.2), Color3.fromRGB(126, 84, 52), Enum.Material.Wood, { CanCollide = false })
	for i = 0, 3 do
		box(model, "PlankStack", Vector3.new(3.6, 0.22, 0.6), CFrame.new(x + 4.2, GROUND_Y + 0.28 + i * 0.24, z - 0.8 + (i % 2) * 0.12), C.Plank:Lerp(C.WoodLight, i / 5), Enum.Material.WoodPlanks)
	end
	box(model, "SawSignPostL", Vector3.new(0.25, 2.0, 0.25), CFrame.new(x - 2.9, topY + 4.7, z - 1.3), C.WoodDark, Enum.Material.Wood, { CanCollide = false })
	box(model, "SawSignPostR", Vector3.new(0.25, 2.0, 0.25), CFrame.new(x + 2.9, topY + 4.7, z - 1.3), C.WoodDark, Enum.Material.Wood, { CanCollide = false })
	signBoard(model, "SawSign", Vector3.new(6.2, 1.3, 0.24), CFrame.new(x, topY + 5.25, z - 0.9), "SAW MILL  •  STRIPPED LOGS TO PLANKS", Color3.fromRGB(70, 44, 26), C.Cream, 18)
end

local function buildShop(world)
	local model = Instance.new("Model")
	model.Name = "WorkshopShop"
	model.Parent = world.Stations
	local x, z = 29, 34.6
	local counterTop = GROUND_Y + 3.3
	-- Counter and back wall.
	box(model, "Counter", Vector3.new(6.8, 1.0, 2.3), CFrame.new(x, GROUND_Y + 2.85, z + 0.5), C.WoodLight, Enum.Material.WoodPlanks)
	box(model, "CounterBase", Vector3.new(6.4, 2.4, 2.0), CFrame.new(x, GROUND_Y + 1.35, z + 0.5), C.Wood, Enum.Material.WoodPlanks)
	box(model, "ShopBack", Vector3.new(7.4, 5.2, 0.35), CFrame.new(x, GROUND_Y + 3.0, z - 1.1), C.WoodDark, Enum.Material.WoodPlanks)
	for _, dx in ipairs({ -3.5, 3.5 }) do
		box(model, "ShopPost", Vector3.new(0.34, 6.2, 0.34), CFrame.new(x + dx, GROUND_Y + 3.1, z + 1.45), C.WoodDark, Enum.Material.Wood)
	end
	-- Striped awning. Front edge is slightly lower.
	for i = 0, 5 do
		local color = (i % 2 == 0) and Color3.fromRGB(212, 86, 58) or C.Cream
		box(model, "AwningStripe", Vector3.new(1.34, 0.2, 3.7), CFrame.new(x - 3.35 + i * 1.34, GROUND_Y + 6.25, z + 0.95) * CFrame.Angles(math.rad(-14), 0, 0), color, Enum.Material.Fabric, { CanCollide = false })
	end
	signBoard(model, "ShopSign", Vector3.new(6.8, 1.15, 0.24), CFrame.new(x, GROUND_Y + 6.95, z + 1.42), "WORKSHOP SHOP  •  TOOLS & UPGRADES", Color3.fromRGB(70, 44, 26), C.Cream, 18)
	-- Display crates and a money box on the counter.
	box(model, "Crate", Vector3.new(1.3, 0.9, 1.1), CFrame.new(x - 2.6, counterTop + 0.45, z + 0.55), C.Wood, Enum.Material.WoodPlanks)
	box(model, "CashBox", Vector3.new(0.9, 0.5, 0.7), CFrame.new(x + 2.7, counterTop + 0.25, z + 0.55), Color3.fromRGB(76, 112, 84), Enum.Material.WoodPlanks)
end

local function buildToolRack(world)
	local model = Instance.new("Model")
	model.Name = "ToolRack"
	model.Parent = world.Stations
	local x, z = 16.4, 43.5
	box(model, "PostL", Vector3.new(0.3, 5.6, 0.3), CFrame.new(x - 2.3, GROUND_Y + 2.8, z), C.WoodDark, Enum.Material.Wood)
	box(model, "PostR", Vector3.new(0.3, 5.6, 0.3), CFrame.new(x + 2.3, GROUND_Y + 2.8, z), C.WoodDark, Enum.Material.Wood)
	for i = 0, 2 do
		box(model, "Rail" .. tostring(i), Vector3.new(4.9, 0.22, 0.3), CFrame.new(x, GROUND_Y + 1.8 + i * 1.5, z), C.Wood, Enum.Material.WoodPlanks)
	end
	box(model, "ShovelHandle", Vector3.new(0.16, 2.6, 0.16), CFrame.new(x - 1.4, GROUND_Y + 2.7, z + 0.22), C.WoodLight, Enum.Material.Wood, { CanCollide = false })
	box(model, "ShovelHead", Vector3.new(0.6, 0.9, 0.14), CFrame.new(x - 1.4, GROUND_Y + 1.3, z + 0.25), Color3.fromRGB(158, 164, 172), Enum.Material.Metal, { CanCollide = false })
	box(model, "SawHandle", Vector3.new(0.9, 0.7, 0.18), CFrame.new(x + 0.2, GROUND_Y + 4.2, z + 0.22), C.WoodDark, Enum.Material.Wood, { CanCollide = false })
	box(model, "SawBladeHang", Vector3.new(0.16, 2.4, 0.65), CFrame.new(x + 1.0, GROUND_Y + 2.9, z + 0.22), Color3.fromRGB(192, 198, 206), Enum.Material.Metal, { CanCollide = false })
	signBoard(model, "RackSign", Vector3.new(4.6, 0.9, 0.22), CFrame.new(x, GROUND_Y + 5.8, z + 0.1), "TOOL RACK", C.WoodDark, C.Cream, 16)
end

local function buildLumberYard(world)
	local model = Instance.new("Model")
	model.Name = "LumberYard"
	model.Parent = world.Props
	local x, z = -48, 48
	-- Pyramid log stacks, cylinders along X.
	local rows = { { 3, 0 }, { 2, 1 }, { 1, 2 } }
	for _, row in ipairs(rows) do
		for i = 1, row[1] do
			local offset = (i - (row[1] + 1) / 2) * 1.65
			local y = GROUND_Y + 0.85 + row[2] * 1.5
			cylinder(model, "YardLog", 6.2, 1.5, CFrame.new(x - 3.5, y, z + offset), C.Wood:Lerp(C.WoodLight, (i + row[2]) % 3 / 3), Enum.Material.Wood)
		end
	end
	for i = 0, 4 do
		for j = 0, 3 do
			box(model, "YardPlank", Vector3.new(6.0, 0.22, 0.62), CFrame.new(x + 4.8, GROUND_Y + 0.25 + i * 0.24, z - 1.2 + j * 0.7), C.Plank:Lerp(C.WoodLight, j / 4), Enum.Material.WoodPlanks)
		end
	end
	box(model, "Sawhorse", Vector3.new(4.5, 0.34, 0.6), CFrame.new(x + 4.6, GROUND_Y + 1.65, z + 3.0), C.WoodDark, Enum.Material.Wood)
	box(model, "YardSignPost", Vector3.new(0.3, 3.2, 0.3), CFrame.new(x - 3.5, GROUND_Y + 1.6, z - 5.0), C.WoodDark, Enum.Material.Wood)
	signBoard(model, "YardSign", Vector3.new(5.0, 1.3, 0.24), CFrame.new(x - 3.5, GROUND_Y + 3.6, z - 5.0), "LUMBER YARD\nRaw logs  •  Planks", C.WoodDark, C.Cream, 16)
end

-- Campfire and rest area -----------------------------------------------------
local function buildCampfire(world)
	local model = Instance.new("Model")
	model.Name = "Campfire"
	model.Parent = world.Props
	local fx, fz = Config.Locations.Campfire.x, Config.Locations.Campfire.z
	-- Stone ring.
	for i = 0, 9 do
		local angle = (i / 10) * math.pi * 2
		local sx = fx + math.cos(angle) * 2.55
		local sz = fz + math.sin(angle) * 2.55
		box(model, "FireStone", Vector3.new(1.15, 0.75, 0.95), CFrame.new(sx, GROUND_Y + 0.3, sz) * CFrame.Angles(0, angle, 0), C.Stone:Lerp(C.StoneDark, i % 2), Enum.Material.Cobblestone)
	end
	-- Charred logs leaning into a teepee.
	for i = 0, 4 do
		local angle = (i / 5) * math.pi * 2
		local base = Vector3.new(fx + math.cos(angle) * 1.1, GROUND_Y + 0.35, fz + math.sin(angle) * 1.1)
		local top = Vector3.new(fx, GROUND_Y + 2.1, fz)
		local mid = (base + top) / 2
		local dir = (top - base)
		local length = dir.Magnitude
		local cf = CFrame.lookAt(mid, top) * CFrame.Angles(0, math.pi / 2, 0)
		cylinder(model, "FireLog", length, 0.46, cf, Color3.fromRGB(78, 50, 34), Enum.Material.Wood)
	end
	-- Glowing embers and flame shapes.
	cylinder(model, "Embers", 0.3, 2.1, CFrame.new(fx, GROUND_Y + 0.3, fz) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(240, 110, 36), Enum.Material.Neon, { CanCollide = false })
	local flame1 = box(model, "FlameCore", Vector3.new(1.0, 2.0, 1.0), CFrame.new(fx, GROUND_Y + 1.55, fz) * CFrame.Angles(0, 0.5, math.rad(8)), C.Fire, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	box(model, "FlameHot", Vector3.new(0.55, 1.3, 0.55), CFrame.new(fx + 0.1, GROUND_Y + 1.55, fz - 0.05) * CFrame.Angles(math.rad(8), 0.2, 0), C.FireHot, Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	local light = Instance.new("PointLight")
	light.Name = "FireLight"
	light.Color = Color3.fromRGB(255, 156, 72)
	light.Brightness = 2.6
	light.Range = 26
	light.Shadows = true
	light.Parent = flame1

	local fire = Instance.new("ParticleEmitter")
	fire.Name = "CampfireFlames"
	fire.Texture = "rbxasset://textures/particles/fire_main.dds"
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 96, 32))
	fire.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.0),
		NumberSequenceKeypoint.new(0.5, 1.9),
		NumberSequenceKeypoint.new(1, 0.3),
	})
	fire.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.6, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	fire.Lifetime = NumberRange.new(0.55, 1.0)
	fire.Rate = 24
	fire.Speed = NumberRange.new(2.4, 4.2)
	fire.SpreadAngle = Vector2.new(14, 14)
	fire.Acceleration = Vector3.new(0, 2.2, 0)
	fire.LightEmission = 0.8
	fire.Parent = flame1

	-- Seat logs around the fire. Walk onto one to sit.
	local seatAngles = { 25, 115, 205, 295 }
	for i, deg in ipairs(seatAngles) do
		local angle = math.rad(deg + 180)
		local radius = 6.2
		local sx = fx + math.cos(angle) * radius
		local sz = fz + math.sin(angle) * radius
		local seat = Instance.new("Seat")
		seat.Name = "CampfireSeat" .. tostring(i)
		seat.Anchored = true
		seat.Size = Vector3.new(4.4, 1.1, 1.25)
		seat.TopSurface = Enum.SurfaceType.Smooth
		seat.BottomSurface = Enum.SurfaceType.Smooth
		seat.Material = Enum.Material.Wood
		seat.Color = C.Wood
		seat.CFrame = CFrame.lookAt(Vector3.new(sx, GROUND_Y + 0.55, sz), Vector3.new(fx, GROUND_Y + 0.55, fz))
		seat.Parent = model
	end
	-- A stump and a small woodpile for flavor.
	cylinder(model, "WoodpileStump", 1.1, 2.6, CFrame.new(fx - 5.5, GROUND_Y + 0.55, fz - 2.8) * CFrame.Angles(0, 0, math.pi / 2), C.WoodDark, Enum.Material.Wood)
	-- A guitar leaning on the seat log at the guitar prompt.
	local guitarCF = CFrame.new(Config.Locations.Guitar.x, GROUND_Y + 1.15, Config.Locations.Guitar.z) * CFrame.Angles(math.rad(-16), math.rad(24), math.rad(14))
	box(model, "GuitarBody", Vector3.new(1.25, 1.7, 0.32), guitarCF, Color3.fromRGB(196, 118, 54), Enum.Material.WoodPlanks, { CanCollide = false })
	box(model, "GuitarNeck", Vector3.new(0.3, 2.5, 0.22), guitarCF * CFrame.new(0, 1.95, 0), Color3.fromRGB(92, 56, 34), Enum.Material.Wood, { CanCollide = false })
	box(model, "GuitarHead", Vector3.new(0.44, 0.55, 0.26), guitarCF * CFrame.new(0, 3.35, 0), Color3.fromRGB(70, 42, 28), Enum.Material.Wood, { CanCollide = false })
	cylinder(model, "GuitarHole", 0.36, 0.62, guitarCF * CFrame.new(0, 0.25, 0.02) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(42, 26, 18), Enum.Material.SmoothPlastic, { CanCollide = false })
	local _ = light
	return model
end

local function buildTent(world)
	local model = Instance.new("Model")
	model.Name = "Tent"
	model.Parent = world.Props
	local cx, cz = -22, 34
	local baseY = GROUND_Y
	for _, side in ipairs({ -1, 1 }) do
		box(model, "TentSide", Vector3.new(6.8, 0.24, 6.2), CFrame.new(cx + side * 2.15, baseY + 2.0, cz) * CFrame.Angles(0, 0, side * math.rad(-46)), (side == -1) and Color3.fromRGB(64, 112, 78) or Color3.fromRGB(78, 128, 88), Enum.Material.Fabric, { CanCollide = true })
	end
	box(model, "TentBack", Vector3.new(5.6, 4.4, 0.22), CFrame.new(cx, baseY + 2.1, cz - 3.0), Color3.fromRGB(54, 92, 66), Enum.Material.Fabric)
	cylinder(model, "TentPole", 0.28, 0.28, CFrame.new(cx, baseY + 4.25, cz + 3.25) * CFrame.Angles(0, 0, math.pi / 2), C.WoodDark, Enum.Material.Wood)
	box(model, "SleepingBag", Vector3.new(2.3, 0.35, 4.6), CFrame.new(cx + 0.7, baseY + 0.25, cz - 0.4), Color3.fromRGB(190, 120, 70), Enum.Material.Fabric, { CanCollide = false })
end

local function buildSauna(world)
	local model = Instance.new("Model")
	model.Name = "Sauna"
	model.Parent = world.Props
	local cx, cz = -13, 20.0
	local w, d, h = 6.4, 5.2, 5.4
	local baseY = GROUND_Y + 0.25
	box(model, "SaunaBase", Vector3.new(w + 1.2, 0.4, d + 1.2), CFrame.new(cx, GROUND_Y + 0.1, cz), C.StoneDark, Enum.Material.Cobblestone)
	-- Simple timber walls.
	box(model, "SaunaBack", Vector3.new(w, h, 0.5), CFrame.new(cx, baseY + h / 2, cz - d / 2), Color3.fromRGB(166, 92, 58), Enum.Material.WoodPlanks)
	box(model, "SaunaLeft", Vector3.new(0.5, h, d), CFrame.new(cx - w / 2, baseY + h / 2, cz), Color3.fromRGB(156, 84, 52), Enum.Material.WoodPlanks)
	box(model, "SaunaRight", Vector3.new(0.5, h, d), CFrame.new(cx + w / 2, baseY + h / 2, cz), Color3.fromRGB(156, 84, 52), Enum.Material.WoodPlanks)
	box(model, "SaunaFrontL", Vector3.new(w / 2 - 0.8, h, 0.5), CFrame.new(cx - (w / 4 + 0.4), baseY + h / 2, cz + d / 2), Color3.fromRGB(166, 92, 58), Enum.Material.WoodPlanks)
	box(model, "SaunaFrontR", Vector3.new(w / 2 - 0.8, h, 0.5), CFrame.new(cx + (w / 4 + 0.4), baseY + h / 2, cz + d / 2), Color3.fromRGB(166, 92, 58), Enum.Material.WoodPlanks)
	box(model, "SaunaDoor", Vector3.new(1.6, 4.3, 0.24), CFrame.new(cx, baseY + 2.15, cz + d / 2 + 0.12), Color3.fromRGB(96, 56, 36), Enum.Material.WoodPlanks)
	box(model, "SaunaLintel", Vector3.new(1.9, 0.5, 0.5), CFrame.new(cx, baseY + h - 0.15, cz + d / 2), Color3.fromRGB(130, 72, 44), Enum.Material.WoodPlanks)
	-- Gable roof slabs.
	for _, side in ipairs({ -1, 1 }) do
		box(model, "SaunaRoof", Vector3.new(4.9, 0.32, d + 1.8), CFrame.new(cx + side * 1.85, baseY + h + 1.05, cz) * CFrame.Angles(0, 0, side * math.rad(-31)), Color3.fromRGB(100, 56, 38), Enum.Material.WoodPlanks)
	end
	-- Stove pipe with steam.
	cylinder(model, "SaunaPipe", 3.8, 0.5, CFrame.new(cx + w * 0.28, baseY + h + 2.2, cz - 0.6) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(92, 92, 96), Enum.Material.Metal)
	local steamPart = box(model, "SaunaSteamSource", Vector3.new(0.2, 0.2, 0.2), CFrame.new(cx + w * 0.28, baseY + h + 4.2, cz - 0.6), C.Cream, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false })
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(Color3.fromRGB(240, 244, 248))
	steam.Size = NumberSequence.new(1.0, 3.4)
	steam.Transparency = NumberSequence.new(0.45, 1)
	steam.Lifetime = NumberRange.new(1.8, 3.0)
	steam.Rate = 6
	steam.Speed = NumberRange.new(1.5, 2.6)
	steam.SpreadAngle = Vector2.new(18, 18)
	steam.Acceleration = Vector3.new(0.6, 2.0, 0)
	steam.Parent = steamPart
	local lantern = box(model, "SaunaLantern", Vector3.new(0.3, 0.42, 0.3), CFrame.new(cx + 1.25, baseY + 3.5, cz + d / 2 + 0.35), Color3.fromRGB(255, 200, 108), Enum.Material.Neon, { CanCollide = false })
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 176, 92)
	l.Brightness = 1.5
	l.Range = 12
	l.Parent = lantern
	signBoard(model, "SaunaSign", Vector3.new(3.8, 0.9, 0.22), CFrame.new(cx, baseY + h - 0.35, cz + d / 2 + 0.55), "SAUNA  •  WARM UP", Color3.fromRGB(70, 40, 26), C.Cream, 16)
end

-- Dock and lake ---------------------------------------------------------------
local function buildDock(world)
	local model = Instance.new("Model")
	model.Name = "Dock"
	model.Parent = world.Props
	local dockX = 46
	local startZ, endZ = -51.5, -96.0
	local deckTop = 0.72
	local plankDepth = 1.42
	local count = math.floor((startZ - endZ) / plankDepth)
	for i = 0, count - 1 do
		local z = startZ - i * plankDepth - plankDepth / 2
		box(model, "DockPlank", Vector3.new(4.0, 0.28, plankDepth - 0.06), CFrame.new(dockX, deckTop - 0.14, z), C.Plank:Lerp(C.Wood, (i % 2) * 0.35), Enum.Material.WoodPlanks, { CanCollide = true })
	end
	for i = 0, 6 do
		local z = startZ - i * 7.2
		for _, side in ipairs({ -1, 1 }) do
			cylinder(model, "DockPost", 7.0, 0.5, CFrame.new(dockX + side * 2.15, -1.7, z) * CFrame.Angles(0, 0, math.pi / 2), C.WoodDark, Enum.Material.Wood)
		end
	end
	-- Rail on the left side near the end.
	for i = 0, 3 do
		local z = endZ + 1.0 + i * 4.0
		box(model, "DockRailPost", Vector3.new(0.26, 2.6, 0.26), CFrame.new(dockX - 2.1, deckTop + 1.2, z), C.WoodDark, Enum.Material.Wood)
	end
	box(model, "DockRailTop", Vector3.new(0.22, 0.22, 13.0), CFrame.new(dockX - 2.1, deckTop + 2.45, endZ + 7.0), C.WoodLight, Enum.Material.Wood)
	-- Sign at the start of the dock.
	box(model, "DockSignPost", Vector3.new(0.3, 3.8, 0.3), CFrame.new(dockX - 4.0, GROUND_Y + 1.9, startZ + 1.5), C.WoodDark, Enum.Material.Wood)
	signBoard(model, "DockSign", Vector3.new(4.6, 1.6, 0.24), CFrame.new(dockX - 4.0, GROUND_Y + 4.0, startZ + 1.6), "MOOSE LAKE\nFishing dock  •  Fresh fish!", C.WoodDark, C.Cream, 18)
	-- Lantern at the dock end, crate and bucket.
	box(model, "DockLanternPost", Vector3.new(0.24, 3.0, 0.24), CFrame.new(dockX + 1.9, deckTop + 1.5, endZ + 0.6), C.WoodDark, Enum.Material.Wood)
	local lamp = box(model, "DockLantern", Vector3.new(0.42, 0.55, 0.42), CFrame.new(dockX + 1.9, deckTop + 3.15, endZ + 0.6), Color3.fromRGB(255, 204, 112), Enum.Material.Neon, { CanCollide = false })
	local lampLight = Instance.new("PointLight")
	lampLight.Color = Color3.fromRGB(255, 186, 104)
	lampLight.Brightness = 1.8
	lampLight.Range = 16
	lampLight.Parent = lamp
	box(model, "FishingCrate", Vector3.new(1.3, 0.9, 1.0), CFrame.new(dockX + 2.0, deckTop + 0.45, endZ + 3.4), C.Wood, Enum.Material.WoodPlanks)
	cylinder(model, "FishingBucket", 0.8, 0.7, CFrame.new(dockX - 0.9, deckTop + 0.4, endZ + 2.8) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(104, 128, 148), Enum.Material.Metal)
end

-- Path lanterns and wildflowers -------------------------------------------------
local function buildDecor(world, props)
	local rng = Random.new(5150)
	-- Warm lantern posts along the path to the dock.
	local path = Config.Locations.PathToDock
	for i = 1, 4 do
		local t = i / 5
		local x = path.fromX + (path.toX - path.fromX) * t
		local z = path.fromZ + (path.toZ - path.fromZ) * t
		local side = (i % 2 == 0) and 1 or -1
		x += side * (path.width / 2 + 0.8)
		if not inLake(x, z, 1) then
			local post = box(props, "PathLanternPost", Vector3.new(0.36, 6.2, 0.36), CFrame.new(x, GROUND_Y + 3.1, z), C.WoodDark, Enum.Material.Wood)
			local _ = post
			box(props, "PathLanternArm", Vector3.new(1.2, 0.2, 0.24), CFrame.new(x - side * 0.5, GROUND_Y + 6.1, z), C.WoodDark, Enum.Material.Wood, { CanCollide = false })
			local lamp = box(props, "PathLantern", Vector3.new(0.42, 0.55, 0.42), CFrame.new(x - side * 1.05, GROUND_Y + 5.6, z), Color3.fromRGB(255, 208, 120), Enum.Material.Neon, { CanCollide = false, CastShadow = false })
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 186, 104)
			light.Brightness = 2.0
			light.Range = 20
			light.Shadows = false
			light.Parent = lamp
		end
	end
	-- Small wildflower patches in the open grass near camp.
	local colors = {
		Color3.fromRGB(250, 246, 236),
		Color3.fromRGB(255, 214, 92),
		Color3.fromRGB(246, 150, 178),
		Color3.fromRGB(178, 146, 236),
		Color3.fromRGB(255, 140, 96),
	}
	local placed = 0
	local attempts = 0
	while placed < 90 and attempts < 900 do
		attempts += 1
		local ang = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(30, 190)
		local x = math.cos(ang) * dist
		local z = 24 + math.sin(ang) * dist
		local dCenter = dist
		if dCenter > 26 and not inLake(x, z, 4) and not inDockArea(x, z, 2) and not nearPlot(x, z, 2) and not nearPath(x, z, 3) then
			local flowerColor = colors[rng:NextInteger(1, #colors)]
			local flowerCF = CFrame.new(x, GROUND_Y, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			newPart(props, {
				Name = "FlowerStem",
				Size = Vector3.new(0.1, 0.8, 0.1),
				CFrame = flowerCF * CFrame.new(0, 0.4, 0),
				Color = Color3.fromRGB(66, 128, 68),
				Material = Enum.Material.Grass,
				CanCollide = false,
				CastShadow = false,
			})
			newPart(props, {
				Name = "FlowerHead",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.55, 0.32, 0.55),
				CFrame = flowerCF * CFrame.new(0, 0.86, 0),
				Color = flowerColor,
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				CastShadow = false,
			})
			placed += 1
		end
	end
end

-- Mountains and distant cliffs ------------------------------------------------
local function buildMountains(world)
	local model = Instance.new("Model")
	model.Name = "Mountains"
	model.Parent = world.Props
	local rng = Random.new(9090)
	local function mountain(x, z, baseW, depth, height, seed)
		local r = Random.new(seed)
		-- A big smooth rock dome with a darker shoulder and a bright snow cap.
		local rockColor = Color3.fromRGB(112, 124, 144):Lerp(Color3.fromRGB(92, 102, 124), r:NextNumber(0, 1))
		local dome = newPart(model, {
			Name = "MountainRock",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(baseW, height * 2.15, depth),
			CFrame = CFrame.new(x, GROUND_Y + height * 0.12, z) * CFrame.Angles(0, r:NextNumber(-0.6, 0.6), r:NextNumber(-0.08, 0.08)),
			Color = rockColor,
			Material = Enum.Material.Rock,
		})
		newPart(model, {
			Name = "MountainShoulder",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(baseW * 0.72, height * 1.5, depth * 0.8),
			CFrame = CFrame.new(x + r:NextNumber(-baseW * 0.18, baseW * 0.18), GROUND_Y + height * 0.42, z + r:NextNumber(-depth * 0.12, depth * 0.12)),
			Color = rockColor:Lerp(Color3.fromRGB(78, 88, 110), 0.5),
			Material = Enum.Material.Rock,
		})
		newPart(model, {
			Name = "MountainSnow",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(baseW * 0.5, height * 0.62, depth * 0.52),
			CFrame = CFrame.new(x, GROUND_Y + height * 0.92, z),
			Color = C.Snow,
			Material = Enum.Material.Snow,
		})
		do
			local _ = dome
		end
	end
	-- Peaks sit on a ring far outside the camp, with varied height and width.
	local peaks = {
		{ -30, 360, 170, 140, 150 },
		{ 10, 395, 220, 170, 215 },
		{ 52, 372, 180, 150, 168 },
		{ 96, 392, 200, 160, 190 },
		{ 140, 378, 170, 140, 142 },
		{ 186, 370, 190, 150, 160 },
		{ 228, 388, 210, 165, 180 },
		{ 270, 380, 165, 140, 136 },
		{ 312, 396, 200, 160, 176 },
	}
	for i, p in ipairs(peaks) do
		local ang = math.rad(p[1])
		mountain(math.cos(ang) * p[2], math.sin(ang) * p[2], p[3], p[4], p[5], 500 + i)
	end
end

-- Forest forage, rocks and small props ----------------------------------------
local function buildRocks(world)
	local model = Instance.new("Model")
	model.Name = "Rocks"
	model.Parent = world.Props
	local rng = Random.new(31337)
	local placed = 0
	local attempts = 0
	while placed < 34 and attempts < 900 do
		attempts += 1
		local x = rng:NextNumber(-225, 225)
		local z = rng:NextNumber(-225, 225)
		local dCenter = math.sqrt((x - 0) ^ 2 + (z - 24) ^ 2)
		if dCenter > 66 and dCenter < 232 and not inLake(x, z, 6) and not inDockArea(x, z, 4) and not nearPlot(x, z, 3) and not nearPath(x, z, 5) then
			local size = rng:NextNumber(1.5, 4.0)
			local h = rng:NextNumber(1.0, 2.6)
			local baseColor = C.Stone:Lerp(C.Rock, rng:NextNumber(0, 1))
			-- One main boulder and a smaller one beside it: smooth round shapes.
			newPart(model, {
				Name = "Boulder",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(size * 1.5, h * 1.7, size * rng:NextNumber(1.0, 1.4)),
				CFrame = CFrame.new(x, GROUND_Y + h * 0.42, z) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, math.pi), rng:NextNumber(-0.2, 0.2)),
				Color = baseColor,
				Material = Enum.Material.Rock,
			})
			if size > 2.2 then
				local sx = x + rng:NextNumber(-1.8, 1.8)
				local sz = z + rng:NextNumber(-1.8, 1.8)
				newPart(model, {
					Name = "BoulderSmall",
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(size * 0.85, h * 0.95, size * 0.8),
					CFrame = CFrame.new(sx, GROUND_Y + h * 0.22, sz) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
					Color = baseColor:Lerp(C.StoneDark, 0.35),
					Material = Enum.Material.Rock,
				})
			end
			placed += 1
		end
	end
end

local function forageSpotOk(x, z)
	if inLake(x, z, 5) or inDockArea(x, z, 5) or nearPlot(x, z, 4) or nearPath(x, z, 5) then
		return false
	end
	local dCenter = math.sqrt(x * x + (z - 24) * (z - 24))
	if dCenter < 56 or dCenter > 112 then
		return false
	end
	return true
end

local function createMushroom(parent, cf, scale)
	local model = Instance.new("Model")
	model.Name = "Mushroom"
	model.Parent = parent
	cylinder(model, "Stem", 0.55 * scale, 0.2 * scale, cf * CFrame.new(0, 0.275 * scale, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(244, 234, 214), Enum.Material.SmoothPlastic)
	local cap = Instance.new("Part")
	cap.Name = "Cap"
	cap.Shape = Enum.PartType.Ball
	cap.Anchored = true
	cap.CanCollide = false
	cap.Material = Enum.Material.SmoothPlastic
	cap.Color = Color3.fromRGB(208, 58, 48)
	cap.Size = Vector3.new(0.62 * scale, 0.42 * scale, 0.62 * scale)
	cap.CFrame = cf * CFrame.new(0, 0.56 * scale, 0)
	cap.Parent = model
	for i = 0, 3 do
		local ang = i * math.pi / 2 + 0.4
		local dot = Instance.new("Part")
		dot.Name = "Dot"
		dot.Shape = Enum.PartType.Ball
		dot.Anchored = true
		dot.CanCollide = false
		dot.Material = Enum.Material.SmoothPlastic
		dot.Color = Color3.fromRGB(250, 246, 238)
		dot.Size = Vector3.new(0.12 * scale, 0.07 * scale, 0.12 * scale)
		dot.CFrame = cf * CFrame.new(math.cos(ang) * 0.19 * scale, 0.73 * scale, math.sin(ang) * 0.19 * scale)
		dot.Parent = model
	end
	return model
end

local function createBush(parent, cf)
	local model = Instance.new("Model")
	model.Name = "BerryBush"
	model.Parent = parent
	for i = 0, 3 do
		local ball = Instance.new("Part")
		ball.Name = "BushLeaves"
		ball.Shape = Enum.PartType.Ball
		ball.Anchored = true
		ball.CanCollide = false
		ball.Material = Enum.Material.SmoothPlastic
		ball.Color = (i % 2 == 0) and C.LeafDark or C.Leaf
		ball.Size = Vector3.new(2.2, 1.9, 2.2)
		local ang = i * math.pi / 2
		ball.CFrame = cf * CFrame.new(math.cos(ang) * 0.55, 1.0 + (i % 2) * 0.35, math.sin(ang) * 0.55)
		ball.Parent = model
	end
	local berryPositions = {
		{ 0.9, 1.3, 0.8 }, { -0.8, 1.2, 0.9 }, { 0.6, 1.7, -0.7 },
		{ -0.9, 1.6, -0.6 }, { 0.0, 1.95, 0.1 }, { 1.1, 1.1, -0.2 },
	}
	for _, bp in ipairs(berryPositions) do
		local berry = Instance.new("Part")
		berry.Name = "Berry"
		berry.Shape = Enum.PartType.Ball
		berry.Anchored = true
		berry.CanCollide = false
		berry.Material = Enum.Material.SmoothPlastic
		berry.Color = Color3.fromRGB(206, 46, 62)
		berry.Size = Vector3.new(0.34, 0.34, 0.34)
		berry.CFrame = cf * CFrame.new(bp[1], bp[2], bp[3])
		berry.Parent = model
	end
	return model
end

local function buildForage(world)
	local folder = Instance.new("Folder")
	folder.Name = "Forage"
	folder.Parent = world
	local rng = Random.new(777123)
	local function tryPlace(kind, buildVisual)
		for _ = 1, 300 do
			local ang = rng:NextNumber(0, math.pi * 2)
			local dist = rng:NextNumber(58, 108)
			local x = math.cos(ang) * dist
			local z = 24 + math.sin(ang) * dist
			if forageSpotOk(x, z) then
				local cf = CFrame.new(x, GROUND_Y, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
				local model = buildVisual(folder, cf)
				model.Name = kind
				model:SetAttribute("ForageType", kind)
				model:SetAttribute("Available", true)
				local hitbox = newPart(model, {
					Name = "Hitbox",
					Size = Vector3.new(3.2, 3.2, 3.2),
					CFrame = CFrame.new(x, GROUND_Y + 1.3, z),
					Color = C.Cream,
					Transparency = 1,
					CanCollide = false,
					CanTouch = false,
					CanQuery = false,
				})
				model.PrimaryPart = hitbox
				addPrompt(hitbox, (kind == "Mushroom") and "Pick Mushroom" or "Pick Berries", "Forest Forage", Enum.KeyCode.E, 0)
				return true
			end
		end
		return false
	end
	for _ = 1, 11 do
		tryPlace("Mushroom", function(parent, cf)
			local cluster = Instance.new("Model")
			cluster.Parent = parent
			createMushroom(cluster, cf, 1.0)
			createMushroom(cluster, cf * CFrame.new(0.75, 0, 0.3), 0.72)
			createMushroom(cluster, cf * CFrame.new(-0.45, 0, 0.62), 0.62)
			return cluster
		end)
	end
	for _ = 1, 9 do
		tryPlace("Berries", function(parent, cf)
			local cluster = Instance.new("Model")
			cluster.Parent = parent
			createBush(cluster, cf)
			return cluster
		end)
	end
	return folder
end

-- Interactable hitboxes ---------------------------------------------------------
local function buildInteract(world)
	local folder = Instance.new("Folder")
	folder.Name = "Interact"
	folder.Parent = world
	local function make(name, pos, size)
		local hitbox = newPart(folder, {
			Name = name,
			Size = size,
			CFrame = CFrame.new(pos.x, pos.y, pos.z),
			Transparency = 1,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
		})
		return hitbox
	end
	make("OrderBoard", Config.Locations.OrderBoard, Vector3.new(9.4, 5.0, 1.4))
	make("Workbench", Config.Locations.Workbench, Vector3.new(6.6, 3.4, 3.0))
	make("SawStation", Config.Locations.SawStation, Vector3.new(6.8, 3.6, 3.2))
	make("Shop", Config.Locations.Shop, Vector3.new(7.0, 3.4, 2.8))
	make("Campfire", Config.Locations.Campfire, Vector3.new(4.0, 2.4, 4.0))
	make("Guitar", Config.Locations.Guitar, Vector3.new(2.2, 2.6, 2.2))
	make("Sauna", Config.Locations.Sauna, Vector3.new(5.2, 3.4, 2.0))
	make("Fishing", Config.Locations.Fishing, Vector3.new(4.2, 3.4, 3.6))
	return folder
end

-- Hidden upgrade props, revealed by MapBuilder.ApplyUpgrade ----------------------
local function buildUpgradeProps(world)
	local hidden = Instance.new("Folder")
	hidden.Name = HIDDEN_NAME
	hidden.Parent = ServerStorage
	local shown = Instance.new("Folder")
	shown.Name = "UpgradeShown"
	shown.Parent = world

	-- Golden axe hanging on the shop back wall.
	local axe = Instance.new("Model")
	axe.Name = "BetterAxe"
	box(axe, "AxeHandle", Vector3.new(0.18, 2.4, 0.18), CFrame.new(27.2, GROUND_Y + 4.9, 33.45), C.WoodLight, Enum.Material.Wood, { CanCollide = false })
	local head = box(axe, "AxeHead", Vector3.new(0.24, 0.8, 1.15), CFrame.new(27.2, GROUND_Y + 5.95, 33.85), C.Gold, Enum.Material.Metal, { CanCollide = false })
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 206, 102)
	glow.Brightness = 1.0
	glow.Range = 7
	glow.Parent = head
	axe.Parent = hidden

	-- Chainsaw hanging on the shop back wall.
	local saw = Instance.new("Model")
	saw.Name = "Chainsaw"
	box(saw, "Body", Vector3.new(0.7, 0.95, 1.2), CFrame.new(30.8, GROUND_Y + 5.1, 33.6), Color3.fromRGB(218, 108, 44), Enum.Material.SmoothPlastic, { CanCollide = false })
	box(saw, "Blade", Vector3.new(0.2, 0.42, 2.1), CFrame.new(30.8, GROUND_Y + 5.0, 34.5), Color3.fromRGB(190, 196, 204), Enum.Material.Metal, { CanCollide = false })
	box(saw, "Handle", Vector3.new(0.7, 0.24, 0.8), CFrame.new(30.8, GROUND_Y + 5.7, 33.5), C.WoodDark, Enum.Material.Wood, { CanCollide = false })
	saw.Parent = hidden

	-- Lantern on the shop counter.
	local lantern = Instance.new("Model")
	lantern.Name = "Lantern"
	local lamp = box(lantern, "LanternLamp", Vector3.new(0.55, 0.7, 0.55), CFrame.new(31.7, GROUND_Y + 4.0, 35.1), Color3.fromRGB(255, 204, 110), Enum.Material.Neon, { CanCollide = false })
	box(lantern, "LanternTop", Vector3.new(0.68, 0.16, 0.68), CFrame.new(31.7, GROUND_Y + 4.43, 35.1), Color3.fromRGB(72, 68, 64), Enum.Material.Metal, { CanCollide = false })
	box(lantern, "LanternBase", Vector3.new(0.68, 0.16, 0.68), CFrame.new(31.7, GROUND_Y + 3.58, 35.1), Color3.fromRGB(72, 68, 64), Enum.Material.Metal, { CanCollide = false })
	local ll = Instance.new("PointLight")
	ll.Color = Color3.fromRGB(255, 184, 96)
	ll.Brightness = 2.0
	ll.Range = 12
	ll.Parent = lamp
	lantern.Parent = hidden

	-- Bigger backpack on the shop counter.
	local pack = Instance.new("Model")
	pack.Name = "Backpack"
	box(pack, "PackBody", Vector3.new(1.25, 1.6, 0.9), CFrame.new(26.3, GROUND_Y + 4.15, 35.1), Color3.fromRGB(58, 112, 78), Enum.Material.Fabric, { CanCollide = false })
	box(pack, "PackPocket", Vector3.new(0.95, 0.6, 0.3), CFrame.new(26.3, GROUND_Y + 3.85, 35.62), Color3.fromRGB(82, 140, 98), Enum.Material.Fabric, { CanCollide = false })
	box(pack, "PackRoll", Vector3.new(1.4, 0.34, 0.44), CFrame.new(26.3, GROUND_Y + 5.08, 35.1), Color3.fromRGB(190, 144, 88), Enum.Material.Fabric, { CanCollide = false })
	pack.Parent = hidden

	-- Faster saw glow ring at the saw blade.
	local faster = Instance.new("Model")
	faster.Name = "FasterSaw"
	local ring = newPart(faster, {
		Name = "SawGlow",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 3.85, 3.85),
		CFrame = CFrame.new(34.6, GROUND_Y + 4.65, 43.58) * CFrame.Angles(0, math.pi / 2, 0),
		Color = Color3.fromRGB(255, 168, 64),
		Material = Enum.Material.Neon,
		Transparency = 0.45,
		CanCollide = false,
	})
	local sl = Instance.new("PointLight")
	sl.Color = Color3.fromRGB(255, 160, 70)
	sl.Brightness = 1.4
	sl.Range = 10
	sl.Parent = ring
	faster.Parent = hidden

	-- Log Stripper machine (left of the workshop).
	local stripper = Instance.new("Model")
	stripper.Name = "LogStripper"
	local sx, sz = 17.5, 37.5
	box(stripper, "Base", Vector3.new(6.0, 1.0, 4.2), CFrame.new(sx, GROUND_Y + 0.5, sz), C.WoodDark, Enum.Material.WoodPlanks)
	for _, side in ipairs({ -1, 1 }) do
		box(stripper, "SideWall", Vector3.new(0.4, 2.6, 4.2), CFrame.new(sx + side * 2.8, GROUND_Y + 1.9, sz), C.Wood, Enum.Material.WoodPlanks)
	end
	cylinder(stripper, "Drum", 4.8, 2.0, CFrame.new(sx, GROUND_Y + 2.5, sz), Color3.fromRGB(120, 84, 56), Enum.Material.Wood)
	cylinder(stripper, "DrumCut", 0.22, 3.2, CFrame.new(sx, GROUND_Y + 2.5, sz) * CFrame.Angles(0, 0, math.pi / 2), C.WoodDark, Enum.Material.Metal)
	box(stripper, "Hopper", Vector3.new(2.6, 1.2, 2.2), CFrame.new(sx - 3.2, GROUND_Y + 1.4, sz), C.WoodLight, Enum.Material.WoodPlanks, { CanCollide = false })
	cylinder(stripper, "FeedLog", 3.0, 0.62, CFrame.new(sx - 1.2, GROUND_Y + 2.35, sz), Color3.fromRGB(132, 90, 56), Enum.Material.Wood, { CanCollide = false })
	box(stripper, "OutputTable", Vector3.new(2.4, 0.3, 2.2), CFrame.new(sx + 3.7, GROUND_Y + 1.15, sz), C.WoodLight, Enum.Material.WoodPlanks)
	for i = 0, 2 do
		cylinder(stripper, "StrippedStack", 2.0, 0.55, CFrame.new(sx + 3.7, GROUND_Y + 1.55 + i * 0.52, sz + (i - 1) * 0.32), Color3.fromRGB(224, 186, 132), Enum.Material.SmoothPlastic, { CanCollide = false })
	end
	signBoard(stripper, "StripperSign", Vector3.new(5.6, 1.0, 0.22), CFrame.new(sx, GROUND_Y + 4.8, sz + 0.6), "LOG STRIPPER  •  AUTO", C.WoodDark, C.Cream, 16)
	stripper.Parent = hidden

	-- Automated Mill next to the saw station.
	local mill = Instance.new("Model")
	mill.Name = "AutoMill"
	local mx, mz = 41.5, 43.6
	box(mill, "MillBase", Vector3.new(5.2, 1.1, 4.0), CFrame.new(mx, GROUND_Y + 0.55, mz), C.WoodDark, Enum.Material.WoodPlanks)
	box(mill, "MillBody", Vector3.new(4.2, 2.8, 3.2), CFrame.new(mx, GROUND_Y + 2.4, mz), C.Wood, Enum.Material.WoodPlanks)
	cylinder(mill, "MillBlade", 0.18, 2.9, CFrame.new(mx, GROUND_Y + 2.9, mz + 1.72) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(208, 214, 222), Enum.Material.Metal, { CanCollide = false })
	box(mill, "MillChute", Vector3.new(1.4, 1.6, 2.0), CFrame.new(mx + 2.4, GROUND_Y + 2.2, mz) * CFrame.Angles(0, 0, math.rad(-22)), C.WoodLight, Enum.Material.WoodPlanks)
	for i = 0, 4 do
		box(mill, "MillPlank", Vector3.new(2.4, 0.2, 0.65), CFrame.new(mx, GROUND_Y + 1.3 + i * 0.22, mz + 2.6), C.Plank:Lerp(C.WoodLight, i / 5), Enum.Material.WoodPlanks, { CanCollide = false })
	end
	for _, side in ipairs({ -1, 1 }) do
		cylinder(mill, "MillWheel", 0.24, 1.4, CFrame.new(mx + side * 2.25, GROUND_Y + 2.0, mz + 1.0) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(124, 80, 46), Enum.Material.Wood, { CanCollide = false })
	end
	signBoard(mill, "MillSign", Vector3.new(5.2, 1.0, 0.22), CFrame.new(mx, GROUND_Y + 4.6, mz + 0.9), "AUTOMATED MILL  •  AUTO", C.WoodDark, C.Cream, 16)
	mill.Parent = hidden
end

-- World bounds and spawn --------------------------------------------------------
local function buildBounds(world)
	local bounds = Instance.new("Folder")
	bounds.Name = "Bounds"
	bounds.Parent = world
	local limit = 250
	local span = limit * 2 + 4
	local walls = {
		{ Vector3.new(2, 160, span), CFrame.new(-limit, 70, 0) },
		{ Vector3.new(2, 160, span), CFrame.new(limit, 70, 0) },
		{ Vector3.new(span, 160, 2), CFrame.new(0, 70, -limit) },
		{ Vector3.new(span, 160, 2), CFrame.new(0, 70, limit) },
	}
	for _, wall in ipairs(walls) do
		newPart(bounds, {
			Name = "InvisibleWall",
			Size = wall[1],
			CFrame = wall[2],
			Transparency = 1,
			CanCollide = true,
			CanTouch = false,
			CanQuery = false,
			CastShadow = false,
			Color = C.Stone,
		})
	end
end

local function buildSpawn(world)
	local spawnFolder = Instance.new("Folder")
	spawnFolder.Name = "Spawn"
	spawnFolder.Parent = world
	for _, item in ipairs(workspace:GetDescendants()) do
		if item:IsA("SpawnLocation") then
			item.Enabled = false
		end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CampSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(11, 1.0, 11)
	spawn.CFrame = CFrame.new(0, GROUND_Y + 0.5, 68)
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Material = Enum.Material.Cobblestone
	spawn.Color = Color3.fromRGB(152, 146, 136)
	spawn.Parent = spawnFolder

	-- Welcome arch by the spawn.
	local arch = Instance.new("Model")
	arch.Name = "WelcomeArch"
	arch.Parent = world.Props
	box(arch, "PostL", Vector3.new(0.55, 7.4, 0.55), CFrame.new(-5.6, GROUND_Y + 3.7, 62.0), C.WoodDark, Enum.Material.Wood)
	box(arch, "PostR", Vector3.new(0.55, 7.4, 0.55), CFrame.new(5.6, GROUND_Y + 3.7, 62.0), C.WoodDark, Enum.Material.Wood)
	signBoard(arch, "ArchSign", Vector3.new(11.0, 1.9, 0.34), CFrame.new(0, GROUND_Y + 7.5, 62.0), "WE BUILD CABINS\nMoose Lake Camp", Color3.fromRGB(64, 42, 26), C.Cream, 24)
end

-- Public API -------------------------------------------------------------------

-- A large flat grass part, used only when Terrain is not available.
-- Its top surface is at GROUND_Y, the same as the terrain plateau.
local function buildFallbackGround(world)
	local existing = world:FindFirstChild("FallbackGround")
	if existing then
		return existing
	end
	local ground = newPart(world, {
		Name = "FallbackGround",
		Size = Vector3.new(480, 4, 480),
		CFrame = CFrame.new(0, GROUND_Y - 2, 0),
		Color = Color3.fromRGB(86, 140, 72),
		Material = Enum.Material.Grass,
		CanCollide = true,
		CastShadow = false,
	})
	return ground
end

-- A plain stone spawn pad, used only when the normal spawn step fails.
local function buildFallbackSpawn(world)
	local spawnFolder = world:FindFirstChild("Spawn")
	if not spawnFolder then
		spawnFolder = Instance.new("Folder")
		spawnFolder.Name = "Spawn"
		spawnFolder.Parent = world
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "CampSpawnFallback"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(11, 1.0, 11)
	spawn.CFrame = CFrame.new(0, GROUND_Y + 0.5, 68)
		spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Material = Enum.Material.Cobblestone
	spawn.Color = Color3.fromRGB(152, 146, 136)
	spawn.Parent = spawnFolder
	return spawn
end

-- Runs one build step. A failed step never stops the rest of the camp.
local function runStep(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		warn("[We Build Cabins] Map step '" .. name .. "' failed: " .. tostring(err))
	end
	return ok
end

function MapBuilder.Build()
	-- Idempotent clean-up.
	local old = workspace:FindFirstChild(WORLD_NAME)
	if old then
		old:Destroy()
	end
	local oldHidden = ServerStorage:FindFirstChild(HIDDEN_NAME)
	if oldHidden then
		oldHidden:Destroy()
	end

	-- Create and attach the world folder first. If any step fails later, the
	-- rest of the camp is still visible and the player can still walk around.
	local world = Instance.new("Folder")
	world.Name = WORLD_NAME
	world.Parent = workspace

	local stations = Instance.new("Folder")
	stations.Name = "Stations"
	stations.Parent = world
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = world
	local pickups = Instance.new("Folder")
	pickups.Name = "Pickups"
	pickups.Parent = world

	local failures = 0
	local total = 0
	local function step(name, fn)
		total += 1
		if not runStep(name, fn) then
			failures += 1
		end
	end

	step("Lighting", buildLighting)
	local terrainOk = false
	total += 1
	terrainOk = runStep("Terrain", buildTerrain)
	if not terrainOk then
		failures += 1
		step("Fallback ground", function()
			buildFallbackGround(world)
		end)
	end

	step("Interact spots", function() buildInteract(world) end)
	step("Order board", function() buildOrderBoard(world, world:FindFirstChild("Interact")) end)
	step("Workbench", function() buildWorkbench(world) end)
	step("Saw station", function() buildSawStation(world) end)
	step("Shop", function() buildShop(world) end)
	step("Tool rack", function() buildToolRack(world) end)
	step("Plots", function() buildPlots(world) end)
	step("Lumber yard", function() buildLumberYard(world) end)
	step("Paths", function() buildPaths(world, props) end)
	step("Campfire", function() buildCampfire(world) end)
	step("Tent", function() buildTent(world) end)
	step("Sauna", function() buildSauna(world) end)
	step("Dock", function() buildDock(world) end)
	step("Decor", function() buildDecor(world, props) end)
	step("Mountains", function() buildMountains(world) end)
	step("Rocks", function() buildRocks(world) end)
	step("Forage", function() buildForage(world) end)
	step("Upgrade props", function() buildUpgradeProps(world) end)
	step("Spawn", function() buildSpawn(world) end)
	step("World bounds", function() buildBounds(world) end)
	step("Forest", function() buildForest(world) end)

	local spawnFolder = world:FindFirstChild("Spawn")
	if not spawnFolder or not spawnFolder:FindFirstChildOfClass("SpawnLocation") then
		failures += 1
		step("Fallback spawn", function()
			buildFallbackSpawn(world)
		end)
	end

	local partCount = #world:GetDescendants()
	if failures > 0 then
		warn(string.format("[We Build Cabins] Map built with %d problem(s) in %d step(s). %d parts are in the place; the camp still works on a simpler layout.", failures, total, partCount))
		warn("[We Build Cabins] Read the 'Map step ... failed' lines above for the exact cause.")
	else
		print(string.format("[We Build Cabins] Map ready: %d parts, %d build steps OK.", partCount, total))
	end
	pcall(function()
		world:SetAttribute("BuildFailures", failures)
	end)
	return world
end

-- Last-resort world: ground, spawn pad and the empty folders GameService needs.
-- Used by Bootstrap when MapBuilder.Build() itself cannot run.
function MapBuilder.BuildFallback()
	local world = workspace:FindFirstChild(WORLD_NAME)
	if not world or not world:IsA("Folder") then
		if world then
			world:Destroy()
		end
		world = Instance.new("Folder")
		world.Name = WORLD_NAME
		world.Parent = workspace
	end
	for _, name in ipairs({ "Stations", "Props", "Pickups", "Plots", "Trees", "Forage" }) do
		if not world:FindFirstChild(name) then
			local folder = Instance.new("Folder")
			folder.Name = name
			folder.Parent = world
		end
	end
	pcall(buildFallbackGround, world)
	local spawnFolder = world:FindFirstChild("Spawn")
	if not spawnFolder or not spawnFolder:FindFirstChildOfClass("SpawnLocation") then
		pcall(buildFallbackSpawn, world)
	end
	return world
end

function MapBuilder.SetPlotUnlocked(world, plotIndex, unlocked)
	local plots = world:FindFirstChild("Plots")
	if not plots then
		return
	end
	local plotRoot = plots:FindFirstChild("Plot_" .. tostring(plotIndex))
	if not plotRoot then
		return
	end
	local lock = plotRoot:FindFirstChild("PlotLock_" .. tostring(plotIndex))
	if unlocked then
		if lock then
			lock:Destroy()
		end
	elseif not lock and plotIndex == 2 then
		-- Lock boards are only created at build time; rebuilding restores them.
	end
end

function MapBuilder.ApplyUpgrade(world, upgradeId, level)
	if not world then
		return
	end
	if upgradeId == "SecondPlot" then
		MapBuilder.SetPlotUnlocked(world, 2, true)
		return
	end
	local hidden = ServerStorage:FindFirstChild(HIDDEN_NAME)
	local shown = world:FindFirstChild("UpgradeShown")
	if not hidden or not shown then
		return
	end
	local model = hidden:FindFirstChild(upgradeId)
	if model then
		model.Parent = shown
	end
	do
		local _ = level
	end
end

return MapBuilder
