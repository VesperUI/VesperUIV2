local runtime = require("./Runtime")
local rb = require("@lune/roblox")
local Vesper, services, step = runtime()
local count = 0
for key, icon in pairs(require("../src/Icons")) do
	local packed = assert(Vesper.Icons[key], key)
	assert(icon[1] == packed[1] and icon[2][1] == packed[2][1] and icon[2][2] == packed[2][2], key)
	assert(icon[3][1] == packed[3][1] and icon[3][2] == packed[3][2], key)
	count += 1
end
print("Verified sprite IDs and coordinates for", count, "icons")

local w = Vesper:CreateWindow({ Name = "Layout", Motion = { ReducedMotion = true } })
local home = w:Tab("Home")
local nextPage = w:Tab({ Name = "Other", Badge = "New" })
assert(not home._badge.Visible and home._badge.Text == "")
assert(nextPage._badge.Visible and nextPage._badge.Text == "New")
-- Configuring a navigation badge must not shadow the content constructor.
local status = nextPage:Badge({ Name = "Status", Text = "Ready" })
assert(status:Get() == "Ready")
local normalTitle = home._title.Size
home:SetBadge(0)
assert(home._badge.Visible and home._badge.Text == "0" and home._title.Size ~= normalTitle)
for _, blank in ipairs({ "", "   ", false }) do
	home:SetBadge(blank)
	w:Layout()
	assert(not home._badge.Visible and home._title.Size == normalTitle)
end
home:SetBadge("V2"):SetBadge(nil)
w:SetTheme("Rose")
assert(not home._badge.Visible and nextPage._badge.Visible)
w:ResetTheme()
local enabled = home:Toggle({ Name = "Advanced", Flag = "advanced" })
local side = home:Section("Advanced", "Right")
local setting = side:Slider({
	Name = "Scale",
	Flag = "scale",
	VisibleWhen = { Flag = "advanced", Value = false },
	DisabledWhen = { Flag = "advanced", Not = true },
})
assert(setting.Root.Visible and setting.Disabled)
enabled:Set(true, true)
assert(not setting.Root.Visible and not setting.Disabled)
assert(not pcall(function()
	home:Toggle({ Name = "Same", Flag = "advanced" })
end))
assert(side.Root.Parent == home.Right)
w._search.FindTab.Text = "other"
assert(not home.NavButton.Visible and nextPage.NavButton.Visible)
w.Stage._props.AbsoluteSize = rb.Vector2.new(360, 780)
w:Layout()
assert(w.Compact and w._find.Visible and home.NavButton.Visible and w._search.FindTab.Text == "")
assert(not nextPage._badge.Visible and not home._badge.Visible)
nextPage:SetBadge("3D")
assert(not nextPage._badge.Visible)
assert(side.Root.Parent == home.Left and not home.Right.Visible and w.Scale.Scale < 1)
w._find.Activated:Fire()
assert(w.Modal)
w:CloseModal()
w.Stage._props.AbsoluteSize = rb.Vector2.new(1280, 800)
w:Layout()
assert(not w.Compact and not w._find.Visible and side.Root.Parent == home.Right)
assert(nextPage._badge.Visible and nextPage._badge.Text == "3D" and not home._badge.Visible)
nextPage:SetBadge(nil)
w:Layout()
assert(not nextPage._badge.Visible)
print("Optional tab badges, tab content badges and compact visibility passed")
w:SetSize(500, 420)
assert(w.Compact and side.Root.Parent == home.Left)
w:Maximize()
assert(not w.Compact and side.Root.Parent == home.Right)
w:Maximize(false)
w:SetSize(790, 490)
local fontTab = w:CreateThemeTab()
fontTab:Select()
local size
for _, e in ipairs(w.Elements) do
	if e.Tab == fontTab and e.Name == "Text size" then
		size = e
	end
end
local base = setting.Label.TextSize
assert(size):Set(1.15)
assert(setting.Label.TextSize > base)
local look = assert(w:ExportTheme())
w:ResetTheme()
assert(setting.Label.TextSize == base)
assert(w:ImportTheme(look))
assert(setting.Label.TextSize > base)
nextPage:MoveTo(1)
assert(w.Tabs[1] == nextPage)
home:Select()
home:Destroy()
assert(w.Selected == nextPage and not w.ByFlag.advanced and not w.ByFlag.scale)
nextPage:Toggle({ Name = "Repeat", Flag = "advanced", Default = true })
assert(w:GetFlag("advanced"))
w:Destroy()
step(1)
print("Responsive layout, Spotlight, theme sizing and navigation lifecycle passed")

-- Use the full screen and the inset Stage independently, just as a notched
-- phone does. The fixture has no renderer, so measure the scaled offsets.
local input, gui = services.UserInputService, services.GuiService
local display
function gui:GetInsetArea(kind)
	assert(kind == rb.Enum.ScreenInsets.None)
	return display
