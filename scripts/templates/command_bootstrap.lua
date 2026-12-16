-- Command bar mode: install immediately from the built-in copy.
do
	local ok, message = pcall(function()
		return installAll(EMBEDDED_SOURCES, "built-in copy")
	end)
	if ok then
		print(message)
		print("[We Build Cabins] Done. Press Play in Studio to start. Re-run this file any time to update or repair.")
	else
		warn("[We Build Cabins] Install failed: " .. tostring(message))
	end
end
