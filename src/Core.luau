local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local D, O = UDim2.new, UDim2.fromOffset
local white = Color3.new(1, 1, 1)
local defaults = {
	Name = "Vesper",
	Version = "2.0",
	Theme = "Eclipse",
	Size = Vector2.new(790, 490),
	Appearance = {
		Transparency = 0.05,
		Blur = 0,
		CornerRadius = 16,
		Scale = 1,
		GradientRotation = 0,
		Font = "BuilderSans",
		IconSize = 16,
		ToggleStyle = "Pill",
		Spacing = 12,
	},
	Sidebar = { Width = 182, Collapsible = true, Search = true, UserProfile = true, Reorder = true, RememberTab = true },
	Motion = {
		Enabled = true,
		Speed = 1,
		Duration = 0.22,
		Style = "Smooth",
		HoverEffects = true,
		SmoothScrolling = true,
		ReducedMotion = false,
	},
	Features = { Favorites = true, Spotlight = true, Notifications = true, ThemeEditor = true, KeybindViewer = true },
	Config = {
		Enabled = true,
		Storage = "Memory",
		Profile = "Default",
		AutoSave = false,
		AutoLoad = false,
		SaveAppearance = true,
		AutoSaveDelay = 2,
	},
	Loading = { Enabled = false, Title = "Vesper", Subtitle = "Preparing your workspace" },
	Minimize = {
		Enabled = true,
		Keybind = Enum.KeyCode.RightShift,
		RememberPosition = true,
		Logo = { Size = 48, Shape = "Circle", Draggable = true, SnapToEdge = true, Glow = true, IdleTransparency = 0.4 },
	},
	Notifications = { Enabled = true, Position = "BottomRight", MaxVisible = 4, Duration = 4, Group = true, DoNotDisturb = false },
}
local function merge(a, b)
	local out = {}
	for k, v in pairs(a) do
		out[k] = if type(v) == "table" then merge(v, {}) else v
	end
	for k, v in pairs(b or {}) do
		out[k] = if type(v) == "table" then merge(if type(out[k]) == "table" then out[k] else {}, v) else v
	end
	return out
end
local function safeCall(fn, ...)
	if type(fn) ~= "function" then
		return
	end
	local ok, result = pcall(fn, ...)
	if not ok then
		warn("[Vesper] " .. tostring(result))
		return nil
	end
	return result
end
local function codeFor(key)
	if typeof(key) == "EnumItem" then
		return key
	end
	local ok, result = pcall(function()
		return Enum.KeyCode[tostring(key)]
	end)
	return if ok then result else nil
