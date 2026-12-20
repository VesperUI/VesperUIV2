-- Headless Luau test fixture for the local client library. No renderer or network.
-- Lune supplies actual Roblox value types and property metadata. GUI layout, input
-- and tween completion are deterministic approximations for state/contract tests.
local rb = require("@lune/roblox")
local serde = require("@lune/serde")
local task = require("@lune/task")
local luau = require("@lune/luau")
local fs = require("@lune/fs")

local function signal()
	local result = { connections = {} }
	function result:Connect(fn)
		local c = { Connected = true, callback = fn }
		function c:Disconnect()
			self.Connected = false
		end
		table.insert(self.connections, c)
		return c
	end
	function result:Once(fn)
		local c
		c = self:Connect(function(...)
			c:Disconnect()
			fn(...)
		end)
		return c
	end
	function result:Fire(...)
		for _, c in ipairs(table.clone(self.connections)) do
			if c.Connected then
				c.callback(...)
			end
		end
	end
	return result
end

local db, schemas = rb.getReflectionDatabase(), {}
local function schema(class)
	if schemas[class] then
		return schemas[class]
	end
	local def = assert(db:GetClass(class), "No such Roblox class " .. class)
	local fields = if def.Superclass then table.clone(schema(def.Superclass)) else {}
	for name, prop in pairs(def.Properties) do
		fields[name] = prop
	end
	schemas[class] = fields
	return fields
end

local types = {
	String = "string",
	Bool = "boolean",
	Float32 = "number",
	Float64 = "number",
	Int32 = "number",
	Int64 = "number",
	ContentId = "string",
	Ref = "table",
}
local function validate(class, key, value)
	local field = class .. "." .. key
	local prop = assert(schema(class)[key], "Unknown property " .. field)
	assert(prop.Scriptability == "ReadWrite" or key == "Parent", "Not writable " .. field)
	local kind = prop.Datatype
	if value == nil and kind == "Ref" then
		return
	end
	local actual = if typeof(value) == "EnumItem" then tostring(value.EnumType) else typeof(value)
	assert(actual == (types[kind] or kind), field .. " requires " .. kind .. ", received " .. actual)
end

local events = {}
for name in
	(
		"Activated InputBegan InputChanged InputEnded MouseEnter MouseLeave MouseMoved MouseButton1Click MouseButton2Click "
		.. "MouseButton1Down MouseButton1Up TouchLongPress TouchTap Changed Focused FocusLost ReturnPressedFromOnScreenKeyboard "
		.. "Destroying ChildAdded ChildRemoved DescendantAdded AncestryChanged SelectionGained SelectionLost Event"
	):gmatch("%S+")
do
	events[name] = true
end

