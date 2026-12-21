<p align="center">
  <img src="docs/eclipse.svg" width="100%" alt="VesperUI V2 · Eclipse with the VesperHub logo">
</p>

<p align="center">
  <strong>A Luau UI library for Roblox</strong><br>
  Build a settings menu with 20 controls, live themes, searchable tabs and player profiles.
</p>

<p align="center">
  <a href="#use-it-in-your-experience"><strong>Studio setup</strong></a> &nbsp; · &nbsp;
  <a href="#library-only-loadstring"><strong>Loaders</strong></a> &nbsp; · &nbsp;
  <a href="#simple-example"><strong>Simple example</strong></a> &nbsp; · &nbsp;
  <a href="#component-examples"><strong>Components</strong></a> &nbsp; · &nbsp;
  <a href="Documentation.md"><strong>API guide</strong></a>
</p>

## In-game preview

<!-- Replace docs/eclipse-preview.png. tools/update_preview.py maintains both URLs. -->
<p align="center">
  <a href="docs/generated/eclipse-ce631b13b2ea2cf9.png"><img src="docs/generated/eclipse-ce631b13b2ea2cf9.png" width="100%" alt="VesperUI in Roblox with the General tab selected and Camera and Interface controls side by side"></a>
  <br>
  <sub>General tab · <a href="Changelog.md">Eclipse</a> · Player details hidden for privacy</sub>
</p>

## Try the demo

