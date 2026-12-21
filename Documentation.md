# VesperUI V2 · Library guide

[Installation](README.md) · [Control examples](docs/Controls.md) · [Overlays](docs/Features.md) · [Themes and profiles](docs/Profiles.md)

## Create a window

Require `Vesper` from a LocalScript. Supply only the options you want to change. Each window gets its own copy of the defaults. These options show the Eclipse starting point.

```luau
local Vesper = require(game:GetService("ReplicatedStorage"):WaitForChild("Vesper"))
local window = Vesper:CreateWindow({
    Name = "Vesper", Version = "2.0", Theme = "Eclipse",
    Size = Vector2.new(790, 490), DisplayOrder = 50,
    Resizable = true, SnapToEdge = true, ConfirmClose = true,
    Accent = {
        Primary = Color3.fromHex("C0ACFF"),
        Secondary = Color3.fromHex("95CAFF"),
    },
    Appearance = {
        Font = "BuilderSans", TextScale = 1, IconSize = 16,
        CornerRadius = 16, Spacing = 12, Transparency = 0.05,
        GradientRotation = 0, Scale = 1, Blur = 0, ToggleStyle = "Pill",
    },
    Sidebar = {
        Width = 182, Collapsible = true, UserProfile = true,
        Search = true, Reorder = true, RememberTab = true,
    },
    Motion = {
        Enabled = true, ReducedMotion = false, Duration = 0.22,
        Style = "Smooth", Speed = 1, HoverEffects = true, SmoothScrolling = true,
    },
    Features = { Spotlight = true, Favorites = true, Notifications = true },
    Minimize = { Keybind = Enum.KeyCode.RightShift, Logo = { Size = 48 } },
    Loading = { Enabled = false },
    Config = { Storage = "Memory", Profile = "Default" },
})
```

- `Logo` accepts a numeric Roblox image ID or asset URI. The title bar, loading screen and floating button use the built-in VesperHub mark by default. Use `Minimize.Logo.Image` to override only the floating mark. `Subtitle` overrides the version caption. `Parent` defaults to the local PlayerGui.
- `Icon` on tabs, sections and controls accepts a Lucide name such as `"sliders-horizontal"`, a numeric image ID or a Roblox asset URI. Named icons use the included sprite index. Roblox must be able to load the images.
- The sidebar switches to icons under 710 logical pixels. When fewer than 535 pixels remain for content, both columns stack in section creation order. The scale shrinks further when the viewport cannot fit 410 × 325.
- Text scale ranges from 0.85 to 1.15. Window scale ranges from 0.65 to 1.6. Select `"Square"` for squared switches. Motion styles are `"Smooth"`, `"Spring"` and `"Linear"`. Scrolling uses native ScrollingFrames with optional elasticity.
- Create one window for the simplest setup. `Vesper.Active`, `Vesper.Flags` and `Vesper.Options` point to the most recently created window, its values and its flag-to-control map. Explicit window methods avoid relying on the active window.

### Phone sizing

The window centers on the phone display and stays clear of the Roblox top bar and screen cutouts. The limits below apply to the whole display. A smaller configured window or a tight safe area can reduce the final size.

| Orientation | Maximum width | Maximum height |
| --- | ---: | ---: |
| Landscape | 71.8% | 70.8% |
| Portrait | 87% | 46% |

The layout uses touch support, Roblox's small display classification and screen dimensions to recognize phones. A 44-unit title bar and a narrower sidebar make more room for content. Rotating the phone recenters the window. The library keeps the configured `Size` and `Appearance.Scale` in the profile, so `window:GetSize()` still reports the requested dimensions.

Tap the maximize icon to use the available safe area. Tap it again to return to the phone layout.

## Build the sidebar and pages

```luau
window:Category("Workspace")
local general = window:Tab("General", "sliders-horizontal")
local camera = general:Section({ Name = "Camera", Icon = "camera", Side = "Left" })
local hud = general:Groupbox("Interface", "Right")
local group = hud:SubTabs({ "HUD", "Map" })
group.Tabs[1]:Toggle({ Name = "Compass", Flag = "hud.compass", Default = true })
group.Tabs[2]:Checkbox("Show labels", true)

local gallery = window:Tab({
    Name = "Gallery", Badge = "3D", Icon = "box", Columns = 1,
    Lazy = function(tab)
        tab:Paragraph("Preview", "This content is built on first selection.")
    end,
})
gallery:SetBadge("New")

window:Category("Personal")
window:CreateFavoritesTab()
window:CreateKeybindsTab()
window:CreateThemeTab("Appearance")
window:CreateConfigTab()
window:CreateSettingsTab()
window:CreateHomeTab()
```

