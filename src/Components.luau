-- Stateful controls for VesperUI. Only client-side Roblox services are used.
local Input = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Gui = game:GetService("GuiService")
local dim, offset = UDim2.new, UDim2.fromOffset
local white = Color3.new(1, 1, 1)
local center = Vector2.new(0.5, 0.5)

local function options(spec, callback)
	local o = if type(spec) == "table" then table.clone(spec) else { Name = spec }
	if type(callback) == "string" then
		o.Flag = callback
	end
	if type(callback) == "function" then
		o.Callback = callback
	end
	if o.Default == nil then
		for _, key in { "Value", "CurrentValue", "CurrentOption", "CurrentBind", "CurrentColor", "Color" } do
			if o[key] ~= nil then
				o.Default = o[key]
				break
			end
		end
	end
	return o
end

local function finite(value, fallback)
	local n = tonumber(value)
	return if n and math.abs(n) < math.huge then n else fallback
end

local function cleanText(value, limit)
	local text = tostring(value or "")
	if not utf8.len(text) then
		return ""
	end
	local cut = utf8.offset(text, limit + 1)
	return if cut then text:sub(1, cut - 1) else text
end

local function right(object, width, height)
	object.AnchorPoint = Vector2.new(1, 0.5)
	object.Position = dim(1, 0, 0.5, 0)
	object.Size = offset(width, height)
	return object
end

local function accessible(e)
	return not e.Destroyed and not e.Disabled
end

-- One drag owns only its initiating touch or mouse button. Scrolling is restored
-- when that pointer ends, the view loses focus, or its control is removed.
local function drag(e, hit, move)
	local pointer, scroller
	local function stop()
		if scroller and scroller.Parent then
			scroller.ScrollingEnabled = true
		end
		scroller, pointer = nil, nil
	end
	local function update(input, begin)
		if not accessible(e) then
			stop()
			return
		end
		local size, pos =
			hit.AbsoluteSize, input.Position - Vector3.new(hit.AbsolutePosition.X, hit.AbsolutePosition.Y, 0)
		if size.X > 0 and size.Y > 0 then
			move(math.clamp(pos.X / size.X, 0, 1), math.clamp(pos.Y / size.Y, 0, 1), begin)
		end
	end
	hit.InputBegan:Connect(function(input)
		if pointer or not accessible(e) then
			return
		end
		local touch = input.UserInputType == Enum.UserInputType.Touch
		if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		pointer = input
		if touch then
			local scroll = hit:FindFirstAncestorWhichIsA("ScrollingFrame")
			if scroll and scroll.ScrollingEnabled then
				scroller = scroll
				scroll.ScrollingEnabled = false
			end
		end
		update(input, true)
	end)
	e:Connect(Input.InputChanged, function(input)
		if not pointer then
			return
		end
		if
			input == pointer
			or (
				input.UserInputType == Enum.UserInputType.MouseMovement
				and pointer.UserInputType == Enum.UserInputType.MouseButton1
			)
		then
			update(input, false)
		end
	end)
	e:Connect(Input.InputEnded, function(input)
		if
			pointer
			and (
				pointer == input
				or (
					input.UserInputType == Enum.UserInputType.MouseButton1
					and pointer.UserInputType == input.UserInputType
				)
			)
		then
			stop()
		end
	end)
	e:Connect(Input.WindowFocusReleased, stop)
	e:OnDestroy(stop)
end

