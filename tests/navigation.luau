local runtime = require("./Runtime")
local rb = require("@lune/roblox")
local Vesper, _, step = runtime()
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
