local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local O, D = UDim2.fromOffset, UDim2.new
local half = Vector2.new(0.5, 0.5)
local function point(input)
	return Vector2.new(input.Position.X, input.Position.Y)
end
local function pointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end
local function constrain(x, lo, hi)
	return math.clamp(x, lo, math.max(lo, hi))
end

-- Stage excludes the Roblox bar and cutouts. GetInsetArea returns the full
-- display in those same coordinates, including its negative origin.
local function phoneBounds(extent)
	if not UIS.TouchEnabled or GuiService.ViewportDisplaySize ~= Enum.DisplaySize.Small then
		return nil
	end
	local screen = GuiService:GetInsetArea(Enum.ScreenInsets.None)
	local size, center = screen.Max - screen.Min, (screen.Min + screen.Max) / 2
	if size.X <= 0 or size.Y <= 0 then
		size, center = extent, extent / 2
	end
	local short, long = math.min(size.X, size.Y), math.max(size.X, size.Y)
	-- The Small display class also includes tablets. Keep their usual layout.
	if short >= 600 and long < short * 1.88 then
		return nil
	end
	return size, center
end

return function(V)
	local W = V.Window
	local function iconButton(w, parent, icon, tip, callback)
		local b = V.button(parent, "")
		b.Name = icon
		b.Size = O(29, 29)
		V.round(b, 7)
		w:Paint(b, "BackgroundColor3", "Border")
		w:Hover(b, 1, 0.42)
		local g = w:Icon(b, icon, 16)
		g.AnchorPoint = half
		g.Position = UDim2.fromScale(0.5, 0.5)
		b.Activated:Connect(callback)
		w:Tooltip(b, tip)
		return b
	end
	function W:GetSize()
		return self.Options.Size
	end
	function W:SetSize(x, y)
		if typeof(x) == "Vector2" then
			x, y = x.X, x.Y
		end
		self.Options.Size = Vector2.new(math.clamp(x, 410, 1200), math.clamp(y, 325, 900))
		self:Layout()
	end
	function W:Layout()
		if self.Destroyed or self.Minimized or not self.Stage then
			return
		end
		local extent = self.Stage.AbsoluteSize
		if extent.X < 1 or extent.Y < 1 then
			return
		end
		local opt = self.Options
		local a = opt.Appearance
		local factor = math.clamp(a.Scale, 0.6, 1.6)
		local maxX, maxY = math.max(1, extent.X - 20), math.max(1, extent.Y - 20)
		local screen, center = phoneBounds(extent)
		local landscape = screen and screen.X > screen.Y
		local mode = if screen then (if landscape then "Landscape" else "Portrait") else nil
		if mode ~= self._phoneMode then
			self._phoneMode, self._center = mode, nil
		end
		local phone = screen ~= nil and not self.Maximized
		if phone then
			-- Only cap the rendered panel. Keep the requested Size and profile
			-- intact for rotation, manual resizing, and explicit maximization.
			local fraction = if landscape then Vector2.new(0.718, 0.708) else Vector2.new(0.87, 0.46)
			maxX = math.min(math.max(1, extent.X - 2), screen.X * fraction.X)
			maxY = math.min(math.max(1, extent.Y - 2), screen.Y * fraction.Y)
			if landscape then
				-- Keep the standard layout on wide phones. Below this size,
				-- reflow columns instead of continuously shrinking the text.
				factor = math.max(0.6, factor * math.max(0.8, maxX / 790))
			else
				factor *= math.max(1, maxX / 410)
			end
		end
		factor = math.min(factor, maxX / 410, maxY / 325)
		self._phoneLimit = if phone then Vector2.new(maxX / factor, maxY / factor) else nil
		local desired = opt.Size
		local width = math.floor(math.min(if self.Maximized then maxX / factor else desired.X, maxX / factor))
		local height = math.floor(math.min(if self.Maximized then maxY / factor else desired.Y, maxY / factor))
		local size = Vector2.new(width, height)
		self.Scale.Scale = factor
		self.Root.Size = O(width, height)
		local pos = if self.Maximized then extent / 2 else self._center or center or extent / 2
		local margin = size * factor / 2
		self.Root.Position =
			O(constrain(pos.X, margin.X, extent.X - margin.X), constrain(pos.Y, margin.Y, extent.Y - margin.Y))
		local narrow = width < 710
		local collapsed = self.Collapsed or narrow
		self.Compact = collapsed
		local rail = if collapsed then 60 else math.clamp(opt.Sidebar.Width, 134, math.min(235, width - 510))
		if phone and not collapsed then
			rail = math.min(rail, math.max(136, math.round(width * 0.17)))
		end
		local header = if phone then 44 else 56
		self._bar.Size = D(1, 0, 0, header)
		self._mark.Position = O(18, header / 2 - 14)
		self._tools.Position = D(1, -160, 0, header / 2 - 15)
		self._rule.Position = O(0, header)
		self.Sidebar.Size = D(0, rail, 1, -header - 1)
		self.Sidebar.Position = O(0, header + 1)
		self.Main.Position = O(rail, header + 1)
		self.Main.Size = D(1, -rail, 1, -header - 1)
		self._search.Visible = not collapsed and opt.Sidebar.Search
		if collapsed and self._filtering then
			self._search.FindTab.Text = ""
		end
		self._userName.Visible = not collapsed
		self._user.Position = D(0, if collapsed then 14 else 17, 1, -56)
		self._tabScroll.Position = O(0, if self._search.Visible then 56 else 10)
		self._tabScroll.Size =
			D(1, 0, 1, -self._tabScroll.Position.Y.Offset - (if opt.Sidebar.UserProfile then 65 else 8))
		self._fitCaption()
		self._collapse.Visible = opt.Sidebar.Collapsible and not narrow
		self._find.Visible = narrow and opt.Features.Spotlight
		self._resize.Visible = not self.Maximized and opt.Resizable ~= false
		self._two = width - rail >= 535
		for _, t in ipairs(self.Tabs) do
			t:_layout()
		end
		for _, obj in ipairs(self._tabScroll:GetChildren()) do
			if obj:IsA("TextLabel") then
				obj.Visible = not collapsed and not self._filtering
			end
		end
	end
	function W:Maximize(value)
		self.Maximized = if value == nil then not self.Maximized else value
		self:Layout()
	end
	function W:Show()
		if self.Destroyed then
			return
		end
		if self.Minimized then
			self:Restore()
		else
			self.Root.Visible = true
			self.Blur.Enabled = self.Options.Appearance.Blur > 0
			self:Layout()
		end
	end
	function W:Hide()
		self:CloseModal()
		if self.Minimized then
			self:Restore()
		end
		self.Root.Visible = false
		self.Blur.Enabled = false
	end
	function W:Toggle()
		if self.Minimized or not self.Root.Visible then
			self:Show()
		else
			self:Hide()
		end
	end
	function W:RequestClose()
		if self.Options.ConfirmClose == false then
			self:Destroy()
			return
		end
		self:Dialog({
			Title = "Close " .. self.Options.Name .. "?",
			Content = if self.Dirty
				then "Your unsaved changes will be lost."
				else "The window and its shortcuts will be removed.",
			Actions = {
				{ Name = "Cancel" },
				{
					Name = "Close",
					Callback = function()
						self:Destroy()
					end,
				},
			},
		})
	end
	function W:Destroy()
		if self.Destroyed then
			return
		end
		self.Destroyed = true
		for _, e in ipairs(table.clone(self.Elements)) do
			e:Destroy()
		end
		for i = #self._cleanup, 1, -1 do
			V.safe(self._cleanup[i])
		end
		table.clear(self._cleanup)
		self.Blur:Destroy()
		if not self._removed then
			self.Gui:Destroy()
		end
		if V.Active == self then
			V.Active = nil
			V.Flags = {}
			V.Options = {}
		end
		table.clear(self._binds)
	end

	local function dragWindow(w, bar)
		local drag
		local function start(handle, resize)
			handle.Active = true
			handle.InputBegan:Connect(function(input)
				if drag or not pointer(input) or w.Maximized or w.Modal then
					return
				end
				if not resize and point(input).X >= w._tools.AbsolutePosition.X then
					return
				end
				drag = {
					pointer = input,
					origin = point(input),
					center = w.Root.AbsolutePosition + w.Root.AbsoluteSize / 2 - w.Stage.AbsolutePosition,
					size = w.Root.AbsoluteSize / w.Scale.Scale,
					resize = resize,
				}
			end)
		end
		start(bar, false)
		start(w._resize, true)
		w:Connect(UIS.InputChanged, function(input)
			if not drag or w.Minimized then
				return
			end
			if
				input ~= drag.pointer
				and not (
					drag.pointer.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseMovement
				)
			then
				return
			end
			local diff = point(input) - drag.origin
			if drag.resize then
				local v = drag.size + diff / w.Scale.Scale
				local sz = Vector2.new(math.clamp(v.X, 410, 1200), math.clamp(v.Y, 325, 900))
				if w._phoneLimit then
					-- Dragging past the phone cap must not move the opposite edge.
					sz = sz:Min(w._phoneLimit)
				end
				w._center = drag.center + (sz - drag.size) * w.Scale.Scale / 2
				w.Options.Size = sz
			else
				w._center = drag.center + diff
			end
			w:Layout()
		end)
		w:Connect(UIS.InputEnded, function(input)
			if drag and input == drag.pointer then
				if drag.resize then
					w:ConfigChanged()
				elseif (point(input) - drag.origin).Magnitude < 5 then
					local now = os.clock()
					if w._lastClick and now - w._lastClick < 0.32 then
						w:Maximize()
						w._lastClick = nil
					else
						w._lastClick = now
					end
				elseif w.Options.SnapToEdge ~= false then
					local margin = w.Root.AbsoluteSize / 2
					local space = w.Stage.AbsoluteSize
					local function snap(n, pad, limit)
						if n - pad <= 16 then
							return pad + 6
						elseif limit - pad - n <= 16 then
							return limit - pad - 6
						end
						return n
					end
					if w._center then
						w._center =
							Vector2.new(snap(w._center.X, margin.X, space.X), snap(w._center.Y, margin.Y, space.Y))
						w:Layout()
					end
				end
				drag = nil
			end
		end)
		w:Connect(UIS.WindowFocusReleased, function()
			drag = nil
		end)
	end

	local function makeNav(w)
		local side = V.frame(w.Root, "Navigation")
		w.Sidebar = side
		w:Paint(side, "BackgroundColor3", "Panel")
		side.BackgroundTransparency = 0.13
		local search = V.frame(side, "Search", D(1, -26, 0, 32))
		w._search = search
		search.Position = O(13, 14)
		search.BackgroundTransparency = 0.32
		w:Paint(search, "BackgroundColor3", "Surface")
		V.round(search, 8)
		V.stroke(search, w.Theme.Border, 0.4)
		w:Icon(search, "search", 14).Position = O(9, 9)
		if w.Options.Features.Spotlight then
			local find = V.button(search, "")
			find.Size = O(30, 32)
			find.Activated:Connect(function()
				w:Spotlight()
			end)
			w:Tooltip(find, "Spotlight  ·  Ctrl + K")
		end
		local field = V.new(
			"TextBox",
			{
				Name = "FindTab",
				BackgroundTransparency = 1,
				Size = D(1, -40, 1, 0),
				Position = O(30, 0),
				Text = "",
				PlaceholderText = "Search tabs",
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.BuilderSans,
				ClearTextOnFocus = false,
			},
			search
		)
		w:Paint(field, "TextColor3", "Text")
		w:Paint(field, "PlaceholderColor3", "Muted")
		local scroll = V.new(
			"ScrollingFrame",
			{
				Name = "Tabs",
				BackgroundTransparency = 1,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = O(0, 0),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = 2,
			},
			side
		)
		scroll.ClipsDescendants = true
		w._tabScroll = scroll
		V.pad(scroll, 10, 3)
		V.list(scroll, 3)
		field:GetPropertyChangedSignal("Text"):Connect(function()
			local q = field.Text:lower()
			w._filtering = q ~= ""
			for _, tab in ipairs(w.Tabs) do
				tab.NavButton.Visible = tab.Name:lower():find(q, 1, true) ~= nil
			end
			w:Layout()
		end)
		field.FocusLost:Connect(function(enter)
			if enter then
				for _, tab in ipairs(w.Tabs) do
					if tab.NavButton.Visible then
						tab:Select()
						field.Text = ""
						break
					end
				end
			end
		end)
		local player = Players.LocalPlayer
		local user = V.button(side, "")
		w._user = user
		user.Size = D(1, -26, 0, 45)
		user.Visible = w.Options.Sidebar.UserProfile
		local bubble = V.frame(user, "Avatar", O(32, 32))
		bubble.Position = O(0, 6)
		bubble.BackgroundTransparency = 0
		bubble.BackgroundColor3 = Color3.new(1, 1, 1)
		V.round(bubble, 16)
		w:Gradient(bubble)
		local avatar = V.new(
			"ImageLabel",
			{
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150",
			},
			bubble
		)
		V.round(avatar, 16)
		local name = V.label(user, player.DisplayName, 14, true)
		w._userName = name
		name.Position = O(41, 4)
		name.Size = D(1, -42, 0, 18)
		w:Paint(name, "TextColor3", "Text")
		local desc = V.label(name, "@" .. player.Name, 12)
		desc.Position = O(0, 17)
		w:Paint(desc, "TextColor3", "Muted")
		user.Activated:Connect(function()
			for _, t in ipairs(w.Tabs) do
				if t.Name == "Profiles" then
					t:Select()
					return
				end
			end
			w:Notify({ Title = player.DisplayName, Content = "Active profile · "
				.. tostring(w.Profile or "Default") })
		end)
		local main = V.frame(w.Root, "Content")
		w.Main = main
		local title = V.label(main, "", 22, true)
		title.Position = O(20, 12)
		title.Size = D(1, -125, 0, 32)
		w:Paint(title, "TextColor3", "Text")
		w._title = title
		local reset = V.button(main, "    Reset")
		reset.Position = D(1, -95, 0, 14)
		reset.Size = O(76, 28)
		reset.TextSize = 13
		w:Paint(reset, "TextColor3", "Muted")
		w:Icon(reset, "rotate-ccw", 13).Position = O(8, 7)
		V.round(reset, 7)
		w:Paint(V.stroke(reset, w.Theme.Border, 0.3), "Color", "Border")
		w:Hover(reset, 1, 0.6)
		reset.Activated:Connect(function()
			local target = w.Selected
			if target then
				w:Dialog({
					Title = "Reset " .. target.Name .. "?",
					Content = "Restore the initial values on this tab.",
					Actions = {
						{ Name = "Cancel" },
						{
							Name = "Reset",
							Callback = function()
								for _, e in ipairs(table.clone(w.Elements)) do
									if e.Tab == target and e.HasValue and not e.Destroyed then
										e:Reset()
									end
								end
							end,
						},
					},
				})
			end
		end)
		w._reset = reset
	end

	function V:CreateWindow(options)
		local opts = V.defaults(options)
		local parent = opts.Parent or Players.LocalPlayer:WaitForChild("PlayerGui")
		local w = setmetatable(
			{
				Options = opts,
				Tabs = {},
				Elements = {},
				Flags = {},
				ByFlag = {},
				Favorites = {},
				_cleanup = {},
				_paint = {},
				_gradients = {},
				_fonts = {},
				_binds = {},
				_listeners = {},
				_categories = {},
				_tabOrder = 0,
				_autoId = 0,
			},
			W
		)
		w:InitProfiles()
		V.Active = w
		V.Flags = w.Flags
		V.Options = w.ByFlag
		local gui = V.new(
			"ScreenGui",
			{
				Name = "VesperUI",
				DisplayOrder = opts.DisplayOrder or 50,
				ResetOnSpawn = false,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			},
			parent
		)
		w.Gui = gui
		w.Stage = V.frame(gui, "Stage", UDim2.fromScale(1, 1))
		w.Blur = V.new("BlurEffect", { Name = "VesperBlur", Size = 0, Enabled = false }, Lighting)
		local root = V.new(
			"CanvasGroup",
			{
				Name = opts.Name,
				Size = O(opts.Size.X, opts.Size.Y),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = half,
				Active = true,
			},
			w.Stage
		)
		w.Root = root
		w.Scale = V.new("UIScale", {}, root)
		w._corner = V.round(root, 16)
		w:Paint(root, "BackgroundColor3", "Background")
		w:Paint(V.stroke(root, w.Theme.Border, 0.08), "Color", "Border")
		local bar = V.frame(root, "TitleBar", D(1, 0, 0, 56))
		w._bar = bar
		w._mark = w:Logo(bar, 27)
		local name = V.label(bar, opts.Name, 19, true)
		name.Size = D(1, -216, 1, 0)
		name.Position = O(53, 0)
		w:Paint(name, "TextColor3", "Text")
		local caption = V.label(bar, opts.Subtitle or ("v" .. tostring(opts.Version)), 12)
		w._caption = caption
		w:Paint(caption, "TextColor3", "Muted")
		local function captionPosition()
			local x = math.min(name.TextBounds.X + 66, math.max(100, bar.AbsoluteSize.X / w.Scale.Scale - 260))
			local width = root.Size.X.Offset
			caption.Visible = width >= 570
			if w._phoneMode then
				x = math.ceil(name.TextBounds.X / math.max(0.01, w.Scale.Scale)) + 66
				caption.Visible = caption.Visible and x <= width - 215
				x = math.min(x, width - 158)
			end
			caption.Position = O(x, 0)
			caption.Size = D(1, -x - 158, 1, 0)
		end
		w._fitCaption = captionPosition
		name:GetPropertyChangedSignal("TextBounds"):Connect(captionPosition)
		bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(captionPosition)
		captionPosition()
		local rule = V.frame(root, "Border", D(1, 0, 0, 1))
		w._rule = rule
		rule.Position = O(0, 56)
		rule.BackgroundTransparency = 0.45
		w:Paint(rule, "BackgroundColor3", "Border")
		local tools = V.frame(bar, "Actions", O(149, 29))
		tools.Position = D(1, -160, 0, 13)
		w._tools = tools
		local layout = V.list(tools, 1, true)
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		w._collapse = iconButton(w, tools, "panel-left", "Toggle sidebar", function()
			w.Collapsed = not w.Collapsed
			w:Layout()
		end)
		w._find = iconButton(w, tools, "search", "Spotlight", function()
			w:Spotlight()
		end)
		w._find.Visible = false
		iconButton(w, tools, "bell", "Notifications", function()
			w:NotificationHistory()
		end).Visible =
			opts.Notifications.Enabled
		iconButton(w, tools, "minus", "Minimize", function()
			w:Minimize()
		end).Visible = opts.Minimize.Enabled
		iconButton(w, tools, "maximize", "Maximize or restore", function()
			w:Maximize()
		end)
		iconButton(w, tools, "x", "Close", function()
			w:RequestClose()
		end)
		makeNav(w)
		local handle = V.button(root, "")
		w._resize = handle
		handle.Name = "Resize"
		handle.Size = O(22, 22)
		handle.Position = D(1, -22, 1, -22)
		handle.ZIndex = 7
		handle.Selectable = false
		w:Icon(handle, "grip", 13).Position = O(3, 3)
		w:Connect(w.Stage:GetPropertyChangedSignal("AbsoluteSize"), function()
			w:Layout()
		end)
		if UIS.TouchEnabled then
			w:Connect(w.Stage:GetPropertyChangedSignal("AbsolutePosition"), function()
				w:Layout()
			end)
		end
		dragWindow(w, bar)
		w:Connect(gui.DescendantAdded, function(obj)
			w:_font(obj)
		end)
		w:Connect(gui.Destroying, function()
			if not w.Destroyed then
				w._removed = true
				w:Destroy()
			end
		end)
		w:RefreshTheme()
		w:InitFeatures()
		w:_listen()
		w:StartProfiles()
		return w
	end
	for _, name in ipairs({ "Destroy", "Show", "Hide", "Toggle", "Minimize", "Restore", "Maximize", "SetSize" }) do
		V[name] = function(_, ...)
			if V.Active then
				return V.Active[name](V.Active, ...)
			end
			return nil
		end
	end
end