return function(V)
	local Container = V.Container
	local function frame(parent, width, height)
		return V.new("Frame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = dim(width, 0, 0, height),
		}, parent)
	end
	local function box(e, object, radius)
		object.BackgroundTransparency = 0.28
		object.BorderSizePixel = 0
		e.Window:Paint(object, "BackgroundColor3", "Surface")
		e.Window:Paint(object, "TextColor3", "Text")
		object.TextSize = 13
		object.TextTruncate = Enum.TextTruncate.AtEnd
		V.round(object, radius or 6)
		local border = V.stroke(object, e.Window.Theme.Border, 0.4)
		e.Window:Paint(border, "Color", "Border")
		return object
	end
	local function entry(e, parent, placeholder)
		local field = box(
			e,
			V.new("TextBox", {
				Text = "",
				PlaceholderText = placeholder,
				ClearTextOnFocus = false,
				Font = Enum.Font.BuilderSansMedium,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = dim(1, 0, 0, 30),
			}, parent)
		)
		e.Window:Paint(field, "PlaceholderColor3", "Muted")
		V.pad(field, 8, 0)
		return field
	end
	local function hitArea(e, parent, action)
		local hit = V.button(parent, "")
		hit.Size = UDim2.fromScale(1, 1)
		hit.BackgroundTransparency = 1
		if action then
			hit.Activated:Connect(function()
				if accessible(e) then
					action()
				end
			end)
		end
		return hit
	end
	local function switch(self, o, check)
		local e = self:_element(if check then "Checkbox" else "Toggle", o, false)
		local w = e.Window
		local width, radius = if check then 18 else 33, if check then 5 else 10
		e:Reserve(width + 10)
		local rail = right(frame(e.Header, 0, 0), width, 18)
		rail.BackgroundTransparency = 0.7
		w:Paint(rail, "BackgroundColor3", "Muted")
		local railRound = V.round(rail, radius)
		local fill = frame(rail, 1, 18)
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = white
		local fillRound = V.round(fill, radius)
		w:Gradient(fill)
		local knob, knobRound
		if check then
			for i, angle in { 45, -45 } do
				local tick = frame(fill, 0, 2)
				tick.Size = offset(if i == 1 then 6 else 10, 2)
				tick.AnchorPoint = center
				tick.Position = offset(if i == 1 then 6 else 11, if i == 1 then 10 else 9)
				tick.Rotation = angle
				tick.BackgroundTransparency = 0
				w:Paint(tick, "BackgroundColor3", "Background")
			end
		else
			knob = frame(rail, 0, 12)
			knob.Size, knob.Position = offset(12, 12), offset(3, 3)
			knob.BackgroundTransparency = 0
			knobRound = V.round(knob, 6)
		end
		function e:Restyle()
			if not knob then
				return
			end
			local square = (w.Options.Appearance or {}).ToggleStyle == "Square"
			railRound.CornerRadius = UDim.new(0, if square then 4 else 10)
			fillRound.CornerRadius = railRound.CornerRadius
			knobRound.CornerRadius = UDim.new(0, if square then 3 else 6)
		end
		e:Restyle()
		if o.Keybind then
			local key = if type(o.Keybind) == "table" then o.Keybind.Key or o.Keybind.Default else o.Keybind
			local text = if typeof(key) == "EnumItem" then key.Name else tostring(key)
			local hintWidth = math.clamp(#text * 7, 11, 53)
			local hint = right(V.label(e.Header, text, 11, false), hintWidth, 20)
			hint.Position = dim(1, -width - 8, 0.5, 0)
			hint.TextXAlignment = Enum.TextXAlignment.Right
			hint.TextTruncate = Enum.TextTruncate.AtEnd
			w:Paint(hint, "TextColor3", "Muted")
			e:Reserve(width + hintWidth + 12)
			e:OnDestroy(w:Bind(key, function()
				if accessible(e) then
					e:Set(not e:Get())
				end
			end))
		end
		hitArea(e, e.Header, function()
			e:Set(not e:Get())
		end)
		e.Normalize = function(value)
			return value == true
		end
		e.Render = function(on)
			fill.Visible = on
			if knob then
				w:Tween(
					knob,
					{
						Position = offset(if on then 18 else 3, 3),
						BackgroundColor3 = if on then w.Theme.Background else w.Theme.Text,
					},
					0.13
				)
			end
		end
		return e:Ready()
	end
	function Container:Toggle(spec, a, callback)
		if type(a) == "boolean" then
			return switch(self, { Name = spec, Default = a, Callback = callback }, false)
		end
		return switch(self, options(spec, a), false)
	end
	function Container:Checkbox(spec, a, callback)
		if type(a) == "boolean" then
			return switch(self, { Name = spec, Default = a, Callback = callback }, true)
		end
		if type(spec) == "table" and spec.Options then
			return self:CheckboxGroup(spec, a)
		end
		return switch(self, options(spec, a), true)
	end
	function Container:Button(spec, callback)
		local o = options(spec, callback)
		o.Flag = nil
		local e = self:_element("Button", o, false)
		local w = e.Window
		local full = not (o.Description or o.Desc or o.Text)
		local button = V.button(e.Header, if full then (o.Name or o.Title or "Button") else (o.Text or "Run"))
		if full then
			e.Label.Visible = false
			button.Size, button.Position = dim(1, 0, 0, 33), dim(0, 0, 0.5, 0)
			button.AnchorPoint = Vector2.new(0, 0.5)
		else
			e:Reserve(94)
			right(button, 86, 29)
		end
		button.TextSize, button.Font = 13, Enum.Font.BuilderSansBold
		button.TextTruncate = Enum.TextTruncate.AtEnd
		button.BackgroundTransparency, button.BackgroundColor3 = 0, white
		V.round(button, 7)
		w:Gradient(button)
		w:Paint(button, "TextColor3", "Background")
		if full then
			local function alignIcon()
				local icon = e._icon
				if not icon then
					return
				end
				icon.Parent = button
				local textWidth = button.TextBounds.X / math.max(0.01, w.Scale.Scale)
				local x = -math.floor(textWidth / 2) - 20
				icon.Position = dim(0.5, x, 0.5, 0)
				icon.Visible = button.AbsoluteSize.X > button.TextBounds.X + 48 * w.Scale.Scale
				w:Paint(icon, "ImageColor3", "Background")
			end
			local setIcon = e.SetIcon
			function e:SetIcon(name)
				setIcon(self, name)
				alignIcon()
				return self
			end
			button:GetPropertyChangedSignal("TextBounds"):Connect(alignIcon)
			button:GetPropertyChangedSignal("AbsoluteSize"):Connect(alignIcon)
			alignIcon()
		end
		button.MouseEnter:Connect(function()
			w:Tween(button, { BackgroundTransparency = 0.1 }, 0.1)
		end)
		button.MouseLeave:Connect(function()
			w:Tween(button, { BackgroundTransparency = 0 }, 0.1)
		end)
		function e:SetLoading(state)
			self.Loading = state == true
			button.Text = if self.Loading
				then o.LoadingText or "Working…"
				else (if full then self.Settings.Name or self.Settings.Title or "Button" else o.Text or "Run")
			return self
		end
		local function run()
			if not accessible(e) or e.Loading then
				return
			end
			e:SetLoading(true)
			e:Fire()
			if not e.Destroyed then
				e:SetLoading(false)
			end
		end
		button.Activated:Connect(function()
			if not accessible(e) or e.Loading then
				return
			end
			local confirm = o.Confirm or o.Confirmation
			if confirm then
				w:Dialog({
					Title = o.Name or o.Title,
					Content = if type(confirm) == "string" then confirm else "Continue?",
					Actions = { { Name = "Cancel" }, { Name = "Confirm", Callback = run } },
				})
			else
				run()
			end
		end)
		e.Render = function()
			e:SetLoading(e.Loading or o.Loading)
		end
		return e:Ready()
	end

	local function slider(self, o, dual)
		local range = o.Range or {}
		local lo, hi = finite(o.Min or range[1], 0), finite(o.Max or range[2], 100)
		assert(hi > lo, "Slider requires Max > Min")
		local step = finite(o.Step or o.Increment, 1)
		assert(step > 0, "Slider step must be positive")
		local format = "%."
			.. math.clamp(math.floor(o.Decimals or o.Precision or #(tostring(step):match("%.(%d+)") or "")), 0, 8)
			.. "f"
		local function snap(v)
			v = math.clamp(finite(v, lo), lo, hi)
			if v == hi then
				return hi
			end
			return math.clamp(lo + math.round((v - lo) / step) * step, lo, hi)
		end
		local e = self:_element(if dual then "RangeSlider" else "Slider", o, if dual then { lo, hi } else lo)
		local w = e.Window
		local width = if dual then 109 else 65
		e:Reserve(width + 4)
		local field = right(entry(e, e.Header, ""), width, 27)
		field.TextXAlignment = Enum.TextXAlignment.Right
		field.BackgroundTransparency = 1
		local outline = field:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Enabled = false
		end
		local padding = field:FindFirstChildOfClass("UIPadding")
		if padding then
			padding.PaddingRight = UDim.new(0, 0)
		end
		w:Paint(field, "TextColor3", "Accent")
		local holder = frame(e:Body(), 1, 25)
		local rail = frame(holder, 1, 4)
		rail.Size, rail.Position = dim(1, -12, 0, 4), offset(6, 7)
		rail.BackgroundTransparency = 0.83
		w:Paint(rail, "BackgroundColor3", "Muted")
		V.round(rail, 2)
		local fill = frame(rail, 1, 4)
		fill.BackgroundTransparency, fill.BackgroundColor3 = 0, white
		w:Gradient(fill)
		V.round(fill, 2)
		local handles = {}
		for i = 1, if dual then 2 else 1 do
			local knob = frame(rail, 0, 12)
			knob.AnchorPoint, knob.Size = center, offset(12, 12)
			knob.BackgroundTransparency, knob.BackgroundColor3 = 0, white
			V.round(knob, 6)
			local border = V.stroke(knob, w.Theme.Accent, 0.75)
			border.Thickness = 3
			w:Paint(border, "Color", "Accent")
			handles[i] = knob
		end
		local active = 1
		e.Normalize = function(value)
			if not dual then
				return snap(value)
			end
			local pair = if type(value) == "table" then value else {}
			local a, b = snap(pair[1] or pair.Min), snap(pair[2] or pair.Max or hi)
			return { math.min(a, b), math.max(a, b) }
		end
		local function readable(value: any)
			return if dual
				then string.format(format, value[1]) .. " – " .. string.format(format, value[2])
				else string.format(format, value)
		end
		e.Render = function(value)
			local a, b = lo, value
			if dual then
				a, b = value[1], value[2]
			end
			local x, y = (a - lo) / (hi - lo), (b - lo) / (hi - lo)
			fill.Position, fill.Size = dim(x, 0, 0, 0), dim(y - x, 0, 1, 0)
			handles[1].Position = dim(if dual then x else y, 0, 0.5, 0)
			if dual then
				handles[2].Position = dim(y, 0, 0.5, 0)
			end
			if not field:IsFocused() then
				field.Text = readable(value) .. (o.Suffix or o.Unit or "")
			end
		end
		field.Focused:Connect(function()
			field.Text = readable(e:Get())
			field.CursorPosition, field.SelectionStart = #field.Text + 1, 1
		end)
		field.FocusLost:Connect(function()
			local a, b = field.Text:match("^%s*([+-]?[%d%.]+)%s*[,–%s]+%s*([+-]?[%d%.]+)%s*$")
			if accessible(e) then
				if not dual and tonumber(field.Text) then
					e:Set(tonumber(field.Text))
				elseif dual and tonumber(a) and tonumber(b) then
					e:Set({ tonumber(a), tonumber(b) })
				end
			end
			if not e.Destroyed then
				e.Render(e:Get())
			end
		end)
		local function change(v, begin)
			if not dual then
				if snap(v) ~= e:Get() then
					e:Set(v)
				end
				return
			end
			local pair = table.clone(e:Get())
			if begin then
				active = if v < (pair[1] + pair[2]) / 2 then 1 else 2
			end
			local n = if active == 1 then math.min(snap(v), pair[2]) else math.max(snap(v), pair[1])
			if n ~= pair[active] then
				pair[active] = n
				e:Set(pair)
			end
		end
		local hit = hitArea(e, holder)
		drag(e, hit, function(x, _, begin)
			local inset = (hit.AbsoluteSize.X - rail.AbsoluteSize.X) / 2
			local pos = (x * hit.AbsoluteSize.X - inset) / math.max(1, rail.AbsoluteSize.X)
			change(lo + pos * (hi - lo), begin)
		end)
		e:Connect(Input.InputBegan, function(input)
			if Gui.SelectedObject ~= hit or not accessible(e) or Input:GetFocusedTextBox() then
				return
			end
			local key = input.KeyCode
			if dual and key == Enum.KeyCode.ButtonA then
				active = 3 - active
			end
			local left = key == Enum.KeyCode.Left or key == Enum.KeyCode.DPadLeft
			if left or key == Enum.KeyCode.Right or key == Enum.KeyCode.DPadRight then
				change((if dual then e:Get()[active] else e:Get()) + (if left then -step else step), false)
			end
		end)
		return e:Ready()
	end
	function Container:Slider(spec, a, b, value, callback)
		if type(a) == "number" then
			return slider(self, { Name = spec, Min = a, Max = b, Default = value, Callback = callback }, false)
		end
		return slider(self, options(spec, a), false)
	end
	function Container:RangeSlider(spec, a, b, value, callback)
		if type(a) == "number" then
			return slider(self, { Name = spec, Min = a, Max = b, Default = value, Callback = callback }, true)
		end
		return slider(self, options(spec, a), true)
	end

	function Container:Input(spec, a, callback)
		local o = options(spec, a)
		if type(spec) == "string" and type(a) == "string" then
			o.Flag, o.Default, o.Callback = nil, a, callback
		end
		local e = self:_element("Input", o, "")
		local field =
			entry(e, if o.Multiline then e:Body() else e.Header, o.Placeholder or o.PlaceholderText or "")
		if o.Multiline then
			field.Size, field.MultiLine, field.TextWrapped = dim(1, 0, 0, o.Height or 84), true, true
			field.TextYAlignment, field.TextTruncate = Enum.TextYAlignment.Top, Enum.TextTruncate.None
		else
			local width = o.Width or 114
			right(field, width, 29)
			e:Reserve(width + 8)
		end
		local max = math.max(0, math.floor(finite(o.MaxLength or o.MaxCharacters, 8192)))
		local function normalize(value)
			local text = cleanText(value, max)
			if o.Numeric and text ~= "" and not finite(text) then
				return nil
			end
			local validate = o.Validate or o.Validator
			if validate then
				local ok, valid = pcall(validate, text)
				if not ok or not valid then
					return nil
				end
			end
			return text
		end
		local last, updating = "", false
		e.Normalize = function(v)
			return normalize(v) or last
		end
		e.Render = function(value)
			last = value
			if value ~= field.Text then
				updating = true
				field.Text = value
				updating = false
			end
		end
		field:GetPropertyChangedSignal("Text"):Connect(function()
			if updating or not accessible(e) then
				return
			end
			local text = cleanText(field.Text, max)
			if text ~= field.Text then
				updating = true
				field.Text = text
				updating = false
			end
			if o.Live and not o.Enter and normalize(text) and last ~= text then
				e:Set(text)
			end
		end)
		field.FocusLost:Connect(function(enter)
			if not accessible(e) then
				return
			end
			local value = normalize(field.Text)
			if (not o.Enter or enter) and value and value ~= last then
				e:Set(value)
			else
				e.Render(last)
			end
		end)
		e.TextBox = field
		return e:Ready()
	end

	local function choice(self, kind, o)
		local players = kind == "PlayerSelector"
		local grouped = kind == "CheckboxGroup"
		local segmented = kind == "Segmented"
		local inline = grouped or segmented
		local multi = not segmented and (grouped or o.Multi or o.Multiple or o.MultipleOptions or o.MultiSelect)
		local function usernames(leaving)
			local names = {}
			for _, player in Players:GetPlayers() do
				if player ~= leaving and not (o.ExcludeLocal and player == Players.LocalPlayer) then
					table.insert(names, player.Name)
				end
			end
			table.sort(names)
			return names
		end
		local function choices(source)
			if type(source) == "function" then
				source = source()
			end
			local items = {}
			for _, name in ipairs(source or {}) do
				name = tostring(name)
				if name ~= "" and not table.find(items, name) then
					table.insert(items, name)
				end
			end
			return items
		end
		local source = o.Options or o.Values or o.Items
		local items = choices(if players then usernames() else source)
		local e = self:_element(kind, o, if multi then {} else (if players then "" else items[1] or ""))
		local w = e.Window
		e.Settings.Options = items
		local body = e:Body()
		local panel = frame(body, 1, 0)
		body.Visible = inline
		local search, display, arrow
		local start = 0
		if not inline then
			local width = o.Width or 109
			e:Reserve(width + 7)
			display = right(box(e, V.button(e.Header, "")), width, 28)
			display.TextXAlignment = Enum.TextXAlignment.Left
			V.new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 23) }, display)
			arrow = w:Icon(display, "chevron-down", 13)
			arrow.AnchorPoint, arrow.Position = center, dim(1, 11, 0.5, 0)
			if o.Searchable ~= false and o.Search ~= false then
				search = entry(e, panel, "Search…")
				start = 37
			end
		end
		local list
		if inline then
			list = frame(panel, 1, 0)
		else
			list = V.new("ScrollingFrame", {
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 3,
				CanvasSize = offset(0, 0),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				Position = offset(0, start),
				Size = dim(1, 0, 0, 0),
			}, panel)
			w:Paint(list, "ScrollBarImageColor3", "Muted")
		end
		local rows = {}
		local empty = V.label(list, "No matches", 12, false)
		empty.Size = dim(1, 0, 0, 30)
		w:Paint(empty, "TextColor3", "Muted")
		local function layout()
			local columns = if segmented then math.clamp(o.Columns or 3, 1, math.max(1, #items)) else 1
			local query = if search then string.lower(search.Text) else ""
			local count = 0
			for _, row in rows do
				local show = string.find(row.Name:lower(), query, 1, true) ~= nil
				row.Button.Visible = show
				if show then
					row.Button.Position = dim((count % columns) / columns, 0, 0, math.floor(count / columns) * 34)
					row.Button.Size = dim(1 / columns, -4, 0, 30)
					count += 1
				end
			end
			empty.Visible = count == 0
			local total = math.max(1, math.ceil(count / columns)) * 34
			local visible = total
			if not inline then
				visible = math.min(total, math.max(1, o.MaxVisible or 5) * 34)
				list.CanvasSize = offset(0, total)
				list.CanvasPosition = Vector2.zero
			end
			list.Size = dim(1, 0, 0, visible)
			panel.Size = dim(1, 0, 0, start + visible + 5)
		end
		local function expand(show)
			if inline then
				return
			end
			body.Visible = show
			arrow.Rotation = if show then 180 else 0
			if search then
				search.Text = ""
			end
			layout()
		end
		e.Normalize = function(value)
			local input = if type(value) == "table" then value else { value }
			local result = {}
			for _, name in ipairs(input) do
				local key = tostring(name)
				if table.find(items, key) and not table.find(result, key) then
					table.insert(result, key)
				end
			end
			return if multi then result else result[1] or (if segmented then items[1] or "" else "")
		end
		e.Render = function(value)
			local label = if multi then table.concat(value, ", ") else value
			if display then
				display.Text = if label == "" then o.Placeholder or "Select…" else label
			end
			e.CurrentOption = value
			for _, row in rows do
				local selected = if multi then table.find(value, row.Name) ~= nil else value == row.Name
				row.Highlight.Visible = selected
				if row.Mark then
					row.Mark.Visible = selected
				end
				row.Label.TextColor3 = if selected then w.Theme.Accent else w.Theme.Text
			end
		end
		function e:Restyle()
			self.Render(self:Get())
		end
		local function build()
			for _, row in rows do
				row.Button:Destroy()
			end
			table.clear(rows)
			for _, item in ipairs(items) do
				local button = V.button(list, "")
				button.BackgroundTransparency = if segmented then 0.6 else 1
				button.BorderSizePixel = 0
				w:Paint(button, "BackgroundColor3", "Surface")
				V.round(button, 6)
				local highlight = frame(button, 1, 30)
				highlight.BackgroundTransparency = 0.85
				w:Paint(highlight, "BackgroundColor3", "Accent")
				V.round(highlight, 6)
				local label = V.label(button, item, 13, false)
				label.Position = offset(8, 0)
				label.Size = dim(1, if segmented then -16 else -35, 1, 0)
				label.TextTruncate = Enum.TextTruncate.AtEnd
				if segmented then
					label.TextXAlignment = Enum.TextXAlignment.Center
				end
				local mark
				if not segmented then
					mark = w:Icon(button, "check", 14)
					mark.Position, mark.AnchorPoint = dim(1, -15, 0.5, 0), center
				end
				table.insert(
					rows,
					{ Name = item, Button = button, Highlight = highlight, Label = label, Mark = mark }
				)
				button.Activated:Connect(function()
					if not accessible(e) then
						return
					end
					if multi then
						local current: any = e:Get()
						local selected = table.clone(current)
						local index = table.find(selected, item)
						if index then
							table.remove(selected, index)
						else
							table.insert(selected, item)
						end
						e:Set(selected)
					else
						expand(false)
						e:Set(item)
					end
				end)
			end
			layout()
		end
		function e:SetOptions(values, silent)
			if self.Destroyed then
				return
			end
			source = values
			items = choices(source)
			self.Settings.Options = items
			build()
			local old = self:Get()
			local current = self.Normalize(old)
			local same = if multi then #current == #old else current == old
			if same then
				self.Render(current)
			else
				self:Set(current, silent)
			end
			return self
		end
		function e:Refresh(values)
			return self:SetOptions(values or (if players then usernames() else source))
		end
		if display then
			display.Activated:Connect(function()
				if not accessible(e) then
					return
				end
				if not body.Visible and type(source) == "function" then
					e:Refresh()
				end
				expand(not body.Visible)
			end)
		end
		if search then
			search:GetPropertyChangedSignal("Text"):Connect(layout)
		end
		if players then
			e:Connect(Players.PlayerAdded, function()
				e:SetOptions(usernames())
			end)
			e:Connect(Players.PlayerRemoving, function(player)
				e:SetOptions(usernames(player))
			end)
		end
		build()
		return e:Ready()
	end
	local function choiceOptions(spec, a, value, callback)
		if type(a) == "table" then
			return {
				Name = spec,
				Options = a,
				Default = if type(value) ~= "function" then value else nil,
				Callback = if type(value) == "function" then value else callback,
			}
		end
		return options(spec, a)
	end
	function Container:Dropdown(spec, a, value, callback)
		local o = choiceOptions(spec, a, value, callback)
		return choice(self, if o.SpecialType == "Player" then "PlayerSelector" else "Dropdown", o)
	end
	function Container:PlayerSelector(spec, callback)
		return choice(self, "PlayerSelector", options(spec, callback))
	end
	function Container:CheckboxGroup(spec, a, value, callback)
		return choice(self, "CheckboxGroup", choiceOptions(spec, a, value, callback))
	end
	function Container:Segmented(spec, a, value, callback)
		return choice(self, "Segmented", choiceOptions(spec, a, value, callback))
	end

	function Container:Keybind(spec, a, callback)
		local o = if type(spec) == "string" and (type(a) == "string" or typeof(a) == "EnumItem")
			then { Name = spec, Default = a, Callback = callback }
			else options(spec, a)
		local mode = string.lower(o.Mode or (if o.HoldToInteract then "Hold" else "Toggle"))
		local e = self:_element("Keybind", o, o.Key or o.Bind or "None")
		local w = e.Window
		local button = right(box(e, V.button(e.Header, "")), 48, 28)
		local disconnect, capturing
		local function finish()
			if not capturing then
				return
			end
			capturing = nil
			w.Capturing = false
			if not e.Destroyed then
				button.Text = e:Get()
			end
		end
		e.Normalize = function(value)
			if typeof(value) == "EnumItem" then
				value = value.Name
			end
			local ok, key = pcall(function()
				return Enum.KeyCode[value]
			end)
			return if ok and key and key ~= Enum.KeyCode.Unknown then key.Name else "None"
		end
		local function down()
			if not accessible(e) then
				return
			end
			if mode == "press" then
				e:Fire(true)
				return
			end
			e.Active = mode == "hold" or not e.Active
			e:Fire(e.Active)
		end
		local function up()
			if mode == "hold" and e.Active then
				e.Active = false
				if not e.Destroyed then
					e:Fire(false)
				end
			end
		end
		e.Render = function(value)
			if disconnect then
				disconnect()
				disconnect = nil
			end
			e.CurrentBind = value
			if value ~= "None" and not o.DisplayOnly then
				disconnect = w:Bind(value, down, up)
			end
			button.Text = value
			local width = math.clamp(17 + #value * 7, 37, 114)
			button.Size = offset(width, 27)
			e:Reserve(width + 6)
		end
		button.Activated:Connect(function()
			if capturing then
				finish()
				return
			end
			if not accessible(e) or w.Capturing then
				return
			end
			local token = {}
			capturing = token
			w.Capturing = true
			button.Text = "…"
			task.delay(8, function()
				if capturing == token then
					finish()
				end
			end)
		end)
		e:Connect(Input.InputBegan, function(input)
			if not capturing then
				return
			end
			local key = input.KeyCode
			if key == Enum.KeyCode.Unknown then
				return
			end
			local token = capturing
			task.defer(function()
				if token ~= capturing then
					return
				end
				finish()
				if not accessible(e) or key == Enum.KeyCode.Escape or Input:GetFocusedTextBox() then
					return
				end
				e:Set(if key == Enum.KeyCode.Backspace then "None" else key.Name)
			end)
		end)
		e:Connect(Input.WindowFocusReleased, finish)
		e:OnDestroy(function()
			finish()
			if disconnect then
				disconnect()
			end
		end)
		return e:Ready()
	end

	local function asColor(value, fallback)
		if typeof(value) == "Color3" then
			return value
		end
		if type(value) == "string" and value:match("^#?%x%x%x%x%x%x$") then
			return Color3.fromHex(value)
		end
		return fallback
	end
	local function sequence(colors)
		local points = {}
		for i, color in ipairs(colors) do
			points[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color)
		end
		return ColorSequence.new(points)
	end
	local function picker(self, o, gradient)
		local w = self.Window
		local alpha = not gradient
			and (o.Transparency == true or type(o.Transparency) == "number" or o.Alpha == true)
		local fallback = if gradient
			then { Colors = o.Colors or { w.Theme.Accent, w.Theme.Secondary }, Rotation = o.Rotation or 0 }
			else w.Theme.Accent
		local e = self:_element(if gradient then "GradientPicker" else "ColorPicker", o, fallback)
		local width = if gradient then 92 else 36
		e:Reserve(width + 10)
		local preview = right(V.button(e.Header, ""), width, 21)
		preview.BackgroundTransparency, preview.BackgroundColor3 = 0, white
		V.round(preview, 6)
		V.stroke(preview, white, 0.8)
		local paint = if gradient then V.new("UIGradient", {}, preview) else nil
		local top = if gradient then 39 else 0
		local body = e:Body()
		local panel = frame(body, 1, top + 183 + (if gradient or alpha then 38 else 0))
		body.Visible = false
		preview.Activated:Connect(function()
			if accessible(e) then
				body.Visible = not body.Visible
			end
		end)
		local swatches = {}
		local active = 1
		local hue, saturation, brightness = 0, 0, 0
		local function color(value)
			if gradient then
				return value.Colors[active]
			end
			if alpha then
				return value.Color
			end
			return value
		end
		e.Normalize = function(value)
			local t = if type(value) == "table" then value else {}
			if gradient then
				local colors = {}
				local source = if type(t.Colors) == "table" then t.Colors else t
				for _, item in ipairs(source) do
					if #colors == 6 then
						break
					end
					table.insert(colors, asColor(item, w.Theme.Accent))
				end
				if #colors == 0 then
					colors[1] = w.Theme.Accent
				end
				if #colors == 1 then
					colors[2] = w.Theme.Secondary
				end
				return { Colors = colors, Rotation = math.clamp(finite(t.Rotation, o.Rotation or 0), -360, 360) }
			end
			local current = asColor(t.Color or value, w.Theme.Accent)
			if not alpha then
				return current
			end
			return {
				Color = current,
				Transparency = math.clamp(finite(t.Transparency, finite(o.Transparency, 0)), 0, 1),
			}
		end
		local function setColor(nextColor)
			if not accessible(e) then
				return
			end
			local value = e:Get()
			if gradient then
				local colors = table.clone(value.Colors)
				colors[active] = nextColor
				e:Set({ Colors = colors, Rotation = value.Rotation })
			elseif alpha then
				e:Set({ Color = nextColor, Transparency = value.Transparency })
			else
				e:Set(nextColor)
			end
		end
		local function swatch(parent, x, y, size, fn)
			local b = V.button(parent, "")
			b.Size, b.Position = offset(size, size), offset(x, y)
			b.BackgroundTransparency = 0
			V.round(b, size / 2)
			local ring = V.stroke(b, white)
			b.Activated:Connect(function()
				if accessible(e) then
					fn()
				end
			end)
			table.insert(swatches, { Button = b, Ring = ring })
			return b
		end
		if gradient then
			for index = 1, 6 do
				swatch(panel, 2 + (index - 1) * 26, 5, 19, function()
					active = index
					e.Render(e:Get())
				end)
			end
			for index, glyph in { "−", "+" } do
				local button = right(box(e, V.button(panel, glyph)), 24, 25)
				button.Position = dim(1, (index - 2) * 29, 0, 15)
				button.Activated:Connect(function()
					if not accessible(e) then
						return
					end
					local value = e:Get()
					local colors = table.clone(value.Colors)
					if index == 1 and #colors > 2 then
						table.remove(colors, active)
						active = math.min(active, #colors)
					elseif index == 2 and #colors < 6 then
						local other = colors[active + 1] or colors[1]
						table.insert(colors, active + 1, colors[active]:Lerp(other, 0.5))
						active += 1
					else
						return
					end
					e:Set({ Colors = colors, Rotation = value.Rotation })
				end)
			end
		elseif o.Swatches or o.Presets then
			local choices = o.Swatches or o.Presets
			if type(choices) ~= "table" then
				choices = { "E4E7EF", "C0ACFF", "95CAFF", "86E0CE", "FFABC5" }
			end
			local count = math.min(5, #choices)
			local holder = right(frame(e.Header, 0, 0), count * 21, 21)
			holder.Position = dim(1, -30, 0.5, 0)
			preview.Size = offset(23, 20)
			e:Reserve(count * 21 + 35)
			for i = 1, count do
				local shade = asColor(choices[i], w.Theme.Accent)
				local b = swatch(holder, (i - 1) * 21, 3, 15, function()
					setColor(shade)
				end)
				b.BackgroundColor3 = shade
			end
		end
		local area = frame(panel, 1, 104)
		area.Position, area.BackgroundTransparency = offset(0, top + 5), 0
		V.round(area, 6)
		local light = frame(area, 1, 104)
		light.BackgroundColor3, light.BackgroundTransparency = white, 0
		V.round(light, 6)
		V.new("UIGradient", { Transparency = NumberSequence.new(0, 1) }, light)
		local dark = frame(area, 1, 104)
		dark.BackgroundColor3, dark.BackgroundTransparency = Color3.new(0, 0, 0), 0
		V.round(dark, 6)
		V.new("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90 }, dark)
		local function marker(parent)
			local dot = frame(parent, 0, 10)
			dot.AnchorPoint, dot.Size, dot.BackgroundTransparency = center, offset(10, 10), 0
			V.round(dot, 5)
			V.stroke(dot, white).Thickness = 2
			return dot
		end
		local dot = marker(area)
		drag(e, hitArea(e, area), function(x, y)
			saturation, brightness = x, 1 - y
			setColor(Color3.fromHSV(hue, saturation, brightness))
		end)
		local strip = frame(panel, 1, 10)
		strip.Position, strip.BackgroundColor3, strip.BackgroundTransparency = offset(0, top + 120), white, 0
		V.round(strip, 5)
		local hues = {}
		for i = 0, 6 do
			hues[i + 1] = Color3.fromHSV(i / 6, 1, 1)
		end
		V.new("UIGradient", { Color = sequence(hues) }, strip)
		local cursor = marker(strip)
		local hueHit = hitArea(e, strip)
		hueHit.Size, hueHit.Position = dim(1, 0, 0, 22), offset(0, -6)
		drag(e, hueHit, function(x)
			hue = math.min(x, 0.99999)
			setColor(Color3.fromHSV(hue, saturation, brightness))
			if not e.Destroyed then
				e.Render(e:Get())
			end
		end)
		local hex, rgb = entry(e, panel, "Hex"), entry(e, panel, "R, G, B")
		hex.Position, hex.Size = offset(0, top + 143), dim(0.42, -4, 0, 28)
		rgb.Position, rgb.Size = dim(0.42, 4, 0, top + 143), dim(0.58, -4, 0, 28)
		hex.FocusLost:Connect(function()
			if accessible(e) then
				setColor(asColor(hex.Text, color(e:Get())))
			end
			if not e.Destroyed then
				e.Render(e:Get())
			end
		end)
		rgb.FocusLost:Connect(function()
			local r, g, b = rgb.Text:match("^%s*(%d+)[,%s]+(%d+)[,%s]+(%d+)%s*$")
			if accessible(e) and r then
				setColor(
					Color3.fromRGB(
						math.min(255, tonumber(r)),
						math.min(255, tonumber(g)),
						math.min(255, tonumber(b))
					)
				)
			end
			if not e.Destroyed then
				e.Render(e:Get())
			end
		end)
		local extra
		if gradient or alpha then
			local label = V.label(panel, if gradient then "Rotation (°)" else "Transparency (%)", 13, false)
			label.Position, label.Size = offset(0, top + 179), dim(1, -75, 0, 28)
			w:Paint(label, "TextColor3", "Muted")
			extra = entry(e, panel, "")
			extra.Position, extra.Size = dim(1, -68, 0, top + 179), offset(68, 28)
			extra.FocusLost:Connect(function()
				if not accessible(e) then
					return
				end
				local current: any = e:Get()
				local value = table.clone(current)
				if gradient then
					value.Rotation = finite(extra.Text, value.Rotation)
				else
					value.Transparency = finite(extra.Text, value.Transparency * 100) / 100
				end
				e:Set(value)
				if not e.Destroyed then
					e.Render(e:Get())
				end
			end)
		end
		e.Render = function(value)
			if gradient then
				active = math.clamp(active, 1, #value.Colors)
				paint.Color, paint.Rotation = sequence(value.Colors), value.Rotation
				extra.Text = tostring(value.Rotation)
			elseif alpha then
				preview.BackgroundTransparency = value.Transparency
				extra.Text = tostring(math.round(value.Transparency * 100))
			end
			local c = color(value)
			e.CurrentColor = c
			if not gradient then
				preview.BackgroundColor3 = c
			end
			for i, item in swatches do
				if gradient then
					item.Button.Visible = i <= #value.Colors
					item.Button.BackgroundColor3 = value.Colors[i] or white
					item.Ring.Enabled = active == i
				else
					item.Ring.Enabled = item.Button.BackgroundColor3:ToHex() == c:ToHex()
				end
			end
			local h, s, v = c:ToHSV()
			if s > 0 and v > 0 then
				hue = h
			end
			if v > 0 then
				saturation = s
			end
			brightness = v
			cursor.Position = dim(hue, 0, 0.5, 0)
			cursor.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
			area.BackgroundColor3 = cursor.BackgroundColor3
			dot.Position, dot.BackgroundColor3 = UDim2.fromScale(saturation, 1 - v), c
			hex.Text = "#" .. c:ToHex():upper()
			rgb.Text =
				string.format("%d, %d, %d", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
		end
		return e:Ready()
	end
	function Container:ColorPicker(spec, a, callback)
		if typeof(a) == "Color3" then
			return picker(self, { Name = spec, Default = a, Callback = callback }, false)
		end
		return picker(self, options(spec, a), false)
	end
	function Container:GradientPicker(spec, a, callback)
		if type(a) == "table" then
			return picker(self, { Name = spec, Default = a, Callback = callback }, true)
		end
		return picker(self, options(spec, a), true)
	end

	Container.Bind = Container.Keybind
	Container.CheckBox = Container.Checkbox
	Container.TextBox = Container.Input
	Container.SegmentedControl = Container.Segmented
	for _, name in
		{
			"Toggle",
			"Checkbox",
			"CheckboxGroup",
			"CheckBox",
			"Slider",
			"RangeSlider",
			"Button",
			"Input",
			"TextBox",
			"Dropdown",
			"Segmented",
			"SegmentedControl",
			"PlayerSelector",
			"Bind",
			"Keybind",
			"ColorPicker",
			"GradientPicker",
		}
	do
		Container["Create" .. name] = Container[name]
	end
end
