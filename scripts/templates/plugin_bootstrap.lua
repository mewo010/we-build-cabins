-- Studio plugin mode: adds a toolbar button in the Plugins tab.
if not plugin then
	warn("[We Build Cabins] This file must run as a Studio plugin. For the command bar, paste install/StudioInstall.lua instead.")
	return
end

local HttpService = game:GetService("HttpService")

local function fetchRemoteSources()
	pcall(function()
		HttpService.HttpEnabled = true
	end)
	local cache = tostring(math.floor((os.time and os.time() or 0) / 30))
	local paths = nil
	local manifestOk = false
	local okManifest, body = pcall(function()
		return HttpService:GetAsync(RAW_BASE .. "install/manifest.json?t=" .. cache)
	end)
	if okManifest and type(body) == "string" then
		local okDecode, decoded = pcall(function()
			return HttpService:JSONDecode(body)
		end)
		if okDecode and type(decoded) == "table" and type(decoded.files) == "table" then
			paths = decoded.files
			manifestOk = true
		end
	end

	local known = {}
	for _, info in ipairs(EMBEDDED_FILES) do
		known[info.path] = true
	end

	local sources = {}
	local remoteCount = 0
	if manifestOk and paths then
		for _, path in ipairs(paths) do
			if type(path) == "string" and known[path] then
				local ok, src = pcall(function()
					return HttpService:GetAsync(RAW_BASE .. path .. "?t=" .. cache)
				end)
				if ok and type(src) == "string" and #src > 20 then
					sources[path] = src
					remoteCount += 1
				end
			end
		end
	else
		-- Fallback file list: the hardcoded copy embedded in this plugin.
		for _, info in ipairs(EMBEDDED_FILES) do
			local ok, src = pcall(function()
				return HttpService:GetAsync(RAW_BASE .. info.path .. "?t=" .. cache)
			end)
			if ok and type(src) == "string" and #src > 20 then
				sources[info.path] = src
				remoteCount += 1
			end
		end
	end
	return sources, remoteCount, manifestOk
end

local toolbar = plugin:CreateToolbar("We Build Cabins")
local button = toolbar:CreateButton(
	"Install / Update We Build Cabins",
	"Install or update all We Build Cabins scripts, Remotes and StarterGui in this place. Then press Play.",
	""
)
button.ClickableWhenViewportHidden = true

local running = false
button.Click:Connect(function()
	if running then
		return
	end
	running = true
	local ok, err = pcall(function()
		local sources, remoteCount, manifestOk = fetchRemoteSources()
		local label = "built-in fallback"
		if remoteCount > 0 then
			label = string.format("GitHub raw: %d files fetched%s; other files from built-in fallback", remoteCount, manifestOk and " via manifest" or " via built-in file list")
		end
		local summary = installAll(sources, label)
		print(summary)
		buildMapInPlace()
		print("[We Build Cabins] Done. Press Play (F5) to start building. Click the same button again any time to update.")
	end)
	if not ok then
		warn("[We Build Cabins] Install failed: " .. tostring(err))
	end
	running = false
end)
