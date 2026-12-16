--!nonstrict
-- Shared UI helpers. Draws all menus and panels with frames and text only.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = {}

UI.Colors = {
	Panel = Color3.fromRGB(34, 24, 17),
	PanelLight = Color3.fromRGB(58, 41, 28),
	Wood = Color3.fromRGB(128, 82, 45),
	WoodLight = Color3.fromRGB(166, 112, 62),
	Cream = Color3.fromRGB(255, 241, 214),
	Muted = Color3.fromRGB(214, 190, 158),
	Amber = Color3.fromRGB(247, 166, 56),
	AmberDark = Color3.fromRGB(190, 112, 28),
	Leaf = Color3.fromRGB(92, 168, 92),
	LeafDark = Color3.fromRGB(50, 112, 68),
	Sky = Color3.fromRGB(92, 196, 255),
	Blue = Color3.fromRGB(70, 156, 255),
	Red = Color3.fromRGB(224, 92, 78),
	Green = Color3.fromRGB(102, 204, 122),
	Dark = Color3.fromRGB(16, 11, 8),
}

UI.Fonts = {
	Title = Enum.Font.FredokaOne,
	Heading = Enum.Font.GothamBold,
	Body = Enum.Font.Gotham,
}

-- Roblox instances cannot take new members, so helper methods live here,
-- keyed weakly by the instance they belong to.
UI._methods = setmetatable({}, { __mode = "k" })

function UI.Create(className, props, children)
	local instance = Instance.new(className)
	if props then
		for key, value in pairs(props) do
			if key ~= "Parent" then
				instance[key] = value
			end
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = instance
		end
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

function UI.Corner(parent, radius)
	return UI.Create("UICorner", {
		CornerRadius = UDim.new(0, radius or 12),
		Parent = parent,
	})
end