end
input.TouchEnabled = true
gui.ViewportDisplaySize = rb.Enum.DisplaySize.Small
display = rb.Rect.new(0, 0, 1200, 800)
local phone = Vesper:CreateWindow({ Name = "Mobile layout", Motion = { ReducedMotion = true } })
local tab = phone:Tab("General")
local right = tab:Section("Interface", "Right")
local function viewport(width, height, left, top, rightInset, bottom)
	display = rb.Rect.new(-left, -top, width - left, height - top)
	phone.Stage._props.AbsoluteSize = rb.Vector2.new(width - left - rightInset, height - top - bottom)
	phone.Stage:GetPropertyChangedSignal("AbsoluteSize"):Fire()
end
local function rendered()
	local root = phone.Root
	local size = rb.Vector2.new(root.Size.X.Offset, root.Size.Y.Offset) * phone.Scale.Scale
	local center = rb.Vector2.new(root.Position.X.Offset, root.Position.Y.Offset)
	local lo, hi = center - size / 2, center + size / 2
	local bounds = phone.Stage.AbsoluteSize
	assert(lo.X >= -0.6 and lo.Y >= -0.6 and hi.X <= bounds.X + 0.6 and hi.Y <= bounds.Y + 0.6)
	return size, center - display.Min
end
local function checkLandscape(x, y)
	local size, center = rendered()
	assert(math.abs(size.X - x * 0.718) < 2.5 and math.abs(size.Y - y * 0.708) < 2.5, tostring(size))
	assert((center - rb.Vector2.new(x, y) / 2).Magnitude < 1, tostring(center))
	assert(phone._bar.Size.Y.Offset == 44 and phone.Main.Position.Y.Offset == 45)
end

viewport(2436, 1080, 132, 153, 111, 27)
checkLandscape(2436, 1080)
assert(phone.Sidebar.Size.X.Offset == 136 and right.Root.Parent == tab.Right)
viewport(1080, 2436, 0, 150, 0, 64)
local rotated = rendered()
assert(math.abs(rotated.X - 1080 * 0.87) < 3 and math.abs(rotated.Y - 2436 * 0.46) < 3)
viewport(904, 400, 49, 56, 42, 10)
checkLandscape(904, 400)
assert(not phone.Compact and phone._two)
local startSize, startCenter = rendered()
phone.Root._props.AbsoluteSize = startSize
phone.Root._props.AbsolutePosition = startCenter + display.Min - startSize / 2
local touch = { UserInputType = rb.Enum.UserInputType.Touch, Position = rb.Vector3.new(700, 274, 0) }
phone._resize.InputBegan:Fire(touch)
touch.Position = rb.Vector3.new(780, 310, 0)
input.InputChanged:Fire(touch)
input.InputEnded:Fire(touch)
checkLandscape(904, 400)
phone:SetSize(790, 490)
phone._center = nil
phone:Maximize(true)
assert(rendered().X > 750 and phone._bar.Size.Y.Offset == 56)
phone:Maximize(false)
checkLandscape(904, 400)
viewport(844, 390, 47, 50, 47, 14)
checkLandscape(844, 390)
viewport(667, 375, 0, 36, 0, 0)
checkLandscape(667, 375)
assert(phone.Compact and phone._find.Visible)
phone._center = rb.Vector2.new(480, 120)
phone:Minimize()
viewport(390, 844, 0, 54, 0, 25)
phone:Restore()
step(1)
local portraitSize, portraitCenter = rendered()
assert(phone.Compact and right.Root.Parent == tab.Left)
assert(portraitSize.X <= 390 * 0.87 + 1 and portraitSize.Y <= 844 * 0.46 + 1)
assert((portraitCenter - rb.Vector2.new(195, 422)).Magnitude < 1)
assert(phone:GetSize() == rb.Vector2.new(790, 490) and phone.Options.Appearance.Scale == 1)
viewport(812, 360, 50, 62, 38, 16)
rendered() -- An unusually tall inset wins over perfect centering.
phone:SetSize(1000, 600)
phone:SetScale(1.35)
viewport(904, 400, 49, 56, 42, 10)
checkLandscape(904, 400)
assert(phone:GetSize() == rb.Vector2.new(1000, 600) and phone.Options.Appearance.Scale == 1.35)
phone:SetScale(1)
phone:SetSize(500, 325)
assert(rendered().X < 500) -- A smaller custom window stays small.
phone:SetSize(790, 490)
viewport(1024, 768, 0, 36, 0, 0)
assert(rendered() == rb.Vector2.new(790, 490))
for _, kind in ipairs({ rb.Enum.DisplaySize.Medium, rb.Enum.DisplaySize.Large }) do
	gui.ViewportDisplaySize = kind
	viewport(904, 400, 0, 0, 0, 0)
	assert(rendered() == rb.Vector2.new(790, 380) and phone._bar.Size.Y.Offset == 56)
end
gui.ViewportDisplaySize = rb.Enum.DisplaySize.Small
input.TouchEnabled = false
phone:Layout()
assert(rendered() == rb.Vector2.new(790, 380))
phone:Destroy()
print("Phone safe areas, landscape size, rotation, maximization and non-phone defaults passed")
