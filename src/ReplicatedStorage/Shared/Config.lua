--!nonstrict
-- We Build Cabins - shared game data and pure rules.
-- This module must stay free of Roblox APIs so it can be tested with the Luau CLI.

local Config = {}

Config.Version = "1.0.0"
Config.Title = "WE BUILD CABINS"

-- World measurements (studs).
Config.GroundY = 0.4
Config.WaterLevel = 0.15
Config.FoundationHeight = 0.35
Config.MapRadius = 200
Config.WallBase = 0.35

-- Settings ---------------------------------------------------------------
Config.DefaultSettings = {
	MusicVolume = 0.6,
	SfxVolume = 0.8,
	Sensitivity = 1.0,
}

-- Sounds use the audio files that ship inside the Roblox client (rbxasset://sounds/...).
-- They need no upload and no account. Change PlaybackSpeed in SoundPitch to tune each one.
-- Music stays empty until you add a music asset ID of your own.
Config.Sounds = {
	Music = "",
	Swing = "rbxasset://sounds/swordslash.wav",
	Chop = "rbxasset://sounds/swordlunge.wav",
	TreeFall = "rbxasset://sounds/action_falling.mp3",
	Pickup = "rbxasset://sounds/electronicpingshort.wav",
	Strip = "rbxasset://sounds/unsheath.wav",
	Saw = "rbxasset://sounds/unsheath.wav",
	Hammer = "rbxasset://sounds/action_jump_land.mp3",
	Complete = "rbxasset://sounds/victory.wav",
	Deliver = "rbxasset://sounds/victory.wav",
	FishCast = "rbxasset://sounds/impact_water.mp3",
	FishBite = "rbxasset://sounds/electronicpingshort.wav",
	FishCatch = "rbxasset://sounds/victory.wav",
	Note1 = "rbxasset://sounds/electronicpingshort.wav",
	Note2 = "rbxasset://sounds/electronicpingshort.wav",
	Note3 = "rbxasset://sounds/electronicpingshort.wav",
	Note4 = "rbxasset://sounds/electronicpingshort.wav",
	Click = "rbxasset://sounds/electronicpingshort.wav",
	Upgrade = "rbxasset://sounds/victory.wav",
	Rest = "rbxasset://sounds/action_get_up.mp3",
}

-- Playback speed for each sound slot. 1 is the original file pitch.
Config.SoundPitch = {
	Swing = 0.8,
	Chop = 0.55,
	TreeFall = 0.6,
	Pickup = 1.5,
	Strip = 0.8,
	Saw = 1.25,
	Hammer = 1.2,
	Complete = 1.0,
	Deliver = 0.9,
	FishCast = 1.4,
	FishBite = 2.0,
	FishCatch = 1.15,
	Note1 = 0.9,
	Note2 = 1.1,
	Note3 = 1.3,
	Note4 = 1.55,
	Click = 1.8,
	Upgrade = 1.25,
	Rest = 0.7,
}

-- Tools (hotbar slots 1-4) ----------------------------------------------
Config.Tools = {
	{ id = "Axe", name = "Axe", key = "1" },
	{ id = "Hands", name = "Hands", key = "2" },
	{ id = "Hammer", name = "Hammer", key = "3" },
	{ id = "Rod", name = "Fishing Rod", key = "4" },
}
Config.ToolIds = { Axe = true, Hands = true, Hammer = true, Rod = true }

-- Tuning -----------------------------------------------------------------
Config.Carry = { BaseLimit = 1, MaxLimit = 3 }
Config.Tree = { MaxHealth = 4, LogsPerTree = 2, RespawnSeconds = 42, ChopRange = 10 }
Config.Strip = { SecondsPerLog = 1.3, BarkPerLog = 1 }
Config.Saw = { SecondsPerLog = 2.4, PlanksPerLog = 2, LevelMultipliers = { 1, 0.55, 0.3 } }
Config.Chop = { BaseCooldown = 0.7, ChainsawCooldown = 0.4, RestedMultiplier = 0.55 }
Config.Resting = { CampfireSeconds = 180, SaunaSeconds = 120, CabinSeconds = 200, CampfireCooldown = 4 }
Config.Fishing = { CastMin = 2.2, CastMax = 4.8, BiteWindow = 2.8 }
Config.Machines = { LogStripperInterval = 5.0, AutoMillInterval = 5.5 }
Config.DayNight = {
	CycleMinutes = 48,
	StartClockTime = 10.0,
	RestMorning = 7.0,
	NightStart = 18.5,
	DayStart = 6.0,
}
Config.Forage = { MushroomRespawn = 30, BerryRespawn = 35 }

-- Upgrades ---------------------------------------------------------------
Config.UpgradeOrder = {
	"Lantern",
	"BetterAxe",
	"FasterSaw",
	"Backpack",
	"SecondPlot",
	"Chainsaw",
	"LogStripper",
	"AutoMill",
}

Config.Upgrades = {
	Lantern = {
		id = "Lantern",
		name = "Lantern",
		tag = "Light",
		desc = "A warm belt lantern. Lights up dark nights and adds a glow to your view.",
		prices = { 120 },
		maxLevel = 1,
	},
	BetterAxe = {
		id = "BetterAxe",
		name = "Better Axe",
		tag = "Tool",
		desc = "A golden axe head. Each chop does 2 damage, so a pine falls in 2 hits.",
		prices = { 150 },
		maxLevel = 1,
	},
	FasterSaw = {
		id = "FasterSaw",
		name = "Faster Saw",
		tag = "Machine",
		desc = "A sharper saw blade. Level 1: 45% faster. Level 2: 70% faster.",
		prices = { 160, 340 },
		maxLevel = 2,
	},
	Backpack = {
		id = "Backpack",
		name = "Bigger Backpack",
		tag = "Tool",
		desc = "Carry 1 more log, stripped log or plank per trip. Max carry: 3.",
		prices = { 180, 420 },
		maxLevel = 2,
	},
	SecondPlot = {
		id = "SecondPlot",
		name = "Second Plot",
		tag = "Camp",
		desc = "Unlocks Plot 2. The team can build two orders at the same time.",
		prices = { 500 },
		maxLevel = 1,
	},
	Chainsaw = {
		id = "Chainsaw",
		name = "Chainsaw",
		tag = "Tool",
		desc = "Fells a pine in one hit with a fast swing. Replaces your axe in first person.",
		prices = { 600 },
		maxLevel = 1,
	},
	LogStripper = {
		id = "LogStripper",
		name = "Log Stripper",
		tag = "Machine",
		desc = "A machine at the workshop. Strips 1 stored raw log into a stripped log every 5 seconds.",
		prices = { 650 },
		maxLevel = 1,
	},
	AutoMill = {
		id = "AutoMill",
		name = "Automated Mill",
		tag = "Machine",
		desc = "A machine beside the saw. Turns 1 stored stripped log into 2 planks every 5.5 seconds.",
		prices = { 900 },
		maxLevel = 1,
	},
}

function Config.NewUpgrades()
	local upgrades = {}
	for id in pairs(Config.Upgrades) do
		upgrades[id] = 0
	end
	return upgrades
end

function Config.GetUpgradeLevel(upgrades, id)
	if type(upgrades) ~= "table" then
		return 0
	end
	local level = upgrades[id]
	if type(level) ~= "number" then
		return 0
	end
	return level
end

function Config.GetUpgradeCost(upgrades, id)
	local def = Config.Upgrades[id]
	if not def then
		return nil
	end
	local level = Config.GetUpgradeLevel(upgrades, id)
	if level >= def.maxLevel then
		return nil
	end
	return def.prices[level + 1]
end

-- Returns ok, reason, cost, nextLevel. Does not change any state.
function Config.CanBuyUpgrade(upgrades, money, id)
	local def = Config.Upgrades[id]
	if not def then
		return false, "Unknown upgrade.", nil, nil
	end
	local level = Config.GetUpgradeLevel(upgrades, id)
	if level >= def.maxLevel then
		return false, "Already at max level.", nil, level
	end
	local cost = def.prices[level + 1]
	if type(money) ~= "number" or money < cost then
		return false, "Not enough money.", cost, level + 1
	end
	return true, "OK", cost, level + 1
end

-- Derived tool and machine numbers --------------------------------------
function Config.GetCarryLimit(upgrades)
	local level = Config.GetUpgradeLevel(upgrades, "Backpack")
	return math.min(Config.Carry.MaxLimit, Config.Carry.BaseLimit + level)
end

function Config.GetAxeDamage(upgrades)
	if Config.GetUpgradeLevel(upgrades, "Chainsaw") > 0 then
		return Config.Tree.MaxHealth
	end
	if Config.GetUpgradeLevel(upgrades, "BetterAxe") > 0 then
		return 2
	end
	return 1
end

function Config.GetTreeHits(upgrades)
	local damage = Config.GetAxeDamage(upgrades)
	return math.ceil(Config.Tree.MaxHealth / damage)
end

function Config.GetChopCooldown(upgrades, isRested)
	local base = Config.Chop.BaseCooldown
	if Config.GetUpgradeLevel(upgrades, "Chainsaw") > 0 then
		base = Config.Chop.ChainsawCooldown
	end
	if isRested then
		base = base * Config.Chop.RestedMultiplier
	end
	return base
end

function Config.GetSawDuration(upgrades)
	local level = Config.GetUpgradeLevel(upgrades, "FasterSaw")
	local index = math.clamp(level + 1, 1, #Config.Saw.LevelMultipliers)
	return Config.Saw.SecondsPerLog * Config.Saw.LevelMultipliers[index]
end

function Config.GetStripDuration(count)
	return Config.Strip.SecondsPerLog * math.max(0, count or 0)
end

function Config.GetAxeDisplayName(upgrades)
	if Config.GetUpgradeLevel(upgrades, "Chainsaw") > 0 then
		return "Chainsaw"
	end
	return "Axe"
end

function Config.IsNight(clockTime)
	return clockTime >= Config.DayNight.NightStart or clockTime < Config.DayNight.DayStart
end

-- Orders -----------------------------------------------------------------
Config.OrderDisplayOrder = { "SmallLogCabin", "FamilyCabin", "SaunaCabin", "BigLodge" }

Config.Orders = {
	SmallLogCabin = {
		id = "SmallLogCabin",
		name = "Small Log Cabin",
		tagline = "A cozy starter home for one.",
		width = 7,
		depth = 6,
		wallHeight = 7.0,
		reward = 260,
		requiredOrders = 0,
	},
	FamilyCabin = {
		id = "FamilyCabin",
		name = "Family Cabin",
		tagline = "Room for a family, with a window wall and a loft feel.",
		width = 9,
		depth = 7,
		wallHeight = 7.2,
		reward = 620,
		requiredOrders = 1,
	},
	SaunaCabin = {
		id = "SaunaCabin",
		name = "Sauna Cabin",
		tagline = "A hot little cabin with a ridge beam and warm wood.",
		width = 6.5,
		depth = 6.0,
		wallHeight = 6.6,
		reward = 760,
		requiredOrders = 2,
	},
	BigLodge = {
		id = "BigLodge",
		name = "Big Lodge",
		tagline = "The big one. A loft deck, wide walls and a high roof.",
		width = 11,
		depth = 8.5,
		wallHeight = 7.6,
		reward = 1150,
		requiredOrders = 3,
	},
}

local function newPart(parts, kind, label, costType, cost, ghostPos, ghostSize, fields)
	local part = {
		id = #parts + 1,
		kind = kind,
		label = label,
		costType = costType,
		cost = cost,
		ghostPos = ghostPos,
		ghostSize = ghostSize,
	}
	if fields then
		for key, value in pairs(fields) do
			part[key] = value
		end
	end
	parts[#parts + 1] = part
	return part
end

local function addWall(parts, def, kind, label, costType, cost, axis, cx, cz)
	local halfW = def.width / 2
	local halfD = def.depth / 2
	local runLength
	if axis == "X" then
		runLength = def.width - 0.6
	else
		runLength = def.depth - 0.6
	end
	local baseY = Config.WallBase
	local fields = {
		axis = axis,
		cx = cx,
		cz = cz,
		runLength = runLength,
		wallHeight = def.wallHeight,
		baseY = baseY,
		door = kind == "DoorWall",
		window = kind == "WindowWall",
	}
	if kind == "DoorWall" then
		fields.doorWidth = 3.0
		fields.doorHeight = def.wallHeight - 0.5
	end
	if kind == "WindowWall" then
		fields.windowWidth = 2.2
		fields.windowHeight = 2.0
		fields.sillY = baseY + 3.2
	end
	local ghostSize
	if axis == "X" then
		ghostSize = { x = runLength, y = def.wallHeight, z = 0.9 }
	else
		ghostSize = { x = 0.9, y = def.wallHeight, z = runLength }
	end
	newPart(parts, kind, label, costType, cost, {
		x = cx,
		y = baseY + def.wallHeight / 2,
		z = cz,
	}, ghostSize, fields)
end

local function addFloor(parts, label, cost, width, depth, thickness, baseY, zOffset)
	newPart(parts, "Floor", label, "Plank", cost, {
		x = 0,
		y = baseY + thickness / 2,
		z = zOffset or 0,
	}, {
		x = width,
		y = thickness,
		z = depth,
	}, {
		width = width,
		depth = depth,
		thickness = thickness,
		floorBaseY = baseY,
		zOffset = zOffset or 0,
	})
end

local function addCorners(parts, def, cost)
	local halfW = def.width / 2
	local halfD = def.depth / 2
	local baseY = Config.WallBase
	local size = { x = 1.3, y = def.wallHeight, z = 1.3 }
	local corners = {
		{ cx = -halfW, cz = -halfD, label = "Back-Left Corner" },
		{ cx = halfW, cz = -halfD, label = "Back-Right Corner" },
		{ cx = halfW, cz = halfD, label = "Front-Right Corner" },
		{ cx = -halfW, cz = halfD, label = "Front-Left Corner" },
	}
	for _, corner in ipairs(corners) do
		newPart(parts, "Corner", corner.label, "StrippedLog", cost, {
			x = corner.cx,
			y = baseY + def.wallHeight / 2,
			z = corner.cz,
		}, size, {
			cx = corner.cx,
			cz = corner.cz,
			wallHeight = def.wallHeight,
			baseY = baseY,
		})
	end
end

local function addRoof(parts, def, plankCost)
	local halfW = def.width / 2
	local eaveY = Config.WallBase + def.wallHeight
	local halfSpan = halfW + 1.0
	local rise = def.wallHeight * 0.52
	local ridgeY = eaveY + rise
	local depth = def.depth + 2.0
	local ghostSize = { x = halfSpan * 0.95, y = rise + 0.7, z = depth }
	local fields = {
		halfSpan = halfSpan,
		eaveY = eaveY,
		rise = rise,
		depth = depth,
		ridgeY = ridgeY,
	}
	fields.roofSide = -1
	newPart(parts, "Roof", "Left Roof", "Plank", plankCost, {
		x = -halfSpan / 2,
		y = eaveY + rise / 2,
		z = 0,
	}, ghostSize, fields)
	local rightFields = {}
	for key, value in pairs(fields) do
		rightFields[key] = value
	end
	rightFields.roofSide = 1
	newPart(parts, "Roof", "Right Roof", "Plank", plankCost, {
		x = halfSpan / 2,
		y = eaveY + rise / 2,
		z = 0,
	}, ghostSize, rightFields)
	return ridgeY, depth
end

-- Builds the ordered list of blueprint parts for an order type.
function Config.BuildBlueprint(orderType)
	local def = Config.Orders[orderType]
	if not def then
		return {}
	end
	local parts = {}
	local halfW = def.width / 2
	local halfD = def.depth / 2
	local baseY = Config.WallBase

	if orderType == "SmallLogCabin" then
		addFloor(parts, "Floor", 2, def.width, def.depth, 0.36, 0, 0)
		addWall(parts, def, "Wall", "Back Wall", "StrippedLog", 2, "X", 0, -halfD)
		addWall(parts, def, "Wall", "Left Wall", "StrippedLog", 2, "Z", -halfW, 0)
		addWall(parts, def, "Wall", "Right Wall", "StrippedLog", 2, "Z", halfW, 0)
		addWall(parts, def, "DoorWall", "Front Door Wall", "Plank", 2, "X", 0, halfD)
		addCorners(parts, def, 1)
		addRoof(parts, def, 2)
	elseif orderType == "FamilyCabin" then
		addFloor(parts, "Floor", 2, def.width, def.depth, 0.36, 0, 0)
		addWall(parts, def, "Wall", "Back Wall", "StrippedLog", 2, "X", 0, -halfD)
		addWall(parts, def, "Wall", "Left Wall", "StrippedLog", 2, "Z", -halfW, 0)
		addWall(parts, def, "WindowWall", "Right Window Wall", "Plank", 2, "Z", halfW, 0)
		addWall(parts, def, "DoorWall", "Front Door Wall", "Plank", 2, "X", 0, halfD)
		addCorners(parts, def, 1)
		local ridgeY, depth = addRoof(parts, def, 2)
		newPart(parts, "RidgeBeam", "Ridge Beam", "StrippedLog", 1, {
			x = 0,
			y = ridgeY + 0.35,
			z = 0,
		}, { x = 0.5, y = 0.5, z = depth + 0.4 }, { ridgeY = ridgeY, depth = depth + 0.4 })
	elseif orderType == "SaunaCabin" then
		addFloor(parts, "Floor", 2, def.width, def.depth, 0.36, 0, 0)
		addWall(parts, def, "Wall", "Back Wall", "StrippedLog", 2, "X", 0, -halfD)
		addWall(parts, def, "Wall", "Left Wall", "StrippedLog", 2, "Z", -halfW, 0)
		addWall(parts, def, "Wall", "Right Wall", "StrippedLog", 2, "Z", halfW, 0)
		addWall(parts, def, "DoorWall", "Front Door Wall", "Plank", 2, "X", 0, halfD)
		addCorners(parts, def, 1)
		local ridgeY, depth = addRoof(parts, def, 2)
		newPart(parts, "RidgeBeam", "Ridge Beam", "StrippedLog", 1, {
			x = 0,
			y = ridgeY + 0.35,
			z = 0,
		}, { x = 0.5, y = 0.5, z = depth + 0.4 }, { ridgeY = ridgeY, depth = depth + 0.4 })
	elseif orderType == "BigLodge" then
		addFloor(parts, "Floor", 3, def.width, def.depth, 0.36, 0, 0)
		addFloor(parts, "Loft Deck", 3, def.width - 2.2, def.depth - 2.6, 0.3, 3.4, -0.15)
		addWall(parts, def, "Wall", "Back Wall", "StrippedLog", 3, "X", 0, -halfD)
		addWall(parts, def, "Wall", "Left Wall", "StrippedLog", 3, "Z", -halfW, 0)
		addWall(parts, def, "WindowWall", "Right Window Wall", "Plank", 3, "Z", halfW, 0)
		addWall(parts, def, "DoorWall", "Front Door Wall", "Plank", 3, "X", 0, halfD)
		addCorners(parts, def, 2)
		local ridgeY, depth = addRoof(parts, def, 3)
		newPart(parts, "RidgeBeam", "Ridge Beam", "StrippedLog", 2, {
			x = 0,
			y = ridgeY + 0.35,
			z = 0,
		}, { x = 0.5, y = 0.5, z = depth + 0.4 }, { ridgeY = ridgeY, depth = depth + 0.4 })
	end

	return parts
end

function Config.GetOrderUnlock(completedOrders, orderType)
	local def = Config.Orders[orderType]
	if not def then
		return { unlocked = false, required = 0, remaining = 0 }
	end
	local completed = tonumber(completedOrders) or 0
	local required = def.requiredOrders or 0
	return {
		unlocked = completed >= required,
		required = required,
		remaining = math.max(0, required - completed),
	}
end

-- Total resources a cabin needs. planks are made 2 per stripped log.
function Config.GetOrderStats(orderType)
	local def = Config.Orders[orderType]
	if not def then
		return nil
	end
	local parts = Config.BuildBlueprint(orderType)
	local strippedCost = 0
	local plankCost = 0
	for _, part in ipairs(parts) do
		if part.costType == "StrippedLog" then
			strippedCost += part.cost
		elseif part.costType == "Plank" then
			plankCost += part.cost
		end
	end
	local planksPerLog = Config.Saw.PlanksPerLog
	local rawLogsNeeded = strippedCost + math.ceil(plankCost / planksPerLog)
	return {
		type = orderType,
		name = def.name,
		reward = def.reward,
		partCount = #parts,
		strippedCost = strippedCost,
		plankCost = plankCost,
		rawLogsNeeded = rawLogsNeeded,
		treesNeeded = math.ceil(rawLogsNeeded / Config.Tree.LogsPerTree),
		width = def.width,
		depth = def.depth,
		requiredOrders = def.requiredOrders,
	}
end

-- Locations (absolute world positions). MapBuilder and GameService share these.
Config.Locations = {
	Spawn = { x = 0, y = 1.2, z = 68 },
	OrderBoard = { x = 0, y = 3.6, z = 50.4 },
	Workbench = { x = 23, y = 2.8, z = 45.8 },
	SawStation = { x = 35, y = 2.8, z = 45.8 },
	Shop = { x = 29, y = 2.8, z = 36.6 },
	Campfire = { x = 8, y = 2.0, z = 24 },
	Guitar = { x = 12.6, y = 1.8, z = 28.4 },
	Sauna = { x = -13, y = 3.0, z = 26.8 },
	Fishing = { x = 46, y = 1.5, z = -91.5 },
	Plots = {
		{ index = 1, x = -36, y = 0.4, z = 8, yaw = 0, active = true, preview = nil },
		{ index = 2, x = -36, y = 0.4, z = -28, yaw = 0, active = true, preview = nil },
		{ index = 3, x = 38, y = 0.4, z = 4, yaw = 0, active = false, preview = "FamilyCabin" },
		{ index = 4, x = 38, y = 0.4, z = -28, yaw = 0, active = false, preview = "BigLodge" },
	},
	ActivePlotIndices = { 1, 2 },
	Lake = {
		{ x = 45, z = -96, r = 36 },
		{ x = 90, z = -106, r = 42 },
		{ x = 132, z = -98, r = 36 },
	},
	PathToDock = { fromX = 25, fromZ = 14, toX = 46, toZ = -56, width = 9 },
}

-- Small pure helpers used by server and tests.
function Config.ResourceLabel(resourceType, count)
	local singular = resourceType
	if resourceType == "StrippedLog" then
		singular = "Stripped Log"
	elseif resourceType == "Plank" then
		singular = "Plank"
	elseif resourceType == "Log" then
		singular = "Raw Log"
	end
	if count == 1 then
		return singular
	end
	return singular .. "s"
end

function Config.BuildCostList(orderType)
	local parts = Config.BuildBlueprint(orderType)
	local list = {}
	for _, part in ipairs(parts) do
		list[#list + 1] = {
			label = part.label,
			costType = part.costType,
			cost = part.cost,
		}
	end
	return list
end

return Config
