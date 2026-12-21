-- From the project root, after building: lune run tests/smoke.luau
local runtime = require("./Runtime")
local rb = require("@lune/roblox")
local Vesper, services, step = runtime()
local w = Vesper:CreateWindow({ Name = "Fixture", Loading = { Enabled = true } })
assert(w.Root.Parent == w.Stage and w.Modal)
local logoCount = 0
for _, item in ipairs(w.Stage:GetDescendants()) do
	if item.Name == "VesperLogo" then
		logoCount += 1
		assert(item:FindFirstChild("Facet") and not item:FindFirstChildOfClass("ImageLabel"))
	end
end
assert(logoCount == 3, "Expected title bar, floating and loading marks")
step(2)
assert(not w.Modal)
local tab = w:Tab("General", "sliders-horizontal")
local left = tab:Section("Camera", "Left")
local right = tab:Section("Interface", "Right")
local calls = 0
local cam = left:Toggle({
	Name = "Smooth camera",
	Flag = "smooth",
	Default = false,
	Callback = function()
		calls += 1
	end,
})
local fov = left:Slider({
	Name = "Field of view",
	Min = 20,
	Max = 120,
	Step = 5,
	Default = 75,
	Flag = "fov",
	VisibleWhen = { Flag = "smooth" },
})
assert(not fov.Root.Visible and calls == 0)
cam:Set(true)
assert(fov.Root.Visible and calls == 1 and w:GetFlag("smooth"))
Vesper:SetFlag("fov", 91)
assert(fov:Get() == 90 and Vesper.Flags.fov == 90)
fov:Set(-1)
assert(fov:Get() == 20)
fov:Reset()
assert(fov:Get() == 75)
local observed = 0
local disconnect = w:OnFlagChanged("fov", function(value)
	observed = value
end)
fov:Set(105)
disconnect()
fov:Set(80)
assert(observed == 105)
local range = left:RangeSlider({ Name = "Bounds", Default = { 25, 75 }, Flag = "bounds" })
range:Set({ 40, 65 })
assert(range:Get()[2] == 65)
local mode = left:Dropdown({ Name = "View", Options = { "First", "Third" }, Default = "Third", Flag = "mode" })
mode:Set("First")
assert(mode:Get() == "First")
mode:SetOptions({ "First", "Custom" })
left:Checkbox("Field markers", false):Set(true)
left:CheckboxGroup("Layers", { "A", "B" }, { "A" }):Set({ "B" })
left:Segmented("Quality", { "Low", "High" }, "Low"):Set("High")
left:PlayerSelector({ Name = "Player" })
local bind = right:Keybind({ Name = "Menu", Default = "K", Flag = "key" })
bind:Set(rb.Enum.KeyCode.B)
assert(bind:Get() == "B")
local color = rb.Color3.fromRGB(120, 180, 200)
right:ColorPicker({ Name = "Tint", Flag = "tint", Default = color })
right:GradientPicker({ Name = "Gradient", Default = { color, rb.Color3.new(1, 1, 1) } })
right:Input({ Name = "Player name", Flag = "display" }):Set("Guest")
right:Button("Action", function() end):SetLoading(false)
right:Label("Status"):SetText("Ready")
right:Paragraph("Details", "Hello")
right:Badge({ Text = "Test" })
right:Divider()
right:ProgressBar("Progress", 25):SetProgress(50)
right:Image({ Image = 123 })
right:Viewport({ Name = "Preview" }):SetRotation(30)
local group = tab:SubTabs({ "A", "B" })
group.Tabs[2]:Toggle("Nested", true):Focus()
step(0)
print("Controls and flags passed")

cam:SetFavorite(true)
assert(w:SaveConfig("Camera"))
cam:Set(false)
fov:Set(100)
assert(w:LoadConfig("Camera"))
assert(cam:Get() and cam.Favorite and fov:Get() == 80)
local exported = assert(w:ExportConfig("Camera"))
assert(w:ImportConfig(exported, "Imported"))
assert(not w:ImportConfig("malformed"))
assert(w:DuplicateConfig("Imported", "Copy"))
assert(w:RenameConfig("Copy", "Renamed"))
assert(w:DeleteConfig("Renamed"))
assert(w:RestoreBackup())
assert(w:SetTheme("Glacier"))
local look = assert(w:ExportTheme())
w:ResetTheme()
assert(w:ImportTheme(look))
step(0)
print("Profile and theme round trips passed")

for _, name in ipairs({ "Home", "Favorites", "Keybinds", "Settings", "Theme", "Config" }) do
	local page = w["Create" .. name .. "Tab"](w)
	page:Select()
	step(0)
	assert(w.Selected == page)
end
print("Built-in pages passed")

local uis = services.UserInputService
uis.IsKeyDown = function(_, key)
	return key == rb.Enum.KeyCode.LeftControl
