--!nonstrict
-- Server-authoritative game logic for We Build Cabins.
-- Team stock and money live here. Clients only send requests and draw the HUD.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local CabinModel = require(script.Parent:WaitForChild("CabinModel"))

local GameService = {}

local function vec(loc)
	return Vector3.new(loc.x, loc.y, loc.z)
end

function GameService.Start(world)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stateRemote = remotes:WaitForChild("State")
	local notifyRemote = remotes:WaitForChild("Notify")
	local fxRemote = remotes:WaitForChild("Fx")
	local playerReadyRemote = remotes:WaitForChild("PlayerReady")
	local setToolRemote = remotes:WaitForChild("SetTool")
	local primaryActionRemote = remotes:WaitForChild("PrimaryAction")
	local acceptOrderRemote = remotes:WaitForChild("AcceptOrder")
	local deliverRemote = remotes:WaitForChild("Deliver")
	local buyUpgradeRemote = remotes:WaitForChild("BuyUpgrade")
	local playNoteRemote = remotes:WaitForChild("PlayNote")

	local spawnPos = vec(Config.Locations.Spawn)
	local boardPos = vec(Config.Locations.OrderBoard)
	local workbenchPos = vec(Config.Locations.Workbench)
	local sawPos = vec(Config.Locations.SawStation)
	local shopPos = vec(Config.Locations.Shop)
	local campfirePos = vec(Config.Locations.Campfire)
	local guitarPos = vec(Config.Locations.Guitar)
	local saunaPos = vec(Config.Locations.Sauna)
	local fishingPos = vec(Config.Locations.Fishing)

	local treeFolder = world:FindFirstChild("Trees")
	local pickupsFolder = world:FindFirstChild("Pickups")
	local forageFolder = world:FindFirstChild("Forage")
	local plotsFolder = world:FindFirstChild("Plots")

	-- Team state ----------------------------------------------------------
	local state = {
		logs = 0,
		bark = 0,
		stripped = 0,
		planks = 0,
		money = 0,
		ordersCompleted = 0,
		upgrades = Config.NewUpgrades(),
		plots = {},
	}
	for i = 1, 2 do
		state.plots[i] = {
			index = i,
			state = "free",
			orderType = nil,
			blueprint = nil,
			built = {},
			delivered = {},
			reserved = {},
			baseCF = nil,
			cabinModel = nil,
			ghostFolder = nil,
		}
	end

	local sessions = {}
	local trees = {}

	-- Small helpers -------------------------------------------------------
	local function getHRP(player)
		local char = player.Character
		if not char then
			return nil
		end
		return char:FindFirstChild("HumanoidRootPart")
	end

	local function notify(player, text, kind)
		if player and player.Parent then
			notifyRemote:FireClient(player, { text = text, kind = kind or "info" })
		end
	end

	local function notifyAll(text, kind)
		notifyRemote:FireAllClients({ text = text, kind = kind or "info" })
	end

	local function fx(payload)
		fxRemote:FireAllClients(payload)
	end

	local function fxTo(player, payload)
		if player and player.Parent then
			fxRemote:FireClient(player, payload)
		end
	end

	local function isSession(player)
		return sessions[player] ~= nil and player.Parent ~= nil
	end

	local function requireReady(player)
		local s = sessions[player]
		if not s or not s.ready then
			return nil
		end
		return s
	end

	local function startBusy(s, duration)
		s.busy = true
		s.busyToken += 1
		s.busyUntil = os.clock() + duration
		return s.busyToken
	end

	local function finishBusy(s, token)
		if s.busyToken == token then
			s.busy = false
		end
	end

	local function playedNear(player, pos, maxDist)
		local hrp = getHRP(player)
		if not hrp then
			return false
		end
		return (hrp.Position - pos).Magnitude <= (maxDist or 16)
	end

	local function newSession()
		return {
			ready = false,
			tool = "Axe",
			carriedType = nil,
			carriedCount = 0,
			busy = false,
			busyToken = 0,
			busyUntil = 0,
			lastChop = 0,
			restedUntil = 0,
			nextCampfireRest = 0,
			character = nil,
			fishing = nil,
			fishToken = 0,
			food = { fish = 0, cookedFish = 0, mushrooms = 0, cookedMushrooms = 0, berries = 0 },
		}
	end

	local function plotBaseCF(plotIndex)
		local loc = Config.Locations.Plots[plotIndex]
		return CFrame.new(loc.x, loc.y + Config.FoundationHeight, loc.z) * CFrame.Angles(0, math.rad(loc.yaw or 0), 0)
	end

	-- Team stock helpers. Resources in players' hands are claimed from stock.
	local function totalCarried(resourceType)
		local total = 0
		for _, s in pairs(sessions) do
			if s.carriedType == resourceType then
				total += s.carriedCount
			end
		end
		return total
	end

	local function available(resourceType)
		if resourceType == "Log" then
			return math.max(0, state.logs - totalCarried("Log"))
		elseif resourceType == "StrippedLog" then
			return math.max(0, state.stripped - totalCarried("StrippedLog"))
		elseif resourceType == "Plank" then
			return math.max(0, state.planks - totalCarried("Plank"))
		end
		return 0
	end

	local function addCarried(s, resourceType, amount)
		if amount <= 0 then
			return 0
		end
		if s.carriedCount > 0 and s.carriedType ~= resourceType then
			return 0
		end
		local cap = Config.GetCarryLimit(state.upgrades)
		local free = cap - s.carriedCount
		local taken = math.min(free, amount)
		if taken <= 0 then
			return 0
		end
		s.carriedType = resourceType
		s.carriedCount += taken
		return taken
	end

	local function removeCarried(s, amount)
		s.carriedCount = math.max(0, s.carriedCount - amount)
		if s.carriedCount == 0 then
			s.carriedType = nil
		end
	end

	local function carriedText(s)
		if s.carriedCount <= 0 or not s.carriedType then
			return "nothing"
		end
		return tostring(s.carriedCount) .. " " .. Config.ResourceLabel(s.carriedType, s.carriedCount)
	end

	-- Snapshots -----------------------------------------------------------
	local function plotSnapshot(plot)
		if plot.state == "free" or not plot.blueprint then
			return { index = plot.index, state = "free", parts = {}, orderType = nil }
		end
		local parts = {}
		for i, part in ipairs(plot.blueprint) do
			parts[i] = {
				id = part.id,
				label = part.label,
				kind = part.kind,
				costType = part.costType,
				cost = part.cost,
				built = plot.built[i] == true,
				delivered = (plot.delivered and plot.delivered[i]) or 0,
			}
		end
		return {
			index = plot.index,
			state = plot.state,
			orderType = plot.orderType,
			parts = parts,
			completed = plot.state == "complete",
		}
	end

	local function buildSnapshot()
		local players = {}
		local now = os.clock()
		for pl, s in pairs(sessions) do
			if pl.Parent then
				players[#players + 1] = {
					userId = pl.UserId,
					name = pl.DisplayName,
					ready = s.ready,
					tool = s.tool,
					carriedType = s.carriedType,
					carriedCount = s.carriedCount,
					carryCap = Config.GetCarryLimit(state.upgrades),
					rested = s.restedUntil > now,
					fishing = s.fishing ~= nil,
					food = {
						fish = s.food.fish,
						cookedFish = s.food.cookedFish,
						mushrooms = s.food.mushrooms,
						cookedMushrooms = s.food.cookedMushrooms,
						berries = s.food.berries,
					},
				}
			end
		end
		return {
			team = {
				logs = state.logs,
				bark = state.bark,
				stripped = state.stripped,
				planks = state.planks,
				money = state.money,
			},
			ordersCompleted = state.ordersCompleted,
			upgrades = state.upgrades,
			plots = { plotSnapshot(state.plots[1]), plotSnapshot(state.plots[2]) },
			players = players,
			secondPlotUnlocked = Config.GetUpgradeLevel(state.upgrades, "SecondPlot") > 0,
		}
	end

	local function broadcastState()
		stateRemote:FireAllClients(buildSnapshot())
	end

	local function sendState(player)
		if player and player.Parent then
			stateRemote:FireClient(player, buildSnapshot())
		end
	end

	-- Trees ---------------------------------------------------------------
	local function registerTree(model, treeIndex, spot)
		local pivotPos = model:GetPivot().Position
		local entry = {
			model = model,
			index = treeIndex,
			pos = Vector3.new(pivotPos.X, Config.GroundY, pivotPos.Z),
			health = Config.Tree.MaxHealth,
			standing = true,
			scale = model:GetAttribute("Scale") or 1,
			variant = model:GetAttribute("Variant") or 1,
			spot = spot,
		}
		return entry
	end

	if treeFolder then
		for _, child in ipairs(treeFolder:GetChildren()) do
			if child:IsA("Model") then
				trees[#trees + 1] = registerTree(child, #trees + 1, #trees + 1)
			end
		end
	end

	local function findTreeForPlayer(hrp)
		local origin = hrp.Position
		local look = hrp.CFrame.LookVector
		local facing = Vector3.new(look.X, 0, look.Z)
		if facing.Magnitude < 0.01 then
			facing = Vector3.new(0, 0, -1)
		else
			facing = facing.Unit
		end
		local best = nil
		local bestScore = math.huge
		for _, tree in ipairs(trees) do
			if tree.standing and tree.model and tree.model.Parent then
				local dx = tree.pos.X - origin.X
				local dz = tree.pos.Z - origin.Z
				local d = math.sqrt(dx * dx + dz * dz)
				if d <= Config.Tree.ChopRange then
					local dirX, dirZ = facing.X, facing.Z
					if d > 0.05 then
						dirX, dirZ = dx / d, dz / d
					end
					local dot = facing.X * dirX + facing.Z * dirZ
					if dot > 0.05 or d < 3.4 then
						local score = d * (1.7 - dot * 0.7)
						if score < bestScore then
							best = tree
							bestScore = score
						end
					end
				end
			end
		end
		return best
	end

	local spawnLogPickup

	local function fellTree(tree, player)
		tree.standing = false
		tree.health = 0
		local model = tree.model
		if not model then
			return
		end
		model:SetAttribute("Standing", false)

		local dir = Vector3.new(0, 0, -1)
		local hrp = getHRP(player)
		if hrp then
			local d = tree.pos - hrp.Position
			d = Vector3.new(d.X, 0, d.Z)
			if d.Magnitude > 0.2 then
				dir = d.Unit
			end
		end
		-- Turn the fall a little so it does not always land in the same line.
		local yaw = math.atan2(dir.X, dir.Z) + math.rad((tree.index % 5 - 2) * 22)
		dir = Vector3.new(math.sin(yaw), 0, math.cos(yaw))
		local perp = Vector3.new(dir.Z, 0, -dir.X)
		local axis = Vector3.new(dir.Z, 0, -dir.X)
		local basePivot = model:GetPivot()
		local maxAngle = math.rad(84)

		fx({ kind = "fall", pos = tree.pos, userId = player.UserId })
		broadcastState()

		task.spawn(function()
			local steps = 24
			for i = 1, steps do
				if not model.Parent then
					break
				end
				local alpha = i / steps
				local eased = alpha * alpha * (3 - 2 * alpha)
				model:PivotTo(basePivot * CFrame.fromAxisAngle(axis, maxAngle * eased))
				task.wait(0.04)
			end
			if model.Parent then
				model:Destroy()
			end
			tree.model = nil
			if pickupsFolder then
				spawnLogPickup(tree.pos + dir * 4.4 + Vector3.new(0, 0.55, 0) + perp * 1.3)
				spawnLogPickup(tree.pos + dir * 5.8 + Vector3.new(0, 0.55, 0) - perp * 0.7)
			end
			fx({ kind = "treeDust", pos = tree.pos + dir * 4.5 })
			broadcastState()

			task.delay(Config.Tree.RespawnSeconds, function()
				if tree.standing then
					return
				end
				if treeFolder then
					local newModel = MapBuilder.CreatePineTree(treeFolder, tree.pos, tree.scale, tree.variant)
					tree.model = newModel
					tree.health = Config.Tree.MaxHealth
					tree.standing = true
					broadcastState()
				end
			end)
		end)
	end

	local function handleChop(player, s)
		local hrp = getHRP(player)
		if not hrp then
			return
		end
		local now = os.clock()
		local rested = s.restedUntil > now
		local cooldown = Config.GetChopCooldown(state.upgrades, rested)
		if now - s.lastChop < cooldown then
			return
		end
		local tree = findTreeForPlayer(hrp)
		if not tree then
			notify(player, "Move closer to a pine tree and face it to chop.", "warn")
			return
		end
		s.lastChop = now
		local damage = Config.GetAxeDamage(state.upgrades)
		tree.health -= damage
		local hitPos = tree.pos + Vector3.new(0, 3.4 * tree.scale, 0)
		fx({ kind = "chop", pos = hitPos, treePos = tree.pos, userId = player.UserId, damage = damage, tool = Config.GetAxeDisplayName(state.upgrades) })
		if tree.health <= 0 then
			fellTree(tree, player)
		end
	end

	-- Log pickups ---------------------------------------------------------
	function spawnLogPickup(pos)
		if not pickupsFolder then
			return nil
		end
		local part = Instance.new("Part")
		part.Name = "LogPickup"
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(2.7, 0.72, 0.72)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Material = Enum.Material.Wood
		part.Color = Color3.fromRGB(132, 88, 54)
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CFrame = CFrame.new(pos + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, (pos.X + pos.Z) * 0.37, math.pi / 2)
		part:SetAttribute("Resource", "Log")
		part.Parent = pickupsFolder

		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Pick Up Raw Log"
		prompt.ObjectText = "Felled Pine"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Parent = part

		prompt.Triggered:Connect(function(player)
			local s = requireReady(player)
			if not s or not part.Parent then
				return
			end
			if s.busy then
				notify(player, "Finish your current task first.", "warn")
				return
			end
			if not playedNear(player, part.Position, 14) then
				return
			end
			local cap = Config.GetCarryLimit(state.upgrades)
			if s.carriedCount > 0 and s.carriedType ~= "Log" then
				notify(player, "Hands full of " .. carriedText(s) .. ". Use them first.", "warn")
				return
			end
			if s.carriedCount >= cap then
				notify(player, "Backpack full (" .. cap .. "/" .. cap .. "). Buy Bigger Backpack at the Workshop Shop.", "warn")
				return
			end
			s.carriedType = "Log"
			s.carriedCount += 1
			state.logs += 1
			local at = part.Position
			fx({ kind = "pickup", pos = at, resource = "Log", userId = player.UserId })
			part:Destroy()
			notify(player, "Picked up a raw log (" .. s.carriedCount .. "/" .. cap .. "). Bring it to the Workbench to strip the bark.", "good")
			broadcastState()
		end)
		return part
	end

	-- Workbench: strip logs and take stripped logs ----------------------------
	local function handleStrip(player)
		local s = requireReady(player)
		if not s or not playedNear(player, workbenchPos, 17) then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		local cap = Config.GetCarryLimit(state.upgrades)
		local n = 0
		if s.carriedType == "Log" and s.carriedCount > 0 then
			n = s.carriedCount
		elseif s.carriedCount == 0 then
			local take = math.min(cap, available("Log"))
			if take > 0 then
				s.carriedType = "Log"
				s.carriedCount = take
				n = take
			end
		end
		if n <= 0 then
			if s.carriedCount > 0 then
				notify(player, "Hands are full of " .. carriedText(s) .. ". Use them at a build plot first.", "warn")
			else
				notify(player, "No raw logs yet. Fell a pine, pick up its logs, and bring them here.", "warn")
			end
			return
		end
		local duration = Config.GetStripDuration(n)
		local token = startBusy(s, duration)
		fxTo(player, { kind = "progress", label = "Stripping " .. n .. " log" .. (n == 1 and "" or "s") .. "...", duration = duration })
		fx({ kind = "strip", pos = workbenchPos, userId = player.UserId, duration = duration })
		broadcastState()
		task.delay(duration, function()
			if sessions[player] ~= s or s.busyToken ~= token then
				return
			end
			if s.carriedType ~= "Log" or s.carriedCount < n then
				finishBusy(s, token)
				return
			end
			removeCarried(s, n)
			state.logs = math.max(0, state.logs - n)
			state.stripped += n
			state.bark += Config.Strip.BarkPerLog * n
			finishBusy(s, token)
			notify(player, "Stripped " .. n .. " log" .. (n == 1 and "" or "s") .. ": +" .. n .. " Stripped Logs, +" .. (Config.Strip.BarkPerLog * n) .. " Bark.", "good")
			fx({ kind = "bark", pos = workbenchPos, count = n })
			broadcastState()
		end)
	end

	local function handleTakeStripped(player)
		local s = requireReady(player)
		if not s or not playedNear(player, workbenchPos, 17) then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		if s.carriedCount > 0 and s.carriedType ~= "StrippedLog" then
			notify(player, "Hands are full of " .. carriedText(s) .. ". Use them first.", "warn")
			return
		end
		local cap = Config.GetCarryLimit(state.upgrades)
		local current = (s.carriedType == "StrippedLog") and s.carriedCount or 0
		local free = cap - current
		local take = math.min(free, available("StrippedLog"))
		if take <= 0 then
			if current >= cap then
				notify(player, "Your arms are full (" .. cap .. "/" .. cap .. ").", "warn")
			else
				notify(player, "No stripped logs in stock. Strip raw logs here first.", "warn")
			end
			return
		end
		s.carriedType = "StrippedLog"
		s.carriedCount = current + take
		notify(player, "Took " .. take .. " Stripped Log" .. (take == 1 and "" or "s") .. " (" .. s.carriedCount .. "/" .. cap .. "). Haul them to a blueprint spot, or saw them into planks.", "good")
		fx({ kind = "pickup", pos = workbenchPos, resource = "StrippedLog", userId = player.UserId })
		broadcastState()
	end

	-- Store carried items back into team stock (frees the player's hands).
	local function handleStoreCarried(player)
		local s = requireReady(player)
		if not s or not playedNear(player, workbenchPos, 17) then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		if s.carriedCount <= 0 or not s.carriedType then
			notify(player, "Your hands are empty.", "info")
			return
		end
		local text = carriedText(s)
		s.carriedType = nil
		s.carriedCount = 0
		notify(player, "Stored " .. text .. " at the Workbench. Your hands are free.", "good")
		fx({ kind = "pickup", pos = workbenchPos, resource = "Stored", userId = player.UserId })
		broadcastState()
	end

	-- Saw station: stripped logs -> planks, and take planks ---------------------
	local function handleSaw(player)
		local s = requireReady(player)
		if not s or not playedNear(player, sawPos, 17) then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		local cap = Config.GetCarryLimit(state.upgrades)
		local n = 0
		if s.carriedType == "StrippedLog" and s.carriedCount > 0 then
			n = s.carriedCount
		elseif s.carriedCount == 0 then
			local take = math.min(cap, available("StrippedLog"))
			if take > 0 then
				s.carriedType = "StrippedLog"
				s.carriedCount = take
				n = take
			end
		end
		if n <= 0 then
			if s.carriedCount > 0 then
				notify(player, "Hands are full of " .. carriedText(s) .. ". Use them at a build plot first.", "warn")
			else
				notify(player, "No stripped logs. Strip raw logs at the Workbench first.", "warn")
			end
			return
		end
		local planksOut = n * Config.Saw.PlanksPerLog
		local duration = Config.GetSawDuration(state.upgrades) * n
		local token = startBusy(s, duration)
		fxTo(player, { kind = "progress", label = "Sawing " .. n .. " log" .. (n == 1 and "" or "s") .. " into " .. planksOut .. " planks...", duration = duration })
		fx({ kind = "saw", pos = sawPos, userId = player.UserId, duration = duration })
		broadcastState()
		task.delay(duration, function()
			if sessions[player] ~= s or s.busyToken ~= token then
				return
			end
			if s.carriedType ~= "StrippedLog" or s.carriedCount < n then
				finishBusy(s, token)
				return
			end
			removeCarried(s, n)
			state.stripped = math.max(0, state.stripped - n)
			state.planks += planksOut
			finishBusy(s, token)
			notify(player, "Sawed " .. n .. " stripped log" .. (n == 1 and "" or "s") .. ": +" .. planksOut .. " Planks. Press R at the saw to carry planks.", "good")
			fx({ kind = "sawdust", pos = sawPos, count = n })
			broadcastState()
		end)
	end

	local function handleTakePlanks(player)
		local s = requireReady(player)
		if not s or not playedNear(player, sawPos, 17) then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		if s.carriedCount > 0 and s.carriedType ~= "Plank" then
			notify(player, "Hands are full of " .. carriedText(s) .. ". Use them first.", "warn")
			return
		end
		local cap = Config.GetCarryLimit(state.upgrades)
		local current = (s.carriedType == "Plank") and s.carriedCount or 0
		local free = cap - current
		local take = math.min(free, available("Plank"))
		if take <= 0 then
			if current >= cap then
				notify(player, "Your arms are full (" .. cap .. "/" .. cap .. ").", "warn")
			else
				notify(player, "No planks in stock. Saw stripped logs here first.", "warn")
			end
			return
		end
		s.carriedType = "Plank"
		s.carriedCount = current + take
		notify(player, "Took " .. take .. " Plank" .. (take == 1 and "" or "s") .. " (" .. s.carriedCount .. "/" .. cap .. ").", "good")
		fx({ kind = "pickup", pos = sawPos, resource = "Plank", userId = player.UserId })
		broadcastState()
	end

	-- Blueprint building ---------------------------------------------------------
	local completePlot
	local tryBuildSpot

	function tryBuildSpot(player, plot, partIndex, s)
		if plot.state ~= "building" or not plot.blueprint then
			return
		end
		local part = plot.blueprint[partIndex]
		if not part or plot.built[partIndex] or plot.reserved[partIndex] then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		local hrp = getHRP(player)
		local ghost = plot.ghostFolder and plot.ghostFolder:FindFirstChild("Ghost_" .. partIndex)
		local targetPos
		if ghost then
			targetPos = ghost.Position
		else
			targetPos = plot.baseCF * Vector3.new(part.ghostPos.x, part.ghostPos.y, part.ghostPos.z)
		end
		if not hrp or (hrp.Position - targetPos).Magnitude > 18 then
			return
		end
		if s.carriedType ~= part.costType or s.carriedCount < 1 then
			notify(player, "Need " .. part.cost .. " " .. Config.ResourceLabel(part.costType, part.cost) .. " for " .. part.label .. ". You carry " .. carriedText(s) .. ".", "warn")
			return
		end

		-- Deliver what the player carries. A spot can take several trips when its cost is above the carry limit.
		local deliveredBefore = (plot.delivered and plot.delivered[partIndex]) or 0
		local remaining = part.cost - deliveredBefore
		local give = math.min(remaining, s.carriedCount)
		removeCarried(s, give)
		if part.costType == "StrippedLog" then
			state.stripped = math.max(0, state.stripped - give)
		elseif part.costType == "Plank" then
			state.planks = math.max(0, state.planks - give)
		end
		plot.delivered[partIndex] = deliveredBefore + give
		local deliveredNow = plot.delivered[partIndex]
		if ghost then
			local labelGui = ghost:FindFirstChild("GhostLabel")
			local textLabel = labelGui and labelGui:FindFirstChildOfClass("TextLabel")
			if textLabel then
				textLabel.Text = string.format("%s\n%d/%d %s", part.label, deliveredNow, part.cost, Config.ResourceLabel(part.costType, part.cost))
			end
			local pr = ghost:FindFirstChildOfClass("ProximityPrompt")
			if pr then
				pr.ObjectText = (part.cost - deliveredNow) .. " more " .. Config.ResourceLabel(part.costType, part.cost)
			end
		end
		if deliveredNow < part.cost then
			notify(player, "Delivered " .. give .. " " .. Config.ResourceLabel(part.costType, give) .. " to " .. part.label .. " (" .. deliveredNow .. "/" .. part.cost .. "). Bring " .. (part.cost - deliveredNow) .. " more.", "good")
			fx({ kind = "deliverPart", pos = targetPos, partKind = part.kind, userId = player.UserId })
			broadcastState()
			return
		end

		plot.reserved[partIndex] = true
		local duration = 0.85
		local token = startBusy(s, duration)
		if ghost then
			local outline = ghost:FindFirstChild("Outline")
			if outline then
				outline.Enabled = false
			end
			ghost.Transparency = 0.9
			local label = ghost:FindFirstChild("GhostLabel")
			if label then
				label.Enabled = false
			end
		end
		fxTo(player, { kind = "progress", label = "Building " .. part.label .. "...", duration = duration })
		fx({ kind = "buildStart", pos = targetPos, partKind = part.kind, userId = player.UserId })
		broadcastState()

		task.delay(duration, function()
			plot.reserved[partIndex] = nil
			if sessions[player] == s and s.busyToken == token then
				finishBusy(s, token)
			end
			if plot.state ~= "building" or plot.built[partIndex] then
				broadcastState()
				return
			end
			plot.built[partIndex] = true
			CabinModel.BuildPart(plot.cabinModel, plot.baseCF, plot.orderType, part)
			if ghost then
				ghost:Destroy()
			end
			local done = 0
			for i = 1, #plot.blueprint do
				if plot.built[i] then
					done += 1
				end
			end
			fx({ kind = "buildDone", pos = targetPos, partKind = part.kind, userId = player.UserId })
			notifyAll(player.DisplayName .. " built: " .. part.label .. " (" .. done .. "/" .. #plot.blueprint .. ").", "good")
			if done >= #plot.blueprint then
				completePlot(plot)
			end
			broadcastState()
		end)
	end

	local function restFor(player, s, seconds, label)
		s.restedUntil = math.max(s.restedUntil, os.clock() + seconds)
		fxTo(player, { kind = "rest", seconds = seconds, label = label })
		notify(player, label .. ": Well Rested! Chopping is faster for " .. seconds .. " seconds.", "good")
		broadcastState()
		local token = s.busyToken
		do
			local _ = token
		end
		task.delay(seconds, function()
			if sessions[player] == s then
				broadcastState()
			end
		end)
	end

	local function handleSleep(player)
		local s = requireReady(player)
		if not s then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		Lighting.ClockTime = Config.DayNight.RestMorning
		restFor(player, s, Config.Resting.CabinSeconds, "Cozy cabin sleep")
		fxTo(player, { kind = "fade", duration = 0.8 })
	end

	function completePlot(plot)
		plot.state = "complete"
		local def = Config.Orders[plot.orderType]
		local bed = CabinModel.FinishCabin(plot.cabinModel, plot.baseCF, plot.orderType)
		if bed then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Sleep Until Morning"
			prompt.ObjectText = def.name .. " Bed"
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.HoldDuration = 0.5
			prompt.MaxActivationDistance = 8
			prompt.RequiresLineOfSight = false
			prompt.Parent = bed
			prompt.Triggered:Connect(function(pl)
				handleSleep(pl)
			end)
		end
		fx({ kind = "complete", pos = plot.baseCF.Position, orderType = plot.orderType, plotIndex = plot.index })
		notifyAll(def.name .. " is finished! It glows and smokes. Deliver it at the Order Board for $" .. def.reward .. ".", "good")
	end

	local function handleHammer(player, s)
		local hrp = getHRP(player)
		if not hrp then
			return
		end
		local bestPlot, bestIndex, bestDist = nil, nil, 11
		for i = 1, 2 do
			local plot = state.plots[i]
			if plot.state == "building" and plot.blueprint and plot.ghostFolder then
				for idx = 1, #plot.blueprint do
					if not plot.built[idx] and not plot.reserved[idx] then
						local ghost = plot.ghostFolder:FindFirstChild("Ghost_" .. idx)
						if ghost then
							local d = (hrp.Position - ghost.Position).Magnitude
							if d < bestDist then
								bestPlot, bestIndex, bestDist = plot, idx, d
							end
						end
					end
				end
			end
		end
		if bestPlot and bestIndex then
			tryBuildSpot(player, bestPlot, bestIndex, s)
		else
			notify(player, "No blueprint spot in reach. Stand at a glowing spot and press E, or click with the Hammer.", "warn")
		end
	end

	-- Orders and delivery ---------------------------------------------------------
	local function freePlotIndex()
		for _, idx in ipairs(Config.Locations.ActivePlotIndices) do
			if idx == 2 and Config.GetUpgradeLevel(state.upgrades, "SecondPlot") <= 0 then
				-- Plot 2 is locked until the Second Plot upgrade is bought.
			elseif state.plots[idx] and state.plots[idx].state == "free" then
				return idx
			end
		end
		return nil
	end

	local function handleAcceptOrder(player, orderType)
		local s = requireReady(player)
		if not s then
			return
		end
		if type(orderType) ~= "string" or not Config.Orders[orderType] then
			return
		end
		if not playedNear(player, boardPos, 26) then
			notify(player, "Go to the Order Board to accept an order.", "warn")
			return
		end
		local def = Config.Orders[orderType]
		local unlock = Config.GetOrderUnlock(state.ordersCompleted, orderType)
		if not unlock.unlocked then
			notify(player, def.name .. " unlocks after " .. unlock.required .. " completed orders. Completed: " .. state.ordersCompleted .. ".", "warn")
			return
		end
		local idx = freePlotIndex()
		if not idx then
			notify(player, "No free plot. Deliver a finished cabin first, or buy Second Plot at the Workshop Shop.", "warn")
			return
		end
		local plot = state.plots[idx]
		if plot.cabinModel then
			plot.cabinModel:Destroy()
			plot.cabinModel = nil
		end
		if plot.ghostFolder then
			plot.ghostFolder:Destroy()
			plot.ghostFolder = nil
		end
		local blueprint = Config.BuildBlueprint(orderType)
		plot.orderType = orderType
		plot.state = "building"
		plot.blueprint = blueprint
		plot.built = {}
		plot.delivered = {}
		plot.reserved = {}
		plot.baseCF = plotBaseCF(idx)
		local parent = plotsFolder and plotsFolder:FindFirstChild("Plot_" .. idx) or world
		plot.cabinModel = CabinModel.CreateModel(parent, plot.baseCF, orderType)
		plot.ghostFolder = CabinModel.CreateGhostsFolder(parent, plot.baseCF, orderType, true)
		for i, part in ipairs(blueprint) do
			local ghost = plot.ghostFolder:FindFirstChild("Ghost_" .. i)
			if ghost then
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = "Build " .. part.label
				prompt.ObjectText = part.cost .. " " .. Config.ResourceLabel(part.costType, part.cost)
				prompt.KeyboardKeyCode = Enum.KeyCode.E
				prompt.HoldDuration = 0
				prompt.MaxActivationDistance = 9
				prompt.RequiresLineOfSight = false
				prompt.Parent = ghost
				prompt.Triggered:Connect(function(pl)
					local ps = requireReady(pl)
					if ps then
						tryBuildSpot(pl, plot, i, ps)
					end
				end)
			end
		end
		fx({ kind = "orderAccepted", pos = plot.baseCF.Position, orderType = orderType, plotIndex = idx })
		notifyAll(player.DisplayName .. " accepted an order: " .. def.name .. " ($" .. def.reward .. ") on Plot " .. idx .. ". Blueprint is up!", "good")
		broadcastState()
	end

	local function handleDeliver(player)
		local s = requireReady(player)
		if not s then
			return
		end
		if not playedNear(player, boardPos, 22) then
			notify(player, "Deliver finished cabins at the Order Board.", "warn")
			return
		end
		for _, idx in ipairs(Config.Locations.ActivePlotIndices) do
			local plot = state.plots[idx]
			if plot.state == "complete" and plot.orderType then
				local def = Config.Orders[plot.orderType]
				local reward = def.reward
				local name = def.name
				state.money += reward
				state.ordersCompleted += 1
				plot.state = "free"
				plot.orderType = nil
				plot.blueprint = nil
				plot.built = {}
				plot.delivered = {}
				plot.reserved = {}
				if plot.ghostFolder then
					plot.ghostFolder:Destroy()
					plot.ghostFolder = nil
				end
				-- The finished cabin stays as a souvenir until this plot is reused.
				fx({ kind = "deliver", pos = boardPos, reward = reward })
				notifyAll(name .. " delivered! The team earned $" .. reward .. ". Total completed orders: " .. state.ordersCompleted .. ".", "good")
				broadcastState()
				return
			end
		end
		notify(player, "No finished cabin is waiting. Finish all blueprint parts first.", "warn")
	end

	-- Upgrades ---------------------------------------------------------------------
	local function attachLantern(player)
		local s = sessions[player]
		if not s or Config.GetUpgradeLevel(state.upgrades, "Lantern") <= 0 then
			return
		end
		local char = player.Character
		if not char then
			return
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp or hrp:FindFirstChild("WBC_LanternLight") then
			return
		end
		local light = Instance.new("PointLight")
		light.Name = "WBC_LanternLight"
		light.Color = Color3.fromRGB(255, 198, 112)
		light.Brightness = 2.2
		light.Range = 26
		light.Shadows = false
		light.Parent = hrp
	end

	local function handleBuyUpgrade(player, upgradeId)
		local s = requireReady(player)
		if not s then
			return
		end
		if type(upgradeId) ~= "string" or not Config.Upgrades[upgradeId] then
			return
		end
		if not playedNear(player, shopPos, 28) then
			notify(player, "Buy upgrades at the Workshop Shop counter.", "warn")
			return
		end
		local ok, reason, cost, nextLevel = Config.CanBuyUpgrade(state.upgrades, state.money, upgradeId)
		if not ok then
			notify(player, reason, "warn")
			return
		end
		state.money -= cost
		state.upgrades[upgradeId] = nextLevel
		local def = Config.Upgrades[upgradeId]
		MapBuilder.ApplyUpgrade(world, upgradeId, nextLevel)
		if upgradeId == "Lantern" then
			for pl in pairs(sessions) do
				attachLantern(pl)
			end
		end
		fx({ kind = "upgrade", upgradeId = upgradeId, level = nextLevel, pos = shopPos })
		notifyAll(player.DisplayName .. " bought " .. def.name .. " (Lv " .. nextLevel .. ") for $" .. cost .. "!", "good")
		broadcastState()
	end

	-- Rest, cooking, guitar, fishing and forage ------------------------------------
	local function handleCampfireRest(player)
		local s = requireReady(player)
		if not s or not playedNear(player, campfirePos, 15) then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		local now = os.clock()
		if now < s.nextCampfireRest then
			notify(player, "Take a short breath first. The fire is still cozy.", "info")
			return
		end
		s.nextCampfireRest = now + Config.Resting.CampfireCooldown
		local clock = Lighting.ClockTime
		local target = clock + 4
		if clock >= 17.5 or clock < 5.5 then
			target = Config.DayNight.RestMorning
		end
		if target >= 24 then
			target = target - 24
		end
		Lighting.ClockTime = target
		restFor(player, s, Config.Resting.CampfireSeconds, "Campfire rest (time sped up)")
	end

	local function handleCook(player)
		local s = requireReady(player)
		if not s or not playedNear(player, campfirePos, 15) then
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		local f = s.food
		if f.fish <= 0 and f.mushrooms <= 0 then
			notify(player, "Nothing to cook. Catch fish at the dock or pick mushrooms in the forest.", "warn")
			return
		end
		local cooked = 0
		if f.fish > 0 then
			f.cookedFish += f.fish
			cooked += f.fish
			f.fish = 0
		end
		if f.mushrooms > 0 then
			f.cookedMushrooms += f.mushrooms
			cooked += f.mushrooms
			f.mushrooms = 0
		end
		notify(player, "Cooked " .. cooked .. " item" .. (cooked == 1 and "" or "s") .. " on the campfire. Your pantry is stocked!", "good")
		fx({ kind = "cook", pos = campfirePos, userId = player.UserId, count = cooked })
		broadcastState()
	end

	local function handleGuitar(player)
		local s = requireReady(player)
		if not s or not playedNear(player, guitarPos, 16) then
			return
		end
		fxTo(player, { kind = "guitarMode", active = true, duration = 8 })
	end

	local function handlePlayNote(player, note)
		local s = requireReady(player)
		if not s or not playedNear(player, guitarPos, 28) then
			return
		end
		if type(note) ~= "number" or note < 1 or note > 4 or note % 1 ~= 0 then
			return
		end
		fx({ kind = "note", note = note, name = player.DisplayName, userId = player.UserId })
	end

	local function cancelFishing(s, player, phase)
		s.fishing = nil
		s.fishToken += 1
		fxTo(player, { kind = "fishing", phase = phase or "cancelled" })
	end

	local function handleFishCast(player)
		local s = requireReady(player)
		if not s or not playedNear(player, fishingPos, 18) then
			notify(player, "Fish from the end of the Moose Lake dock.", "warn")
			return
		end
		if s.busy then
			notify(player, "Finish your current task first.", "warn")
			return
		end
		if s.fishing then
			notify(player, "Your line is already in the water. Wait for the bobber to dip, then press USE / REEL IN.", "info")
			return
		end
		s.tool = "Rod"
		s.fishToken += 1
		local token = s.fishToken
		s.fishing = { stage = "waiting", token = token }
		fxTo(player, { kind = "fishing", phase = "cast" })
		broadcastState()
		local waitTime = Config.Fishing.CastMin + math.random() * (Config.Fishing.CastMax - Config.Fishing.CastMin)
		task.delay(waitTime, function()
			if sessions[player] ~= s or s.fishToken ~= token or not s.fishing then
				return
			end
			s.fishing.stage = "bite"
			s.fishing.biteUntil = os.clock() + Config.Fishing.BiteWindow
			fxTo(player, { kind = "fishing", phase = "bite", window = Config.Fishing.BiteWindow })
		end)
		task.delay(waitTime + Config.Fishing.BiteWindow + 0.15, function()
			if sessions[player] ~= s or s.fishToken ~= token or not s.fishing then
				return
			end
			if s.fishing.stage == "bite" then
				s.fishing = nil
				s.fishToken = token + 1
				fxTo(player, { kind = "fishing", phase = "missed" })
				notify(player, "The fish got away! Cast again.", "warn")
			end
		end)
	end

	local function handleReel(player, s)
		local fishing = s.fishing
		if not fishing then
			return
		end
		if fishing.stage == "bite" and os.clock() <= (fishing.biteUntil or 0) then
			s.fishing = nil
			s.fishToken += 1
			s.food.fish += 1
			fx({ kind = "splash", pos = fishingPos })
			notify(player, "You caught a fish! (" .. s.food.fish .. " raw fish) Cook it at the campfire.", "good")
			fxTo(player, { kind = "fishing", phase = "caught", fish = s.food.fish })
		else
			s.fishing = nil
			s.fishToken += 1
			fxTo(player, { kind = "fishing", phase = "early" })
			notify(player, "Too early! Wait until the bobber dips, then reel in.", "warn")
		end
		broadcastState()
	end

	-- Forage -------------------------------------------------------------------------
	local function handleForage(player, model)
		local s = requireReady(player)
		if not s then
			return
		end
		if model:GetAttribute("Available") == false or not model.Parent then
			return
		end
		local hitbox = model:FindFirstChild("Hitbox")
		if not hitbox then
			return
		end
		if not playedNear(player, hitbox.Position, 14) then
			return
		end
		local kind = model:GetAttribute("ForageType")
		if kind == "Mushroom" then
			s.food.mushrooms += 1
			notify(player, "Picked a mushroom. (" .. s.food.mushrooms .. " raw mushrooms) Cook it at the campfire.", "good")
		elseif kind == "Berries" then
			s.food.berries += 3
			notify(player, "Picked berries: +3. (" .. s.food.berries .. " berries in your pantry)", "good")
		end
		local at = hitbox.Position
		model:SetAttribute("Available", false)
		model.Parent = nil
		fx({ kind = "forage", pos = at, forageType = kind, userId = player.UserId })
		broadcastState()
		local respawn = (kind == "Mushroom") and Config.Forage.MushroomRespawn or Config.Forage.BerryRespawn
		task.delay(respawn, function()
			if model and model.Parent == nil and model:GetAttribute("Available") == false and forageFolder then
				model.Parent = forageFolder
				model:SetAttribute("Available", true)
			end
		end)
	end

	-- Prompt wiring -------------------------------------------------------------------
	local function addPrompt(hitbox, actionText, objectText, keyCode, holdDuration, callback)
		if not hitbox then
			return nil
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = actionText
		prompt.ObjectText = objectText
		prompt.KeyboardKeyCode = keyCode or Enum.KeyCode.E
		prompt.HoldDuration = holdDuration or 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = hitbox
		prompt.Triggered:Connect(callback)
		return prompt
	end

	local interact = world:FindFirstChild("Interact")
	if interact then
		addPrompt(interact:FindFirstChild("OrderBoard"), "Open Order Board", "Cabin Orders", Enum.KeyCode.E, 0, function(player)
			if requireReady(player) and playedNear(player, boardPos, 20) then
				fxTo(player, { kind = "openOrders" })
			end
		end)
		addPrompt(interact:FindFirstChild("OrderBoard"), "Deliver Finished Cabin", "Order Board", Enum.KeyCode.R, 0.2, function(player)
			handleDeliver(player)
		end)
		addPrompt(interact:FindFirstChild("Workbench"), "Strip Carried Logs", "Workbench", Enum.KeyCode.E, 0, function(player)
			handleStrip(player)
		end)
		addPrompt(interact:FindFirstChild("Workbench"), "Take Stripped Logs", "Workbench", Enum.KeyCode.R, 0, function(player)
			handleTakeStripped(player)
		end)
		addPrompt(interact:FindFirstChild("Workbench"), "Store Carried Items", "Workbench", Enum.KeyCode.F, 0, function(player)
			handleStoreCarried(player)
		end)
		addPrompt(interact:FindFirstChild("SawStation"), "Saw Stripped Logs into Planks", "Saw Mill", Enum.KeyCode.E, 0, function(player)
			handleSaw(player)
		end)
		addPrompt(interact:FindFirstChild("SawStation"), "Take Planks", "Saw Mill", Enum.KeyCode.R, 0, function(player)
			handleTakePlanks(player)
		end)
		addPrompt(interact:FindFirstChild("Shop"), "Open Workshop Shop", "Tools & Upgrades", Enum.KeyCode.E, 0, function(player)
			if requireReady(player) and playedNear(player, shopPos, 20) then
				fxTo(player, { kind = "openShop" })
			end
		end)
		addPrompt(interact:FindFirstChild("Campfire"), "Rest by the Fire", "Campfire", Enum.KeyCode.E, 0.25, function(player)
			handleCampfireRest(player)
		end)
		addPrompt(interact:FindFirstChild("Campfire"), "Cook Fish & Mushrooms", "Campfire Grill", Enum.KeyCode.R, 0.3, function(player)
			handleCook(player)
		end)
		addPrompt(interact:FindFirstChild("Guitar"), "Play Guitar", "Campfire Guitar", Enum.KeyCode.E, 0, function(player)
			handleGuitar(player)
		end)
		addPrompt(interact:FindFirstChild("Sauna"), "Warm Up in Sauna", "Sauna", Enum.KeyCode.E, 0.4, function(player)
			local s = requireReady(player)
			if s and playedNear(player, saunaPos, 16) then
				if s.busy then
					notify(player, "Finish your current task first.", "warn")
				else
					fxTo(player, { kind = "steam", pos = saunaPos })
					restFor(player, s, Config.Resting.SaunaSeconds, "Sauna warm-up")
				end
			end
		end)
		addPrompt(interact:FindFirstChild("Fishing"), "Cast Fishing Line", "Moose Lake Dock", Enum.KeyCode.E, 0, function(player)
			handleFishCast(player)
		end)
	end

	if forageFolder then
		for _, model in ipairs(forageFolder:GetChildren()) do
			local hitbox = model:FindFirstChild("Hitbox")
			local prompt = hitbox and hitbox:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Triggered:Connect(function(player)
					handleForage(player, model)
				end)
			end
		end
	end

	-- Player lifecycle ------------------------------------------------------------------
	local function onCharacterAdded(player, character)
		local s = sessions[player]
		if not s then
			return
		end
		s.character = character
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		pcall(function()
			player.CameraMinZoomDistance = 0.5
			player.CameraMaxZoomDistance = 0.5
		end)
		local hrp = character:WaitForChild("HumanoidRootPart", 10)
		if not hrp then
			return
		end
		if not s.ready then
			hrp.Anchored = true
		else
			hrp.Anchored = false
		end
		attachLantern(player)
	end

	Players.PlayerAdded:Connect(function(player)
		local s = newSession()
		sessions[player] = s
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end)
		if player.Character then
			task.spawn(onCharacterAdded, player, player.Character)
		end
		sendState(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
		task.defer(function()
			broadcastState()
		end)
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		if not sessions[player] then
			local s = newSession()
			sessions[player] = s
			player.CameraMode = Enum.CameraMode.LockFirstPerson
			player.CharacterAdded:Connect(function(character)
				onCharacterAdded(player, character)
			end)
			if player.Character then
				task.spawn(onCharacterAdded, player, player.Character)
			end
		end
	end

	playerReadyRemote.OnServerEvent:Connect(function(player)
		local s = sessions[player]
		if not s or s.ready then
			return
		end
		s.ready = true
		local hrp = getHRP(player)
		if hrp then
			hrp.Anchored = false
		end
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		notify(player, "Welcome to Moose Lake Camp! Walk to the Order Board and press E to accept your first cabin order.", "good")
		broadcastState()
	end)

	setToolRemote.OnServerEvent:Connect(function(player, toolId)
		local s = requireReady(player)
		if not s or type(toolId) ~= "string" or not Config.ToolIds[toolId] then
			return
		end
		s.tool = toolId
		if s.fishing and toolId ~= "Rod" then
			cancelFishing(s, player, "cancelled")
			notify(player, "You put the fishing rod away.", "info")
		end
		broadcastState()
	end)

	primaryActionRemote.OnServerEvent:Connect(function(player)
		local s = requireReady(player)
		if not s then
			return
		end
		if s.fishing then
			handleReel(player, s)
			return
		end
		if s.busy then
			return
		end
		if s.tool == "Axe" then
			handleChop(player, s)
		elseif s.tool == "Hammer" then
			handleHammer(player, s)
		elseif s.tool == "Rod" then
			if playedNear(player, fishingPos, 20) then
				handleFishCast(player)
			else
				notify(player, "Carry the Fishing Rod to the dock on Moose Lake to fish.", "warn")
			end
		end
	end)

	acceptOrderRemote.OnServerEvent:Connect(function(player, orderType)
		handleAcceptOrder(player, orderType)
	end)

	deliverRemote.OnServerEvent:Connect(function(player)
		handleDeliver(player)
	end)

	buyUpgradeRemote.OnServerEvent:Connect(function(player, upgradeId)
		handleBuyUpgrade(player, upgradeId)
	end)

	playNoteRemote.OnServerEvent:Connect(function(player, note)
		handlePlayNote(player, note)
	end)

	-- Background loops: day-night cycle and automated machines ---------------------------
	task.spawn(function()
		while true do
			local dt = task.wait(0.25)
			local hoursPerSecond = 24 / (Config.DayNight.CycleMinutes * 60)
			local clock = (Lighting.ClockTime + dt * hoursPerSecond) % 24
			Lighting.ClockTime = clock
			-- Night is blue and dim, but never black: players can always see the camp.
			local day = math.clamp(math.sin((clock - 6) / 12 * math.pi), 0, 1)
			day = day ^ 0.7
			Lighting.Brightness = 2.1 + 1.3 * day
			Lighting.Ambient = Color3.fromRGB(112, 124, 146):Lerp(Color3.fromRGB(104, 112, 122), day)
			Lighting.OutdoorAmbient = Color3.fromRGB(104, 124, 158):Lerp(Color3.fromRGB(150, 164, 178), day)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Machines.LogStripperInterval)
			if Config.GetUpgradeLevel(state.upgrades, "LogStripper") > 0 and available("Log") >= 1 then
				state.logs -= 1
				state.stripped += 1
				state.bark += Config.Strip.BarkPerLog
				fx({ kind = "machine", machine = "LogStripper", pos = Vector3.new(17.5, Config.GroundY + 3.2, 37.5) })
				broadcastState()
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Machines.AutoMillInterval)
			if Config.GetUpgradeLevel(state.upgrades, "AutoMill") > 0 and available("StrippedLog") >= 1 then
				state.stripped -= 1
				state.planks += Config.Saw.PlanksPerLog
				fx({ kind = "machine", machine = "AutoMill", pos = Vector3.new(41.5, Config.GroundY + 3.4, 43.6) })
				broadcastState()
			end
		end
	end)

	broadcastState()
end

return GameService