local defaults = {}
local function newRuntime()
	local focused
	local methods, mt = {}, {}
	local function instance(class)
		schema(class)
		local obj = setmetatable({
			ClassName = class,
			_props = { Name = class },
			_children = {},
			_signals = {},
			_destroyed = false,
		}, mt)
		if class == "BindableEvent" then
			obj._props.Event = signal()
		end
		return obj
	end
	function methods:IsA(class)
		local name = self.ClassName
		while name do
			if name == class then
				return true
			end
			name = db:GetClass(name).Superclass
		end
		return false
	end
	function methods:GetChildren()
		return table.clone(self._children)
	end
	function methods:GetDescendants()
		local all = {}
		local function visit(parent)
			for _, child in ipairs(parent._children) do
				table.insert(all, child)
				visit(child)
			end
		end
		visit(self)
		return all
	end
	function methods:FindFirstChild(name, recursive)
		for _, child in ipairs(recursive and self:GetDescendants() or self._children) do
			if child.Name == name then
				return child
			end
		end
		return nil
	end
	methods.WaitForChild = methods.FindFirstChild
	function methods:FindFirstChildOfClass(name)
		for _, child in ipairs(self._children) do
			if child.ClassName == name then
				return child
			end
		end
		return nil
	end
	function methods:FindFirstAncestorWhichIsA(class)
		local p = self.Parent
		while p do
			if p:IsA(class) then
				return p
			end
			p = p.Parent
		end
		return nil
	end
	function methods:GetPropertyChangedSignal(key)
		if not self._signals[key] then
			self._signals[key] = signal()
		end
		return self._signals[key]
	end
	function methods:Destroy()
		if self._destroyed then
			return
		end
		self._destroyed = true
		self.Destroying:Fire()
		if focused == self then
			focused = nil
		end
		for _, child in ipairs(self:GetChildren()) do
			child:Destroy()
		end
		self.Parent = nil
		for _, event in pairs(self._signals) do
			for _, c in ipairs(event.connections) do
				c:Disconnect()
			end
		end
	end
	function methods:Fire(...)
		self.Event:Fire(...)
	end
	function methods:CaptureFocus()
		focused = self
		self.Focused:Fire()
	end
	function methods:ClearAllChildren()
		for _, child in ipairs(self:GetChildren()) do
			child:Destroy()
		end
	end
	function methods:Clone()
		local copy = instance(self.ClassName)
		for key, value in pairs(self._props) do
			if key ~= "Parent" then
				copy[key] = value
			end
		end
		for _, child in ipairs(self:GetChildren()) do
			child:Clone().Parent = copy
		end
		return copy
	end
	function methods:IsFocused()
		return focused == self
	end
	function methods:ReleaseFocus(enter)
		if focused == self then
			focused = nil
			self.FocusLost:Fire(enter or false)
		end
	end
	function methods:Play() end
	local zero, size = rb.Vector2.zero, rb.Vector2.new(1200, 800)
	function mt:__index(k)
		if methods[k] then
			return methods[k]
		end
		local value = self._props[k]
		if value ~= nil or k == "Parent" then
			return value
		end
		if events[k] then
			return self:GetPropertyChangedSignal("event:" .. k)
		end
		if k == "AbsoluteSize" or k == "AbsoluteWindowSize" then
			return size
		end
		if
			k == "AbsolutePosition"
			or k == "AbsoluteContentSize"
			or k == "TextBounds"
			or k == "AbsoluteCanvasSize"
		then
			return zero
		end
		local child = self:FindFirstChild(k)
		if child then
			return child
		end
		local class = self.ClassName
		assert(schema(class)[k], "Unknown member " .. class .. "." .. k)
		defaults[class] = defaults[class] or rb.Instance.new(class)
		local ok, original = pcall(function()
			return defaults[class][k]
		end)
		if ok then
			return original
		end
		return nil
	end
	function mt:__newindex(k, value)
		validate(self.ClassName, k, value)
		local old = self._props[k]
		if old == value then
			return
		end
		self._props[k] = value
		if k == "Parent" then
			if old then
				table.remove(old._children, table.find(old._children, self))
				old.ChildRemoved:Fire(self)
			end
			if value then
				table.insert(value._children, self)
				value.ChildAdded:Fire(self)
				local p = value
				while p do
					if p._signals["event:DescendantAdded"] then
						p.DescendantAdded:Fire(self)
					end
					p = p.Parent
				end
			end
		end
		if self._signals[k] then
			self._signals[k]:Fire()
		end
		if self._signals["event:Changed"] then
			self.Changed:Fire(k)
		end
	end

	local playerGui = instance("PlayerGui")
	local player = { Name = "TestPlayer", DisplayName = "Player One", UserId = 123, PlayerGui = playerGui }
	function player:WaitForChild(name)
		return self[name]
	end
	local services = {
		Players = {
			LocalPlayer = player,
			GetPlayers = function()
				return { player }
			end,
			PlayerAdded = signal(),
			PlayerRemoving = signal(),
		},
		UserInputService = {
			InputBegan = signal(),
			InputEnded = signal(),
			InputChanged = signal(),
			WindowFocusReleased = signal(),
			GetFocusedTextBox = function()
				return focused
			end,
			IsKeyDown = function()
				return false
			end,
		},
		TextService = {
			GetTextSize = function(_, str, fontSize, _, bounds)
				local width = #str * fontSize * 0.57
				return rb.Vector2.new(
					math.min(width, bounds.X),
					fontSize * math.max(1, math.ceil(width / bounds.X))
				)
			end,
		},
		Lighting = instance("Lighting"),
		ReplicatedStorage = instance("ReplicatedStorage"),
		GuiService = {},
		RunService = { Heartbeat = signal(), RenderStepped = signal() },
		HttpService = {
			JSONEncode = function(_, val)
				return serde.encode("json", val)
			end,
			JSONDecode = function(_, json)
				return serde.decode("json", json)
			end,
		},
		TweenService = {
			Create = function(_, target, _, goals)
				local tween = { Completed = signal() }
				function tween:Play()
					for k, v in pairs(goals) do
						target[k] = v
					end
					self.PlaybackState = rb.Enum.PlaybackState.Completed
					self.Completed:Fire(self.PlaybackState)
				end
				function tween:Cancel() end
				return tween
			end,
		},
	}
	local now, pending = 0, {}
	local function delay(seconds, callback, ...)
		local job = { at = now + seconds, args = table.pack(...), callback = callback }
		table.insert(pending, job)
		return job
	end
	local function step(dt)
		now += dt
		services.RunService.Heartbeat:Fire(dt)
		local current = pending
		pending = {}
		for _, job in ipairs(current) do
			if job.at <= now then
				job.callback(table.unpack(job.args, 1, job.args.n))
			else
				table.insert(pending, job)
			end
		end
	end
	local env = table.clone(rb)
	-- Mock instances still behave like Roblox userdata when Luau checks types
	-- or copies a table of settings that includes a viewport source.
	env.type = function(v)
		return if getmetatable(v) == mt then "userdata" else type(v)
	end
	env.typeof = function(v)
		return if getmetatable(v) == mt then "Instance" else typeof(v)
	end
	-- Studio supports both names for the zero key. Lune only retains its canonical name.
	local keyCodes = setmetatable({ Unknown = rb.Enum.KeyCode:FromValue(0) }, {
		__index = function(_, key)
			return rb.Enum.KeyCode[key]
		end,
	})
	env.Enum = setmetatable({ KeyCode = keyCodes }, {
		__index = function(_, key)
			return rb.Enum[key]
		end,
	})
	env.Instance = { new = instance }
	env.game = {
		GetService = function(_, name)
			return assert(services[name], "Missing service " .. name)
		end,
	}
	env.TweenInfo = {
		new = function(...)
			return { ... }
		end,
	}
	env.task = {
		spawn = task.spawn,
		wait = task.wait,
		delay = delay,
		defer = function(fn, ...)
			return delay(0, fn, ...)
		end,
	}
	env.warn = function(...)
		error("Unexpected Vesper warning: " .. table.concat({ ... }, " "), 2)
	end
	local library = luau.load(fs.readFile("dist/Vesper.luau"), { environment = env, debugName = "Vesper" })()
	local function example(runLoader)
		local module = instance("ModuleScript")
		module.Name, module.Parent = "Vesper", services.ReplicatedStorage
		local exampleEnv = table.clone(env)
		exampleEnv.require = function(target)
			assert(target == module, "The example must use ReplicatedStorage.Vesper")
			return library
		end
		exampleEnv.workspace = instance("Workspace")
		local camera = instance("Camera")
		camera.Parent = exampleEnv.workspace
		exampleEnv.workspace.CurrentCamera = camera
		camera.FieldOfView = 70
		if runLoader then
			return runLoader(exampleEnv), camera
		end
		luau.load(fs.readFile("examples/Example.client.luau"), { environment = exampleEnv, debugName = "Example" })()
		return library.Active, camera
	end
	return library, services, step, example
end

return newRuntime