| Object | Operations |
| --- | --- |
| Window | `:Category(name)` inserts a heading. `:Tab(name, icon)` and `:Tab(options)` return a tab. `CreateCategory` and `CreateTab` are aliases. |
| Tab | Options include `Category`, `Selected`, `Columns`, `Badge`, `Tooltip`, `Lazy` and `Resettable`. Use `:Select()`, `:SetBadge(textOrNil)`, `:MoveTo(index)` and `:Destroy()`. `:OnSelected(fn)` returns a disconnect function. |
| Section | `:Section(name, side)` and `:Groupbox(name, side)` share the same implementation. The table form accepts `Collapsed` and `Collapsible`. Rename with `:Set(name)`, fold with `:SetCollapsed(true)` or remove with `:Destroy()`. Controls added directly to a tab use a headerless section. |
| Subtabs | Use `:SubTabs({ "A", "B" })` on a tab or section. `group:Tab("C")` adds a page. Each page accepts controls and has `:Select()`. |

Tab badges are optional. Use `Badge = "New"` when creating a tab, update it with `gallery:SetBadge(3)` or remove it with `gallery:SetBadge(nil)`. Blank strings clear the badge too. The compact sidebar hides all badges until it expands.

The first tab opens automatically. Mouse dragging reorders tabs within their category. `RememberTab` remembers the selected tab for another window with the same name and profile namespace in this client session. Spotlight indexes lazy controls after their first creation.

## Connect values to your game

```luau
local enabled = camera:Toggle({
    Name = "Smoothing", Flag = "camera.smooth", Default = true,
})
local amount = camera:Slider({
    Name = "Strength", Flag = "camera.strength",
    Min = 0, Max = 1, Increment = 0.05, Default = 0.5,
    EnabledWhen = { Flag = "camera.smooth" },
    Callback = function(value) print("Strength", value) end,
})

local disconnect = window:OnFlagChanged("camera.strength", function(value, previous)
    print(previous, "→", value)
end)
window:SetFlag("camera.strength", 0.7)
print(window:GetFlag("camera.strength"), amount:Get())
amount:Set(0.35, true)
amount:SetFavorite(true)
disconnect()
```

Use a unique `Flag` for each saved setting. Vesper derives missing flags from tab, section and control names. Stable explicit flags keep profiles working after labels change. `window.Flags` holds current values and `window.ByFlag` holds controls. Make changes with `:Set()` or `:SetFlag()` to trigger validation, display updates and dependency checks.

Creation renders the default silently. Read `:Get()` to apply that value immediately. A changed value normally runs the callback and flag observers. Pass `true` as the second argument of `:Set(value, silent)` or `:Reset(silent)`'s only argument to suppress them. A silent edit still updates flags and can mark the profile dirty. Keybind changes use `OnChangedCallback` while key activation uses `Callback`.

| Control method | Behavior |
| --- | --- |
| `:Get()`, `:Set(value, silent?)`, `:Reset(silent?)` | Read, update or restore a control's initial value. Use fresh tables when editing lists. |
| `:SetName(text)`, `:SetDescription(text)`, `:SetIcon(icon)`, `:SetTooltip(text)` | Edit the row header and hover hint. Content controls also have dedicated methods in the [control guide](docs/Controls.md). |
| `:SetVisible(bool)`, `:SetDisabled(bool)` | Override availability. Dependency rules still apply when re-enabled. |
| `:SetFavorite(bool)`, `:Focus()` | Pin a setting or open its tab, unfold its section and scroll to it. |
| `:Connect(signal, fn)`, `:OnDestroy(fn)`, `:Destroy()` | Bind a listener to the control lifetime, register cleanup or remove the control and its flag. |

`VisibleWhen`, `EnabledWhen` and `DisabledWhen` accept a condition, an array of conditions that must all match, or a function of the flags returning a boolean. A condition such as `{Flag = "mode", Value = "Auto", Not = true}` matches any value except Auto. Omitting `Value` tests for true. Use `IgnoreConfig = true` for temporary input and `NoFavorite = true` to disable pinning.

## Window lifetime

- `:SetSize(width, height)` also accepts a Vector2. `:GetSize()` returns the requested size. `:Maximize()` toggles and `:Maximize(false)` returns to the saved dimensions.
- `:Minimize()` leaves the floating logo available. `:Restore()` brings the window back. `:Hide()`, `:Show()` and `:Toggle()` control visibility without keeping a launcher on screen.
- `:Bind(key, down, up)` returns an unbind function. Avoid sharing the minimize key. Text input and modal dialogs suspend normal shortcut handling.
- `:Connect(signal, callback)` registers a listener for the window lifetime. Use `:Cleanup(fn)` to restore camera properties or release resources your game created.
- `:RequestClose()` follows the confirmation preference. `:Destroy()` immediately tears down the window, effects and managed listeners. Save unsaved work first.

See [the full example](examples/Example.client.luau) for a working client setup and [the profile guide](docs/Profiles.md) for JSON, autosave and the optional server adapter.