end
uis.InputBegan:Fire({ KeyCode = rb.Enum.KeyCode.K }, false)
uis.IsKeyDown = function()
	return false
end
step(0)
local query = assert(uis:GetFocusedTextBox())
query.Text = "field of view"
uis.InputBegan:Fire({ KeyCode = rb.Enum.KeyCode.Return }, true)
step(0)
assert(not w.Modal and w.Selected == tab)
left:SetCollapsed(true)
w:Spotlight()
step(0)
uis:GetFocusedTextBox().Text = "camera section"
uis.InputBegan:Fire({ KeyCode = rb.Enum.KeyCode.Return }, true)
step(0)
assert(not left.Collapsed)
w:Spotlight()
step(0)
uis.InputBegan:Fire({ KeyCode = rb.Enum.KeyCode.Escape }, true)
assert(not w.Modal)
local unbindTip = w:Tooltip(w.Root, function()
	return "Window hint"
end)
w.Root.MouseEnter:Fire()
step(0.5)
assert(w.Stage:FindFirstChild("Tooltip"))
unbindTip()
assert(not w.Stage:FindFirstChild("Tooltip"))
local dialog = w:Dialog({ Title = "Confirm?", Actions = { { Name = "Cancel" }, { Name = "OK" } } })
assert(w.Modal)
dialog:Close()
assert(not w.Modal)
local toast = w:Notify("Saved")
assert(toast == Vesper:Notify("Saved"))
toast.Instance.MouseEnter:Fire()
step(8)
assert(toast.Instance.Parent == w.Stage)
toast.Instance.MouseLeave:Fire()
step(8)
assert(toast.Instance.Parent == nil)
w:SetDoNotDisturb(true)
assert(w:Notify("Muted") == nil)
w:NotificationHistory()
assert(w.Modal)
w:CloseModal()
w:ClearNotifications()
w:SetDoNotDisturb(false)
w:Minimize()
assert(w.Minimized and not w.Root.Visible and w.LogoPosition)
local launcher = w.Stage:FindFirstChild("RestoreVesper")
local restore = launcher:FindFirstChild("Restore")
local touch = {
	UserInputType = rb.Enum.UserInputType.Touch,
	KeyCode = rb.Enum.KeyCode:FromValue(0),
	Position = rb.Vector3.new(50, 50, 0),
}
restore.InputBegan:Fire(touch)
touch.Position = rb.Vector3.new(1150, 50, 0)
uis.InputChanged:Fire(touch)
uis.InputEnded:Fire(touch)
local snapped = w.LogoPosition
assert(w.Minimized and snapped.X == w.Stage.AbsoluteSize.X - 34)
restore.InputBegan:Fire(touch)
uis.InputEnded:Fire(touch)
assert(w.Root.Visible and not w.Minimized and w.Root.GroupTransparency == 0)
w:Minimize()
assert(w.LogoPosition == snapped)
w:Restore()
w:SetSize(430, 360)
assert(w.Compact)
w:Maximize()
assert(w.Maximized)
print("Overlays and window transitions passed")

fov:Destroy()
assert(fov.Destroyed and w.ByFlag.fov == nil)
w:Destroy()
w:Destroy()
step(30)
assert(Vesper.Active == nil and w.Gui.Parent == nil and w.Blur.Parent == nil)
for _, service in ipairs({ services.UserInputService, services.RunService }) do
	for _, sig in pairs(service) do
		if type(sig) == "table" and sig.connections then
			for _, conn in ipairs(sig.connections) do
				assert(not conn.Connected, "Leaked service listener")
			end
		end
	end
end
print("Destruction and service cleanup passed")

local _, demoServices, tick, example = runtime()
local demo, camera = example()
tick(2)
assert(demo and camera.FieldOfView == 80)
for _, page in ipairs(demo.Tabs) do
	page:Select()
	tick(0)
	assert(page._badge.Visible == (page.Name == "Gallery"), "Unexpected badge on " .. page.Name)
end
assert(demo.Root:FindFirstChild("Preview", true))
demoServices.RunService.RenderStepped:Fire(1 / 60)
demo:Destroy()
assert(camera.FieldOfView == 70)
print("Example script, lazy gallery and camera restoration passed")

local custom = Vesper:CreateWindow({ Logo = 123, Minimize = { Logo = { Image = 456 } } })
local titleLogo = custom.Root:FindFirstChild("VesperLogo", true)
assert(titleLogo:FindFirstChildOfClass("ImageLabel").Image == "rbxassetid://123")
local floating = custom.Stage:FindFirstChild("RestoreVesper"):FindFirstChild("Restore")
assert(floating:FindFirstChildOfClass("ImageLabel").Image == "rbxassetid://456")
custom:Destroy()
print("VesperHub marks and custom logo overrides passed")
