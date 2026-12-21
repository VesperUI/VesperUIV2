-- Tabs own two independent column stacks inside a single scrolling viewport.
local UIS = game:GetService("UserInputService")
local O, D = UDim2.fromOffset, UDim2.new
local function remove(t, item)
	local i = table.find(t, item)
	if i then
		table.remove(t, i)
	end
end
local function automatic(f)
	f.AutomaticSize = Enum.AutomaticSize.Y
	return f
end
return function(V)
	local W, C = V.Window, V.Container
	local lastSelected = {}
	local function stack(parent, name)
		local frame = automatic(V.frame(parent, name))
		V.list(frame, 0)
		return frame
	end
	local function scroll(w, parent)
		local s = V.new(
			"ScrollingFrame",
			{
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = D(1, -16, 1, -65),
				Position = O(12, 53),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = O(0, 0),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ScrollBarThickness = 3,
				ScrollBarImageTransparency = 0.28,
				ElasticBehavior = if w.Options.Motion.SmoothScrolling
					then Enum.ElasticBehavior.WhenScrollable
					else Enum.ElasticBehavior.Never,
				Visible = false,
			},
			parent
		)
		s.ClipsDescendants = true
		w:Paint(s, "ScrollBarImageColor3", "Muted")
		return s
	end
	local function mark(w, parent)
		local line = V.frame(parent, "Divider", D(1, 0, 0, 1))
		line.BackgroundTransparency = 0.49
		w:Paint(line, "BackgroundColor3", "Border")
		return line
	end
	function C:_layout()
		local w = self.Window
		local two = w._two and self.Columns ~= 1
		local gap = math.clamp(w.Options.Appearance.Spacing, 4, 24)
		self.Left.UIListLayout.Padding = UDim.new(0, gap)
		self.Right.UIListLayout.Padding = UDim.new(0, gap)
		self.Left.Size = D(if two then 0.5 else 1, if two then -gap / 2 else 0, 0, 0)
		self.Right.Visible = two
		self.Right.Position = D(0.5, gap / 2, 0, 0)
		self.Right.Size = D(0.5, -gap / 2, 0, 0)
		for _, section in ipairs(self.Groups) do
			local holder = if section.Side == "Right" and two then self.Right else self.Left
			if section.Root.Parent ~= holder then
				section.Root.Parent = holder
			end
		end
		self._title.Visible = not w.Compact
		self._badge.Visible = not w.Compact and self._badge.Text ~= ""
		local iconSize = w.Options.Appearance.IconSize
		self.Icon.Size = O(iconSize, iconSize)
		self.Icon.AnchorPoint = Vector2.new(0.5, 0.5)
		self.Icon.Position = if w.Compact then D(0.5, 0, 0.5, 0) else D(0, 20, 0.5, 0)
	end
	function C:_style()
		local w = self.Window
		local active = w.Selected == self
		local key = if active then "Accent" else "Muted"
		w:Paint(self.NavButton, "BackgroundColor3", if active then "Accent" else "Border")
		self.NavButton.BackgroundTransparency = if active then 0.86 else 1
		self._marker.Visible = active
		w:Paint(self.Icon, "ImageColor3", key)
		w:Paint(self._title, "TextColor3", key)
	end
	function C:OnSelected(fn)
		table.insert(self._events, fn)
		return function()
			remove(self._events, fn)
		end
	end
	function C:Select()
		if self.Destroyed then
			return
		end
		if self._choose then
			self._choose()
			return
		end
		local w = self.Window
		if w.Selected and w.Selected ~= self then
			local prev = w.Selected
			w.Selected = nil
			prev.Scroll.Visible = false
			prev:_style()
		end
		w.Selected = self
		if w.Options.Sidebar.RememberTab and not w._firstSelection then
			lastSelected[w._memoryKey] = self.Name
		end
		w._title.Text = self.Name
		w._reset.Visible = self.Resettable
		self.Scroll.Visible = true
		self:_style()
		if self.Lazy then
			local build = self.Lazy
			self.Lazy = nil
			V.safe(build, self)
		end
		if not w.Options.Motion.ReducedMotion and w.Options.Motion.Enabled then
			self.Scroll.Position = O(12, 60)
			w:Tween(self.Scroll, { Position = O(12, 53) }, 0.16)
		end
		for _, fn in ipairs(table.clone(self._events)) do
			V.safe(fn, self)
		end
	end
	function C:SetBadge(text)
		-- Badge is also a control constructor. Keep the tab value on its label.
		local label = tostring(text or ""):match("^%s*(.-)%s*$")
		self._badge.Text = label
		self._title.Size = D(1, if label ~= "" then -76 else -42, 1, 0)
		self._badge.Visible = label ~= "" and not self.Window.Compact
		return self
	end
	function C:MoveTo(position)
		local tabs = self.Window.Tabs
		if not table.find(tabs, self) then
			return
		end
		local orders = {}
		for i, t in ipairs(tabs) do
			orders[i] = t.NavButton.LayoutOrder
		end
		remove(tabs, self)
		table.insert(tabs, math.clamp(position, 1, #tabs + 1), self)
		for i, tab in ipairs(tabs) do
			tab.NavButton.LayoutOrder = orders[i]
		end
	end
	function W:Category(name)
		self._tabOrder += 1
		local label = V.label(self._tabScroll, string.upper(name), 11, true)
		label.Size = D(1, 0, 0, 27)
		V.pad(label, 9, 0)
		label.LayoutOrder = self._tabOrder
		label.Visible = not self.Compact
		self:Paint(label, "TextColor3", "Muted")
		self._category = name
		return self
	end
	W.CreateCategory = W.Category
	local function setupOrder(w)
		w._navOrder = true
		w:Connect(UIS.InputChanged, function(input)
			local drag = w._dragTab
			if not drag or drag.tab.Destroyed or w._filtering then
				return
			end
			if
				input ~= drag.input
				and not (
					input.UserInputType == Enum.UserInputType.MouseMovement
					and drag.input.UserInputType == Enum.UserInputType.MouseButton1
				)
			then
				return
			end
			if math.abs(input.Position.Y - drag.start) < 9 then
				return
			end
			for i, t in ipairs(w.Tabs) do
				if
					t ~= drag.tab
					and t.Category == drag.tab.Category
					and math.abs(
							input.Position.Y - t.NavButton.AbsolutePosition.Y - t.NavButton.AbsoluteSize.Y / 2
						)
						< t.NavButton.AbsoluteSize.Y * 0.38
				then
					drag.tab:MoveTo(i)
					break
				end
			end
		end)
		w:Connect(UIS.InputEnded, function(input)
			if w._dragTab and w._dragTab.input == input then
				w._dragTab = nil
			end
		end)
		w:Connect(UIS.WindowFocusReleased, function()
			w._dragTab = nil
		end)
	end
	function W:Tab(name, icon)
		local o = if type(name) == "table" then name else { Name = name, Icon = icon }
		if o.Category and self._category ~= o.Category then
			self:Category(o.Category)
		end
		self._tabOrder += 1
		local tab = setmetatable(
			{
				Window = self,
				Name = o.Name or "Tab",
				Groups = {},
				Columns = o.Columns or 2,
				Lazy = o.Lazy,
				Category = self._category,
				_events = {},
				Resettable = o.Resettable ~= false,
			},
			C
		)
		tab.Tab = tab
		local button = V.button(self._tabScroll, "")
		tab.NavButton = button
		button.Name = tab.Name
		button.Size = D(1, 0, 0, 35)
		button.LayoutOrder = self._tabOrder
		V.round(button, 8)
		tab.Icon = self:Icon(button, o.Icon or "layers", 16)
		tab._title = V.label(button, tab.Name, 14, true)
		tab._title.Position = O(39, 0)
		tab._badge = V.label(button, "", 11, true)
		tab._badge.Size = O(31, 21)
		tab._badge.Position = D(1, -36, 0.5, -10)
		tab._badge.TextXAlignment = Enum.TextXAlignment.Center
		tab._badge.BackgroundTransparency = 0.82
		self:Paint(tab._badge, "BackgroundColor3", "Accent")
		self:Paint(tab._badge, "TextColor3", "Accent")
		V.round(tab._badge, 9)
		tab:SetBadge(o.Badge)
		local marker = V.frame(button, "Selection", O(3, 15))
		tab._marker = marker
		marker.Position = D(0, 0, 0.5, -7)
		marker.BackgroundTransparency = 0
		marker.BackgroundColor3 = Color3.new(1, 1, 1)
		V.round(marker, 2)
		self:Gradient(marker)
		tab.Scroll = scroll(self, self.Main)
		local pane = automatic(V.frame(tab.Scroll, "Sections", D(1, -24, 0, 0)))
		pane.Position = O(7, 2)
		tab.Left = stack(pane, "Left")
		tab.Right = stack(pane, "Right")
		tab.Root = tab.Scroll
		self:Tooltip(button, function()
			return if self.Compact then tab.Name else o.Tooltip or ""
		end)
		button.Activated:Connect(function()
			tab:Select()
		end)
		button.MouseEnter:Connect(function()
			if self.Selected ~= tab and self.Options.Motion.HoverEffects then
				button.BackgroundTransparency = 0.65
			end
		end)
		button.MouseLeave:Connect(function()
			if self.Selected ~= tab then
				button.BackgroundTransparency = 1
			end
		end)
		if self.Options.Sidebar.Reorder then
			if not self._navOrder then
				setupOrder(self)
			end
			button.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					self._dragTab = { input = input, tab = tab, start = input.Position.Y }
				end
			end)
		end
		table.insert(self.Tabs, tab)
		tab:_layout()
		tab:_style()
		if not self.Selected then
			self._memoryKey = tostring(self.Options.Config.Namespace or "") .. "/" .. self.Options.Name
			self._firstSelection = true
			tab:Select()
			self._firstSelection = nil
		end
		if
			o.Selected
			or (
				self.Options.Sidebar.RememberTab
				and lastSelected[self._memoryKey] == tab.Name
				and self.Selected ~= tab
			)
		then
			tab:Select()
		end
		return tab
	end
	W.CreateTab = W.Tab
	function C:Section(name, side)
		local tab = self.Tab
		local w = self.Window
		local o = if type(name) == "table" then name else { Name = name, Side = side }
		local section = setmetatable(
			{ Tab = tab, Window = w, Name = o.Name or "", Side = o.Side or "Left", _children = {}, _cleanup = {} },
			C
		)
		section.SectionRef = section
		local index = #tab.Groups + 1
		local holder = if section.Side == "Right" and w._two and tab.Columns ~= 1 then tab.Right else tab.Left
		local root = automatic(V.frame(holder, "Section"))
		section.Root = root
		root.LayoutOrder = index
		root.BackgroundTransparency = 0.1
		w:Paint(root, "BackgroundColor3", "Surface")
		V.round(root, 11)
		w:Paint(V.stroke(root, w.Theme.Border, 0.32), "Color", "Border")
		V.list(root, 0)
		local header = V.button(root, "")
		header.Size = D(1, 0, 0, 43)
		header.Visible = section.Name ~= ""
		header.Selectable = o.Collapsible ~= false
		if o.Icon then
			local pic = w:Icon(header, o.Icon, 16)
			pic.Position = O(14, 13)
			w:Paint(pic, "ImageColor3", "Accent")
		end
		local start = if o.Icon then 38 else 14
		local label = V.label(header, section.Name, 15, true)
		label.Position = O(start, 0)
		label.Size = D(1, -start - 32, 1, 0)
		w:Paint(label, "TextColor3", "Text")
		local arrow = w:Icon(header, "chevron-down", 14)
		arrow.Position = D(1, -28, 0.5, -7)
		arrow.Visible = o.Collapsible ~= false
		local line = mark(w, header)
		line.Position = D(0, 13, 1, -1)
		line.Size = D(1, -26, 0, 1)
		local inner = automatic(V.frame(root, "Inset", D(1, 0, 0, 0)))
		inner.LayoutOrder = 1
		V.pad(inner, 13, 4)
		section.Content = stack(inner, "Rows")
		section._header = header
		section._label = label
		section._inner = inner
		section._arrow = arrow
		function section:SetCollapsed(value)
			self.Collapsed = value
			self._inner.Visible = not value
			line.Visible = not value
			w:Tween(self._arrow, { Rotation = if value then -90 else 0 }, 0.14)
		end
		if o.Collapsible ~= false then
			header.Activated:Connect(function()
				section:SetCollapsed(not section.Collapsed)
			end)
		end
		if o.Collapsed then
			section:SetCollapsed(true)
		end
		function section:Set(value)
			self.Name = value
			label.Text = value
			header.Visible = value ~= ""
		end
		table.insert(tab.Groups, section)
		return section
	end
	C.CreateSection = C.Section
	C.Groupbox = C.Section
	C.CreateGroupbox = C.Section
	function C:SubTabs(spec)
		local owner = self
		if not owner.Content then
			owner = self:Section({ Name = spec.Name or "", Side = spec.Side, Icon = spec.Icon })
		end
		local w = owner.Window
		local head = V.frame(owner.Content, "SubTabs", D(1, 0, 0, 36))
		w._autoId += 1
		head.LayoutOrder = w._autoId * 3
		V.list(head, 4, true)
		local list = {}
		local group = { Tabs = list }
		function group:Tab(name)
			local index = #list + 1
			local panel = setmetatable(
				{
					Name = name,
					Window = w,
					Tab = owner.Tab,
					SectionRef = owner.SectionRef,
					_children = {},
					_cleanup = {},
					_owner = owner,
				},
				C
			)
			panel.Root = stack(owner.Content, "SubPage")
			panel.Content = panel.Root
			panel.Content.LayoutOrder = head.LayoutOrder + 1
			local b = V.button(head, name)
			panel.NavButton = b
			V.round(b, 7)
			b.TextTruncate = Enum.TextTruncate.AtEnd
			b.TextSize = 13
			w:Paint(b, "BackgroundColor3", "Accent")
			table.insert(list, panel)
			table.insert(owner._children, panel)
			for _, p in ipairs(list) do
				p.NavButton.Size = D(1 / index, -4, 0, 30)
			end
			panel._choose = function()
				for _, p in ipairs(list) do
					if p.Destroyed then
						continue
					end
					p.Root.Visible = p == panel
					p.NavButton.BackgroundTransparency = if p == panel then 0.82 else 1
					w:Paint(p.NavButton, "TextColor3", if p == panel then "Accent" else "Muted")
				end
			end
			b.Activated:Connect(panel._choose)
			if index == 1 then
				panel._choose()
			else
				panel.Root.Visible = false
				w:Paint(b, "TextColor3", "Muted")
			end
			return panel
		end
		group.CreateTab = group.Tab
		for _, n in ipairs(spec.Tabs or spec) do
			group:Tab(n)
		end
		return group
	end
	C.CreateSubTabs = C.SubTabs
	function C:Destroy()
		if self.Destroyed then
			return
		end
		self.Destroyed = true
		local w = self.Window
		if self.Tab == self then
			for _, s in ipairs(table.clone(self.Groups)) do
				s:Destroy()
			end
			remove(w.Tabs, self)
			self.NavButton:Destroy()
			if w.Selected == self then
				w.Selected = nil
				w._title.Text = ""
				if w.Tabs[1] then
					w.Tabs[1]:Select()
				end
			end
		else
			for _, obj in ipairs(table.clone(self._children)) do
				obj:Destroy()
			end
			if self._owner then
				remove(self._owner._children, self)
				self.NavButton:Destroy()
			else
				remove(self.Tab.Groups, self)
			end
		end
		self.Root:Destroy()
	end
end
