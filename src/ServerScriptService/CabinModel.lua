--!nonstrict
-- Builds log cabin geometry, blueprint ghosts, lights, smoke and the bed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local CabinModel = {}

local PALETTES = {
	SmallLogCabin = {
		wall = Color3.fromRGB(164, 108, 60),
		wallAlt = Color3.fromRGB(148, 94, 52),
		logEnd = Color3.fromRGB(196, 145, 88),
		floor = { Color3.fromRGB(186, 132, 78), Color3.fromRGB(172, 120, 68) },
		roof = { Color3.fromRGB(122, 72, 44), Color3.fromRGB(108, 62, 38) },
		trim = Color3.fromRGB(92, 54, 32),
		door = Color3.fromRGB(110, 66, 38),
	},
	FamilyCabin = {
		wall = Color3.fromRGB(172, 118, 70),
		wallAlt = Color3.fromRGB(156, 102, 58),
		logEnd = Color3.fromRGB(206, 158, 100),
		floor = { Color3.fromRGB(194, 142, 88), Color3.fromRGB(178, 128, 76) },
		roof = { Color3.fromRGB(114, 78, 50), Color3.fromRGB(100, 66, 42) },
		trim = Color3.fromRGB(88, 56, 34),
		door = Color3.fromRGB(124, 78, 44),
	},
	SaunaCabin = {
		wall = Color3.fromRGB(176, 96, 60),
		wallAlt = Color3.fromRGB(158, 82, 50),
		logEnd = Color3.fromRGB(214, 150, 102),
		floor = { Color3.fromRGB(200, 150, 96), Color3.fromRGB(184, 134, 82) },
		roof = { Color3.fromRGB(104, 58, 40), Color3.fromRGB(90, 48, 34) },
		trim = Color3.fromRGB(84, 46, 30),
		door = Color3.fromRGB(136, 70, 42),
	},
	BigLodge = {
		wall = Color3.fromRGB(150, 98, 56),
		wallAlt = Color3.fromRGB(134, 86, 48),
		logEnd = Color3.fromRGB(190, 140, 86),
		floor = { Color3.fromRGB(182, 128, 76), Color3.fromRGB(166, 114, 64) },
		roof = { Color3.fromRGB(104, 68, 46), Color3.fromRGB(92, 58, 38) },
		trim = Color3.fromRGB(80, 50, 30),
		door = Color3.fromRGB(106, 64, 38),
	},
}

local function getPalette(orderType)
	return PALETTES[orderType] or PALETTES.SmallLogCabin
end

local function newPart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.Wood
	part.Size = Vector3.new(1, 1, 1)
	for key, value in pairs(props) do
		part[key] = value
	end
	return part
end

local function addLog(model, baseCF, axis, cx, cz, tCenter, y, length, diameter, color, material)
	local localCF
	if axis == "X" then
		localCF = CFrame.new(cx + tCenter, y, cz)
	else
		localCF = CFrame.new(cx, y, cz + tCenter) * CFrame.Angles(0, math.pi / 2, 0)
	end
	return newPart({
		Name = "Log",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, diameter, diameter),
		CFrame = baseCF * localCF,
		Color = color,
		Material = material or Enum.Material.Wood,
		Parent = model,
	})
end

local function addBox(model, baseCF, axis, cx, cz, tCenter, y, widthAlong, height, thicknessNormal, color, material, transparency)
	if axis == "X" then
		return newPart({
			Name = "Timber",
			Size = Vector3.new(widthAlong, height, thicknessNormal),
			CFrame = baseCF * CFrame.new(cx + tCenter, y, cz),
			Color = color,
			Material = material or Enum.Material.Wood,
			Transparency = transparency or 0,
			Parent = model,
		})
	end
	return newPart({
		Name = "Timber",
		Size = Vector3.new(thicknessNormal, height, widthAlong),
		CFrame = baseCF * CFrame.new(cx, y, cz + tCenter),
		Color = color,
		Material = material or Enum.Material.Wood,
		Transparency = transparency or 0,
		Parent = model,
	})
end

