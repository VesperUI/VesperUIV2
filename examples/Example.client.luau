-- Drop this LocalScript into StarterPlayerScripts with Vesper in ReplicatedStorage.
-- The test loader supplies Vesper directly. Studio uses the installed ModuleScript.
local Vesper = ... or require(game:GetService("ReplicatedStorage"):WaitForChild("Vesper"))
local player = game:GetService("Players").LocalPlayer
local window = Vesper:CreateWindow({
	Name = "Vesper",
	Version = "2.0",
	Theme = "Eclipse",
	Size = Vector2.new(790, 490),
	Minimize = {
		Keybind = Enum.KeyCode.RightShift,
		Logo = { Size = 48, Shape = "Circle", Draggable = true, SnapToEdge = true, Glow = true, IdleTransparency = 0.4 },
	},
	Config = { Enabled = true, Storage = "Memory", Profile = "Default", AutoSave = false, AutoLoad = true },
	Loading = { Enabled = true, Title = "Vesper", Subtitle = "Eclipse  /  Interface Suite", Duration = 1 },
})
local function preview()
	window:Notify({
		Title = "Vesper",
		Content = "Your workspace is ready. Press Ctrl + K to find a setting.",
		Type = "Success",
		Duration = 4,
	})
end
window:Category("Workspace")
local general = window:Tab("General", "sliders-horizontal")
local camera = general:Section({ Name = "Camera", Icon = "camera", Side = "Left" })
local view = workspace.CurrentCamera
local initialFov = if view then view.FieldOfView else 70
local initialMode = player.CameraMode
local function setFov(value)
	if workspace.CurrentCamera then
		workspace.CurrentCamera.FieldOfView = value
	end
end
local fov = camera:Slider({
	Name = "Field of view",
	Flag = "FOV",
	Icon = "scan",
	Min = 60,
	Max = 110,
	Default = 80,
	Suffix = "°",
	Callback = setFov,
})
setFov(fov:Get())
camera:Dropdown({
	Name = "Perspective",
	Icon = "box",
	Flag = "Perspective",
	Default = "Classic",
	Options = { "Classic", "First person" },
	Searchable = false,
	Callback = function(mode)
		player.CameraMode = if mode == "First person"
			then Enum.CameraMode.LockFirstPerson
			else Enum.CameraMode.Classic
	end,
})
camera:Toggle({ Name = "Smoothing", Flag = "Smoothing", Icon = "waves", Default = true })
camera:Toggle({ Name = "Camera shake", Flag = "Shake", Icon = "vibrate", Default = false })
camera:Slider({
	Name = "Sensitivity",
	Flag = "Sensitivity",
	Icon = "mouse",
	Min = 0,
	Max = 100,
	Default = 55,
	Suffix = "%",
	EnabledWhen = { Flag = "Smoothing" },
})
window:Cleanup(function()
	if view and view.Parent then
		view.FieldOfView = initialFov
	end
	player.CameraMode = initialMode
end)

local ui = general:Section({ Name = "Interface", Icon = "panels-top-left", Side = "Right" })
ui:Toggle({
	Name = "Show HUD",
	Description = "Keep game controls visible",
	Icon = "layout-dashboard",
	Flag = "HUD",
	Default = true,
	Keybind = "H",
})
ui:Toggle({
	Name = "Notifications",
	Description = "Allow in-game alerts",
	Icon = "bell",
	Flag = "Alerts",
	Default = true,
	Callback = function(on)
		window.Options.Notifications.Enabled = on
	end,
})
local menu = ui:Keybind({
	Name = "Menu key",
	Icon = "keyboard",
	Flag = "MenuKey",
	Default = "RightShift",
	DisplayOnly = true,
	IgnoreConfig = true,
	OnChangedCallback = function(key)
		window.Options.Minimize.Keybind = key
		window:ConfigChanged()
	end,
})
local accent = ui:ColorPicker({
	Name = "Accent color",
	Flag = "Accent",
	Icon = "palette",
	Default = window.Theme.Accent,
	Swatches = true,
	IgnoreConfig = true,
	Callback = function(color)
		window:SetAccent(color)
	end,
})
general:OnSelected(function()
	menu:Set(window.Options.Minimize.Keybind, true)
	accent:Set(window.Theme.Accent, true)
end)
ui:Button({ Name = "Preview notification", Icon = "send", Callback = preview })
local display = window:Tab("Display", "monitor")
local graphics = display:Section({ Name = "Rendering", Icon = "monitor" })
graphics:Segmented("Quality", { "Low", "Auto", "High" }, "Auto")
graphics:CheckboxGroup({ Name = "Effects", Options = { "Particles", "Bloom", "Shadows" }, Default = {
	"Bloom",
	"Shadows",
} })
graphics:RangeSlider({ Name = "Zoom range", Min = 1, Max = 100, Default = { 10, 65 } })
graphics:Dropdown({
	Name = "Filters",
	Options = { "Sharpness", "Depth of field", "Motion blur", "Vignette", "Grain", "Color grading" },
	Multi = true,
	Default = { "Color grading" },
})
local tint = display:Section({ Name = "Color", Icon = "palette", Side = "Right" })
tint:ColorPicker({ Name = "Tint", Transparency = 0.25, Default = Color3.fromHex("95CAFF") })
tint:GradientPicker({ Name = "Sky gradient", Colors = { "#161829", "#846EA5", "#C0ACFF" }, Rotation = 25 })
tint:Badge({ Name = "Editor", Text = "Preview", Color = "Accent" })
tint:Paragraph(
	"Try an edit",
	"Expand the gradient, choose a stop and drag the color marker. These values are local examples."
)
local audio = window:Tab("Audio", "headphones")
local mix = audio:Section({ Name = "Mixer", Icon = "sliders-horizontal" })
mix:Toggle({ Name = "Mute", Keybind = "M", Flag = "Mute" })
for _, channel in ipairs({ "Master", "Music", "Effects", "Ambient" }) do
	mix:Slider({ Name = channel, Min = 0, Max = 100, Default = 65, Suffix = "%", DisabledWhen = { Flag = "Mute" } })
