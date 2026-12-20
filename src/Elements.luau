local O, D = UDim2.fromOffset, UDim2.new
local types = {
	Toggle = true,
	Checkbox = true,
	CheckboxGroup = true,
	RangeSlider = true,
	Slider = true,
	Dropdown = true,
	Keybind = true,
	Input = true,
	PlayerSelector = true,
	ColorPicker = true,
	GradientPicker = true,
	Segmented = true,
}
local function remove(list, e)
	local index = table.find(list, e)
	if index then
		table.remove(list, index)
	end
end
local function test(flags, condition)
	if type(condition) == "function" then
		local ok, result = pcall(condition, flags)
		return ok and result == true
	end
	if condition.Flag then
		local expected = condition.Value
		if expected == nil then
			expected = true
		end
		local match = flags[condition.Flag] == expected
		return if condition.Not then not match else match
	end
	for _, value in ipairs(condition) do
		if not test(flags, value) then
			return false
		end
	end
	return true
end
local function copy(x)
	if type(x) ~= "table" then
		return x
	end
	local result = {}
	for k, v in pairs(x) do
		result[k] = copy(v)
	end
	return result
end
local function same(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in pairs(a) do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end
return function(V)
	local W, C, E = V.Window, V.Container, V.Element
	function W:_dependencies()
		for e in pairs(self._depends or {}) do
			e:_evaluate()
		end
	end
	function W:OnFlagChanged(flag, fn)
		local callbacks = self._listeners[flag] or {}
		self._listeners[flag] = callbacks
		table.insert(callbacks, fn)
		return function()
			remove(callbacks, fn)
		end
	end
	function W:SetFlag(flag, value, silent)
		local elem = assert(self.ByFlag[flag], "Unknown flag: " .. flag)
		return elem:Set(value, silent)
	end
	function W:GetFlag(flag)
		return self.Flags[flag]
	end
	for _, method in ipairs({ "OnFlagChanged", "SetFlag", "GetFlag" }) do
		V[method] = function(_, ...)
			local w = assert(V.Active, "Create a window first")
			return w[method](w, ...)
		end
	end

	function E:OnDestroy(fn)
		if self.Destroyed then
			V.safe(fn)
		else
			table.insert(self._cleanup, fn)
		end
		return fn
	end
	function E:Connect(signal, fn)
		local c = signal:Connect(fn)
		self:OnDestroy(function()
			c:Disconnect()
		end)
		return c
	end
	function E:Fire(...)
		return V.safe(self.Settings.Callback, ...)
	end
	function E:Get()
		return self.CurrentValue
	end
	function E:Set(value, silent)
		if self.Destroyed then
			return self
		end
		if self.Normalize then
			value = self.Normalize(value)
		end
		local old = self.CurrentValue
		local changed = not same(value, old)
		self.CurrentValue = value
		if self.Flag then
			self.Window.Flags[self.Flag] = value
		end
		if self.Render then
			self.Render(value)
		end
		if self.HasValue and changed then
			local w = self.Window
			w:_dependencies()
			if self._ready and self.Flag and not self.Settings.IgnoreConfig then
				w:ConfigChanged()
			end
			if self._ready and not silent then
				if self.Kind == "Keybind" then
					V.safe(self.Settings.OnChangedCallback, value)
					if w.RefreshKeybinds then
						w:RefreshKeybinds()
					end
				else
					self:Fire(value)
				end
				if self.Flag then
					for _, fn in ipairs(table.clone(w._listeners[self.Flag] or {})) do
						V.safe(fn, value, old)
					end
				end
			end
		end
		return self
	end
	function E:Ready()
		self:Set(self.Default, true)
		self.Default = copy(self.CurrentValue)
		self._ready = true
		if self.Flag then
			self.Window:ApplySaved(self)
		end
		self:_evaluate()
		return self
	end
	function E:Reset(silent)
		return self:Set(copy(self.Default), silent)
	end
	function E:Reserve(px)
		self._reserved = px
		local start = if self._icon then self.Window.Options.Appearance.IconSize + 7 else 0
		local desc = self.Settings.Description or self.Settings.Desc
		local hasDesc = desc and desc ~= ""
		self.Header.Size = D(
			1,
			0,
			0,
			if hasDesc then 57 elseif self.Kind == "Slider" or self.Kind == "RangeSlider" then 36 else 45
		)
		self.Label.Position = if hasDesc then O(start, 7) else D(0, start, 0.5, -10)
		self.Label.Size = D(1, -start - px, 0, 20)
		self._desc.Position = O(start, 27)
		self._desc.Size = D(1, -start - px, 0, 22)
		self._desc.Visible = not not hasDesc
		return self
	end
	function E:SetName(value)
		self.Name = value
		self.Settings.Name = value
		self.Label.Text = value
		if self.Kind == "Button" and self.SetLoading then
			self:SetLoading(self.Loading)
		end
		return self
	end
	function E:SetDescription(text)
		self.Settings.Description = text or ""
		self._desc.Text = text or ""
		return self:Reserve(self._reserved)
	end
	function E:SetIcon(icon)
		self.Settings.Icon = icon
		if self._icon and self._iconName ~= icon then
			self._icon:Destroy()
			self._icon = nil
		end
		if icon and icon ~= "" then
			local px = self.Window.Options.Appearance.IconSize
			local image = self._icon or self.Window:Icon(self.Header, icon, px)
			image.AnchorPoint = Vector2.new(0, 0.5)
			image.Position = UDim2.fromScale(0, 0.5)
			image.Size = O(px, px)
			self._icon = image
			self._iconName = icon
		end
		return self:Reserve(self._reserved)
	end
	function E:SetVisible(state)
		self._visible = state
		self:_evaluate()
		return self
	end
	function E:SetDisabled(state)
		self._disabled = state
		self:_evaluate()
		return self
	end
	function E:_evaluate()
		if self.Destroyed then
			return
		end
		local o = self.Settings
		local flags = self.Window.Flags
		self.Root.Visible = self._visible and (not o.VisibleWhen or test(flags, o.VisibleWhen))
		self.Disabled = self._disabled
			or (o.DisabledWhen ~= nil and test(flags, o.DisabledWhen))
			or (o.EnabledWhen ~= nil and not test(flags, o.EnabledWhen))
		self.Root.Interactable = not self.Disabled
		self._veil.Visible = self.Disabled
	end
	function E:SetTooltip(value)
		self.Settings.Tooltip = value
		return self
	end
	function E:SetFavorite(state)
		if not self.Flag or self.Settings.NoFavorite or not self.Window.Options.Features.Favorites then
			return self
		end
		self.Favorite = state == true
		local w = self.Window
		w.Favorites[self.Flag] = if self.Favorite then true else nil
		w:ConfigChanged()
		if w.RefreshFavorites then
			w:RefreshFavorites()
		end
		return self
	end
	function E:Focus()
		if self.Destroyed then
			return
		end
		local w = self.Window
		w:Show()
		self.Tab:Select()
		if self.Destroyed then
			return
		end
		if self.Section then
			self.Section:SetCollapsed(false)
		end
		if self.Parent._choose then
			self.Parent:Select()
		end
		task.defer(function()
			if self.Destroyed then
				return
			end
			if not self.Root.Visible then
				w:Notify({ Title = self.Name, Content = "This setting is hidden by the current options." })
				return
			end
			local s = self.Tab.Scroll
			local target = s.CanvasPosition.Y
				+ (self.Root.AbsolutePosition.Y - s.AbsolutePosition.Y) / math.max(0.01, w.Scale.Scale)
				- 28
			w:Tween(s, { CanvasPosition = Vector2.new(0, math.max(0, target)) }, 0.18)
			self.Root.BackgroundTransparency = 0.78
			w:Tween(self.Root, { BackgroundTransparency = 1 }, 0.8)
		end)
	end
	function E:Body()
		if not self._body then
			self._body = V.frame(self.Root, "Body")
			self._body.LayoutOrder = 1
			self._body.AutomaticSize = Enum.AutomaticSize.Y
		end
		return self._body
	end
	function E:Destroy()
		if self.Destroyed then
			return
		end
		self.Destroyed = true
		local w = self.Window
		for i = #self._cleanup, 1, -1 do
			V.safe(self._cleanup[i])
		end
		table.clear(self._cleanup)
		if self.Flag then
			w.ByFlag[self.Flag] = nil
			w.Flags[self.Flag] = nil
		end
		if w._depends then
			w._depends[self] = nil
		end
		remove(w.Elements, self)
		remove(self.Parent._children, self)
		self.Root:Destroy()
		if not w.Destroyed and self.Flag then
			w:_dependencies()
		end
	end

	function C:_element(kind, o, default)
		if not self.Content then
			if not self._implicit or self._implicit.Destroyed then
				self._implicit = self:Section({ Name = "", Side = "Left" })
			end
			return self._implicit:_element(kind, o, default)
		end
		local w = self.Window
		local name = o.Name or o.Title or kind
		local flag = nil
		if types[kind] and (not o.Internal or o.Flag) then
			if o.Flag then
				flag = tostring(o.Flag)
				assert(not w.ByFlag[flag], "Duplicate Vesper flag: " .. flag)
			else
				local base = (self.Tab.Name .. "_" .. self.Name .. "_" .. name):gsub("[^%w_]+", "_")
				flag = base
				local n = 1
				while w.ByFlag[flag] do
					n += 1
					flag = base .. "_" .. n
				end
			end
		end
		if o.Default ~= nil then
			default = o.Default
		end
		local root = V.frame(self.Content, kind)
		root.AutomaticSize = Enum.AutomaticSize.Y
		w._autoId += 1
		root.LayoutOrder = w._autoId * 3
		V.list(root, 0)
		w:Paint(root, "BackgroundColor3", "Accent")
		local header = V.frame(root, "Header", D(1, 0, 0, 45))
		if #self._children > 0 and kind ~= "Divider" and self._children[#self._children].Kind ~= "Divider" then
			local line = V.frame(header, "Rule", D(1, 0, 0, 1))
			line.BackgroundTransparency = 0.52
			w:Paint(line, "BackgroundColor3", "Border")
		end
		local label = V.label(header, name, 14, false)
		label.Font = Enum.Font.BuilderSansMedium
		w:Paint(label, "TextColor3", "Text")
		local description = V.label(header, o.Description or o.Desc or "", 12, false)
		w:Paint(description, "TextColor3", "Muted")
		local veil = V.frame(header, "Disabled", UDim2.fromScale(1, 1))
		veil.ZIndex = 8
		veil.BackgroundTransparency = 0.43
		veil.Visible = false
		w:Paint(veil, "BackgroundColor3", "Surface")
		local e = setmetatable(
			{
				Window = w,
				Parent = self,
				Section = self.SectionRef,
				Tab = self.Tab,
				Kind = kind,
				Name = name,
				Settings = o,
				Flag = flag,
				HasValue = types[kind] == true,
				Default = default,
				Root = root,
				Header = header,
				Label = label,
				_desc = description,
				_reserved = 0,
				_veil = veil,
				_cleanup = {},
				_disabled = o.Disabled == true,
				_visible = o.Visible ~= false,
			},
			E
		)
		e:SetIcon(o.Icon)
		table.insert(w.Elements, e)
		table.insert(self._children, e)
		if flag then
			w.ByFlag[flag] = e
		end
		if o.VisibleWhen or o.DisabledWhen or o.EnabledWhen then
			w._depends = w._depends or {}
			w._depends[e] = true
		end
		w:Tooltip(header, function()
			if o.Tooltip then
				return o.Tooltip
			end
			if label.TextFits == false then
				return e.Name
			end
			if description.Visible and description.TextFits == false then
				return description.Text
			end
			return ""
		end)
		if flag then
			local function menu()
				if e.Destroyed or w.Modal then
					return
				end
				local actions = { { Name = "Cancel" }, {
					Name = "Reset",
					Callback = function()
						e:Reset()
					end,
				} }
				if w.Options.Features.Favorites and not o.NoFavorite then
					table.insert(actions, {
						Name = if e.Favorite then "Unpin" else "Favorite",
						Callback = function()
							e:SetFavorite(not e.Favorite)
						end,
					})
				end
				w:Dialog({
					Title = e.Name,
					Content = o.Description or "Choose an action for this setting.",
					Actions = actions,
				})
			end
			header.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton2 then
					menu()
				end
			end)
			header.TouchLongPress:Connect(function(_, state)
				if state == Enum.UserInputState.Begin then
					menu()
				end
			end)
		end
		return e
	end
end
