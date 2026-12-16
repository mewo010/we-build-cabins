-- Command bar mode: install immediately from the built-in copy, then build the map in the place.
do
	local ok, message = pcall(function()
		return installAll(EMBEDDED_SOURCES, "built-in copy")
	end)
	if ok then
		print(message)
		buildMapInPlace()
		print("[We Build Cabins] Done. Press Play (F5) in Studio, then click PLAY on the menu. Re-run this file any time to update or repair.")
	else
		warn("[We Build Cabins] Install failed: " .. tostring(message))
	end
end