end
local output = audio:Section("Output", "Right")
output:Checkbox("Spatial audio", true)
output:Dropdown("Channels", { "Stereo", "Mono" }, "Stereo")
output:Toggle({ Name = "Custom preset", Flag = "CustomAudio" })
output:Input({ Name = "Preset name", Default = "Headphones", MaxLength = 32, VisibleWhen = { Flag = "CustomAudio" } })
output:Button({
	Name = "Restore levels",
	Confirm = "Reset all four volume levels?",
	Callback = function()
		for _, e in ipairs(window.Elements) do
			if e.Section == mix and e.Kind == "Slider" then
				e:Reset()
			end
		end
	end,
})
local controls = window:Tab("Controls", "gamepad-2")
local keys = controls:Section({ Name = "Shortcuts", Icon = "keyboard" })
keys:Keybind({ Name = "Notification", Mode = "Press", Default = "N", Callback = preview })
keys:Keybind({
	Name = "Hold to preview",
	Default = "G",
	Mode = "Hold",
	Callback = function(down)
		if down then
			fov:Set(95)
		else
			fov:Reset()
		end
	end,
})
keys:Keybind({
	Name = "Toggle shake",
	Mode = "Toggle",
	Default = "J",
	Callback = function(on)
		window:SetFlag("Shake", on)
	end,
})
keys:Divider()
keys:PlayerSelector({ Name = "Teammate" })
local form = controls:Section("Player", "Right")
form:Input({ Name = "Display tag", Placeholder = "Your tag", Default = player.DisplayName, MaxLength = 20 })
form:Input({ Name = "Number", Numeric = true, Default = "01", MaxLength = 3 })
form:Label({ Text = "Hold or right-click a setting to pin it.", Style = 2 })
window:Category("Preferences")
window:CreateThemeTab("Appearance")
window:CreateConfigTab()
window:CreateSettingsTab()
window:Category("Library")
window:CreateFavoritesTab()
window:CreateKeybindsTab()
window:CreateHomeTab({
	GameName = "Eclipse showroom",
	Description = "Open General to try the controls. Use the minus button to tuck Vesper into its floating logo.",
	Changelog = { { Title = "Vesper 2.0", Text = "Eclipse • Theme Studio • Spotlight • Floating logo" } },
})
window:Tab({
	Name = "Gallery",
	Icon = "gallery-horizontal",
	Badge = "3D",
	Lazy = function(tab)
		local media = tab:Section({ Name = "Studio", Icon = "box" })
		local part = Instance.new("Part")
		part.Size = Vector3.new(3, 3, 3)
		part.Color = Color3.fromHex("C0ACFF")
		part.Material = Enum.Material.Glass
		media:Viewport({ Name = "Material", Model = part, Height = 150, AutoRotate = true })
		window:Cleanup(function()
			part:Destroy()
		end)
		media:Image({
			Name = "Avatar",
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150",
			Height = 84,
			ScaleType = Enum.ScaleType.Fit,
		})
		local group = tab:Groupbox("Details", "Right")
		local pages = group:SubTabs({ "Info", "Progress" })
		pages.Tabs[1]:Paragraph(
			"Live viewport",
			"Vesper fits a cloned object to the camera and leaves the source alone."
		)
		local progress = pages.Tabs[2]:ProgressBar("Completion", 35)
		pages.Tabs[2]:Button("Advance", function()
			progress:Set((progress:Get() + 5) % 105)
		end)
	end,
})
