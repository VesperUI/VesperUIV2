-- Read-only elements. Values can be updated by the host experience.
local RunService = game:GetService("RunService")
local dim = UDim2.new

local function settings(spec, key)
	local o = if type(spec) == "table" then table.clone(spec) else { [key] = spec }
	o.Name = o.Name or o.Title
	o.IgnoreConfig = true
	return o
end

local function tint(w, object, prop, color, fallback)
	if typeof(color) == "Color3" then
		object[prop] = color
	else
		w:Paint(object, prop, if w.Theme[color] then color else fallback)
	end
end

local function asset(id)
	if tonumber(id) then
		return "rbxassetid://" .. tostring(id)
	end
	return tostring(id or "")
end

return function(V)
	local Container = V.Container
	local function block(e, height)
		local holder = V.frame(e:Body(), "Content", dim(1, 0, 0, height + 9))
		return holder
	end

	local function textElement(self, spec, paragraph)
		local o = settings(spec, "Text")
		local value = o.Text or o.Content or (if paragraph then "" else o.Name) or ""
		local hasTitle = paragraph and o.Name ~= nil
		if not o.Name then
			o.Name = tostring(value)
		end
		local e = self:_element(if paragraph then "Paragraph" else "Label", o, value)
		e.Header.Visible = hasTitle
		local w = e.Window
		local body = e:Body()
		local panel = V.frame(body, "TextBlock")
		panel.AutomaticSize = Enum.AutomaticSize.Y
		local style = if o.Style == 2 then "Success" elseif o.Style == 3 then "Error" else o.Style
		local quiet = style == nil or style == 1 or style == "Default"
		if not quiet then
			panel.BackgroundTransparency = 0.89
			tint(w, panel, "BackgroundColor3", style, "Accent")
			V.round(panel, 7)
		end
		local inset = if quiet then 0 else 10
		local pad = V.pad(panel, inset, 9)
		if hasTitle and quiet then
			pad.PaddingTop = UDim.new(0, 0)
		end
		local start = 0
		if not hasTitle and o.Icon then
			local icon = w:Icon(panel, o.Icon, 15)
			icon.Position = UDim2.fromOffset(0, 2)
			start = 22
		end
		local label = V.label(panel, "", o.TextSize or (if paragraph then 13 else 14), o.Bold == true)
		label.Position = UDim2.fromOffset(start, 0)
		label.Size, label.AutomaticSize = dim(1, -start, 0, 0), Enum.AutomaticSize.Y
		label.TextTruncate, label.TextWrapped = Enum.TextTruncate.None, true
		label.RichText = o.RichText == true
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.LineHeight = 1.14
		tint(
			w,
			label,
			"TextColor3",
			o.Color or (if quiet then nil else style),
			if paragraph then "Muted" else "Text"
		)
		e.TextLabel = label
		e.Normalize = function(text)
			return tostring(text or "")
		end
		e.Render = function(text)
			label.Text = text
		end
		function e:SetText(text)
			return self:Set(text)
		end
		return e:Ready()
	end
	function Container:Label(spec)
		return textElement(self, spec, false)
	end
	function Container:Paragraph(spec, content)
		if content ~= nil then
			spec = { Title = spec, Text = content }
		end
		return textElement(self, spec, true)
	end
	function Container:Badge(spec)
		local o = settings(spec, "Text")
		local title, value = o.Name, o.Text or o.Value or o.Name or ""
		o.Name = title or tostring(value)
		local e = self:_element("Badge", o, value)
		local badge = V.label(e.Header, "", 12, true)
		badge.TextXAlignment = Enum.TextXAlignment.Center
		badge.BackgroundTransparency = 0.86
		tint(e.Window, badge, "BackgroundColor3", o.Color or o.Style, "Accent")
		tint(e.Window, badge, "TextColor3", o.Color or o.Style, "Accent")
		V.round(badge, 11)
		local pair = title ~= nil and (o.Text ~= nil or o.Value ~= nil)
		if pair then
			badge.AnchorPoint, badge.Position = Vector2.new(1, 0.5), dim(1, 0, 0.5, 0)
		else
			e.Label.Visible = false
			badge.AnchorPoint, badge.Position = Vector2.new(0, 0.5), dim(0, if o.Icon then 22 else 0, 0.5, 0)
		end
		e.Normalize = function(text)
			return tostring(text or "")
		end
		e.Render = function(text)
			badge.Text = text
			local width = math.clamp(20 + (utf8.len(text) or 0) * 7, 44, if pair then 112 else 180)
			badge.Size = UDim2.fromOffset(width, 22)
			if pair then
				e:Reserve(width + 8)
			end
		end
		function e:SetText(text)
			return self:Set(text)
		end
		return e:Ready()
	end
	function Container:Divider(spec)
		local o = settings(spec, "Name")
		local named = o.Name ~= nil
		local e = self:_element("Divider", o, "")
		e.Header.Visible = named
		local line = V.frame(e:Body(), "Divider", dim(1, 0, 0, 1))
		line.BackgroundTransparency = 0.25
		tint(e.Window, line, "BackgroundColor3", o.Color, "Border")
		e.Render = function() end
		return e:Ready()
	end
	function Container:Image(spec)
		local o = settings(spec, "Image")
		local named = o.Name ~= nil
		local e = self:_element("Image", o, o.Image or o.Asset or o.ImageId or "")
		e.Header.Visible = named
		local height = math.max(1, o.Height or 112)
		local picture = V.new("ImageLabel", {
			Name = "Image",
			Size = dim(1, 0, 0, height),
			BackgroundTransparency = 1,
			ScaleType = o.ScaleType or Enum.ScaleType.Crop,
			ImageTransparency = o.Transparency or 0,
			ImageColor3 = o.Tint or Color3.new(1, 1, 1),
		}, block(e, height))
		V.round(picture, o.Radius or 8)
		e.Image = picture
		e.Normalize = asset
		e.Render = function(value)
			picture.Image = value
		end
		function e:SetImage(id)
			return self:Set(id)
		end
		return e:Ready()
	end
	function Container:ProgressBar(spec, value)
		local o = settings(spec, "Name")
		local low, high = o.Min or 0, o.Max or 100
		assert(high > low, "ProgressBar requires Max > Min")
		local e = self:_element("ProgressBar", o, o.Value or value or low)
		local w = e.Window
		local output = V.label(e.Header, "", 13, true)
		output.Size, output.Position = dim(0, 72, 1, 0), dim(1, -72, 0, 0)
		output.TextXAlignment = Enum.TextXAlignment.Right
		w:Paint(output, "TextColor3", "Accent")
		e:Reserve(78)
		local track = V.frame(block(e, 7), "Track", dim(1, 0, 0, 6))
		w:Paint(track, "BackgroundColor3", "Muted")
		track.BackgroundTransparency = 0.8
		V.round(track, 3)
		local fill = V.frame(track, "Fill", dim(0, 0, 1, 0))
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = Color3.new(1, 1, 1)
		if o.Color then
			tint(w, fill, "BackgroundColor3", o.Color, "Accent")
		else
			w:Gradient(fill)
		end
		V.round(fill, 3)
		e.Normalize = function(nextValue)
			local n = tonumber(nextValue) or low
			return if n == n then math.clamp(n, low, high) else low
		end
		e.Render = function(n)
			local fraction = (n - low) / (high - low)
			output.Text = if o.Suffix then tostring(n) .. o.Suffix else tostring(math.round(100 * fraction)) .. "%"
			w:Tween(fill, { Size = dim(fraction, 0, 1, 0) }, 0.17)
		end
		function e:SetProgress(n)
			return self:Set(n)
		end
		return e:Ready()
	end

	function Container:Viewport(spec)
		local o = settings(spec, "Model")
		local named = o.Name ~= nil
		local e = self:_element("Viewport", o, o.Model or o.Object or false)
		e.Header.Visible = named
		local height = math.max(1, o.Height or 175)
		local view = V.new("ViewportFrame", {
			Name = "Preview",
			Size = dim(1, 0, 0, height),
			BackgroundTransparency = o.Transparency or 0.35,
			Ambient = o.Ambient or Color3.fromRGB(175, 175, 190),
			LightColor = o.LightColor or Color3.new(1, 1, 1),
			LightDirection = o.LightDirection or Vector3.new(-1, -1, -1),
		}, block(e, height))
		V.round(view, o.Radius or 8)
		tint(e.Window, view, "BackgroundColor3", o.Background, "Surface")
		local world = V.new("WorldModel", {}, view)
		local camera = V.new("Camera", { FieldOfView = math.clamp(o.FieldOfView or 35, 5, 100) }, view)
		view.CurrentCamera = camera
		e.ViewportFrame, e.Camera = view, camera
		local target, radius, angle = Vector3.zero, 1, math.rad(o.Rotation or 25)
		local function fit()
			local size = view.AbsoluteSize
			local ratio = math.min(1, math.max(1, size.X) / math.max(1, size.Y))
			local half = math.atan(math.tan(math.rad(camera.FieldOfView * 0.5)) * ratio)
			local distance = radius / math.sin(half) * 1.06
			local direction = Vector3.new(math.sin(angle), 0.23, math.cos(angle)).Unit
			camera.CFrame = CFrame.lookAt(target + direction * distance, target)
		end
		e.Render = function(source)
			world:ClearAllChildren()
			if not source then
				return
			end
			assert(
				typeof(source) == "Instance" and (source:IsA("Model") or source:IsA("BasePart")),
				"Viewport expects a Model or BasePart"
			)
			local copy = assert(source:Clone(), "Viewport source must be Archivable")
			for _, item in copy:GetDescendants() do
				if item:IsA("LuaSourceContainer") then
					item:Destroy()
				end
			end
			copy.Parent = world
			local cf, size
			if copy:IsA("Model") then
				cf, size = copy:GetBoundingBox()
			else
				cf, size = copy.CFrame, copy.Size
			end
			target, radius = cf.Position, math.max(0.1, size.Magnitude * 0.5)
			fit()
		end
		function e:SetModel(model)
			return self:Set(model or false)
		end
		function e:SetRotation(degrees)
			angle = math.rad(degrees)
			fit()
		end
		e:Connect(view:GetPropertyChangedSignal("AbsoluteSize"), fit)
		if o.AutoRotate then
			e:Connect(RunService.RenderStepped, function(dt)
				if e.Window.Destroyed or not e.Window.Root.Visible or e.Window.Minimized or not e.Root.Visible then
					return
				end
				if e.Window.Options.Motion.ReducedMotion then
					return
				end
				angle += dt * math.rad(o.Speed or 18)
				fit()
			end)
		end
		return e:Ready()
	end
	Container.Progress = Container.ProgressBar
	Container.ViewportFrame = Container.Viewport
	for _, name in
		{ "Label", "Paragraph", "Badge", "Divider", "Image", "ProgressBar", "Progress", "Viewport", "ViewportFrame" }
	do
		Container["Create" .. name] = Container[name]
	end
end