**[Studio demo](https://github.com/VesperUI/VesperUIV2/raw/refs/heads/main/dist/Eclipse.rbxlx)** · **[ModuleScript](https://github.com/VesperUI/VesperUIV2/raw/refs/heads/main/dist/Vesper.rbxmx)** · [Standalone Luau](https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/dist/Vesper.luau) · [Complete ZIP](https://github.com/VesperUI/VesperUIV2/archive/refs/heads/main.zip)

Open **Eclipse.rbxlx** in Roblox Studio and press **Play**. Try the camera controls in **General**, edit a theme in **Appearance**, then open **Gallery** for a rotating 3D preview.

**On phones**, Eclipse opens centered and leaves room around the window for the game. Rotate the phone to reflow the controls, or tap the maximize icon for more space. See [phone sizing](Documentation.md#phone-sizing) for the limits.

| Action | Shortcut |
| --- | --- |
| Minimize or restore | Press <kbd>Right Shift</kbd> or use **−** and tap the floating V. Drag the V to reposition it. |
| Find a setting | Press <kbd>Ctrl</kbd> + <kbd>K</kbd> or select the magnifier. |
| Pin or reset a control | Right-click or long-press its header. |
| Resize or maximize | Drag the lower-right grip or double-click the title bar. |

The demo restores your camera settings on close. Its audio and graphics controls illustrate how to collect values for your game. The [mountain backdrop](examples/Showroom.client.luau) belongs only to the demo place.

## Use it in your experience

1. Insert [Vesper.rbxmx](dist/Vesper.rbxmx) into **ReplicatedStorage** using **Insert from File**. Keep the `Vesper` ModuleScript and its children together.
2. Create a **LocalScript** under **StarterPlayer → StarterPlayerScripts**. Paste the code below.
3. Press **Play**. Toggle the compass and check **Output** for the new value.

```luau
local Vesper = require(game:GetService("ReplicatedStorage"):WaitForChild("Vesper"))
local Window = Vesper:CreateWindow({ Name = "Explorer", Theme = "Eclipse" })
local Main = Window:Tab("General", "compass")
local Section = Main:Section("Navigation")

Section:Toggle({
    Name = "Show compass", Flag = "hud.compass", Default = true,
    Callback = function(visible)
        print("Compass visible", visible)
    end,
})
```

For a single ModuleScript, use [Vesper.luau](dist/Vesper.luau) as its source. For a complete project, see the [11-tab demo script](examples/Example.client.luau).

## Library-only loadstring

For a test client that provides `game:HttpGet` and `loadstring`, choose **one** of the following. Both run code from `main`, including future changes. For a Studio LocalScript, use [the setup above](#use-it-in-your-experience).

**Library only** · Returns `Vesper` and waits for you to create a window.

```luau
local Vesper = loadstring(game:HttpGet("https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/dist/Vesper.luau?t=" .. os.time()))()
```

**Full demo** · Opens the latest example with all 11 tabs.

```luau
loadstring(game:HttpGet("https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/examples/Latest.luau?t=" .. os.time()))()
```

## Simple example

<details>
<summary><strong>Build My Hub</strong> · Two columns, six controls, five built-in pages and a floating logo</summary>

Copy the complete script below into a compatible test client. In Studio, replace the first line with `local Vesper = require(game:GetService("ReplicatedStorage"):WaitForChild("Vesper"))` after installing the ModuleScript.

```luau
local Vesper = loadstring(game:HttpGet("https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/dist/Vesper.luau?t=" .. os.time()))()

local Window = Vesper:CreateWindow({
    Name = "My Hub",
    Version = "1.0",
    Theme = "Eclipse",
    Size = Vector2.new(790, 490),
    Minimize = {
        Keybind = Enum.KeyCode.RightShift,
        Logo = {
            Size = 48,
            Draggable = true,
            SnapToEdge = true,
            Glow = true,
        },
    },
    Loading = {
        Enabled = true,
        Title = "My Hub",
        Subtitle = "Powered by VesperUI",
        Duration = 2,
    },
})

local Main = Window:Tab("Main", "house")
local Left = Main:Section("General", "Left")
local Right = Main:Section("Customization", "Right")

Left:Button({
    Name = "Click Me",
    Icon = "mouse-pointer-click",
    Callback = function()
        print("Button clicked!")
    end,
})

Left:Toggle({
    Name = "Enable Feature",
    Description = "Enable or disable this feature",
    Flag = "MyToggle",
    Default = false,
    Callback = function(Value)
        print("Toggle:", Value)
    end,
})

Left:Slider({
    Name = "Field of View",
    Flag = "FOV",
    Min = 60,
    Max = 120,
    Default = 70,
    Increment = 1,
    Suffix = "°",
    Callback = function(Value)
        local camera = workspace.CurrentCamera
        if camera then camera.FieldOfView = Value end
    end,
})

Right:Dropdown({
    Name = "Select Mode",
    Flag = "Mode",
    Options = { "Normal", "Advanced", "Custom" },
    Default = "Normal",
    Callback = function(Value)
        print("Selected:", Value)
    end,
})

Right:ColorPicker({
    Name = "Accent Color",
    Default = Color3.fromHex("C0ACFF"),
    Callback = function(Color)
        Window:SetAccent(Color)
    end,
})

Right:Input({
    Name = "Username",
    Placeholder = "Enter username...",
    Callback = function(Value)
        print("Username:", Value)
    end,
})

Window:Category("Personalization")
Window:CreateThemeTab()
Window:CreateConfigTab()
Window:CreateSettingsTab()
Window:CreateFavoritesTab()
Window:CreateKeybindsTab()

Window:Notify({
    Title = "My Hub",
    Content = "Successfully loaded!",
    Type = "Success",
    Duration = 5,
})
```

The slider updates the camera and the color picker changes the accent. Replace the `print` calls with your own game logic.

</details>

## Component examples

Start with the setup below in a Studio LocalScript. Then append any of the examples in this section. You can combine them in one script. In a compatible test client, replace the first line with the [library-only loader](#library-only-loadstring).

```luau
local Vesper = require(game:GetService("ReplicatedStorage"):WaitForChild("Vesper"))
local Window = Vesper:CreateWindow({ Name = "Workshop", Theme = "Eclipse" })
local Main = Window:Tab("Main", "house")
local Section = Main:Section("Controls", "Left")
```

[Layout](#layout) · [Actions and inputs](#actions-and-inputs) · [Choices](#choices) · [Colors](#colors) · [Content and media](#content-and-media) · [Overlays](#overlays) · [Built-in pages](#built-in-pages)

### Layout

<details>
<summary><strong>Category · Tab · Section · Groupbox · SubTabs</strong> — Organize a page</summary>

```luau
Window:Category("Workspace")
local Display = Window:Tab({ Name = "Display", Icon = "monitor", Badge = "New" })
local Effects = Display:Section({ Name = "Effects", Icon = "sparkles", Side = "Left" })
local Preview = Display:Groupbox("Preview", "Right")
local Pages = Preview:SubTabs({ "Day", "Night" })

Effects:Toggle("Bloom", true, print)
Pages.Tabs[1]:Label("Daylight preview")
Pages.Tabs[2]:Label("Moonlight preview")
Pages.Tabs[2]:Select()
Display:Select()
```

`Groupbox` is an alias for `Section`. Call `Effects:SetCollapsed(true)` to fold the section, or use `Columns = 1` on a tab to stack its sections.

</details>

### Actions and inputs

<details>
<summary><strong>Button · Toggle</strong> — Switch a setting and confirm a reset</summary>

```luau
local hud = Section:Toggle({
    Name = "Show HUD", Flag = "hud.enabled", Default = true,
    Keybind = Enum.KeyCode.H,
    Callback = function(enabled)
        print("HUD visible", enabled)
    end,
})

Section:Button({
    Name = "Restore HUD", Icon = "rotate-ccw",
    Confirm = "Reset the HUD to its initial state?",
    LoadingText = "Restoring…",
    Callback = function()
        hud:Reset()
    end,
})
```

Press <kbd>H</kbd> to toggle. Use `hud:Get()` to read the initial value. Creating a control skips its callback.

</details>

<details>
<summary><strong>Slider · RangeSlider</strong> — Adjust one value or two endpoints</summary>

```luau
Section:Slider({
    Name = "Sensitivity", Flag = "camera.sensitivity",
    Min = 0, Max = 2, Increment = 0.05, Decimals = 2,
    Default = 0.75, Suffix = "×", Callback = print,
})

Section:RangeSlider({
    Name = "Zoom limits", Flag = "camera.zoom",
    Min = 1, Max = 100, Step = 1, Default = { 10, 65 },
    Callback = function(pair)
        print("Nearest", pair[1], "Farthest", pair[2])
    end,
})
```

Click the numeric readout to type a value. A range accepts a pair such as `10, 65`.

</details>

<details>
<summary><strong>Input</strong> — Validate a name before accepting it</summary>

```luau
Section:Input({
    Name = "Preset name", Placeholder = "Evening",
    MaxLength = 24, IgnoreConfig = true,
    Validate = function(text)
        return text:find("%S") ~= nil
    end,
    Callback = function(text)
        print("Preset", text)
    end,
})
```

The field commits on focus loss. Use `Live = true` for immediate updates or `Enter = true` to require Enter. Numeric inputs still return strings.

</details>

<details>
<summary><strong>Keybind</strong> — Show a label while a key is held</summary>

```luau
local hint = Section:Label("Map open")
hint:SetVisible(false)

Section:Keybind({
    Name = "Hold for map", Flag = "map.key", Default = "M", Mode = "Hold",
    OnChangedCallback = function(key)
        print("New shortcut", key)
    end,
    Callback = function(held)
        hint:SetVisible(held)
    end,
})
```

Use `"Press"` for one action per press or `"Toggle"` to alternate between two states. Click the key to reassign it.

</details>

### Choices

<details>
<summary><strong>Checkbox · CheckboxGroup</strong> — Enable alerts and choose which ones to receive</summary>

```luau
Section:Checkbox({
    Name = "Receive alerts", Flag = "alerts.enabled", Default = true,
    Callback = print,
})

Section:CheckboxGroup({
    Name = "Alert types", Flag = "alerts.types",
    Options = { "Friends", "Invites", "Events" },
    Default = { "Friends", "Events" },
    EnabledWhen = { Flag = "alerts.enabled" },
    Callback = function(names)
        print(table.concat(names, ", "))
    end,
})
```

A single checkbox returns a boolean. A group returns a list. Uncheck **Receive alerts** to see `EnabledWhen` disable the group.

</details>

<details>
<summary><strong>Dropdown</strong> — Offer single selection, search and multiple selection</summary>

```luau
local weather = Section:Dropdown({
    Name = "Weather", Flag = "sky.weather",
    Options = { "Clear", "Cloudy", "Rain" }, Default = "Clear",
    Callback = print,
})
weather:SetOptions({ "Clear", "Cloudy", "Rain", "Snow" })

Section:Dropdown({
    Name = "Layers", Flag = "sky.layers",
    Options = { "Stars", "Clouds", "Fog", "Mist" },
    Multi = true, Searchable = true, Default = { "Stars" },
    Callback = function(layers)
        print(table.concat(layers, ", "))
    end,
})
```

Single selection returns a string. Multi-selection returns an array of strings. You can also pass a function as `Options` to refresh the list whenever it opens.

</details>

<details>
<summary><strong>Segmented · PlayerSelector</strong> — Pick a view and a player</summary>

```luau
Section:Segmented({
    Name = "View", Flag = "view.mode",
    Options = { "Solo", "Follow" }, Default = "Solo",
    Callback = print,
})

Section:PlayerSelector({
    Name = "Follow player", ExcludeLocal = true, IgnoreConfig = true,
    VisibleWhen = { Flag = "view.mode", Value = "Follow" },
    Callback = function(username)
        local player = game:GetService("Players"):FindFirstChild(username)
        if player then print(player.DisplayName) end
    end,
})
```

Choose **Follow** to reveal the selector. It tracks players joining and leaving. With `ExcludeLocal = true`, the list is empty when testing alone.

</details>

### Colors

<details>
<summary><strong>ColorPicker</strong> — Change the window accent or collect a transparent tint</summary>

```luau
Section:ColorPicker({
    Name = "Accent", Default = Window.Theme.Accent,
    Swatches = true, IgnoreConfig = true,
    Callback = function(color)
        Window:SetAccent(color)
    end,
})

Section:ColorPicker({
    Name = "Tint", Flag = "scene.tint",
    Default = Color3.fromHex("95CAFF"), Transparency = 0.25,
    Callback = function(tint)
        print(tint.Color:ToHex(), tint.Transparency)
    end,
})
```

The first picker returns a `Color3`. Adding `Transparency` changes the result to a table with `Color` and `Transparency`.

</details>

<details>
<summary><strong>GradientPicker</strong> — Edit color stops and rotation</summary>

```luau
Section:GradientPicker({
    Name = "Sky", Flag = "scene.sky",
    Colors = { "#14141E", "#C0ACFF", "#95CAFF" }, Rotation = 25,
    Callback = function(gradient)
        for index, color in ipairs(gradient.Colors) do
            print(index, color:ToHex())
        end
        print("Degrees", gradient.Rotation)
    end,
})
```

Select a stop to edit its color. Use **+** and **−** to keep between two and six stops.

</details>

### Content and media

<details>
<summary><strong>Label · Paragraph · Divider</strong> — Add headings, instructions and separators</summary>

```luau
Section:Label({ Text = "Camera ready", Style = 2 })
local note = Section:Paragraph("Camera", "Choose your preferred view.")
Section:Divider()

Section:Button("Show tip", function()
    note:SetText("Click a slider value to type a number.")
end)
```

Labels and paragraphs wrap to the available width. Use `:SetText()` to change either one.

</details>

<details>
<summary><strong>Badge · ProgressBar</strong> — Track a three-step task</summary>

```luau
local badge = Section:Badge({ Name = "Setup", Text = "Ready", Color = "Accent" })
local progress = Section:ProgressBar({ Name = "Steps", Min = 0, Max = 3, Value = 0 })

Section:Button("Next step", function()
    local step = (progress:Get() + 1) % 4
    progress:SetProgress(step)
    badge:SetText(if step == 3 then "Done" elseif step == 0 then "Ready" else "Working")
end)
```

</details>

<details>
<summary><strong>Image · Viewport</strong> — Show the local avatar and a rotating 3D model</summary>

```luau
local player = game:GetService("Players").LocalPlayer
Section:Image({
    Name = "Avatar", Height = 96, ScaleType = Enum.ScaleType.Fit,
    Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150",
})

local block = Instance.new("Part")
block.Size = Vector3.new(3, 2, 1)
block.Color = Color3.fromHex("C0ACFF")

local preview = Section:Viewport({
    Name = "Block", Model = block, Height = 160,
    AutoRotate = true, Speed = 18, FieldOfView = 35,
})
preview:SetRotation(30)
block:Destroy()
```

`Viewport` clones the supplied part or model, so this example can release its temporary part. Use `preview:SetModel(otherModel)` to replace the preview.

</details>

### Overlays

<details>
<summary><strong>Notify · Dialog · Tooltip · Spotlight</strong> — Confirm an action and help players find settings</summary>

```luau
local search = Section:Button("Find a setting", function()
    Window:Spotlight()
end)
Window:Tooltip(search.Header, "You can also press Ctrl + K")

Section:Button("Restore theme", function()
    Window:Dialog({
        Title = "Restore the original theme?",
        Content = "This will replace your current colors and sizing.",
        Actions = {
            { Name = "Cancel" },
            { Name = "Restore", Callback = function()
                Window:ResetTheme()
                Window:Notify({
                    Title = "Theme restored", Type = "Success", Duration = 3,
                })
            end },
        },
    })
end)

Section:Button("Notification history", function()
    Window:NotificationHistory()
end)
```

Use `Tooltip = "…"` in a control's options for a simple hint. See [window features](docs/Features.md) for notification actions, Do Not Disturb and custom dialogs.

</details>

### Built-in pages

<details>
<summary><strong>Home · Favorites · Keybinds · Theme Studio · Profiles · Settings</strong> — Add a personal workspace</summary>

```luau
Window:Category("Personal")
Window:CreateHomeTab({
    Greeting = "Welcome back",
    Changelog = { { Title = "New this week", Text = "Added camera presets." } },
})
Window:CreateFavoritesTab()
Window:CreateKeybindsTab()
Window:CreateThemeTab("Appearance")
Window:CreateConfigTab()
Window:CreateSettingsTab()
```

Each call adds a tab. Keep the pages you need. Right-click or long-press a setting to pin it to **Favorites**.

</details>

<details>
<summary><strong>Flags and profiles</strong> — Save a setting and load it again</summary>

```luau
local captions = Section:Toggle({
    Name = "Captions", Flag = "audio.captions", Default = false,
    Callback = print,
})
Window:OnFlagChanged("audio.captions", function(current, previous)
    print("Captions", previous, "→", current)
end)

Section:Button("Save preset", function()
    local ok, reason = Window:SaveConfig("Cinema")
    if not ok then warn(reason) end
end)

Section:Button("Load preset", function()
    local ok, reason = Window:LoadConfig("Cinema")
    if not ok then warn(reason) end
end)

captions:Set(true)
print(Window:GetFlag("audio.captions"))
```

Save the preset, switch captions off and load the preset to restore them. Keep each `Flag` unique and stable when renaming controls. Use `IgnoreConfig = true` for temporary input.

</details>

## Reference

| Guide | What you'll find |
| --- | --- |
| [Window and API](Documentation.md) | Window options, tabs, dependencies, flag observers and cleanup |
| [Control reference](docs/Controls.md) | Shorthand constructors, callback types and update methods |
| [Window features](docs/Features.md) | Floating logo, loading screen, Spotlight, notifications and dialogs |
| [Themes and profiles](docs/Profiles.md) | Ten theme choices, JSON transfer, autosave, backups and storage |
| [Release notes](Changelog.md) | Changes in V2, including the 2.0.2 phone sizing update |

**Saving between visits** · Profiles live in memory by default. Use **Export** for a portable JSON copy or install the [optional server adapter](docs/Profiles.md#optional-cross-session-storage) to save between visits. The demo runs without server storage.

<details>
<summary><strong>Build and test from source</strong></summary>

Edit the modules in [src](src), then rebuild the generated files in [dist](dist). The prebuilt Studio files work independently of the development tools. To rebuild locally, put Python 3.10+, Rojo, the Luau CLI and Lune on PATH.

```sh
python tools/build.py --place
python tools/verify.py
```

The tests use Roblox value types and reflection metadata with simulated services, input and tween completion. They do not render pixels or contact Roblox. In Studio, check the fonts, icon loading, mobile emulation, drag targets and controller focus. Test cloud storage separately in a published test experience.

**Updating the screenshot** · Hide player details before uploading. Replace [docs/eclipse-preview.png](docs/eclipse-preview.png) on `main`. The [preview workflow](.github/workflows/preview.yml) updates both links automatically. For a single local commit, run `python tools/update_preview.py` or the regular build and include the README and generated image changes.

</details>

---

The Lucide atlas metadata comes from [lucide-roblox](https://github.com/latte-soft/lucide-roblox/tree/11213a3a4938c5594e0765d8671f2af52c5ab47e). Keep the [icon notices](licenses/Lucide.md) with redistributions.
