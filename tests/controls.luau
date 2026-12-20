-- Run from the repository root after building dist/Vesper.luau.
local Roblox = require("@lune/roblox")
local V, services, step = require("./Runtime")()
local Enum, Color3, Vector3 = Roblox.Enum, Roblox.Color3, Roblox.Vector3
local window = V:CreateWindow({ Config = { Enabled = false }, Motion = { Enabled = false } })
local section = window:Tab("Test", "settings"):Section("Controls", "Left")
local function find(root, class, index)
	local remaining = index or 1
	for _, v in ipairs(root:GetDescendants()) do
		if v.ClassName == class then
			remaining -= 1
			if remaining == 0 then
				return v
			end
		end
	end
	error("Missing " .. class .. " in " .. root.Name)
end

local count = 0
local toggle = section:Toggle("Enabled", true, function()
	count += 1
end)
assert(toggle:Get() and count == 0)
local hit = find(toggle.Header, "TextButton")
hit.Activated:Fire()
assert(not toggle:Get() and count == 1)
toggle:SetDisabled(true)
hit.Activated:Fire()
assert(not toggle:Get() and count == 1)
toggle:Set(true, true)
assert(toggle:Get() and count == 1)

local slider =
	section:Slider({ Name = "Speed", Range = { 0.25, 4 }, Increment = 0.25, Suffix = "x", Default = 1.3 })
assert(slider:Get() == 1.25)
local number = find(slider.Header, "TextBox")
local function enter(box, value, submitted)
	box:CaptureFocus()
	box.Text = value
	box:ReleaseFocus(submitted ~= false)
end
enter(number, "3.43")
assert(slider:Get() == 3.5 and number.Text == "3.50x")
enter(number, "oops")
assert(slider:Get() == 3.5)
local range = section:RangeSlider("Bounds", -10, 10, { 8, -11 })
assert(range:Get()[1] == -10 and range:Get()[2] == 8)
enter(find(range.Header, "TextBox"), "-6, 4")
assert(range:Get()[1] == -6 and range:Get()[2] == 4)

local input = section:Input({ Name = "Count", Numeric = true, Enter = true, MaxLength = 3, Default = "12" })
enter(input.TextBox, "79", false)
assert(input:Get() == "12")
enter(input.TextBox, "7890")
assert(input:Get() == "789")
enter(input.TextBox, "abc")
assert(input:Get() == "789")
local action = section:Button({
	Name = "Run",
	Icon = "send",
	Callback = function()
		count += 1
	end,
})
find(action.Header, "TextButton").Activated:Fire()
assert(count == 2 and not action.Loading)
local checkbox = section:Checkbox("Flag", true)
assert(checkbox:Get())

local dropdown =
	section:Dropdown({ Name = "Choice", Options = { "One", "Two", "Three" }, Default = { "Two" }, Multi = true })
