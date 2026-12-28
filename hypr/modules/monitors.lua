-- Pick each connected output's highest-resolution mode, using its fastest
-- refresh rate when multiple modes share that resolution. Put the physically
-- largest display at the origin and keep workspace 1 there.

-- Keep the existing 10-bit output preference for this configured display.
-- All display modes and layout positions are discovered dynamically below.
local output_overrides = {
	["DP-2"] = { bitdepth = 10 },
}

local function mode_for(monitor)
	local best
	for _, mode in ipairs(monitor.available_modes or {}) do
		local width = tonumber(mode.width) or 0
		local height = tonumber(mode.height) or 0
		local refresh = tonumber(mode.refresh_rate) or 0
		local area = width * height
		if width > 0 and height > 0 and (
			best == nil
			or area > best.area
			or (area == best.area and width > best.width)
			or (area == best.area and width == best.width and refresh > best.refresh)
		) then
			best = { width = width, height = height, refresh = refresh, area = area }
		end
	end

	if best == nil then
		return "highres"
	end
	return string.format("%dx%d@%.2f", best.width, best.height, best.refresh)
end

local function physical_area(monitor)
	local width = tonumber(monitor.physical_width) or 0
	local height = tonumber(monitor.physical_height) or 0
	return width > 0 and height > 0 and width * height or 0
end

local function pixel_area(monitor)
	local width = tonumber(monitor.width) or 0
	local height = tonumber(monitor.height) or 0
	return width * height
end

-- New outputs and outputs connected after startup still get an automatic mode.
hl.monitor({ output = "", mode = "highres", position = "auto", scale = 1.0 })

local last_signature = nil
local function apply_connected_layout()
	local monitors = {}
	for _, monitor in ipairs(hl.get_monitors({ all = true })) do
		if monitor.enabled and not monitor.is_mirror then
			table.insert(monitors, monitor)
		end
	end

	table.sort(monitors, function(a, b)
		local physical_a = physical_area(a)
		local physical_b = physical_area(b)
		if (physical_a > 0) ~= (physical_b > 0) then
			return physical_a > 0
		end
		if physical_a ~= physical_b then
			return physical_a > physical_b
		end
		local pixels_a = pixel_area(a)
		local pixels_b = pixel_area(b)
		if pixels_a ~= pixels_b then
			return pixels_a > pixels_b
		end
		return a.name < b.name
	end)

	local signature_parts = {}
	for _, monitor in ipairs(monitors) do
		table.insert(
			signature_parts,
			monitor.name .. ":" .. mode_for(monitor) .. ":" .. physical_area(monitor)
		)
	end
	local signature = table.concat(signature_parts, "|")
	if signature == last_signature then
		return
	end
	last_signature = signature

	for index, monitor in ipairs(monitors) do
		local settings = {
			output = monitor.name,
			mode = mode_for(monitor),
			position = index == 1 and "0x0" or "auto",
			scale = 1.0,
			cm = "srgb",
		}
		for key, value in pairs(output_overrides[monitor.name] or {}) do
			settings[key] = value
		end
		hl.monitor(settings)
	end

	if monitors[1] then
		hl.workspace_rule({
			workspace = "1",
			monitor = monitors[1].name,
			default = true,
			persistent = true,
		})
	end
end

-- Hyprland may load Lua before outputs are enumerated. Re-query when a display
-- is connected or removed, then debounce the event so the final output list is
-- used for the primary-display choice.
local function schedule_layout()
	hl.timer(apply_connected_layout, { timeout = 150, type = "oneshot" })
end

hl.on("monitor.added", schedule_layout)
hl.on("monitor.removed", schedule_layout)
hl.on("hyprland.start", schedule_layout)
apply_connected_layout()
