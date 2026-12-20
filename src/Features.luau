-- VesperUI · client-side overlays. Everything belongs to the window's ScreenGui.
return function(V)
	local Window = V.Window
	local input = game:GetService("UserInputService")
	local run = game:GetService("RunService")
	local textService = game:GetService("TextService")
	local px = UDim2.fromOffset
	local center = Vector2.new(0.5, 0.5)
	local full = UDim2.fromScale(1, 1)
	local white = Color3.new(1, 1, 1)

	local function rect(obj, position, size)
		obj.Position, obj.Size = position, size
		return obj
	end

	local function frame(parent, name, layer)
		return V.new("Frame", {
			Name = name,
			BorderSizePixel = 0,
			BackgroundTransparency = 1,
			Size = full,
			ZIndex = layer or 1,
		}, parent)
	end

	local function surface(w, obj, radius, color)
		obj.BackgroundTransparency = 0
		w:Paint(obj, "BackgroundColor3", color or "Surface")
		V.round(obj, radius)
		local line = V.stroke(obj, w.Theme.Border)
		if line then
			w:Paint(line, "Color", "Border")
		end
		return obj
	end

	local function text(w, parent, value, size, bold, color)
		local label = V.label(parent, tostring(value or ""), size, bold)
		w:Paint(label, "TextColor3", color or "Text")
		label.TextTruncate = Enum.TextTruncate.AtEnd
		return label
	end

	local function action(w, parent, title, primary, callback)
		local button = V.button(parent, title)
		button.TextSize, button.BackgroundTransparency = 13, 0
		button.TextTruncate = Enum.TextTruncate.AtEnd
		V.round(button, 7)
		if primary then
			button.BackgroundColor3 = white
			w:Gradient(button)
			-- A gradient on a TextButton also tints its glyphs. Use a separate label.
			button.Text = ""
			local caption = V.label(button, title, 13, true)
			caption.TextXAlignment = Enum.TextXAlignment.Center
			caption.TextColor3 = Color3.fromRGB(22, 20, 29)
			caption.Size = full
		else
			w:Paint(button, "BackgroundColor3", "Panel")
			w:Paint(button, "TextColor3", "Text")
			V.stroke(button, w.Theme.Border)
		end
		button.Activated:Connect(callback)
		return button
	end

	local function cross(w, parent, callback)
		local close = V.button(parent, "×")
		close.Name, close.TextSize = "Dismiss", 21
		w:Paint(close, "TextColor3", "Muted")
		close.Activated:Connect(callback)
		return close
	end

	local function scroll(parent, name, gap)
		local list = V.new("ScrollingFrame", {
			Name = name,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageTransparency = 0.4,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = px(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
		}, parent)
		V.list(list, gap)
		return list
	end

	local function hideTip(w)
		local f = w._features
		f.tipOwner = nil
		if f.tip then
			f.tip:Destroy()
			f.tip = nil
		end
	end

	function Window:CloseModal()
		local f = self._features
		if not f or not f.shade then
			return
		end
		local old = f.shade
		f.shade, f.keyboard, self.Modal = nil, nil, false
		old:Destroy()
	end

	local function modal(w, name, width, height)
		if w.Minimized then
			w:Restore()
		end
		w:CloseModal()
		hideTip(w)
		local shade = V.button(w.Stage, "")
		shade.Name, shade.ZIndex, shade.Size = name, 50, full
		shade.BackgroundColor3 = Color3.new(0, 0, 0)
		shade.BackgroundTransparency, shade.Active = 0.46, true
		w._features.shade, w.Modal = shade, true
		shade.Activated:Connect(function()
			w:CloseModal()
		end)
		local panel = surface(w, V.button(shade, ""), 14, "Background")
		panel.Name, panel.AnchorPoint, panel.Selectable = "Panel", center, false
		panel.Active, panel.AutoButtonColor = true, false
		rect(panel, UDim2.fromScale(0.5, 0.5), UDim2.new(1, -20, 1, -20))
		V.new("UISizeConstraint", { MaxSize = Vector2.new(width, height) }, panel)
		rect(
			cross(w, panel, function()
				w:CloseModal()
			end),
			UDim2.new(1, -43, 0, 9),
			px(34, 34)
		)
		return panel
	end

	local function heading(w, panel, title)
		return rect(text(w, panel, title, 18, true), px(18, 8), UDim2.new(1, -70, 0, 36))
	end

	local function wrap(label)
		label.TextWrapped = true
		label.TextTruncate = Enum.TextTruncate.None
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.Size = UDim2.new(1, -8, 0, 0)
		return label
	end

	-- Horizontal action lists stay reachable on a phone even with long labels.
	local function actions(w, parent, options, primary, close)
		local bar = V.new("ScrollingFrame", {
			Name = "Actions",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = px(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.X,
		}, parent)
		V.list(bar, 8, true)
		for i, item in ipairs(options) do
			local title = tostring(item.Name or item.Title or "OK")
			local button = action(w, bar, title, i == primary, function()
				close()
				if item.Callback then
					task.spawn(V.safe, item.Callback)
				end
			end)
			button.LayoutOrder = i
			button.Size = px(
				math.clamp(
					textService:GetTextSize(title, 14, Enum.Font.BuilderSansBold, Vector2.new(600, 28)).X + 28,
					68,
					200
				),
				30
			)
		end
		return bar
	end

	function Window:Dialog(options)
		options = options or {}
		local items = options.Actions
		if not items or #items == 0 then
			items = { { Name = "OK" } }
		end
		local message = tostring(options.Content or "")
		local width = math.max(170, math.min(380, self.Stage.AbsoluteSize.X - 75))
		local measured = textService:GetTextSize(message, 15, Enum.Font.BuilderSans, Vector2.new(width, 10000))
		local panel = modal(self, "Dialog", 430, math.clamp(measured.Y + 135, 170, 420))
		heading(self, panel, options.Title or "Vesper")
		local body = rect(scroll(panel, "Content", 0), px(18, 51), UDim2.new(1, -36, 1, -115))
		wrap(text(self, body, message, 14, false, "Muted"))
		local function close()
			if panel.Parent then
				self:CloseModal()
			end
		end
		rect(
			actions(self, panel, items, options.Primary or #items, close),
			UDim2.new(0, 18, 1, -49),
			UDim2.new(1, -36, 0, 36)
		)
		return { Close = close, Instance = panel }
	end

	-- Build the index when the palette opens. Destroyed controls never remain in a permanent index.
	local function searchIndex(w)
		local index = {}
		local function add(name, kind, detail, fn)
			if not name or name == "" then
				return
			end
			local context = detail and kind .. "   ·   " .. detail or kind
			table.insert(
				index,
				{
					name = name,
					context = context,
					title = string.lower(name),
					words = string.lower(name .. " " .. context),
					order = #index + 1,
					run = fn,
				}
			)
		end
		for _, tab in ipairs(w.Tabs) do
			if not tab.Destroyed then
				add(tab.Name, "Tab", nil, function()
					tab:Select()
				end)
			end
		end
		for _, tab in ipairs(w.Tabs) do
			for _, section in ipairs(tab.Groups) do
				if not section.Destroyed then
					add(section.Name, "Section", tab.Name, function()
						tab:Select()
						if section.Destroyed then
							return
						end
						section:SetCollapsed(false)
						task.defer(function()
							if section.Destroyed or w.Destroyed then
								return
							end
							local scrollView = tab.Scroll
							local delta = section.Root.AbsolutePosition.Y - scrollView.AbsolutePosition.Y
							local y = scrollView.CanvasPosition.Y + delta / math.max(w.Scale.Scale, 0.01)
							w:Tween(scrollView, { CanvasPosition = Vector2.new(0, math.max(0, y - 8)) })
						end)
					end)
				end
			end
		end
		for _, e in ipairs(w.Elements) do
			if not e.Destroyed and e.Tab and not e.Tab.Destroyed then
				local section = e.Section
				local function focus()
					if not e.Destroyed then
						e:Focus()
					end
				end
				local path = e.Tab.Name
				if section and section.Name ~= "" then
					path ..= "   /   " .. section.Name
				end
				add(e.Name, "Control", path, focus)
			end
		end
		if w.GetProfiles then
			for _, name in ipairs(w:GetProfiles()) do
				add(name, "Profile", nil, function()
					local ok, err = w:LoadConfig(name)
					w:Notify({
						Title = ok and "Profile loaded" or "Profile unavailable",
						Content = ok and name or err,
						Type = ok and "Success" or "Warning",
					})
				end)
			end
		end
		return index
	end

	function Window:Spotlight()
		local f, index = self._features, searchIndex(self)
		local panel = modal(self, "Spotlight", 495, 426)
		local query = V.new("TextBox", {
			Name = "Search",
			BackgroundTransparency = 1,
			Text = "",
			ClearTextOnFocus = false,
			PlaceholderText = "Search tabs, controls and profiles",
			TextSize = 15,
			Font = Enum.Font.BuilderSansMedium,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, panel)
		self:Paint(query, "TextColor3", "Text")
		self:Paint(query, "PlaceholderColor3", "Muted")
		rect(query, px(44, 7), UDim2.new(1, -96, 0, 38))
		self:Icon(panel, "search", 17).Position = px(16, 18)
		local results = rect(scroll(panel, "Results", 3), px(10, 54), UDim2.new(1, -20, 1, -95))
		local hint = text(self, panel, "↑ ↓  Navigate      Enter  Open      Esc  Close", 12, false, "Muted")
		rect(hint, UDim2.new(0, 18, 1, -35), UDim2.new(1, -36, 0, 31))
		local rows, chosen = {}, 1
		local function selectRow(i, keyboard)
			if not rows[i] then
				return
			end
			if rows[chosen] then
				rows[chosen].button.BackgroundTransparency = 1
			end
			chosen = i
			rows[i].button.BackgroundTransparency = 0.84
			if keyboard then
				local y, top = results.CanvasPosition.Y, (i - 1) * 50
				local bottom = top + 47 - results.AbsoluteWindowSize.Y
				results.CanvasPosition = Vector2.new(0, math.max(0, math.min(top, math.max(y, bottom))))
			end
		end
		local function activate(i)
			if not panel.Parent or not rows[i] then
				return
			end
			local match = rows[i].match
			if match.recent then
				query.Text = match.name
				query:CaptureFocus()
				query.CursorPosition = #query.Text + 1
				return
			end
			local current = query.Text:match("^%s*(.-)%s*$")
			if current ~= "" then
				local old = table.find(f.recent, current)
				if old then
					table.remove(f.recent, old)
				end
				table.insert(f.recent, 1, current)
				if #f.recent > 4 then
					table.remove(f.recent)
				end
			end
			self:CloseModal()
			match.run()
		end
		local function render()
			local needle = query.Text:lower():match("^%s*(.-)%s*$")
			local matches = {}
			if needle == "" then
				for _, value in ipairs(f.recent) do
					table.insert(matches, { name = value, context = "Recent search", recent = true })
				end
			end
			local offset = #matches
			for _, item in ipairs(index) do
				local ok = true
				for word in needle:gmatch("%S+") do
					if not item.words:find(word, 1, true) then
						ok = false
						break
					end
				end
				if ok then
					item.priority = item.title == needle and 0 or (item.title:find(needle, 1, true) or math.huge)
					table.insert(matches, item)
				end
			end
			if needle ~= "" then
				table.sort(matches, function(a, b)
					if a.priority == b.priority then
						return a.order < b.order
					end
					return a.priority < b.priority
				end)
			end
			for _, row in ipairs(rows) do
				row.button:Destroy()
			end
			table.clear(rows)
			results.CanvasPosition = Vector2.zero
			hint.Text = if #matches == 0
				then "No matches"
				elseif #matches > 50 + offset then "First 50 matches   ·   Keep typing to narrow"
				else "↑ ↓  Navigate      Enter  Open      Esc  Close"
			for i = 1, math.min(50 + offset, #matches) do
				local match = matches[i]
				local button = V.button(results, "")
				button.Name, button.LayoutOrder = "Match", i
				button.Size = UDim2.new(1, -5, 0, 47)
				V.round(button, 8)
				self:Paint(button, "BackgroundColor3", "Accent")
				rect(text(self, button, match.name, 14, true), px(12, 4), UDim2.new(1, -24, 0, 21))
				rect(text(self, button, match.context, 12, false, "Muted"), px(12, 24), UDim2.new(1, -24, 0, 18))
				rows[i] = { button = button, match = match }
				button.MouseEnter:Connect(function()
					selectRow(i)
				end)
				button.Activated:Connect(function()
					activate(i)
				end)
			end
			selectRow(1)
		end
		f.keyboard = function(key)
			if #rows == 0 then
				return
			end
			if key == Enum.KeyCode.Up then
				selectRow((chosen - 2) % #rows + 1, true)
			elseif key == Enum.KeyCode.Down then
				selectRow(chosen % #rows + 1, true)
			elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
				activate(chosen)
			end
		end
		query:GetPropertyChangedSignal("Text"):Connect(render)
		query.ReturnPressedFromOnScreenKeyboard:Connect(function()
			activate(chosen)
		end)
		render()
		task.defer(function()
			if panel.Parent then
				query:CaptureFocus()
			end
		end)
	end

	local kinds = {
		Success = { "check-circle", "Success" },
		Warning = { "alert-triangle", "Warning" },
		Error = { "alert-circle", "Error" },
		Information = { "info", "Secondary" },
		Custom = { "bell", "Accent" },
	}

	local function asset(value)
		local id = tostring(value or "")
		if id:match("^%d+$") then
			return "rbxassetid://" .. id
		end
		return id
	end

	local function toastTitle(entry)
		return entry.count == 1 and entry.title or entry.title .. "  ×" .. entry.count
	end

	local function stack(w)
		local f, opts = w._features, w.Options.Notifications or {}
		local corner = tostring(opts.Position or "BottomRight"):lower()
		local left, top = corner:find("left") ~= nil, corner:find("top") ~= nil
		local offset, available = 14, w.Stage.AbsoluteSize.Y
		for i, toast in ipairs(f.toasts) do
			local card = toast.card
			card.AnchorPoint = Vector2.new(left and 0 or 1, top and 0 or 1)
			local visible = i <= (opts.MaxVisible or 3) and (i == 1 or offset + toast.height + 8 <= available)
			card.Visible = visible
			if visible then
				local target =
					UDim2.new(left and 0 or 1, left and 14 or -14, top and 0 or 1, top and offset or -offset)
				if not toast.shown then
					card.Position = target + px(left and -26 or 26, 0)
					toast.shown = true
				end
				w:Tween(card, { Position = target }, 0.19)
				offset += toast.height + 9
			end
		end
	end

	local function removeToast(w, toast)
		local f = w._features
		local i = table.find(f.toasts, toast)
		if not i then
			return
		end
		table.remove(f.toasts, i)
		toast.card:Destroy()
		stack(w)
	end

	local function clearToasts(w)
		local f = w._features
		for _, toast in ipairs(f.toasts) do
			toast.card:Destroy()
		end
		table.clear(f.toasts)
	end

	function Window:ClearNotifications()
		clearToasts(self)
		table.clear(self._features.history)
	end

	function Window:SetDoNotDisturb(enabled)
		self.DoNotDisturb = enabled == true
		if self.DoNotDisturb then
			clearToasts(self)
		end
	end

	function Window:Notify(options)
		if self.Destroyed then
			return
		end
		if type(options) == "string" then
			options = { Content = options }
		end
		options = options or {}
		local f, opts = self._features, self.Options.Notifications or {}
		local title, content = tostring(options.Title or "Vesper"), tostring(options.Content or "")
		local kind, items = options.Type or "Information", options.Actions or {}
		local duration = math.max(0, tonumber(options.Duration or opts.Duration) or 4)
		local function same(entry)
			return entry.title == title
				and entry.content == content
				and entry.kind == kind
				and #items == 0
				and not entry.hasActions
				and options.Group ~= false
				and opts.Group ~= false
		end
		local entry = { title = title, content = content, kind = kind, count = 1, hasActions = #items > 0 }
		for _, toast in ipairs(f.toasts) do
			if same(toast.entry) then
				toast.entry.count += 1
				toast.label.Text = toastTitle(toast.entry)
				toast.duration, toast.remaining = duration, duration
				toast.progress.Visible = duration > 0
				return toast.handle
			end
		end
		table.insert(f.history, 1, entry)
		if #f.history > 50 then
			table.remove(f.history)
		end
		if self.DoNotDisturb or opts.Enabled == false then
			return
		end

		local style = kinds[kind] or kinds.Information
		local width = math.max(170, math.min(340, self.Stage.AbsoluteSize.X - 28))
		local bodyHeight = 0
		if content ~= "" then
			bodyHeight = math.clamp(
				textService:GetTextSize(content, 14, Enum.Font.BuilderSans, Vector2.new(width - 76, 4000)).Y + 5,
				21,
				76
			)
		end
		local height = 48 + bodyHeight + (#items > 0 and 43 or 0)
		local card = surface(self, frame(self.Stage, "Notification", 30), 12, "Background")
		card.Active = true
		card.Size = UDim2.new(1, -28, 0, height)
		V.new("UISizeConstraint", { MaxSize = Vector2.new(340, height) }, card)
		local toast = { entry = entry, card = card, height = height, remaining = duration, duration = duration }
		local function close()
			removeToast(self, toast)
		end
		toast.handle = { Close = close, Dismiss = close, Instance = card }
		rect(cross(self, card, close), UDim2.new(1, -36, 0, 5), px(31, 32))
		local icon = self:Icon(card, options.Icon or style[1], 18)
		icon.Position = px(14, 14)
		if icon:IsA("ImageLabel") then
			self:Paint(icon, "ImageColor3", style[2])
		end
		toast.label = rect(text(self, card, title, 15, true), px(43, 10), UDim2.new(1, -79, 0, 23))
		if bodyHeight > 0 then
			local body =
				rect(text(self, card, content, 13, false, "Muted"), px(43, 33), UDim2.new(1, -61, 0, bodyHeight))
			body.TextYAlignment, body.TextWrapped = Enum.TextYAlignment.Top, true
		end
		if #items > 0 then
			rect(actions(self, card, items, 1, close), px(14, 40 + bodyHeight), UDim2.new(1, -28, 0, 36))
		end
		local track = rect(frame(card, "Lifetime"), UDim2.new(0, 12, 1, -3), UDim2.new(1, -24, 0, 2))
		toast.progress = frame(track, "Remaining")
		toast.progress.Visible, toast.progress.BackgroundTransparency = duration > 0, 0
		self:Paint(toast.progress, "BackgroundColor3", style[2])
		card.MouseEnter:Connect(function()
			toast.hovered = true
		end)
		card.MouseLeave:Connect(function()
			toast.hovered = false
		end)
		-- Keep the queue bounded even when the caller sends permanent notices in a loop.
		table.insert(f.toasts, 1, toast)
		if #f.toasts > 12 then
			table.remove(f.toasts).card:Destroy()
		end
		stack(self)
		if options.SoundId then
			local sound = V.new("Sound", { SoundId = asset(options.SoundId), Volume = 0.4 }, card)
			sound:Play()
		end
		return toast.handle
	end

	function Window:NotificationHistory()
		local panel = modal(self, "History", 455, 440)
		heading(self, panel, "Notifications")
		local feed = rect(scroll(panel, "History", 7), px(16, 54), UDim2.new(1, -32, 1, -118))
		local history = self._features.history
		if #history == 0 then
			wrap(text(self, feed, "No notifications yet.", 14, false, "Muted"))
		end
		for i, entry in ipairs(history) do
			local row = surface(self, frame(feed, "Message"), 8)
			row.LayoutOrder, row.Size, row.AutomaticSize = i, UDim2.new(1, -6, 0, 0), Enum.AutomaticSize.Y
			V.pad(row, 12, 10)
			V.list(row, 4)
			local style = kinds[entry.kind] or kinds.Information
			wrap(text(self, row, toastTitle(entry), 14, true, style[2])).LayoutOrder = 1
			if entry.content ~= "" then
				wrap(text(self, row, entry.content, 13, false, "Muted")).LayoutOrder = 2
			end
		end
		local function dndName()
			return self.DoNotDisturb and "Resume alerts" or "Do not disturb"
		end
		local dnd
		dnd = action(self, panel, dndName(), false, function()
			self:SetDoNotDisturb(not self.DoNotDisturb)
			if self._syncSettings then
				self._syncSettings()
			end
			self:ConfigChanged()
			dnd.Text = dndName()
		end)
		rect(dnd, UDim2.new(0, 16, 1, -49), UDim2.new(0.57, -21, 0, 32))
		local clear = action(self, panel, "Clear all", false, function()
			self:ClearNotifications()
			self:NotificationHistory()
		end)
		rect(clear, UDim2.new(0.57, 5, 1, -49), UDim2.new(0.43, -21, 0, 32))
	end

	function Window:Tooltip(obj, tip)
		local w = self
		local function leave()
			if w._features and w._features.tipOwner == obj then
				hideTip(w)
			end
		end
		local enter = obj.MouseEnter:Connect(function()
			if not w._features or w.Modal or w.Minimized then
				return
			end
			hideTip(w)
			local f = w._features
			f.tipOwner = obj
			task.delay(0.42, function()
				if w.Destroyed or f.tipOwner ~= obj or f.tip or not obj.Parent then
					return
				end
				local message = if type(tip) == "function" then V.safe(tip) else tip
				if not message or message == "" or w.Destroyed or f.tipOwner ~= obj then
					return
				end
				local bounds = w.Stage.AbsoluteSize
				local size = textService:GetTextSize(
					tostring(message),
					13,
					Enum.Font.BuilderSans,
					Vector2.new(math.clamp(bounds.X - 50, 80, 260), 2000)
				)
				local width, height = size.X + 24, math.min(size.Y + 17, bounds.Y - 12)
				local anchor = obj.AbsolutePosition - w.Stage.AbsolutePosition
				local x = anchor.X + (obj.AbsoluteSize.X - width) / 2
				local y = anchor.Y - height - 7
				if y < 6 then
					y = anchor.Y + obj.AbsoluteSize.Y + 7
				end
				x = math.clamp(x, 6, math.max(6, bounds.X - width - 6))
				y = math.clamp(y, 6, math.max(6, bounds.Y - height - 6))
				local bubble = surface(w, frame(w.Stage, "Tooltip", 45), 7)
				f.tip = rect(bubble, px(x, y), px(width, height))
				local label = text(w, bubble, message, 13)
				label.TextWrapped = true
				rect(label, px(10, 0), UDim2.new(1, -20, 1, 0))
			end)
		end)
		local exit = obj.MouseLeave:Connect(leave)
		local gone = obj.Destroying:Connect(leave)
		return function()
			leave()
			enter:Disconnect()
			exit:Disconnect()
			gone:Disconnect()
		end
	end

	-- Positions are pixels in the safe-area Stage, independent of window scale and GUI inset.
	local function logoPoint(w, point, snap)
		local size, pad = w.Stage.AbsoluteSize, w._features.logoSize / 2 + 10
		local margin = Vector2.new(math.min(size.X / 2, pad), math.min(size.Y / 2, pad))
		local max = size - margin
		local x = math.clamp(point.X, margin.X, max.X)
		local y = math.clamp(point.Y, margin.Y, max.Y)
		if snap then
			local distance = math.min(x - margin.X, max.X - x, y - margin.Y, max.Y - y)
			if distance == x - margin.X then
				x = margin.X
			elseif distance == max.X - x then
				x = max.X
			elseif distance == y - margin.Y then
				y = margin.Y
			else
				y = max.Y
			end
		end
		return Vector2.new(x, y)
	end

	local function positionLogo(w, point, animate)
		local f = w._features
		if f.snap then
			f.snap:Cancel()
			f.snap = nil
		end
		w.LogoPosition = point
		local target = px(point.X, point.Y)
		if animate then
			f.snap = w:Tween(f.launcher, { Position = target }, 0.2)
		else
			f.launcher.Position = target
		end
	end

	local function initLogo(w)
		local f, opts = w._features, w.Options.Minimize.Logo
		local size = math.clamp(tonumber(opts.Size) or 48, 32, 112)
		local radius = opts.Shape == "Circle" and size / 2 or math.round(size * 0.24)
		local idle = math.clamp(tonumber(opts.IdleTransparency) or 0.4, 0, 0.85)
		f.logoSize = size
		local launcher = V.new("CanvasGroup", {
			Name = "RestoreVesper",
			AnchorPoint = center,
			BackgroundTransparency = 1,
			Visible = false,
			Size = px(size + 22, size + 22),
			ZIndex = 20,
		}, w.Stage)
		f.launcher = launcher
		local scale = V.new("UIScale", { Scale = 1 }, launcher)
		f.logoScale = scale
		if opts.Glow then
			for i = 3, 1, -1 do
				local glow = frame(launcher, "Halo")
				glow.BackgroundTransparency = 0.91 + i * 0.022
				w:Paint(glow, "BackgroundColor3", "Accent")
				rect(glow, px(11 - i * 3, 11 - i * 3), px(size + i * 6, size + i * 6))
				V.round(glow, radius + i * 3)
			end
		end
		local button = rect(V.button(launcher, ""), px(11, 11), px(size, size))
		button.Name, button.BackgroundTransparency = "Restore", 0
		w:Paint(button, "BackgroundColor3", "Background")
		V.round(button, radius)
		local rim = V.stroke(button, white, 0.32)
		w:Gradient(rim)
		local markSize = math.floor(size * 0.63)
		local mark
		if opts.Image and opts.Image ~= "" then
			mark = V.new("ImageLabel", {
				Size = px(markSize, markSize),
				BackgroundTransparency = 1,
				Image = asset(opts.Image),
				ScaleType = Enum.ScaleType.Fit,
			}, button)
		else
			mark = w:Logo(button, markSize)
		end
		mark.AnchorPoint, mark.Position = center, UDim2.fromScale(0.5, 0.5)
		local function highlight(active)
			w:Tween(launcher, { GroupTransparency = active and 0 or idle }, 0.14)
			w:Tween(scale, { Scale = active and 1.06 or 1 }, 0.14)
		end
		button.MouseEnter:Connect(function()
			highlight(true)
		end)
		button.MouseLeave:Connect(function()
			if not f.drag then
				highlight(false)
			end
		end)
		button.InputBegan:Connect(function(event)
			local kind = event.UserInputType
			if f.drag or (kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1) then
				return
			end
			local origin = launcher.AbsolutePosition + launcher.AbsoluteSize / 2 - w.Stage.AbsolutePosition
			f.drag = { event = event, start = event.Position, origin = origin }
			highlight(true)
		end)
		w:Connect(input.InputChanged, function(event)
			local drag = f.drag
			if not drag or not opts.Draggable then
				return
			end
			local mouse = drag.event.UserInputType == Enum.UserInputType.MouseButton1
			if event ~= drag.event and not (mouse and event.UserInputType == Enum.UserInputType.MouseMovement) then
				return
			end
			local delta = event.Position - drag.start
			if not drag.moved and delta.Magnitude < 6 then
				return
			end
			drag.moved = true
			positionLogo(w, logoPoint(w, drag.origin + Vector2.new(delta.X, delta.Y), false), false)
		end)
		local function finish(cancel)
			local drag = f.drag
			if not drag then
				return
			end
			f.drag = nil
			highlight(false)
			if drag.moved then
				positionLogo(w, logoPoint(w, w.LogoPosition, opts.SnapToEdge), true)
				if w.Options.Minimize.RememberPosition then
					w:ConfigChanged()
				end
			elseif not cancel then
				w:Restore()
			end
		end
		w:Connect(input.InputEnded, function(event)
			local drag = f.drag
			if not drag then
				return
			end
			if
				event == drag.event
				or (
					drag.event.UserInputType == Enum.UserInputType.MouseButton1
					and event.UserInputType == Enum.UserInputType.MouseButton1
				)
			then
				finish(event.UserInputState == Enum.UserInputState.Cancel)
			end
		end)
		w:Connect(input.WindowFocusReleased, function()
			finish(true)
		end)
		button.Activated:Connect(function(event)
			if event and event.KeyCode == Enum.KeyCode.ButtonA then
				w:Restore()
			end
		end)
	end

	local function stopTransition(w)
		local f = w._features
		if f.windowTween then
			f.windowTween:Cancel()
			f.scaleTween:Cancel()
			f.windowTween, f.scaleTween = nil, nil
		end
	end

	function Window:Minimize()
		if self.Destroyed or self.Minimized or not self.Options.Minimize.Enabled then
			return
		end
		self:CloseModal()
		hideTip(self)
		stopTransition(self)
		local f, options = self._features, self.Options.Minimize
		self:Layout()
		f.normalPosition, f.normalScale = self.Root.Position, self.Scale.Scale
		self.Minimized, self.Blur.Enabled = true, false
		local point = options.RememberPosition and self.LogoPosition
			or Vector2.new(0, self.Stage.AbsoluteSize.Y / 2)
		positionLogo(self, logoPoint(self, point, options.Logo.SnapToEdge), false)
		f.launcher.GroupTransparency = math.clamp(options.Logo.IdleTransparency, 0, 0.85)
		f.launcher.Visible, f.logoScale.Scale = true, 0.75
		self:Tween(f.logoScale, { Scale = 1 }, 0.24)
		f.scaleTween = self:Tween(self.Scale, { Scale = 0.12 }, 0.2)
		f.windowTween = self:Tween(self.Root, { GroupTransparency = 1, Position = f.launcher.Position }, 0.2)
		local tween = f.windowTween
		local function hidden()
			if not self.Destroyed and self.Minimized and f.windowTween == tween then
				self.Root.Visible = false
				self.Root.Position, self.Scale.Scale = f.normalPosition, f.normalScale
			end
		end
		if tween.PlaybackState == Enum.PlaybackState.Completed then
			hidden()
		else
			tween.Completed:Once(hidden)
		end
	end

	function Window:Restore()
		if self.Destroyed or not self.Minimized then
			return
		end
		local f = self._features
		stopTransition(self)
		self.Minimized, f.drag = false, nil
		f.launcher.Visible = false
		self.Root.Position, self.Scale.Scale = f.normalPosition, f.normalScale
		self:Layout()
		local target, scale = self.Root.Position, self.Scale.Scale
		self.Root.Position, self.Root.GroupTransparency = f.launcher.Position, 1
		self.Scale.Scale, self.Root.Visible = 0.12, true
		self.Blur.Enabled = self.Options.Appearance.Blur > 0
		f.scaleTween = self:Tween(self.Scale, { Scale = scale }, 0.22)
		f.windowTween = self:Tween(self.Root, { Position = target, GroupTransparency = 0 }, 0.22)
	end

	local function loading(w)
		local options, motion = w.Options.Loading, w.Options.Motion
		if not options.Enabled or motion.ReducedMotion or not motion.Enabled then
			return
		end
		local seconds = math.clamp(tonumber(options.Duration) or 1.15, 0.2, 10)
		local panel = modal(w, "Loading", 340, 188)
		local mark = w:Logo(panel, 47)
		mark.AnchorPoint, mark.Position = center, UDim2.fromScale(0.5, 0.27)
		local scale = V.new("UIScale", { Scale = 0.55 }, mark)
		w:Tween(scale, { Scale = 1 }, 0.45)
		local title = text(w, panel, options.Title or w.Options.Name, 21, true)
		rect(title, UDim2.new(0, 16, 0.52, -12), UDim2.new(1, -32, 0, 26))
		title.TextXAlignment = Enum.TextXAlignment.Center
		local subtitle = text(w, panel, options.Subtitle, 13, false, "Muted")
		rect(subtitle, UDim2.new(0, 16, 0.67, -10), UDim2.new(1, -32, 0, 21))
		subtitle.TextXAlignment = Enum.TextXAlignment.Center
		local track = rect(frame(panel, "Track"), UDim2.new(0, 38, 0.84, 0), UDim2.new(1, -76, 0, 4))
		track.BackgroundTransparency = 0
		w:Paint(track, "BackgroundColor3", "Border")
		V.round(track, 3)
		local bar = frame(track, "Progress")
		bar.BackgroundTransparency, bar.BackgroundColor3, bar.Size = 0, white, UDim2.fromScale(0, 1)
		V.round(bar, 3)
		w:Gradient(bar)
		w:Tween(bar, { Size = full }, seconds)
		task.delay(seconds / math.max(0.1, motion.Speed), function()
			if not w.Destroyed and panel.Parent then
				w:CloseModal()
			end
		end)
	end

	function Window:InitFeatures()
		local w = self
		local f = { history = {}, toasts = {}, recent = {} }
		w._features = f
		w.DoNotDisturb = w.Options.Notifications.DoNotDisturb == true
		initLogo(w)
		w:Connect(w.Stage:GetPropertyChangedSignal("AbsoluteSize"), function()
			hideTip(w)
			if w.LogoPosition then
				positionLogo(w, logoPoint(w, w.LogoPosition, w.Options.Minimize.Logo.SnapToEdge), false)
			end
			if #f.toasts > 0 then
				stack(w)
			end
		end)
		w:Connect(input.InputBegan, function(event, processed)
			hideTip(w)
			if w.Capturing or (V.Active and V.Active ~= w) then
				return
			end
			local key = event.KeyCode
			if f.shade then
				if key == Enum.KeyCode.Escape then
					w:CloseModal()
				elseif f.keyboard then
					f.keyboard(key)
				end
				return
			end
			if processed or w.Modal or input:GetFocusedTextBox() or not w.Options.Features.Spotlight then
				return
			end
			if
				key == Enum.KeyCode.K
				and (input:IsKeyDown(Enum.KeyCode.LeftControl) or input:IsKeyDown(Enum.KeyCode.RightControl))
			then
				w:Spotlight()
			end
		end)
		w:Connect(run.Heartbeat, function(dt)
			if #f.toasts == 0 or w.Modal then
				return
			end
			for i = #f.toasts, 1, -1 do
				local toast = f.toasts[i]
				if toast.duration > 0 and toast.card.Visible and not toast.hovered then
					toast.remaining -= dt
					if toast.remaining <= 0 then
						removeToast(w, toast)
					else
						toast.progress.Size = UDim2.fromScale(toast.remaining / toast.duration, 1)
					end
				end
			end
		end)
		w:Cleanup(function()
			hideTip(w)
			stopTransition(w)
			w:CloseModal()
			table.clear(f.toasts)
			table.clear(f.history)
		end)
		loading(w)
	end

	Window.Notification = Window.Notify
	for _, name in ipairs({
		"Notify",
		"Notification",
		"NotificationHistory",
		"ClearNotifications",
		"SetDoNotDisturb",
		"Spotlight",
		"Dialog",
		"CloseModal",
		"Tooltip",
	}) do
		V[name] = function(_, ...)
			local active = V.Active
			if active and not active.Destroyed then
				return active[name](active, ...)
			end
			return nil
		end
	end
end