assert(dropdown:Get()[1] == "Two")
local menu = find(dropdown.Header, "TextButton")
assert(not dropdown:Body().Visible)
menu.Activated:Fire()
assert(dropdown:Body().Visible)
local search = find(dropdown:Body(), "TextBox")
search.Text = "thr"
local list = find(dropdown:Body(), "ScrollingFrame")
assert(not find(list, "TextButton", 1).Visible and find(list, "TextButton", 3).Visible)
find(list, "TextButton", 3).Activated:Fire()
assert(#dropdown:Get() == 2 and dropdown:Get()[2] == "Three")
dropdown:SetOptions({ "Three", "Four" })
assert(#dropdown:Get() == 1 and dropdown:Get()[1] == "Three")
menu.Activated:Fire()
assert(not dropdown:Body().Visible)
local segment = section:Segmented("Mode", { "A", "B" }, "B")
find(segment:Body(), "TextButton", 1).Activated:Fire()
assert(segment:Get() == "A")
local checks = section:CheckboxGroup("Channels", { "SFX", "Music" }, { "SFX" })
find(checks:Body(), "TextButton", 2).Activated:Fire()
assert(#checks:Get() == 2)
local people = section:PlayerSelector({ Name = "Users", Default = services.Players.LocalPlayer.Name })
assert(people:Get() == services.Players.LocalPlayer.Name)
services.Players.PlayerRemoving:Fire(services.Players.LocalPlayer)
assert(people:Get() == "")

local red = Color3.fromRGB(255, 0, 0)
local picker = section:ColorPicker({ Name = "Accent", Default = red, Transparency = true, Swatches = true })
assert(picker:Get().Color == red)
assert(not picker:Body().Visible)
find(picker.Header, "TextButton").Activated:Fire()
assert(picker:Body().Visible)
enter(find(picker:Body(), "TextBox", 1), "#00ff00")
assert(picker:Get().Color == Color3.fromRGB(0, 255, 0))
enter(find(picker:Body(), "TextBox", 2), "0, 0, 255")
assert(picker:Get().Color == Color3.fromRGB(0, 0, 255))
enter(find(picker:Body(), "TextBox", 3), "75")
assert(picker:Get().Transparency == 0.75)
local gradient = section:GradientPicker({ Name = "Stops", Colors = { red, "#FFFFFF" }, Rotation = 30 })
assert(#gradient:Get().Colors == 2 and gradient:Get().Rotation == 30)
find(gradient.Header, "TextButton").Activated:Fire()
find(gradient:Body(), "TextButton", 8).Activated:Fire()
assert(#gradient:Get().Colors == 3)
find(gradient:Body(), "TextButton", 7).Activated:Fire()
assert(#gradient:Get().Colors == 2)
enter(find(gradient:Body(), "TextBox", 3), "82")
assert(gradient:Get().Rotation == 82)

local ui = services.UserInputService
local track = find(slider:Body(), "TextButton")
local pointer = { UserInputType = Enum.UserInputType.MouseButton1, Position = Vector3.new(0, 0, 0) }
track.InputBegan:Fire(pointer)
assert(slider:Get() == 0.25)
ui.InputChanged:Fire({
	UserInputType = Enum.UserInputType.MouseMovement,
	Position = Vector3.new(track.AbsoluteSize.X, 0, 0),
})
assert(slider:Get() == 4)
ui.InputEnded:Fire(pointer)
ui.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = Vector3.zero })
assert(slider:Get() == 4)

local states, changed = {}, nil
local key = section:Keybind({
	Name = "Map",
	Mode = "Hold",
	Default = "M",
	Callback = function(value)
		table.insert(states, value)
	end,
	OnChangedCallback = function(value)
		changed = value
	end,
})
local function press(code)
	local event = { KeyCode = code, UserInputType = Enum.UserInputType.Keyboard }
	ui.InputBegan:Fire(event, false)
	step(0)
	ui.InputEnded:Fire(event)
end
press(Enum.KeyCode.M)
assert(#states == 2 and states[1] and not states[2])
find(key.Header, "TextButton").Activated:Fire()
press(Enum.KeyCode.Q)
assert(key:Get() == "Q" and changed == "Q" and #states == 2)
press(Enum.KeyCode.M)
assert(#states == 2)
press(Enum.KeyCode.Q)
assert(#states == 4)
key:Destroy()
press(Enum.KeyCode.Q)
assert(#states == 4)

section:Label("Ready"):SetText("Done")
section:Paragraph("Details", "Test"):SetText("More information")
section:Badge({ Name = "Status", Text = "Ready" }):SetText("Done")
section:Divider()
section:Image({ Image = 123, Height = 92 }):SetImage("rbxassetid://456")
local progress = section:ProgressBar("Task", 50)
progress:SetProgress(101)
assert(progress:Get() == 100)
section:Viewport({ Name = "Preview" })
window:Destroy()
print("Vesper control interactions passed")