local function cutSegments(segments, a, b)
	local result = {}
	for _, seg in ipairs(segments) do
		local s, e = seg[1], seg[2]
		if b <= s or a >= e then
			result[#result + 1] = seg
		else
			if a > s then
				result[#result + 1] = { s, math.min(a, e) }
			end
			if b < e then
				result[#result + 1] = { math.max(b, s), e }
			end
		end
	end
	return result
end

local function buildWall(model, baseCF, palette, part)
	local axis = part.axis
	local cx, cz = part.cx, part.cz
	local run = part.runLength
	local baseY = part.baseY
	local wallH = part.wallHeight
	local step = 0.78
	local logD = 0.82

	local doorHalf = 0
	local doorTop = baseY
	if part.door then
		doorHalf = (part.doorWidth or 3.0) / 2
		doorTop = baseY + (part.doorHeight or (wallH - 0.5))
	end
	local winHalf = 0
	local winBottom = 0
	local winTop = 0
	if part.window then
		winHalf = (part.windowWidth or 2.2) / 2
		winBottom = part.sillY or (baseY + 3.2)
		winTop = winBottom + (part.windowHeight or 2.0)
	end

	local rowIndex = 0
	local y = baseY + 0.42
	while y <= baseY + wallH - 0.15 do
		local segments = { { -run / 2, run / 2 } }
		if part.door and y < doorTop then
			segments = cutSegments(segments, -doorHalf, doorHalf)
		end
		if part.window and y > winBottom - 0.1 and y < winTop + 0.1 then
			segments = cutSegments(segments, -winHalf, winHalf)
		end
		local color = (rowIndex % 2 == 0) and palette.wall or palette.wallAlt
		for _, seg in ipairs(segments) do
			local length = seg[2] - seg[1]
			if length > 0.35 then
				addLog(model, baseCF, axis, cx, cz, (seg[1] + seg[2]) / 2, y, length, logD, color, Enum.Material.Wood)
			end
		end
		y += step
		rowIndex += 1
	end

	if part.door then
		local postH = doorTop - baseY
		local postT = doorHalf + 0.17
		for _, side in ipairs({ -1, 1 }) do
			addBox(model, baseCF, axis, cx, cz, side * postT, baseY + postH / 2, 0.36, postH, 1.0, palette.trim, Enum.Material.Wood)
		end
		local lintelY = math.min(doorTop + 0.2, baseY + wallH - 0.15)
		addBox(model, baseCF, axis, cx, cz, 0, lintelY, (doorHalf + 0.34) * 2, 0.36, 1.02, palette.trim, Enum.Material.Wood)
		-- Open door slab, hinged at the left side and swung inward.
		if axis == "X" then
			local slabW = (part.doorWidth or 3.0) - 0.18
			local slabH = postH - 0.12
			local slabX = cx - doorHalf + 0.2
			local slabZ = cz - 0.22 - slabW / 2
			newPart({
				Name = "OpenDoor",
				Size = Vector3.new(0.22, slabH, slabW),
				CFrame = baseCF * CFrame.new(slabX, baseY + slabH / 2 + 0.02, slabZ),
				Color = palette.door,
				Material = Enum.Material.WoodPlanks,
				Parent = model,
			})
			newPart({
				Name = "DoorKnob",
				Size = Vector3.new(0.16, 0.16, 0.28),
				CFrame = baseCF * CFrame.new(slabX + 0.16, baseY + 2.1, slabZ - slabW / 2 + 0.35),
				Color = Color3.fromRGB(226, 182, 84),
				Material = Enum.Material.Metal,
				CanCollide = false,
				Parent = model,
			})
		end
	end

	if part.window then
		local winH = part.windowHeight or 2.0
		local winW = part.windowWidth or 2.2
		local centerY = winBottom + winH / 2
		addBox(model, baseCF, axis, cx, cz, 0, winBottom - 0.08, winW + 0.5, 0.2, 1.0, palette.trim, Enum.Material.Wood)
		addBox(model, baseCF, axis, cx, cz, 0, winTop + 0.08, winW + 0.5, 0.2, 1.0, palette.trim, Enum.Material.Wood)
		for _, side in ipairs({ -1, 1 }) do
			addBox(model, baseCF, axis, cx, cz, side * (winHalf + 0.14), centerY, 0.26, winH, 0.96, palette.trim, Enum.Material.Wood)
		end
		addBox(model, baseCF, axis, cx, cz, 0, centerY, winW, winH, 0.1, Color3.fromRGB(168, 218, 240), Enum.Material.Glass, 0.35)
		-- Mullion cross.
		addBox(model, baseCF, axis, cx, cz, 0, centerY, 0.12, winH, 0.14, palette.trim, Enum.Material.Wood)
		addBox(model, baseCF, axis, cx, cz, 0, centerY, winW, 0.12, 0.14, palette.trim, Enum.Material.Wood)
	end
end

local function buildCorner(model, baseCF, palette, part)
	local step = 0.78
	local count = math.floor((part.wallHeight - 0.2) / step) + 1
	for i = 0, count - 1 do
		local y = part.baseY + 0.42 + i * step
		local axis = (i % 2 == 0) and "X" or "Z"
		local color = (i % 2 == 0) and palette.logEnd or palette.wall
		addLog(model, baseCF, axis, part.cx, part.cz, 0, y, 1.75, 0.88, color, Enum.Material.Wood)
	end
end

local function buildFloor(model, baseCF, palette, part)
	local width = part.width
	local depth = part.depth
	local thickness = part.thickness or 0.36
	local baseY = part.floorBaseY or 0
	local zOffset = part.zOffset or 0
	local count = math.max(3, math.floor(width / 0.85))
	local plankWidth = width / count
	for i = 0, count - 1 do
		local x = -width / 2 + plankWidth * (i + 0.5)
		local color = palette.floor[(i % 2) + 1]
		newPart({
			Name = "FloorPlank",
			Size = Vector3.new(plankWidth - 0.035, thickness, depth),
			CFrame = baseCF * CFrame.new(x, baseY + thickness / 2, zOffset),
			Color = color,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end
	if part.floorBaseY and part.floorBaseY > 1 then
		-- Loft support beams.
		for _, side in ipairs({ -1, 1 }) do
			newPart({
				Name = "LoftBeam",
				Size = Vector3.new(width + 0.4, 0.28, 0.3),
				CFrame = baseCF * CFrame.new(0, baseY - thickness / 2 - 0.1, zOffset + side * depth * 0.36),
				Color = palette.trim,
				Material = Enum.Material.Wood,
				Parent = model,
			})
		end
	end
end

local function buildRoof(model, baseCF, palette, part)
	local side = part.roofSide or -1
	local halfSpan = part.halfSpan
	local eaveY = part.eaveY
	local rise = part.rise
	local depth = part.depth
	local theta = math.atan2(rise, halfSpan)
	local slopeLen = math.sqrt(halfSpan * halfSpan + rise * rise) + 0.18
	local strips = 6
	local stripDepth = depth / strips
	for i = 0, strips - 1 do
		local z = -depth / 2 + stripDepth * (i + 0.5)
		local color = palette.roof[(i % 2) + 1]
		newPart({
			Name = "RoofPlank",
			Size = Vector3.new(slopeLen, 0.34, stripDepth - 0.045),
			CFrame = baseCF * CFrame.new(side * halfSpan / 2, eaveY + rise / 2 + 0.14, z) * CFrame.Angles(0, 0, -side * theta),
			Color = color,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end
	-- Fascia board along the low edge of the roof.
	local eaveX = side * halfSpan
	local eaveBoardCF = baseCF * CFrame.new(eaveX, eaveY + 0.05, 0)
	newPart({
		Name = "Fascia",
		Size = Vector3.new(0.22, 0.34, depth + 0.05),
		CFrame = eaveBoardCF,
		Color = palette.trim,
		Material = Enum.Material.Wood,
		CanCollide = false,
		Parent = model,
	})
end

local function buildRidgeBeam(model, baseCF, palette, part)
	newPart({
		Name = "RidgeBeam",
		Size = Vector3.new(0.42, 0.42, part.depth),
		CFrame = baseCF * CFrame.new(0, part.ridgeY + 0.38, 0),
		Color = palette.trim,
		Material = Enum.Material.Wood,
		Parent = model,
	})
end

local function addGhostLabel(ghost, part)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GhostLabel"
	billboard.Adornee = ghost
	billboard.AlwaysOnTop = false
	billboard.Size = UDim2.new(0, 190, 0, 46)
	billboard.StudsOffset = Vector3.new(0, ghost.Size.Y / 2 + 1.4, 0)
	billboard.Parent = ghost

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 0.25
	label.BackgroundColor3 = Color3.fromRGB(18, 34, 56)
	label.BorderSizePixel = 0
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromRGB(190, 232, 255)
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = string.format("%s\n%d %s", part.label, part.cost, Config.ResourceLabel(part.costType, part.cost))
	label.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
end

-- One glowing blue ghost box for a blueprint spot.
function CabinModel.CreateGhost(parent, baseCF, part, showLabel)
	local pos = part.ghostPos
	local size = part.ghostSize
	local ghost = newPart({
		Name = "Ghost_" .. tostring(part.id or 0),
		Size = Vector3.new(size.x, size.y, size.z),
		CFrame = baseCF * CFrame.new(pos.x, pos.y, pos.z),
		Color = Color3.fromRGB(64, 164, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.72,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Parent = parent,
	})
	ghost:SetAttribute("PartIndex", part.id or 0)
	ghost:SetAttribute("CostType", part.costType)
	ghost:SetAttribute("Cost", part.cost)

	local selection = Instance.new("SelectionBox")
	selection.Name = "Outline"
	selection.Adornee = ghost
	selection.Color3 = Color3.fromRGB(96, 200, 255)
	selection.LineThickness = 0.16
	selection.SurfaceTransparency = 1
	selection.Transparency = 0.05
	selection.Parent = ghost

	if showLabel ~= false then
		addGhostLabel(ghost, part)
	end
	return ghost
end

-- A folder of ghost boxes for every spot in an order.
function CabinModel.CreateGhostsFolder(parent, baseCF, orderType, showLabels)
	local folder = Instance.new("Folder")
	folder.Name = "Blueprint_" .. tostring(orderType)
	local parts = Config.BuildBlueprint(orderType)
	for _, part in ipairs(parts) do
		local ghost = CabinModel.CreateGhost(folder, baseCF, part, showLabels)
		ghost:SetAttribute("PartIndex", part.id)
	end
	folder.Parent = parent
	return folder
end

function CabinModel.CreateModel(parent, baseCF, orderType)
	local model = Instance.new("Model")
	model.Name = "Cabin_" .. tostring(orderType)
	model:SetAttribute("OrderType", orderType)
	model:SetAttribute("Completed", false)
	model.Parent = parent
	return model
end

-- Adds the real, visible model piece for one blueprint part.
function CabinModel.BuildPart(model, baseCF, orderType, part)
	local palette = getPalette(orderType)
	local before = #model:GetChildren()
	if part.kind == "Floor" then
		buildFloor(model, baseCF, palette, part)
	elseif part.kind == "Wall" or part.kind == "WindowWall" or part.kind == "DoorWall" then
		buildWall(model, baseCF, palette, part)
	elseif part.kind == "Corner" then
		buildCorner(model, baseCF, palette, part)
	elseif part.kind == "Roof" then
		buildRoof(model, baseCF, palette, part)
	elseif part.kind == "RidgeBeam" then
		buildRidgeBeam(model, baseCF, palette, part)
	end
	return #model:GetChildren() - before
end

-- Adds finishing touches to a complete cabin. Returns the bed part.
function CabinModel.FinishCabin(model, baseCF, orderType)
	local def = Config.Orders[orderType] or Config.Orders.SmallLogCabin
	local parts = Config.BuildBlueprint(orderType)
	local palette = getPalette(orderType)
	local wallTop = Config.WallBase + def.wallHeight
	local rise = def.wallHeight * 0.52
	local ridgeY = wallTop + rise
	local width = def.width
	local depth = def.depth

	-- Stone chimney that pokes through the roof.
	local chimneyX = width * 0.27
	local chimneyZ = -depth * 0.16
	local chimneyTop = ridgeY + 1.2
	local chimneyBottom = wallTop + rise * 0.35
	local chimneyH = chimneyTop - chimneyBottom
	newPart({
		Name = "Chimney",
		Size = Vector3.new(1.35, chimneyH, 1.35),
		CFrame = baseCF * CFrame.new(chimneyX, chimneyBottom + chimneyH / 2, chimneyZ),
		Color = Color3.fromRGB(128, 122, 118),
		Material = Enum.Material.Brick,
		Parent = model,
	})
	local cap = newPart({
		Name = "ChimneyCap",
		Size = Vector3.new(1.7, 0.3, 1.7),
		CFrame = baseCF * CFrame.new(chimneyX, chimneyTop + 0.12, chimneyZ),
		Color = Color3.fromRGB(96, 92, 90),
		Material = Enum.Material.Slate,
		Parent = model,
	})

	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "ChimneySmoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(236, 236, 238), Color3.fromRGB(206, 208, 214))
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(0.5, 2.6),
		NumberSequenceKeypoint.new(1, 4.2),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.7, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(2.6, 4.2)
	smoke.Rate = 9
	smoke.Speed = NumberRange.new(2.2, 3.6)
	smoke.SpreadAngle = Vector2.new(14, 14)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-24, 24)
	smoke.Acceleration = Vector3.new(1.8, 1.6, 0)
	smoke.LightEmission = 0.08
	smoke.Parent = cap

	-- Warm window glow and lights.
	for _, part in ipairs(parts) do
		if part.kind == "WindowWall" then
			local winH = part.windowHeight or 2.0
			local winW = part.windowWidth or 2.2
			local centerY = (part.sillY or 0) + winH / 2
			local lightBox = addBox(model, baseCF, part.axis, part.cx, part.cz, 0, centerY, winW - 0.15, winH - 0.15, 0.06, Color3.fromRGB(255, 198, 96), Enum.Material.Neon, 0.15)
			lightBox.CanCollide = false
			lightBox.Name = "WarmWindow"
			local light = Instance.new("PointLight")
			light.Name = "WarmLight"
			light.Color = Color3.fromRGB(255, 190, 110)
			light.Brightness = 2.2
			light.Range = 18
			light.Shadows = true
			light.Parent = lightBox
		end
	end
	local porchLight = newPart({
		Name = "PorchLantern",
		Size = Vector3.new(0.34, 0.5, 0.34),
		CFrame = baseCF * CFrame.new(-1.95, Config.WallBase + 4.3, depth / 2 + 0.55),
		Color = Color3.fromRGB(255, 206, 110),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = model,
	})
	local pLight = Instance.new("PointLight")
	pLight.Name = "PorchLight"
	pLight.Color = Color3.fromRGB(255, 188, 104)
	pLight.Brightness = 2.0
	pLight.Range = 16
	pLight.Shadows = true
	pLight.Parent = porchLight

	-- A bed inside so players can sleep. The door is open, so it is reachable.
	local bedX = width * 0.2
	local bedZ = -depth * 0.14
	local floorTop = 0.36
	newPart({
		Name = "BedFrame",
		Size = Vector3.new(2.5, 0.5, 4.2),
		CFrame = baseCF * CFrame.new(bedX, floorTop + 0.45, bedZ),
		Color = palette.trim,
		Material = Enum.Material.Wood,
		Parent = model,
	})
	newPart({
		Name = "Mattress",
		Size = Vector3.new(2.3, 0.32, 3.9),
		CFrame = baseCF * CFrame.new(bedX, floorTop + 0.86, bedZ),
		Color = Color3.fromRGB(246, 236, 216),
		Material = Enum.Material.Fabric,
		Parent = model,
	})
	newPart({
		Name = "Blanket",
		Size = Vector3.new(2.36, 0.36, 2.35),
		CFrame = baseCF * CFrame.new(bedX, floorTop + 0.92, bedZ + 0.72),
		Color = Color3.fromRGB(178, 64, 52),
		Material = Enum.Material.Fabric,
		Parent = model,
	})
	newPart({
		Name = "Pillow",
		Size = Vector3.new(1.6, 0.28, 0.85),
		CFrame = baseCF * CFrame.new(bedX, floorTop + 1.1, bedZ - 1.35),
		Color = Color3.fromRGB(250, 246, 236),
		Material = Enum.Material.Fabric,
		Parent = model,
	})
	local bed = newPart({
		Name = "BedPrompt",
		Size = Vector3.new(2.4, 1.2, 4.0),
		CFrame = baseCF * CFrame.new(bedX, floorTop + 1.4, bedZ),
		Color = Color3.fromRGB(246, 236, 216),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		Parent = model,
	})
	model:SetAttribute("Completed", true)
	return bed
end

return CabinModel
