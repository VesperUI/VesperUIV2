-- VesperUI v2 • theme tokens, portable snapshots, and optional cloud persistence.
return function(V)
	local W = V.Window
	local Http = game:GetService("HttpService")
	local Storage = game:GetService("ReplicatedStorage")
	local memory = {}
	local maxBytes = 65536
	local maxProfiles = 32

	local function finite(n)
		return type(n) == "number" and math.abs(n) < math.huge
	end

	local function clamp(n, lo, hi, fallback)
		return if finite(n) then math.clamp(n, lo, hi) else fallback
	end

	local function cleanName(s)
		if type(s) ~= "string" or #s > 64 or not utf8.len(s :: string) or s:find("%c") then
			return nil
		end
		return s:match("^%s*(%S.-)%s*$")
	end

	local function copy(value)
		if type(value) ~= "table" then
			return value
		end
		local result = {}
		for key, child in pairs(value) do
			result[key] = copy(child)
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
		for key, child in pairs(a) do
			if not same(child, b[key]) then
				return false
			end
		end
		for key in pairs(b) do
			if a[key] == nil then
				return false
			end
		end
		return true
	end

	local function encode(data)
		local ok, json = pcall(Http.JSONEncode, Http, data)
		if not ok then
			return nil, "Unable to encode these settings."
		end
		if #json > maxBytes then
			return nil, "This collection exceeds 64 KiB. Remove a profile or shorten long inputs."
		end
		return json
	end

	local function decode(json)
		if type(json) ~= "string" or #json > maxBytes or not utf8.len(json) then
			return nil, "Use valid UTF-8 JSON up to 64 KiB."
		end
		local ok, data = pcall(Http.JSONDecode, Http, json)
		if not ok or type(data) ~= "table" then
			return nil, "Invalid JSON object."
		end
		return data
	end

	-- Only small, typed values cross the persistence boundary. No game Instances.
	local function transform(value, loading, depth)
		assert(depth < 9, "Value nested too deeply")
		if typeof(value) == "Color3" then
			return { VesperColor = value:ToHex() }
		end
		if typeof(value) == "EnumItem" then
			return value.Name
		end
		if type(value) == "table" then
			if loading and value.VesperColor ~= nil then
				assert(type(value.VesperColor) == "string" and value.VesperColor:match("^%x%x%x%x%x%x$"))
				return Color3.fromHex(value.VesperColor)
			end
			local result = {}
			for key, entry in pairs(value) do
				assert(type(key) == "string" or (finite(key) and key > 0 and key % 1 == 0))
				result[key] = transform(entry, loading, depth + 1)
			end
			return result
		end
		assert(type(value) == "boolean" or type(value) == "string" or finite(value), "Unsupported preference")
		return value
	end

	local function validRecord(data)
		if type(data) ~= "table" or type(data.Values) ~= "table" then
			return false
		end
		for flag, value in pairs(data.Values) do
			if type(flag) ~= "string" or not pcall(transform, value, true, 0) then
				return false
			end
		end
		if data.Favorites ~= nil then
			if type(data.Favorites) ~= "table" then
				return false
			end
			for flag, starred in pairs(data.Favorites) do
				if type(flag) ~= "string" or type(starred) ~= "boolean" then
					return false
				end
			end
		end
		return data.Look == nil or type(data.Look) == "table"
	end

	local function theme(accent, secondary, background, panel, surface, border, text, muted)
		return {
			Text = Color3.fromHex(text or "F5F4FC"),
			Muted = Color3.fromHex(muted or "A4A4B7"),
			Accent = Color3.fromHex(accent),
			Secondary = Color3.fromHex(secondary),
			Background = Color3.fromHex(background),
			Panel = Color3.fromHex(panel),
			Surface = Color3.fromHex(surface),
			Border = Color3.fromHex(border),
			Success = Color3.fromHex("77DCB2"),
			Warning = Color3.fromHex("F5CE87"),
			Error = Color3.fromHex("FFA2AC"),
		}
	end

	V.ThemeNames = {
		"Eclipse",
		"Midnight",
		"Obsidian",
		"Aurora",
		"Amethyst",
		"Rose",
		"Champagne",
		"Glacier",
		"Monochrome",
		"Custom",
	}
	V.Themes = {
		Eclipse = theme("C0ACFF", "95CAFF", "14141E", "11111A", "20202B", "383846"),
		Midnight = theme("95B9FF", "7097FF", "0E1321", "0C101C", "181F34", "303954"),
		Obsidian = theme("DADBE6", "9496AD", "101012", "0B0B0D", "1B1B1F", "323238"),
		Aurora = theme("91F0D8", "93BBFF", "101B21", "0C171B", "182A30", "2B4349", "F0FAFA", "A0BCC0"),
		Amethyst = theme("D1A4FF", "A895FE", "1D1629", "181121", "2A213B", "443752"),
		Rose = theme("FFA7C2", "F0B8F6", "21161E", "191117", "30222D", "4A3443", "FFF4F9", "C6ABB9"),
		Champagne = theme("E5CEA7", "F7DBBC", "1B1A19", "151413", "282624", "413D39", "FAF6F0", "C1B9AE"),
		Glacier = theme("9BE1FE", "9DBAF7", "13222C", "101B24", "203440", "334C5D", "F0FAFF", "A5C1D0"),
		Monochrome = theme("F4F4F4", "BDBDBD", "181818", "101010", "242424", "3B3B3B", "F6F6F6", "AEAEAE"),
	}
	V.Themes.Custom = copy(V.Themes.Eclipse)
	local ranges = {
		Scale = { 0.65, 1.6, 1 },
		Transparency = { 0, 0.85, 0.05 },
		Blur = { 0, 24, 0 },
		CornerRadius = { 0, 24, 16 },
		GradientRotation = { 0, 360, 0 },
		IconSize = { 12, 24, 16 },
		Spacing = { 4, 20, 12 },
		TextScale = { 0.85, 1.15, 1 },
	}
	V.ThemeFonts = { "BuilderSans", "Gotham", "Roboto", "SourceSans", "Ubuntu", "Nunito" }

	local function setAppearance(target, source)
		for key, range in pairs(ranges) do
			target[key] = clamp(source[key], range[1], range[2], range[3])
		end
		target.ToggleStyle = if source.ToggleStyle == "Square" then "Square" else "Pill"
		local font = source.Font
		if typeof(font) == "EnumItem" then
			font = font.Name
		end
		target.Font = if table.find(V.ThemeFonts, font) then font else "BuilderSans"
	end

	local function mergeColors(target, source)
		if type(source) ~= "table" then
			return
		end
		for key, value in pairs(source) do
			if key == "Primary" then
				key = "Accent"
			end
			if target[key] then
				if typeof(value) == "Color3" then
					target[key] = value
				elseif type(value) == "string" and value:match("^#?%x%x%x%x%x%x$") then
					target[key] = Color3.fromHex(value)
				end
			end
		end
	end

	local function freshCatalog()
		return { Version = 2, Profiles = {} }
	end

	function W:InitProfiles()
		local o = self.Options
		o.Appearance = o.Appearance or {}
		o.Motion = o.Motion or {}
		o.Motion.Speed = clamp(o.Motion.Speed, 0.25, 3, 1)
		setAppearance(o.Appearance, table.clone(o.Appearance))
		local cfg = if type(o.Config) == "table" then o.Config else { Enabled = o.Config ~= false }
		o.Config = cfg
		if cfg.Enabled == nil then
			cfg.Enabled = true
		end
		if cfg.SaveAppearance == nil then
			cfg.SaveAppearance = true
		end
		self.Profile = cleanName(cfg.Profile) or "Default"
		cfg.Profile = self.Profile
		local themeName = if V.Themes[o.Theme] then o.Theme else "Eclipse"
		self.Theme = table.clone(V.Themes[themeName])
		if type(o.Theme) == "table" then
			mergeColors(self.Theme, o.Theme)
			themeName = "Custom"
		end
		mergeColors(self.Theme, o.Accent)
		if typeof(o.Appearance.CustomAccent) == "Color3" then
			self.Theme.Accent = o.Appearance.CustomAccent
		end
		o.Theme = themeName
		self._customTokens = table.clone(self.Theme)
		self.Favorites = self.Favorites or {}
		self._profileKey = tostring(game.GameId) .. "/" .. tostring(cfg.Namespace or "Default")
		self._cloud = cfg.Enabled and cfg.Storage == "DataStore"
		self._catalog = if cfg.Enabled and not self._cloud
			then memory[self._profileKey] or freshCatalog()
			else freshCatalog()
		self.SyncStatus = if self._cloud then "Connecting" else "Session only"
		self._editVersion = 0
		self._pendingValues = {}
		self.Dirty = false
	end

	local function appearance(w)
		local colors, visual = {}, {}
		for key, color in pairs(w.Theme) do
			if typeof(color) == "Color3" then
				colors[key] = color:ToHex()
			end
		end
		for key in pairs(ranges) do
			visual[key] = w.Options.Appearance[key]
		end
		visual.Font = w.Options.Appearance.Font
		visual.ToggleStyle = w.Options.Appearance.ToggleStyle
		local size = w.Options.Size
		return {
			Theme = w.Options.Theme,
			Colors = colors,
			Appearance = visual,
			Speed = w.Options.Motion.Speed,
			Size = if typeof(size) == "Vector2" then { size.X, size.Y } else nil,
		}
	end

	local function repaint(w, resize)
		w:RefreshTheme()
		if resize then
			w:Layout()
		end
		if w._syncStudio then
			w._syncStudio()
		end
		w:ConfigChanged()
	end

	local function applyLook(w, look)
		if type(look) ~= "table" then
			return false, "Invalid theme."
		end
		local o = w.Options
		local name = if V.Themes[look.Theme] then look.Theme else "Custom"
		o.Theme = name
		w.Theme = table.clone(V.Themes[name])
		mergeColors(w.Theme, look.Colors)
		if name == "Custom" then
			w._customTokens = table.clone(w.Theme)
		end
		if type(look.Appearance) == "table" then
			setAppearance(o.Appearance, look.Appearance)
		end
		o.Motion.Speed = clamp(look.Speed, 0.25, 3, o.Motion.Speed)
		if type(look.Size) == "table" and finite(look.Size[1]) and finite(look.Size[2]) then
			w:SetSize(look.Size[1], look.Size[2])
		end
		repaint(w, true)
		return true
	end

	function W:SetTheme(name)
		if type(name) == "table" then
			local colors = table.clone(self.Theme)
			mergeColors(colors, name)
			self._customTokens = colors
			name = "Custom"
		end
		if not V.Themes[name] then
			return false, "Unknown theme."
		end
		self.Theme = table.clone(if name == "Custom" then self._customTokens else V.Themes[name])
		self.Options.Theme = name
		repaint(self, false)
		return true
	end
	function W:SetAccent(primary, secondary)
		return self:SetTheme({ Accent = primary, Secondary = secondary or self.Theme.Secondary })
	end
	function W:SetScale(value)
		self.Options.Appearance.Scale = clamp(value, 0.65, 1.6, self.Options.Appearance.Scale)
		repaint(self, true)
	end
	function W:SetTransparency(value)
		self.Options.Appearance.Transparency = clamp(value, 0, 0.85, self.Options.Appearance.Transparency)
		repaint(self, false)
	end
	function W:ResetTheme()
		return applyLook(self, self._initialLook)
	end
	function W:ExportTheme()
		return encode({ Version = 2, Look = appearance(self) })
	end
	function W:ImportTheme(json)
		local data, err = decode(json)
		if not data then
			return false, err
		end
		if data.Version ~= 2 or type(data.Look) ~= "table" or type(data.Look.Colors) ~= "table" then
			return false, "Expected a VesperUI v2 theme."
		end
		return applyLook(self, data.Look)
	end

	local function eligible(e)
		return e.Flag and e.HasValue and not e.Destroyed and not e.Settings.IgnoreConfig
	end

	local function preferences(w)
		local opts = w.Options
		local m, n, mini = opts.Motion, opts.Notifications, opts.Minimize
		if not n or not mini then
			return nil
		end
		local p = if mini.RememberPosition then w.LogoPosition else nil
		local key = mini.Keybind
		return {
			Animations = m.Enabled,
			ReducedMotion = m.ReducedMotion,
			Hover = m.HoverEffects,
			Easing = m.Style,
			Notifications = n.Enabled,
			Duration = n.Duration,
			Position = n.Position,
			Quiet = w.DoNotDisturb,
			Shortcut = if typeof(key) == "EnumItem" then key.Name else key,
			Logo = if p then { p.X, p.Y } else nil,
		}
	end

	local function applyPreferences(w, prefs)
		if type(prefs) ~= "table" then
			return
		end
		local m, n, mini = w.Options.Motion, w.Options.Notifications, w.Options.Minimize
		if type(prefs.Animations) == "boolean" then
			m.Enabled = prefs.Animations
		end
		if type(prefs.ReducedMotion) == "boolean" then
			m.ReducedMotion = prefs.ReducedMotion
		end
		if type(prefs.Hover) == "boolean" then
			m.HoverEffects = prefs.Hover
		end
		if table.find({ "Smooth", "Linear", "Spring" }, prefs.Easing) then
			m.Style = prefs.Easing
		end
		if type(prefs.Notifications) == "boolean" and w.Options.Features.Notifications then
			n.Enabled = prefs.Notifications
		end
		if type(prefs.Quiet) == "boolean" then
			w:SetDoNotDisturb(prefs.Quiet)
		end
		n.Duration = clamp(prefs.Duration, 1, 15, n.Duration)
		if table.find({ "TopLeft", "TopRight", "BottomLeft", "BottomRight" }, prefs.Position) then
			n.Position = prefs.Position
		end
		if type(prefs.Shortcut) == "string" then
			mini.Keybind = if prefs.Shortcut == "None" then "None" else V.keycode(prefs.Shortcut) or mini.Keybind
		end
		local logo = prefs.Logo
		if mini.RememberPosition and type(logo) == "table" and finite(logo[1]) and finite(logo[2]) then
			w.LogoPosition = Vector2.new(math.clamp(logo[1], 0, 20000), math.clamp(logo[2], 0, 20000))
		end
		if w._syncSettings then
			w._syncSettings()
		end
	end

	local function snapshot(w)
		local values, favorites = copy(w._pendingValues), copy(w.Favorites)
		for flag, e in pairs(w.ByFlag) do
			if eligible(e) then
				local raw = e:Get()
				if raw ~= nil then
					values[flag] = transform(raw, false, 0)
				end
			else
				values[flag] = nil
				favorites[flag] = nil
			end
		end
		return {
			Values = values,
			Favorites = favorites,
			Preferences = preferences(w),
			Look = if w.Options.Config.SaveAppearance then appearance(w) else nil,
		}
	end

	local function applyValue(e, encoded)
		local value = transform(encoded, true, 0)
		local current = e:Get()
		if current ~= nil and typeof(value) ~= typeof(current) then
			return false
		end
		e:Set(value)
		return true
	end

	function W:ApplySaved(e)
		if not eligible(e) then
			return
		end
		local encoded = self._pendingValues[e.Flag]
		if encoded ~= nil then
			self._pendingValues[e.Flag] = nil
			local previous = self._applying
			self._applying = true
			local ok, applied = pcall(applyValue, e, encoded)
			self._applying = previous
			if not ok or not applied then
				warn("[VesperUI] Ignored incompatible preference", e.Flag)
			end
		end
		e.Favorite = self.Favorites[e.Flag] == true
		if self._baseline and self._baseline.Values[e.Flag] == nil and e:Get() ~= nil then
			self._baseline.Values[e.Flag] = transform(e:Get(), false, 0)
		end
	end

	local function restore(w, record)
		w._applying = true
		local ok, err = pcall(function()
			w._pendingValues = copy(record.Values)
			table.clear(w.Favorites)
			for flag, on in pairs(record.Favorites or {}) do
				if on then
					w.Favorites[flag] = true
				end
			end
			if record.Look and w.Options.Config.SaveAppearance then
				applyLook(w, record.Look)
			end
			applyPreferences(w, record.Preferences)
			for _, e in ipairs(table.clone(w.Elements)) do
				if not e.Destroyed then
					w:ApplySaved(e)
					if e.Flag then
						e.Favorite = w.Favorites[e.Flag] == true
					end
				end
			end
			w:RefreshFavorites()
			if w.RefreshKeybinds then
				w:RefreshKeybinds()
			end
			w:RefreshTheme()
			w._baseline = snapshot(w)
		end)
		w._applying = false
		if not ok then
			return false, tostring(err)
		end
		w.Dirty = false
		w._holdAutosave = false
		w._editVersion += 1
		return true
	end

	local function refresh(w)
		if not w.Destroyed and w._syncProfiles then
			w._syncProfiles()
		end
	end

	-- Serialize writes, coalesce changes during cooldown, and refuse stale revisions.
	local function send(w, json)
		w._queuedCatalog = json
		w.SyncStatus = "Syncing"
		if w._sending then
			return
		end
		w._sending = true
		task.spawn(function()
			while w._queuedCatalog do
				local delay = (w._nextWrite or 0) - os.clock()
				if delay > 0 then
					task.wait(delay)
				end
				local nextBody = w._queuedCatalog
				w._queuedCatalog = nil
				local ok, accepted, reason, revision = pcall(function()
					return w._remote:InvokeServer("Write", nextBody, w._revision)
				end)
				w._nextWrite = os.clock() + 5.1
				if not ok or not accepted then
					w.SyncStatus = "Unsynced"
					if not w.Destroyed then
						w:Notify({
							Title = "Saved locally",
							Content = if ok then reason else "Profile sync failed. Save again to retry.",
							Type = "Warning",
						})
					end
					break
				end
				w._revision = revision
				w.SyncStatus = "Synced"
			end
			w._sending = false
			refresh(w)
		end)
	end

	local function commit(w, draft)
		local cfg = w.Options.Config
		if not cfg.Enabled then
			return false, "Profiles are disabled."
		end
		if w._cloud and not w._remote then
			return false, "Your profiles are still connecting."
		end
		local count = 0
		for _ in pairs(draft.Profiles) do
			count += 1
		end
		if count > maxProfiles then
			return false, "You can keep up to 32 profiles."
		end
		draft.AutoSave = cfg.AutoSave == true
		draft.AutoLoad = cfg.AutoLoad == true
		draft.SaveAppearance = cfg.SaveAppearance == true
		local json, err = encode(draft)
		if not json then
			return false, err
		end
		w._catalog = draft
		memory[w._profileKey] = draft
		if w._cloud then
			send(w, json)
		end
		return true
	end

	function W:SetConfigOptions(changes)
		local cfg = self.Options.Config
		local previous = table.clone(cfg)
		for _, key in ipairs({ "AutoSave", "AutoLoad", "SaveAppearance" }) do
			if type(changes[key]) == "boolean" then
				cfg[key] = changes[key]
			end
		end
		local ok, err = commit(self, copy(self._catalog))
		if not ok then
			for _, key in ipairs({ "AutoSave", "AutoLoad", "SaveAppearance" }) do
				cfg[key] = previous[key]
			end
		else
			if cfg.SaveAppearance ~= previous.SaveAppearance then
				self._baseline.Look = if cfg.SaveAppearance then appearance(self) else nil
			end
			if self.Dirty then
				self:ConfigChanged()
			end
		end
		refresh(self)
		return ok, err
	end

	function W:SaveTheme()
		local draft = copy(self._catalog)
		draft.Look = appearance(self)
		local ok, err = commit(self, draft)
		refresh(self)
		return ok, err
	end

	function W:LoadTheme()
		if not self._catalog.Look then
			return false, "Save a theme first."
		end
		return applyLook(self, self._catalog.Look)
	end

	function W:GetProfiles()
		local names = {}
		for name in pairs(self._catalog.Profiles) do
			table.insert(names, name)
		end
		table.sort(names)
		return names
	end

	function W:PreviewConfig(name)
		local entry = self._catalog.Profiles[name or self.Profile]
		if not entry then
			return nil, "Profile not found."
		end
		local count = 0
		for _ in pairs(entry.Values) do
			count += 1
		end
		return {
			Name = name or self.Profile,
			UpdatedAt = entry.UpdatedAt,
			Count = count,
			Theme = if entry.Look then entry.Look.Theme else nil,
			Values = copy(entry.Values),
		}
	end

	local function activate(w, name)
		w.Profile = name
		w.Options.Config.Profile = name
	end

	local function replace(w, name, record)
		if not name then
			return false, "Enter a profile name of 1–64 bytes."
		end
		local draft = copy(w._catalog)
		if draft.Profiles[name] then
			draft.Backup = { Name = name, Record = draft.Profiles[name] }
		end
		record.UpdatedAt = os.time()
		draft.Profiles[name] = record
		draft.Current = name
		local ok, err = commit(w, draft)
		if not ok then
			return false, err
		end
		activate(w, name)
		return true
	end

	function W:SaveConfig(name)
		name = cleanName(name or self.Profile)
		local record = snapshot(self)
		local ok, err = replace(self, name, record)
		if ok then
			self._baseline = snapshot(self)
			self.Dirty = false
			self._holdAutosave = false
			self._editVersion += 1
		end
		refresh(self)
		return ok, err
	end

	function W:LoadConfig(name)
		name = name or self.Profile
		local record = self._catalog.Profiles[name]
		if not record then
			return false, "Profile not found."
		end
		local ok, err = restore(self, record)
		if not ok then
			return false, err
		end
		activate(self, name)
		if self._catalog.Current ~= name then
			local draft = copy(self._catalog)
			draft.Current = name
			ok, err = commit(self, draft)
		end
		refresh(self)
		return ok, err
	end

	function W:DeleteConfig(name)
		name = name or self.Profile
		local draft = copy(self._catalog)
		local record = draft.Profiles[name]
		if not record then
			return false, "Profile not found."
		end
		draft.Backup = { Name = name, Record = record }
		draft.Profiles[name] = nil
		if draft.Current == name then
			draft.Current = nil
		end
		local ok, err = commit(self, draft)
		if ok and self.Profile == name then
			self._editVersion += 1
			self.Dirty = false
			self._baseline = snapshot(self)
			self._holdAutosave = true
		end
		refresh(self)
		return ok, err
	end

	function W:RenameConfig(old, new, duplicate)
		new = cleanName(new)
		if not new then
			return false, "Enter a profile name of 1–64 bytes."
		end
		local draft = copy(self._catalog)
		if not draft.Profiles[old] then
			return false, "Profile not found."
		end
		if draft.Profiles[new] then
			return false, "This profile already exists."
		end
		draft.Profiles[new] = copy(draft.Profiles[old])
		draft.Profiles[new].UpdatedAt = os.time()
		if not duplicate then
			draft.Profiles[old] = nil
			if draft.Current == old then
				draft.Current = new
			end
		end
		local ok, err = commit(self, draft)
		if ok and not duplicate and self.Profile == old then
			activate(self, new)
		end
		refresh(self)
		return ok, err
	end

	function W:DuplicateConfig(old, new)
		return self:RenameConfig(old, new, true)
	end

	function W:RestoreBackup()
		local backup = self._catalog.Backup
		if not backup then
			return false, "No backup yet."
		end
		local ok, err = replace(self, backup.Name, copy(backup.Record))
		if not ok then
			return false, err
		end
		return self:LoadConfig(backup.Name)
	end

	function W:ResetConfig()
		self._applying = true
		table.clear(self._pendingValues)
		table.clear(self.Favorites)
		for _, e in ipairs(table.clone(self.Elements)) do
			if not e.Destroyed then
				e.Favorite = false
				if eligible(e) then
					e:Reset()
				end
			end
		end
		if self.Options.Config.SaveAppearance then
			self:ResetTheme()
		end
		applyPreferences(self, self._initialPreferences)
		self:RefreshFavorites()
		self._applying = false
		self:ConfigChanged()
		return true
	end

	function W:ExportConfig(name)
		local record = if name then self._catalog.Profiles[name] else snapshot(self)
		if not record then
			return nil, "Profile not found."
		end
		return encode({ Version = 2, Name = name or self.Profile, Profile = record })
	end

	function W:ImportConfig(json, name)
		local data, err = decode(json)
		if not data then
			return false, err
		end
		local record = data.Profile
		if data.Version == 1 or (not data.Version and data.Flags) then
			record = { Values = data.Flags or data.Values, Favorites = data.Favorites }
			if type(data.Theme) == "string" then
				record.Look = { Theme = data.Theme }
			end
		elseif data.Version ~= 2 then
			return false, "Unsupported profile version."
		end
		if not validRecord(record) then
			return false, "Invalid profile data."
		end
		name = cleanName(name or data.Name or "Imported")
		local ok, reason = replace(self, name, record)
		if not ok then
			return false, reason
		end
		return self:LoadConfig(name)
	end

	function W:ConfigChanged()
		local cfg = self.Options.Config
		if self.Destroyed or self._applying or not cfg.Enabled or not self._baseline then
			return
		end
		self._editVersion += 1
		self.Dirty = true
		if self._checking then
			return
		end
		self._checking = true
		task.defer(function()
			self._checking = false
			if self.Destroyed then
				return
			end
			self.Dirty = not same(self._baseline, snapshot(self))
			if not self.Dirty or not cfg.AutoSave or self._holdAutosave then
				return
			end
			local token = self._editVersion
			task.delay(clamp(cfg.AutoSaveDelay, 0.4, 60, 2), function()
				if
					self.Destroyed
					or self._holdAutosave
					or token ~= self._editVersion
					or not self.Dirty
					or not cfg.AutoSave
				then
					return
				end
				local ok, err = self:SaveConfig()
				if not ok then
					self:Notify({ Title = "Autosave failed", Type = "Warning", Content = err })
				end
			end)
		end)
	end

	local function connect(w)
		local remote = Storage:WaitForChild("VesperData", 5)
		if w.Destroyed or not remote or not remote:IsA("RemoteFunction") then
			return false
		end
		local ok, accepted, body, revision = pcall(function()
			return remote:InvokeServer("Read")
		end)
		if not ok or not accepted then
			return false
		end
		if body then
			local catalog = decode(body)
			if not catalog or catalog.Version ~= 2 or type(catalog.Profiles) ~= "table" then
				return false
			end
			for name, record in pairs(catalog.Profiles) do
				if not cleanName(name) or not validRecord(record) then
					return false
				end
			end
			if
				catalog.Backup
				and (
					type(catalog.Backup) ~= "table"
					or not cleanName(catalog.Backup.Name)
					or not validRecord(catalog.Backup.Record)
				)
			then
				return false
			end
			w._catalog = catalog
		end
		w._remote, w._revision = remote, revision
		w.SyncStatus = "Synced"
		return true
	end

	function W:StartProfiles()
		self._initialLook = appearance(self)
		self._initialPreferences = preferences(self)
		self._baseline = snapshot(self)
		local cfg = self.Options.Config
		if not cfg.Enabled then
			return
		end
		task.defer(function()
			if self.Destroyed then
				return
			end
			if self._cloud and not connect(self) then
				self._cloud = false
				self.SyncStatus = "Session only"
				self._catalog = memory[self._profileKey] or freshCatalog()
				if not self.Destroyed then
					self:Notify({
						Title = "Cloud storage unavailable",
						Content = "Profiles will stay in this session.",
						Type = "Warning",
					})
				end
			end
			if self.Destroyed then
				return
			end
			for _, key in ipairs({ "AutoLoad", "AutoSave", "SaveAppearance" }) do
				if type(self._catalog[key]) == "boolean" then
					cfg[key] = self._catalog[key]
				end
			end
			if self.Dirty and self._catalog.Profiles[self.Profile] then
				-- Never overwrite an existing profile with edits made during a slow read.
				self._holdAutosave = true
				self:Notify({
					Title = "Choose which settings to keep",
					Type = "Warning",
					Content = "Edits made while profiles loaded are still here. Save or load a profile to resume autosave.",
				})
			elseif cfg.AutoLoad and not self.Dirty then
				local name = self._catalog.Current or self.Profile
				if self._catalog.Profiles[name] then
					self:LoadConfig(name)
				end
				if not cfg.SaveAppearance and self._catalog.Look then
					self:LoadTheme()
				end
			end
			refresh(self)
		end)
	end

	for _, method in ipairs({
		"SetTheme",
		"SetAccent",
		"SetScale",
		"SetTransparency",
		"ResetTheme",
		"ExportTheme",
		"ImportTheme",
		"SaveTheme",
		"LoadTheme",
		"SetConfigOptions",
		"GetProfiles",
		"PreviewConfig",
		"SaveConfig",
		"LoadConfig",
		"ResetConfig",
		"DeleteConfig",
		"RenameConfig",
		"DuplicateConfig",
		"RestoreBackup",
		"ExportConfig",
		"ImportConfig",
	}) do
		V[method] = function(_, ...)
			local active = V.Active
			assert(active and not active.Destroyed, "Create a Vesper window first")
			return active[method](active, ...)
		end
	end
end
