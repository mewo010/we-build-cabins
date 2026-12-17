-- Pure logic tests for We Build Cabins. Run with the Luau CLI:
--   luau tests/logic_tests.luau
local Config = require("../src/ReplicatedStorage/Shared/Config")

local passed = 0
local function check(condition, message)
	if not condition then
		error("FAIL: " .. message, 2)
	end
	passed += 1
end

local function eq(actual, expected, message)
	if actual ~= expected then
		error(string.format("FAIL: %s (expected %s, got %s)", message, tostring(expected), tostring(actual)), 2)
	end
	passed += 1
end

-- Tools and sounds -----------------------------------------------------------
eq(#Config.Tools, 4, "four hotbar tools")
eq(Config.Tools[1].id, "Axe", "slot 1 is Axe")
eq(Config.Tools[2].id, "Hands", "slot 2 is Hands")
eq(Config.Tools[3].id, "Hammer", "slot 3 is Hammer")
eq(Config.Tools[4].id, "Rod", "slot 4 is Fishing Rod")
for _, tool in ipairs(Config.Tools) do
	check(Config.ToolIds[tool.id] == true, "tool id registered: " .. tool.id)
end
for name, id in pairs(Config.Sounds) do
	eq(type(id), "string", "sound slot is a string: " .. name)
	check(id == "" or string.sub(id, 1, 18) == "rbxasset://sounds/" or string.sub(id, 1, 13) == "rbxassetid://", "sound slot uses a built-in sound or is empty: " .. name)
end
check(Config.Sounds.Click ~= "", "click sound is enabled")
check(Config.Sounds.Chop ~= "", "chop sound is enabled")
eq(type(Config.SoundPitch), "table", "sound pitch table exists")
check((Config.SoundPitch.Chop or 1) > 0, "chop pitch is set")
check(Config.Sounds.Music ~= nil, "music slot exists")
check(Config.DefaultSettings.MusicVolume > 0, "default music volume set")
check(Config.DefaultSettings.Sensitivity > 0, "default sensitivity set")

-- Orders ---------------------------------------------------------------------
eq(#Config.OrderDisplayOrder, 4, "four order types")
local expectedParts = { SmallLogCabin = 11, FamilyCabin = 12, SaunaCabin = 12, BigLodge = 13 }
local expectedRaw = { SmallLogCabin = 14, FamilyCabin = 14, SaunaCabin = 15, BigLodge = 25 }
local expectedTrees = { SmallLogCabin = 7, FamilyCabin = 7, SaunaCabin = 8, BigLodge = 13 }
local expectedReward = { SmallLogCabin = 260, FamilyCabin = 620, SaunaCabin = 760, BigLodge = 1150 }
local expectedUnlock = { SmallLogCabin = 0, FamilyCabin = 1, SaunaCabin = 2, BigLodge = 3 }
local lastReward = 0
for _, orderType in ipairs(Config.OrderDisplayOrder) do
	local def = Config.Orders[orderType]
	check(def ~= nil, "order exists: " .. orderType)
	local stats = Config.GetOrderStats(orderType)
	eq(stats.partCount, expectedParts[orderType], "part count for " .. orderType)
	eq(stats.rawLogsNeeded, expectedRaw[orderType], "raw logs needed for " .. orderType)
	eq(stats.treesNeeded, expectedTrees[orderType], "trees needed for " .. orderType)
	eq(stats.reward, expectedReward[orderType], "reward for " .. orderType)
	eq(def.requiredOrders, expectedUnlock[orderType], "unlock threshold for " .. orderType)
	check(stats.reward > lastReward, "rewards rise with the order list: " .. orderType)
	lastReward = stats.reward
	check(def.width > 0 and def.depth > 0 and def.wallHeight > 5, "order has a real footprint: " .. orderType)

	local parts = Config.BuildBlueprint(orderType)
	eq(#parts, stats.partCount, "blueprint length matches stats: " .. orderType)
	local strippedCost, plankCost = 0, 0
	local seenIds = {}
	for i, part in ipairs(parts) do
		eq(part.id, i, "part ids are sequential: " .. orderType)
		check(not seenIds[part.id], "part id unique: " .. orderType)
		seenIds[part.id] = true
		check(part.cost >= 1 and part.cost % 1 == 0, "part cost is a positive integer: " .. orderType .. " " .. part.label)
		check(part.costType == "StrippedLog" or part.costType == "Plank", "part cost type valid: " .. part.label)
		check(type(part.label) == "string" and #part.label > 2, "part has a label")
		check(part.ghostPos.x == part.ghostPos.x and part.ghostSize.x > 0 and part.ghostSize.y > 0 and part.ghostSize.z > 0, "ghost box is valid: " .. part.label)
		if part.costType == "StrippedLog" then
			strippedCost += part.cost
		else
			plankCost += part.cost
		end
		if part.kind == "DoorWall" then
			check(part.door == true, "door wall has door flag")
			check(part.doorHeight < part.wallHeight, "door fits under the wall top")
			check(part.doorWidth >= 3.0, "door is wide enough for a Roblox avatar")
		end
		if part.kind == "WindowWall" then
			check(part.window == true, "window wall has window flag")
			check(part.sillY + part.windowHeight < part.baseY + part.wallHeight, "window fits in the wall")
		end
		if part.kind == "Roof" then
			check(part.ridgeY > part.eaveY, "roof rises to a ridge")
			check(part.roofSide == -1 or part.roofSide == 1, "roof side set")
		end
	end
	eq(strippedCost, stats.strippedCost, "stripped cost total: " .. orderType)
	eq(plankCost, stats.plankCost, "plank cost total: " .. orderType)
	eq(strippedCost + math.ceil(plankCost / Config.Saw.PlanksPerLog), stats.rawLogsNeeded, "raw log total: " .. orderType)
	-- Every spot can be completed with the base carry limit of 1 by making several trips.
	check(Config.Carry.BaseLimit >= 1, "base carry limit is at least 1")
end
eq(Config.BuildBlueprint("UnknownOrder") ~= nil, true, "unknown blueprint returns an empty table")
eq(#Config.BuildBlueprint("UnknownOrder"), 0, "unknown blueprint is empty")
eq(Config.GetOrderStats("UnknownOrder"), nil, "unknown order has no stats")

-- Unlock rules ---------------------------------------------------------------
eq(Config.GetOrderUnlock(0, "SmallLogCabin").unlocked, true, "Small unlocked at start")
eq(Config.GetOrderUnlock(0, "FamilyCabin").unlocked, false, "Family locked at start")
eq(Config.GetOrderUnlock(0, "FamilyCabin").remaining, 1, "Family needs 1 order")
eq(Config.GetOrderUnlock(1, "FamilyCabin").unlocked, true, "Family unlocked after 1 order")
eq(Config.GetOrderUnlock(1, "SaunaCabin").unlocked, false, "Sauna locked after 1 order")
eq(Config.GetOrderUnlock(2, "SaunaCabin").unlocked, true, "Sauna unlocked after 2 orders")
eq(Config.GetOrderUnlock(2, "BigLodge").unlocked, false, "Big Lodge locked after 2 orders")
eq(Config.GetOrderUnlock(3, "BigLodge").unlocked, true, "Big Lodge unlocked after 3 orders")
eq(Config.GetOrderUnlock(99, "BigLodge").unlocked, true, "Big Lodge stays unlocked")

-- Carry limits ---------------------------------------------------------------
local upgrades = Config.NewUpgrades()
eq(Config.GetCarryLimit(upgrades), 1, "base carry limit is 1")
upgrades.Backpack = 1
eq(Config.GetCarryLimit(upgrades), 2, "Backpack level 1 gives carry 2")
upgrades.Backpack = 2
eq(Config.GetCarryLimit(upgrades), 3, "Backpack level 2 gives carry 3")
upgrades.Backpack = 9
eq(Config.GetCarryLimit(upgrades), 3, "carry limit is capped at 3")
upgrades = Config.NewUpgrades()

-- Axe, chainsaw, saw and rest tuning -----------------------------------------
eq(Config.GetTreeHits(upgrades), 4, "base axe takes 4 hits")
eq(Config.GetAxeDamage(upgrades), 1, "base axe damage is 1")
upgrades.BetterAxe = 1
eq(Config.GetTreeHits(upgrades), 2, "better axe takes 2 hits")
eq(Config.GetAxeDamage(upgrades), 2, "better axe damage is 2")
upgrades.Chainsaw = 1
eq(Config.GetTreeHits(upgrades), 1, "chainsaw takes 1 hit")
eq(Config.GetAxeDamage(upgrades), Config.Tree.MaxHealth, "chainsaw damage fells in one hit")
check(Config.GetChopCooldown(upgrades, false) < Config.GetChopCooldown(Config.NewUpgrades(), false), "chainsaw swings faster than the axe")
check(Config.GetChopCooldown(Config.NewUpgrades(), true) < Config.GetChopCooldown(Config.NewUpgrades(), false), "Well Rested speeds up chopping")
eq(Config.GetAxeDisplayName(upgrades), "Chainsaw", "chainsaw renames the axe slot")
eq(Config.GetAxeDisplayName(Config.NewUpgrades()), "Axe", "base tool is called Axe")

upgrades = Config.NewUpgrades()
eq(Config.GetSawDuration(upgrades), 2.4, "base saw time")
upgrades.FasterSaw = 1
check(Config.GetSawDuration(upgrades) < 2.4 and Config.GetSawDuration(upgrades) > 1.0, "Faster Saw level 1 speeds up the saw")
local sawLevel1 = Config.GetSawDuration(upgrades)
upgrades.FasterSaw = 2
check(Config.GetSawDuration(upgrades) < sawLevel1, "Faster Saw level 2 is faster than level 1")
eq(Config.GetStripDuration(2), 2.6, "strip duration scales with log count")
eq(Config.Saw.PlanksPerLog, 2, "one stripped log makes two planks")
eq(Config.Strip.BarkPerLog, 1, "one raw log gives one bark")
eq(Config.Tree.LogsPerTree, 2, "one tree gives two raw logs")

-- Upgrade shop rules ---------------------------------------------------------
eq(#Config.UpgradeOrder, 8, "eight upgrades in the shop")
local totalUpgradeCost = 0
for _, id in ipairs(Config.UpgradeOrder) do
	local def = Config.Upgrades[id]
	check(def ~= nil, "upgrade exists: " .. id)
	eq(def.id, id, "upgrade id matches key: " .. id)
	eq(#def.prices, def.maxLevel, "one price per level: " .. id)
	for _, price in ipairs(def.prices) do
		check(price > 0 and price % 1 == 0, "price is a positive integer: " .. id)
		totalUpgradeCost += price
	end
end
eq(totalUpgradeCost, 4020, "total cost of every upgrade")

local ok, reason, cost, nextLevel = Config.CanBuyUpgrade(Config.NewUpgrades(), 1000, "NoSuchUpgrade")
eq(ok, false, "unknown upgrade cannot be bought")
eq(reason, "Unknown upgrade.", "unknown upgrade reason")
eq(cost, nil, "unknown upgrade has no cost")

ok, reason, cost, nextLevel = Config.CanBuyUpgrade(Config.NewUpgrades(), 100, "BetterAxe")
eq(ok, false, "cannot buy without enough money")
eq(reason, "Not enough money.", "not enough money reason")
eq(cost, 150, "Better Axe price")
eq(nextLevel, 1, "Better Axe next level")

ok, reason, cost, nextLevel = Config.CanBuyUpgrade(Config.NewUpgrades(), 260, "BetterAxe")
eq(ok, true, "first cabin reward can buy Better Axe")
eq(cost, 150, "Better Axe cost when buying")
eq(nextLevel, 1, "Better Axe level 1")

local bought = Config.NewUpgrades()
bought.Backpack = 1
ok, reason, cost, nextLevel = Config.CanBuyUpgrade(bought, 500, "Backpack")
eq(ok, true, "Backpack level 2 can be bought")
eq(cost, 420, "Backpack level 2 price")
eq(nextLevel, 2, "Backpack next level is 2")
bought.Backpack = 2
ok, reason, cost, nextLevel = Config.CanBuyUpgrade(bought, 99999, "Backpack")
eq(ok, false, "maxed Backpack cannot be bought again")
eq(reason, "Already at max level.", "max level reason")
eq(cost, nil, "maxed upgrade has no cost")

ok, reason, cost, nextLevel = Config.CanBuyUpgrade(Config.NewUpgrades(), 1000, "FasterSaw")
eq(ok, true, "Faster Saw level 1 can be bought")
eq(cost, 160, "Faster Saw level 1 price")
bought = Config.NewUpgrades()
bought.FasterSaw = 1
ok, reason, cost, nextLevel = Config.CanBuyUpgrade(bought, 1000, "FasterSaw")
eq(ok, true, "Faster Saw level 2 can be bought")
eq(cost, 340, "Faster Saw level 2 price")
eq(nextLevel, 2, "Faster Saw next level is 2")

-- Simulate buying everything in order with plenty of money.
local simUpgrades = Config.NewUpgrades()
local simMoney = totalUpgradeCost
local purchases = 0
for _, id in ipairs(Config.UpgradeOrder) do
	while true do
		local canBuy, _, price, level = Config.CanBuyUpgrade(simUpgrades, simMoney, id)
		if not canBuy then
			break
		end
		simMoney -= price
		simUpgrades[id] = level
		purchases += 1
	end
end
eq(simMoney, 0, "buying every upgrade spends exactly the total cost")
eq(purchases, 10, "ten total upgrade levels")
eq(Config.GetCarryLimit(simUpgrades), 3, "all upgrades give max carry")
eq(Config.GetTreeHits(simUpgrades), 1, "all upgrades give one-hit felling")

-- Locations and world data ---------------------------------------------------
eq(#Config.Locations.Plots, 4, "four build plots on the map")
local activePlots, previewPlots = 0, 0
for i, plot in ipairs(Config.Locations.Plots) do
	eq(plot.index, i, "plot index matches position")
	check(type(plot.x) == "number" and type(plot.z) == "number", "plot has coordinates")
	if plot.active then
		activePlots += 1
	end
	if plot.preview then
		previewPlots += 1
		check(Config.Orders[plot.preview] ~= nil, "preview plot uses a real order type")
	end
end
eq(activePlots, 2, "two plots are usable (second needs the Second Plot upgrade)")
eq(previewPlots, 2, "two reserved plots show blueprint previews")
eq(#Config.Locations.ActivePlotIndices, 2, "two active plot indices")
eq(Config.Locations.ActivePlotIndices[1], 1, "plot 1 is the first active plot")
eq(Config.Locations.ActivePlotIndices[2], 2, "plot 2 is the second active plot")
check(#Config.Locations.Lake >= 2, "lake has several basins")
for _, name in ipairs({ "OrderBoard", "Workbench", "SawStation", "Shop", "Campfire", "Guitar", "Sauna", "Fishing", "Spawn" }) do
	local loc = Config.Locations[name]
	check(loc ~= nil and type(loc.x) == "number" and type(loc.y) == "number" and type(loc.z) == "number", "location exists: " .. name)
end

-- Day/night helpers ----------------------------------------------------------
eq(Config.IsNight(22), true, "22:00 is night")
eq(Config.IsNight(12), false, "12:00 is day")
eq(Config.IsNight(3), true, "03:00 is night")
eq(Config.IsNight(7), false, "07:00 is day")
check(Config.DayNight.CycleMinutes >= 20, "day-night cycle is slow enough to see the day: 20+ minutes")
check(Config.DayNight.RestMorning == 7.0, "resting wakes at 07:00")

-- Labels ---------------------------------------------------------------------
eq(Config.ResourceLabel("StrippedLog", 1), "Stripped Log", "singular stripped log label")
eq(Config.ResourceLabel("StrippedLog", 2), "Stripped Logs", "plural stripped log label")
eq(Config.ResourceLabel("Plank", 1), "Plank", "singular plank label")
eq(Config.ResourceLabel("Plank", 3), "Planks", "plural plank label")
eq(Config.ResourceLabel("Log", 1), "Raw Log", "raw log label")

print(string.format("PASS: %d logic checks passed.", passed))
