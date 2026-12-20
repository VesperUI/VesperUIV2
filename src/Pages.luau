-- Optional Vesper pages use the same controls as application tabs.
return function(V)
	local W = V.Window
	local Players = game:GetService("Players")

	local function add(section, kind, settings)
		settings.IgnoreConfig = true
		settings.NoFavorite = true
		settings.Internal = true
		return section[kind](section, settings)
	end

	local function button(section, text, fn)
		return add(section, "Button", { Name = text, Callback = fn })
	end

	local function note(section, title, content)
		return add(section, "Paragraph", { Name = title, Title = title, Text = content })
	end

	local function notify(w, title, ok, err)
		w:Notify({
			Title = if ok then title else "Vesper",
			Content = if ok then "" else tostring(err or "That action could not be completed."),
			Type = if ok then "Success" else "Warning",
		})
	end

	local function confirm(w, title, description, yes, fn)
		w:Dialog({ Title = title, Content = description, Actions = { { Name = "Cancel" }, { Name = yes, Callback = fn } } })
	end

	local function newTab(w, options, name, icon)
		if type(options) == "string" then
			options = { Name = options }
		end
		options = options or {}
		return w:Tab({
			Name = options.Name or name,
			Icon = options.Icon or icon,
			Resettable = false,
			Selected = options.Selected,
			Category = options.Category,
			Columns = options.Columns,
			Badge = options.Badge,
		})
	end

	local function link(section, e)
		add(section, "Button", {
			Name = e.Name,
			Text = "Open",
			Icon = e.Settings.Icon,
			Callback = function()
				if not e.Destroyed then
					e:Focus()
				end
			end,
		})
	end

	local function favoriteList(w, tab, side, title)
		local section
		local function fill()
			if w.Destroyed or tab.Destroyed then
				return
			end
			if section then
				section:Destroy()
			end
			section = tab:Section(title, side)
			local count = 0
			for _, e in ipairs(table.clone(w.Elements)) do
				if not e.Destroyed and e.Favorite and not e.Settings.NoFavorite then
					link(section, e)
					count += 1
				end
			end
			if count == 0 then
				note(section, "No favorites yet", "Right-click or long-press a setting to add it to Favorites.")
			end
		end
		w._favoriteLists = w._favoriteLists or {}
		table.insert(w._favoriteLists, fill)
		tab:OnSelected(fill)
		fill()
	end

	function W:RefreshFavorites()
		if self._updatingStars then
			return
		end
		self._updatingStars = true
		task.defer(function()
			if not self.Destroyed then
				for _, fill in ipairs(self._favoriteLists or {}) do
					fill()
				end
			end
			self._updatingStars = false
		end)
	end

	function W:CreateFavoritesTab(options)
		local tab = newTab(self, options, "Favorites", "star")
		favoriteList(self, tab, "Left", "Pinned controls")
		return tab
	end

	function W:CreateHomeTab(options)
		local tab = newTab(self, options, "Home", "home")
		local o = if type(options) == "table" then options else {}
		local player = Players.LocalPlayer
		local user = if player then player.DisplayName else "Player"
		local intro = tab:Section(o.Greeting or ("Welcome, " .. user), "Left")
		if o.Banner then
			add(intro, "Image", {
				Name = "Banner",
				Image = o.Banner,
				Height = o.BannerHeight or 90,
			})
		end
		note(
			intro,
			if player then "@" .. player.Name else user,
			o.GameName
				or string.format("Place %s • %d players online", tostring(game.PlaceId), #Players:GetPlayers())
		)
		if o.Description then
			note(intro, self.Options.Name, o.Description)
		end
		if o.Changelog then
			local list = tab:Section("Changelog", "Left")
			if type(o.Changelog) == "string" then
				note(list, "Version " .. self.Options.Version, o.Changelog)
			else
				for _, entry in ipairs(o.Changelog) do
					if type(entry) == "table" then
						note(list, entry.Title or entry.Name or "Update", entry.Text or entry.Content or "")
					else
						add(list, "Label", { Name = tostring(entry), Text = tostring(entry) })
					end
				end
			end
		end
		local quick = tab:Section("Quick actions", "Right")
		if o.QuickActions then
			for _, action in ipairs(o.QuickActions) do
				add(quick, "Button", table.clone(action))
			end
		else
			if self.Options.Features.Spotlight then
				button(quick, "Find a control", function()
					self:Spotlight()
				end)
			end
			if self.Options.Config.Enabled then
				button(quick, "Save current profile", function()
					notify(self, "Profile saved", self:SaveConfig())
				end)
			end
			if self.Options.Features.Notifications then
				button(quick, "Notification history", function()
					self:NotificationHistory()
				end)
			end
		end
		if o.Favorites ~= false and self.Options.Features.Favorites then
			favoriteList(self, tab, "Right", "Favorites")
		end
		return tab
	end

	local function keyName(value)
		if type(value) == "table" then
			value = value.Key or value.Default
		end
		return if typeof(value) == "EnumItem" then value.Name else tostring(value or "Unbound")
	end

	function W:RefreshKeybinds()
		if self._bindingsView and not self._bindingsQueued then
			self._bindingsQueued = true
			task.defer(function()
				if not self.Destroyed then
					self._bindingsView()
				end
				self._bindingsQueued = false
			end)
		end
	end

	function W:CreateKeybindsTab(options)
		local tab = newTab(self, options, "Keybinds", "keyboard")
		local keys, general
		local function refresh()
			if tab.Destroyed or self.Destroyed then
				return
			end
			if keys then
				keys:Destroy()
				general:Destroy()
			end
			keys = tab:Section("Control shortcuts", "Left")
			general = tab:Section("Window", "Right")
			local used, count = {}, 0
			local function reserve(name, key)
				if key == "Unbound" or key == "Unknown" then
					return
				end
				if used[key] then
					note(general, key .. " is shared", used[key] .. " and " .. name)
				else
					used[key] = name
				end
			end
			if self.Options.Minimize.Enabled then
				local shortcut = keyName(self.Options.Minimize.Keybind)
				note(general, "Toggle window", shortcut)
				reserve("Toggle window", shortcut)
			end
			for _, e in ipairs(table.clone(self.Elements)) do
				if not e.Destroyed and not e.Settings.Internal and (e.Kind == "Keybind" or e.Settings.Keybind) then
					local key = keyName(if e.Kind == "Keybind" then e:Get() else e.Settings.Keybind)
					reserve(e.Name, key)
					count += 1
					add(keys, "Button", {
						Name = e.Name,
						Text = key,
						Callback = function()
							if not e.Destroyed then
								e:Focus()
							end
						end,
					})
				end
			end
			if count == 0 then
				note(keys, "No shortcuts", "Assigned control keys will appear here.")
			end
		end
		self._bindingsView = refresh
		tab:OnSelected(refresh)
		refresh()
		return tab
	end

	local function toggle(section, title, default, fn)
		return add(section, "Toggle", { Name = title, Default = default == true, Callback = fn })
	end

	function W:CreateSettingsTab(options)
		local tab = newTab(self, options, "Settings", "settings")
		local motion = self.Options.Motion
		local activity = tab:Section("Motion", "Left")
		local editors = {}
		local function bind(section, kind, o, owner, key)
			o.Default = owner[key]
			o.Callback = function(value)
				owner[key] = value
				self:ConfigChanged()
			end
			local e = add(section, kind, o)
			editors[e] = function()
				return owner[key]
			end
		end
		bind(activity, "Toggle", { Name = "Animations" }, motion, "Enabled")
		bind(activity, "Toggle", { Name = "Reduced motion" }, motion, "ReducedMotion")
		bind(activity, "Toggle", { Name = "Hover effects" }, motion, "HoverEffects")
		bind(
			activity,
			"Dropdown",
			{ Name = "Easing", Options = { "Smooth", "Spring", "Linear" } },
			motion,
			"Style"
		)
		local messages = tab:Section("Notifications", "Right")
		local n = self.Options.Notifications
		bind(messages, "Toggle", { Name = "Enabled" }, n, "Enabled")
		local quiet = toggle(messages, "Do not disturb", self.DoNotDisturb, function(on)
			self:SetDoNotDisturb(on)
			self:ConfigChanged()
		end)
		bind(
			messages,
			"Dropdown",
			{ Name = "Position", Options = { "TopLeft", "TopRight", "BottomLeft", "BottomRight" } },
			n,
			"Position"
		)
		bind(
			messages,
			"Slider",
			{ Name = "Duration", Min = 1, Max = 15, Increment = 1, Suffix = " s" },
			n,
			"Duration"
		)
		button(messages, "Notification history", function()
			self:NotificationHistory()
		end)
		if self.Options.Minimize.Enabled then
			local menuKey = add(activity, "Keybind", {
				Name = "Toggle window",
				DisplayOnly = true,
				Default = keyName(self.Options.Minimize.Keybind),
				OnChangedCallback = function(value)
					self.Options.Minimize.Keybind = V.keycode(value) or "None"
					self:ConfigChanged()
				end,
			})
			editors[menuKey] = function()
				return keyName(self.Options.Minimize.Keybind)
			end
		end
		self._syncSettings = function()
			if tab.Destroyed then
				return
			end
			quiet:Set(self.DoNotDisturb == true, true)
			for e, read in pairs(editors) do
				e:Set(read(), true)
			end
		end
		tab:OnSelected(self._syncSettings)
		local about = tab:Section("About", "Left")
		note(
			about,
			self.Options.Name .. " " .. tostring(self.Options.Version),
			"Built with VesperUI " .. V.Version
		)
		return tab
	end

	local function transfer(w, section, kind, export, import)
		local field = add(
			section,
			"Input",
			{
				Name = kind .. " JSON",
				Placeholder = "Paste JSON or export below",
				Multiline = true,
				Height = 95,
				MaxLength = 65536,
				Default = "",
			}
		)
		button(section, "Export " .. kind:lower(), function()
			local json, err = export()
			if not json then
				notify(w, "", false, err)
				return
			end
			field:Set(json, true)
			if field.TextBox then
				field.TextBox:CaptureFocus()
				field.TextBox.CursorPosition = (utf8.len(json) or #json) + 1
				field.TextBox.SelectionStart = 1
			end
		end)
		button(section, "Import " .. kind:lower(), function()
			local json = field:Get()
			confirm(
				w,
				"Import " .. kind:lower() .. "?",
				"Apply these settings and replace matching values?",
				"Import",
				function()
					notify(w, kind .. " imported", import(json))
				end
			)
		end)
	end

	function W:CreateThemeTab(options)
		local tab = newTab(self, options, "Theme Studio", "palette")
		local bindings = {}
		local function editor(section, kind, name, reader, writer, extra)
			local config = extra or {}
			config.Name, config.Default, config.Callback = name, reader(), writer
			local element = add(section, kind, config)
			bindings[element] = reader
		end
		local palette = tab:Section("Palette", "Left")
		editor(palette, "Dropdown", "Theme", function()
			return self.Options.Theme
		end, function(value)
			self:SetTheme(value)
		end, { Options = V.ThemeNames })
		for _, token in ipairs({ "Accent", "Secondary", "Background", "Text", "Border" }) do
			editor(palette, "ColorPicker", if token == "Accent" then "Primary" else token, function()
				return self.Theme[token]
			end, function(value)
				self:SetTheme({ [token] = value })
			end)
		end
		local look = self.Options.Appearance
		local function change(field, value)
			look[field] = value
			self:RefreshTheme()
			self:ConfigChanged()
		end
		local function slider(section, name, key, lo, hi, step, suffix)
			editor(section, "Slider", name, function()
				return look[key]
			end, function(value)
				change(key, value)
			end, { Min = lo, Max = hi, Increment = step, Suffix = suffix })
		end
		slider(palette, "Gradient angle", "GradientRotation", 0, 360, 1, "°")
		local shape = tab:Section("Controls", "Right")
		editor(shape, "Dropdown", "Font", function()
			return look.Font
		end, function(value)
			change("Font", value)
		end, { Options = V.ThemeFonts })
		editor(shape, "Dropdown", "Toggle style", function()
			return look.ToggleStyle
		end, function(value)
			change("ToggleStyle", value)
		end, { Options = { "Pill", "Square" } })
		slider(shape, "Icon size", "IconSize", 12, 24, 1, " px")
		slider(shape, "Text size", "TextScale", 0.85, 1.15, 0.05, "×")
		slider(shape, "Corner radius", "CornerRadius", 0, 24, 1, " px")
		slider(shape, "Spacing", "Spacing", 4, 20, 1, " px")
		slider(shape, "Transparency", "Transparency", 0, 0.85, 0.01)
		slider(shape, "Background blur", "Blur", 0, 24, 1)
		editor(shape, "Slider", "Animation speed", function()
			return self.Options.Motion.Speed
		end, function(v)
			self.Options.Motion.Speed = v
			self:ConfigChanged()
		end, { Min = 0.25, Max = 3, Increment = 0.05, Suffix = "×" })
		local size = tab:Section("Window", "Right")
		slider(size, "Scale", "Scale", 0.65, 1.6, 0.05, "×")
		for _, axis in ipairs({ "X", "Y" }) do
			local x = axis == "X"
			editor(size, "Slider", if x then "Width" else "Height", function()
				return self:GetSize()[axis]
			end, function(value)
				local current = self:GetSize()
				self:SetSize(if x then value else current.X, if x then current.Y else value)
				self:ConfigChanged()
			end, { Min = if x then 410 else 325, Max = if x then 1200 else 900, Increment = 1, Suffix = " px" })
		end
		local share = tab:Section("Theme library", "Left")
		if self.Options.Config.Enabled then
			button(share, "Save theme", function()
				notify(self, "Theme saved", self:SaveTheme())
			end)
			button(share, "Load saved theme", function()
				notify(self, "Theme restored", self:LoadTheme())
			end)
		end
		transfer(self, share, "Theme", function()
			return self:ExportTheme()
		end, function(json)
			return self:ImportTheme(json)
		end)
		button(share, "Reset appearance", function()
			confirm(
				self,
				"Reset appearance?",
				"Restore the original colors, sizing and typography?",
				"Reset",
				function()
					self:ResetTheme()
				end
			)
		end)
		self._syncStudio = function()
			for e, read in pairs(bindings) do
				if not e.Destroyed then
					e:Set(read(), true)
				end
			end
		end
		tab:OnSelected(self._syncStudio)
		return tab
	end

	function W:CreateConfigTab(options)
		local tab = newTab(self, options, "Profiles", "folder")
		local cfg = self.Options.Config
		local library = tab:Section("Profile library", "Left")
		if not cfg.Enabled then
			note(library, "Profiles are disabled", "Enable profiles in the window options to store preferences.")
			return tab
		end
		local names = self:GetProfiles()
		local status = note(library, "Active profile", self.Profile)
		local selection
		local preview = note(library, "Preview", "Select a profile.")
		local function describe()
			local meta = self:PreviewConfig(selection:Get())
			local message = "Save your current settings to create a profile."
			if meta then
				message = string.format("%s • %d controls", meta.Name, meta.Count)
				if type(meta.Theme) == "string" then
					message ..= " • " .. meta.Theme
				end
				if type(meta.UpdatedAt) == "number" and meta.UpdatedAt > 0 and meta.UpdatedAt < 32503680000 then
					message ..= "\n" .. os.date("%d %b %Y, %H:%M", meta.UpdatedAt)
				end
			end
			preview:SetText(message)
		end
		selection = add(
			library,
			"Dropdown",
			{ Name = "Saved", Options = names, Default = self.Profile, Placeholder = "No profiles", Callback = describe }
		)
		button(library, "Load selected", function()
			local name = selection:Get()
			local function load()
				notify(self, "Profile loaded", self:LoadConfig(name))
			end
			if self.Dirty then
				confirm(self, "Load another profile?", "This discards unsaved changes.", "Load", load)
			else
				load()
			end
		end)
		local nameField = add(
			library,
			"Input",
			{ Name = "Name", Default = self.Profile, MaxLength = 64, Placeholder = "Profile name" }
		)
		button(library, "Save as", function()
			local name = nameField:Get()
			local function save()
				local ok, err = self:SaveConfig(name)
				notify(self, "Profile saved", ok, err)
				if ok then
					selection:Set(self.Profile)
				end
			end
			if self:PreviewConfig(name:match("^%s*(.-)%s*$")) then
				confirm(
					self,
					"Replace profile?",
					"A backup of the previous version will be available.",
					"Replace",
					save
				)
			else
				save()
			end
		end)

		local manage = tab:Section("Manage", "Left")
		local function organize(duplicate)
			local old, new = selection:Get(), nameField:Get()
			local ok, err = self:RenameConfig(old, new, duplicate)
			notify(self, if duplicate then "Profile duplicated" else "Profile renamed", ok, err)
			if ok then
				selection:Set(new:match("^%s*(.-)%s*$"))
			end
		end
		button(manage, "Rename selected", function()
			organize(false)
		end)
		button(manage, "Duplicate selected", function()
			organize(true)
		end)
		button(manage, "Delete selected", function()
			local name = selection:Get()
			if not self:PreviewConfig(name) then
				notify(self, "", false, "Select a saved profile first.")
				return
			end
			confirm(self, "Delete " .. name .. "?", "This will replace your previous backup.", "Delete", function()
				notify(self, "Profile deleted", self:DeleteConfig(name))
			end)
		end)

		local automation = tab:Section("Preferences", "Right")
		local optionsByKey = {}
		for _, setting in ipairs({
			{ "AutoLoad", "Load on startup" },
			{ "AutoSave", "Autosave" },
			{ "SaveAppearance", "Include appearance" },
		}) do
			local key = setting[1]
			optionsByKey[key] = toggle(automation, setting[2], cfg[key], function(enabled)
				local ok, err = self:SetConfigOptions({ [key] = enabled })
				if not ok then
					notify(self, "", false, err)
				end
			end)
		end
		local jsonArea = tab:Section("Transfer", "Right")
		transfer(self, jsonArea, "Profile", function()
			return self:ExportConfig()
		end, function(json)
			return self:ImportConfig(json)
		end)
		local recovery = tab:Section("Recovery", "Right")
		button(recovery, "Restore last backup", function()
			local backup = self._catalog.Backup
			if not backup then
				notify(self, "", false, "No backup available.")
				return
			end
			confirm(
				self,
				"Restore " .. backup.Name .. "?",
				"Recover the previous version and load it now?",
				"Restore",
				function()
					notify(self, "Backup restored", self:RestoreBackup())
				end
			)
		end)
		button(recovery, "Reset controls", function()
			confirm(
				self,
				"Reset all controls?",
				"Restore defaults and clear favorites? If autosave is on, these changes will be saved.",
				"Reset",
				function()
					self:ResetConfig()
				end
			)
		end)
		self._syncProfiles = function()
			if tab.Destroyed then
				return
			end
			local available = self:GetProfiles()
			status:SetText(
				self.Profile .. " • " .. self.SyncStatus .. (if self.Dirty then " • Unsaved" else "")
			)
			selection:SetOptions(available, true)
			if selection:Get() == "" then
				selection:Set(
					if table.find(available, self.Profile) then self.Profile else available[1] or "",
					true
				)
			end
			for key, e in pairs(optionsByKey) do
				e:Set(cfg[key] == true, true)
			end
			describe()
		end
		self._syncProfiles()
		tab:OnSelected(self._syncProfiles)
		return tab
	end

	W.CreateProfilesTab = W.CreateConfigTab
	W.CreateThemeStudioTab = W.CreateThemeTab
	W.CreateKeybindTab = W.CreateKeybindsTab
	for _, name in ipairs({
		"CreateHomeTab",
		"CreateSettingsTab",
		"CreateThemeTab",
		"CreateThemeStudioTab",
		"CreateConfigTab",
		"CreateProfilesTab",
		"CreateFavoritesTab",
		"CreateKeybindsTab",
		"CreateKeybindTab",
	}) do
		V[name] = function(_, options)
			assert(V.Active and not V.Active.Destroyed, "Create a Vesper window first")
			return V.Active[name](V.Active, options)
		end
	end
end