function UI.Stroke(parent, color, thickness, transparency)
	return UI.Create("UIStroke", {
		Color = color or UI.Colors.Wood,
		Thickness = thickness or 2,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function UI.Padding(parent, all, horizontal, vertical)
	local pad = UI.Create("UIPadding", { Parent = parent })
	if horizontal or vertical then
		pad.PaddingLeft = UDim.new(0, horizontal or 0)
		pad.PaddingRight = UDim.new(0, horizontal or 0)
		pad.PaddingTop = UDim.new(0, vertical or 0)
		pad.PaddingBottom = UDim.new(0, vertical or 0)
	else
		pad.PaddingLeft = UDim.new(0, all or 0)
		pad.PaddingRight = UDim.new(0, all or 0)
		pad.PaddingTop = UDim.new(0, all or 0)
		pad.PaddingBottom = UDim.new(0, all or 0)
	end
	return pad
end

function UI.Panel(parent, props)
	local frame = UI.Create("Frame", {
		BackgroundColor3 = UI.Colors.Panel,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Parent = parent,
	})
	local radius = 14
	for key, value in pairs(props or {}) do
		if key == "Radius" then
			radius = value
		elseif key ~= "Parent" then
			frame[key] = value
		end
	end
	UI.Corner(frame, radius)
	UI.Stroke(frame, UI.Colors.Wood, 2, 0.05)
	return frame
end

function UI.Label(parent, props)
	local label = UI.Create("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = UI.Fonts.Body,
		TextColor3 = UI.Colors.Cream,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		RichText = false,
		Parent = parent,
	})
	for key, value in pairs(props or {}) do
		if key ~= "Parent" then
			label[key] = value
		end
	end
	return label
end

function UI.Button(parent, props)
	local button = UI.Create("TextButton", {
		BackgroundColor3 = UI.Colors.Wood,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Font = UI.Fonts.Heading,
		TextColor3 = UI.Colors.Cream,
		TextSize = 18,
		Text = "",
		Parent = parent,
	})
	local radius = 10
	for key, value in pairs(props or {}) do
		if key == "Radius" then
			radius = value
		elseif key ~= "Parent" then
			button[key] = value
		end
	end
	UI.Corner(button, radius)
	UI.Stroke(button, UI.Colors.AmberDark, 2, 0.1)
	local baseColor = button.BackgroundColor3

	local function tweenTo(color, transparency)
		TweenService:Create(button, TweenInfo.new(0.12), {
			BackgroundColor3 = color,
			BackgroundTransparency = transparency,
		}):Play()
	end

	button.MouseEnter:Connect(function()
		if button.Active then
			tweenTo(baseColor:Lerp(UI.Colors.Amber, 0.25), 0)
		end
	end)
	button.MouseLeave:Connect(function()
		tweenTo(baseColor, button:GetAttribute("BaseTransparency") or 0)
	end)
	button.MouseButton1Down:Connect(function()
		if button.Active then
			tweenTo(baseColor:Lerp(UI.Colors.Dark, 0.25), 0.05)
		end
	end)
	button.MouseButton1Up:Connect(function()
		if button.Active then
			tweenTo(baseColor:Lerp(UI.Colors.Amber, 0.25), 0)
		end
	end)

	UI._methods[button] = {
		SetBaseColor = function(color)
			baseColor = color
			button.BackgroundColor3 = color
		end,
		SetEnabled = function(enabled)
			button.AutoButtonColor = false
			button.Active = enabled
			button.BackgroundTransparency = enabled and button:GetAttribute("BaseTransparency") or 0.55
			button.TextTransparency = enabled and 0 or 0.45
		end,
	}

	button.Active = true
	return button
end

function UI.ProgressBar(parent, props)
	local frame = UI.Create("Frame", {
		BackgroundColor3 = UI.Colors.Dark,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = parent,
	})
	local fillColor = (props and props.FillColor) or UI.Colors.Amber
	local radius = 7
	for key, value in pairs(props or {}) do
		if key == "FillColor" then
			fillColor = value
		elseif key == "Radius" then
			radius = value
		elseif key ~= "Parent" then
			frame[key] = value
		end
	end
	UI.Corner(frame, radius)
	local fill = UI.Create("Frame", {
		BackgroundColor3 = fillColor,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		Parent = frame,
	})
	UI.Corner(fill, radius)

	UI._methods[frame] = {
		SetFraction = function(fraction)
			local f = math.clamp(fraction or 0, 0, 1)
			fill.Size = UDim2.fromScale(f, 1)
		end,
	}
	return frame, fill
end

-- A draggable slider built from frames. Returns the holder frame.
-- opts: Parent, Size, Position, Title, Min, Max, Value, Step, Format, OnChange, Accent
function UI.Slider(opts)
	local holder = UI.Create("Frame", {
		BackgroundTransparency = 1,
		Size = opts.Size or UDim2.new(1, 0, 0, 54),
		Position = opts.Position,
		Parent = opts.Parent,
	})
	local title = UI.Label(holder, {
		Name = "Title",
		BackgroundTransparency = 1,
		Size = UDim2.new(0.7, 0, 0, 22),
		Position = UDim2.new(0, 0, 0, 0),
		Text = opts.Title or "",
		TextSize = 16,
		Font = UI.Fonts.Heading,
		TextColor3 = UI.Colors.Cream,
	})
	local valueLabel = UI.Label(holder, {
		Name = "Value",
		BackgroundTransparency = 1,
		Size = UDim2.new(0.3, 0, 0, 22),
		Position = UDim2.new(0.7, 0, 0, 0),
		Text = "",
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = UI.Colors.Amber,
	})
	local track = UI.Create("Frame", {
		Name = "Track",
		Active = true,
		BackgroundColor3 = UI.Colors.Dark,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -10, 0, 10),
		Position = UDim2.new(0, 5, 0, 38),
		Parent = holder,
	})
	UI.Corner(track, 5)
	local fill = UI.Create("Frame", {
		Name = "Fill",
		BackgroundColor3 = opts.Accent or UI.Colors.Amber,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		Parent = track,
	})
	UI.Corner(fill, 5)
	local knob = UI.Create("Frame", {
		Name = "Knob",
		BackgroundColor3 = UI.Colors.Cream,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(20, 20),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		ZIndex = 3,
		Parent = track,
	})
	UI.Corner(knob, 10)
	UI.Stroke(knob, UI.Colors.AmberDark, 2)

	local minValue = opts.Min or 0
	local maxValue = opts.Max or 1
	local step = opts.Step or 0
	local current = math.clamp(opts.Value or minValue, minValue, maxValue)
	local dragging = false
	local changeConn = nil

	local function formatValue(v)
		if opts.Format then
			return opts.Format(v)
		end
		return tostring(v)
	end

	local function apply(v, fire)
		current = math.clamp(v, minValue, maxValue)
		if step > 0 then
			current = minValue + math.floor((current - minValue) / step + 0.5) * step
			current = math.clamp(current, minValue, maxValue)
		end
		local fraction = 0
		if maxValue > minValue then
			fraction = (current - minValue) / (maxValue - minValue)
		end
		fill.Size = UDim2.fromScale(fraction, 1)
		knob.Position = UDim2.new(fraction, 0, 0.5, 0)
		valueLabel.Text = formatValue(current)
		if fire and opts.OnChange then
			opts.OnChange(current)
		end
	end

	local function updateFromX(x)
		local absPos = track.AbsolutePosition
		local absSize = track.AbsoluteSize
		if absSize.X <= 0 then
			return
		end
		local fraction = math.clamp((x - absPos.X) / absSize.X, 0, 1)
		apply(minValue + fraction * (maxValue - minValue), true)
	end

	local function stopDrag()
		dragging = false
		if changeConn then
			changeConn:Disconnect()
			changeConn = nil
		end
	end

	UserInputService.InputEnded:Connect(function(ended)
		if dragging and (ended.UserInputType == Enum.UserInputType.MouseButton1 or ended.UserInputType == Enum.UserInputType.Touch) then
			stopDrag()
		end
	end)

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			updateFromX(input.Position.X)
			if changeConn then
				changeConn:Disconnect()
			end
			changeConn = UserInputService.InputChanged:Connect(function(changed)
				if dragging and (changed.UserInputType == Enum.UserInputType.MouseMovement or changed.UserInputType == Enum.UserInputType.Touch) then
					updateFromX(changed.Position.X)
				end
			end)
		end
	end)

	UI._methods[holder] = {
		Set = function(value, fire)
			apply(value, fire)
		end,
		Get = function()
			return current
		end,
	}

	apply(current, false)
	return holder
end

local function callMethod(instance, name, ...)
	local methods = UI._methods[instance]
	if methods and methods[name] then
		return methods[name](...)
	end
	return nil
end

function UI.SetBaseColor(button, color)
	callMethod(button, "SetBaseColor", color)
end

function UI.SetEnabled(button, enabled)
	callMethod(button, "SetEnabled", enabled)
end

function UI.SetFraction(bar, fraction)
	callMethod(bar, "SetFraction", fraction)
end

function UI.SetSlider(holder, value, fire)
	callMethod(holder, "Set", value, fire)
end

return UI