end
return function(V)
	local W = V.Window
	V.merge = merge
	V.safe = safeCall
	V.keycode = codeFor
	function V.defaults(options)
		local opts = merge(defaults, options)
		if not opts.Features.Notifications then
			opts.Notifications.Enabled = false
		end
		if opts.Appearance.Blur == true then
			opts.Appearance.Blur = 10
		elseif not opts.Appearance.Blur then
			opts.Appearance.Blur = 0
		end
		return opts
	end
	function V.new(class, props, parent)
		local obj = Instance.new(class)
		if obj:IsA("GuiObject") then
			obj.BorderSizePixel = 0
		end
		for k, v in pairs(props or {}) do
			obj[k] = v
		end
		obj.Parent = parent
		return obj
	end
	function V.frame(parent, name, size)
		return V.new("Frame", { Name = name, BackgroundTransparency = 1, Size = size or D(1, 0, 0, 0) }, parent)
	end
	function V.round(obj, r)
		return V.new("UICorner", { CornerRadius = UDim.new(0, r) }, obj)
	end
	function V.stroke(obj, color, alpha)
		return V.new(
			"UIStroke",
			{ ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = 1, Transparency = alpha
				or 0 },
			obj
		)
	end
	function V.list(parent, gap, horizontal)
		return V.new(
			"UIListLayout",
			{
				Padding = UDim.new(0, gap or 0),
				SortOrder = Enum.SortOrder.LayoutOrder,
				FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
			},
			parent
		)
	end
	function V.pad(parent, x, y)
		return V.new(
			"UIPadding",
			{
				PaddingLeft = UDim.new(0, x),
				PaddingRight = UDim.new(0, x),
				PaddingTop = UDim.new(0, y or x),
				PaddingBottom = UDim.new(0, y or x),
			},
			parent
		)
	end
	function V.label(parent, text, size, bold)
		return V.new(
			"TextLabel",
			{
				BackgroundTransparency = 1,
				Font = if bold then Enum.Font.BuilderSansBold else Enum.Font.BuilderSans,
				TextSize = size or 14,
				TextColor3 = white,
				Text = text or "",
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = D(1, 0, 0, (size or 14) + 5),
				TextTruncate = Enum.TextTruncate.AtEnd,
			},
			parent
		)
	end
	function V.button(parent, text)
		return V.new(
			"TextButton",
			{
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Font = Enum.Font.BuilderSansMedium,
				TextSize = 14,
				TextColor3 = white,
				Text = text or "",
				Size = D(1, 0, 0, 32),
			},
			parent
		)
	end
	function W:Cleanup(fn)
		if self.Destroyed then
			safeCall(fn)
		else
			table.insert(self._cleanup, fn)
		end
		return fn
	end
	function W:Connect(signal, fn)
		local conn = signal:Connect(fn)
		self:Cleanup(function()
			conn:Disconnect()
		end)
		return conn
	end
	function W:Paint(obj, prop, key)
		local binds = self._paint[obj]
		if not binds then
			binds = {}
			self._paint[obj] = binds
			obj.Destroying:Once(function()
				self._paint[obj] = nil
			end)
		end
		binds[prop] = key
		obj[prop] = assert(self.Theme[key], "Missing theme key " .. tostring(key))
		return obj
	end
	function W:Gradient(obj)
		local gradient = V.new(
			"UIGradient",
			{
				Color = ColorSequence.new(self.Theme.Accent, self.Theme.Secondary),
				Rotation = self.Options.Appearance.GradientRotation,
			},
			obj
		)
		self._gradients[gradient] = true
		gradient.Destroying:Once(function()
			self._gradients[gradient] = nil
		end)
		return gradient
	end
	function W:Tween(obj, goals, duration)
		local m = self.Options.Motion
		local t = if m.Enabled and not m.ReducedMotion
			then (duration or m.Duration) / math.max(0.1, m.Speed)
			else 0
		local style = if m.Style == "Spring"
			then Enum.EasingStyle.Back
			elseif m.Style == "Linear" then Enum.EasingStyle.Linear
			else Enum.EasingStyle.Quart
		local tween = TweenService:Create(obj, TweenInfo.new(t, style, Enum.EasingDirection.Out), goals)
		tween:Play()
		return tween
	end
	function W:Hover(button, base, hot)
		button.MouseEnter:Connect(function()
			if self.Options.Motion.HoverEffects then
				self:Tween(button, { BackgroundTransparency = hot or 0.76 }, 0.13)
			end
		end)
		button.MouseLeave:Connect(function()
			self:Tween(button, { BackgroundTransparency = base or 1 }, 0.14)
		end)
	end
	function W:Icon(parent, name, size)
		local n = tostring(name or "circle"):gsub("^lucide%-", "")
		local asset = V.Icons[n] or V.Icons[n:gsub("_", "-")]
		if not asset and not (tonumber(n) or n:find("^rbx")) then
			asset = V.Icons.circle
		end
		local img = V.new(
			"ImageLabel",
			{
				Name = "Icon",
				BackgroundTransparency = 1,
				Image = if asset
					then "rbxassetid://" .. asset[1]
					elseif tonumber(n) then "rbxassetid://" .. n
					else n,
				Size = O(size or 16, size or 16),
				ScaleType = Enum.ScaleType.Fit,
			},
			parent
		)
		if asset then
			img.ImageRectSize = Vector2.new(48, 48)
			img.ImageRectOffset = Vector2.new(asset[3][1], asset[3][2])
		end
		self:Paint(img, "ImageColor3", "Muted")
		return img
	end
	function W:Logo(parent, size)
		local logo = V.frame(parent, "VesperLogo", O(size, size))
		local custom = self.Options.Logo
		if custom and custom ~= "" then
			V.new(
				"ImageLabel",
				{
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Image = if tonumber(custom) then "rbxassetid://" .. custom else custom,
					ScaleType = Enum.ScaleType.Fit,
				},
				logo
			)
		else
			local function wing(x, y, width, length, rotation)
				local part = V.new(
					"Frame",
					{
						BackgroundColor3 = white,
						Size = UDim2.fromScale(width, length),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(x, y),
						Rotation = rotation,
					},
					logo
				)
				V.round(part, 2)
				self:Gradient(part)
			end
			wing(0.32, 0.54, 0.24, 0.78, -30)
			wing(0.67, 0.49, 0.25, 0.9, 29)
			local star = self:Icon(logo, "sparkle", math.max(6, math.floor(size * 0.29)))
			star.Position = UDim2.fromScale(0.29, 0)
			self:Paint(star, "ImageColor3", "Text")
		end
		return logo
	end
	function W:Bind(key, down, up)
		local code = codeFor(key)
		if not code or code == Enum.KeyCode.Unknown then
			return function() end
		end
		local record = { key = code, down = down, up = up }
		for _, b in ipairs(self._binds) do
			if b.key == code and self.Notify then
				self:Notify({
					Title = "Shortcut in use",
					Content = code.Name .. " is assigned more than once.",
					Type = "Warning",
				})
				break
			end
		end
		table.insert(self._binds, record)
		return function()
			local i = table.find(self._binds, record)
			if i then
				table.remove(self._binds, i)
			end
			if record.held then
				record.held = false
				safeCall(up)
			end
		end
	end
	function W:_listen()
		self:Connect(UIS.InputBegan, function(input, busy)
			if busy or self.Capturing or self.Modal or UIS:GetFocusedTextBox() then
				return
			end
			local key = input.KeyCode
			if key == Enum.KeyCode.Unknown then
				return
			end
			if
				key == Enum.KeyCode.K
				and self.Options.Features.Spotlight
				and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl))
			then
				return
			end
			if self.Options.Minimize.Enabled and key == codeFor(self.Options.Minimize.Keybind) then
				if self.Minimized or not self.Root.Visible then
					self:Show()
				else
					self:Minimize()
				end
				return
			end
			for _, b in ipairs(table.clone(self._binds)) do
				if b.key == key and not b.held then
					b.held = true
					task.spawn(safeCall, b.down)
				end
			end
		end)
		local function release(input)
			for _, b in ipairs(table.clone(self._binds)) do
				if b.held and (not input or b.key == input.KeyCode) then
					b.held = false
					safeCall(b.up)
				end
			end
		end
		self:Connect(UIS.InputEnded, release)
		self:Connect(UIS.WindowFocusReleased, function()
			release(nil)
		end)
	end
	function W:RefreshTheme()
		if not self.Root or self.Destroyed then
			return
		end
		local a = self.Options.Appearance
		for obj, bindings in pairs(self._paint) do
			if obj.Parent then
				for prop, key in pairs(bindings) do
					obj[prop] = self.Theme[key]
				end
			end
		end
		for grad in pairs(self._gradients) do
			if grad.Parent then
				grad.Color = ColorSequence.new(self.Theme.Accent, self.Theme.Secondary)
				grad.Rotation = a.GradientRotation
			end
		end
		self.Root.BackgroundTransparency = math.clamp(a.Transparency, 0, 1)
		self._corner.CornerRadius = UDim.new(0, a.CornerRadius)
		self.Blur.Size = math.clamp(a.Blur, 0, 24)
		self.Blur.Enabled = a.Blur > 0 and self.Root.Visible and not self.Minimized
		self:_updateFonts()
		for _, e in ipairs(self.Elements) do
			if e.Restyle and not e.Destroyed then
				e:Restyle()
			end
			if e._icon then
				e:SetIcon(e.Settings.Icon)
			end
		end
		for _, tab in ipairs(self.Tabs) do
			tab:_style()
		end
		self:Layout()
	end
	function W:_font(obj)
		if not (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then
			return
		end
		if not self._fonts[obj] then
			self._fonts[obj] = { Font = obj.Font, Size = obj.TextSize }
			obj.Destroying:Once(function()
				self._fonts[obj] = nil
			end)
		end
		local name = self.Options.Appearance.Font
		local base = self._fonts[obj].Font
		obj.TextSize =
			math.clamp(math.round(self._fonts[obj].Size * (self.Options.Appearance.TextScale or 1)), 9, 36)
		if name == "BuilderSans" then
			obj.Font = base
		else
			local font = Enum.Font[name]
			if font then
				obj.Font = font
			end
		end
	end
	function W:_updateFonts()
		local a = self.Options.Appearance
		if self._fontName == a.Font and self._textScale == a.TextScale then
			return
		end
		self._fontName = a.Font
		self._textScale = a.TextScale
		if not self._fontsReady then
			self._fontsReady = true
			for _, obj in ipairs(self.Gui:GetDescendants()) do
				self:_font(obj)
			end
		else
			for obj in pairs(self._fonts) do
				if obj.Parent then
					self:_font(obj)
				end
			end
		end
	end
end
