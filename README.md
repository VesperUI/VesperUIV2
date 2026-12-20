# VesperUI V2 · Eclipse

A Luau interface library for Roblox experiences. Eclipse pairs a graphite window with a lavender and ice-blue accent. Each game can change the palette, branding, motion, control values and profile behavior.

**[Download the Studio demo](https://github.com/VesperUI/VesperUIV2/raw/refs/heads/main/dist/Eclipse.rbxlx)** · **[Download the ModuleScript](https://github.com/VesperUI/VesperUIV2/raw/refs/heads/main/dist/Vesper.rbxmx)** · [Standalone Luau](https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/dist/Vesper.luau) · [Complete ZIP](https://github.com/VesperUI/VesperUIV2/archive/refs/heads/main.zip)

[Library-only loadstring](#library-only-loadstring) · [Simple example](#simple-example) · [Studio setup](#use-it-in-your-experience)

## Try the demo

Open [dist/Eclipse.rbxlx](dist/Eclipse.rbxlx) in Roblox Studio and press **Play**. Start on **General**, try **Appearance** and **Profiles**, then open **Gallery** for the 3D preview.

| Action | How |
| --- | --- |
| Minimize and restore | Press **Right Shift** or use **−**. Tap the floating V to restore. |
| Move the V | Drag it toward an edge. It snaps on release. |
| Find a control | Use **Ctrl+K** or select the magnifier. Typing in the sidebar filters tabs. |
| Pin or reset a setting | Right-click or long-press its header. |
| Resize or maximize | Drag the lower-right grip or double-click the title bar. |
| Close and unload | Select **×** and confirm. Restart Play to reopen the demo. |

The demo changes camera field of view and perspective and restores them on close. The audio and graphics controls illustrate how to collect values for your game. The [backdrop](examples/Showroom.client.luau) is a separate demo script. Leave it out when installing the library.

### Run the latest demo in a test client

For a Luau test client that provides both `game:HttpGet` and `loadstring`, this line loads the library and example from `main` each time you run it. It executes current repository code, including future changes. In Studio, use the playable place above.

```luau
loadstring(game:HttpGet("https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/examples/Latest.luau?t=" .. os.time()))()
```

## Library-only loadstring

Use this line at the top of your own script to load Vesper without opening the demo. It fetches and runs the library from `main` each time, including future changes. Your test client must provide `game:HttpGet` and `loadstring`.

```luau
local Vesper = loadstring(game:HttpGet("https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/dist/Vesper.luau?t=" .. os.time()))()
```

## Simple example

Copy the whole block to create **My Hub**. It already includes the loader. In Roblox Studio, follow the [Studio setup](#use-it-in-your-experience) and replace the first line with `local Vesper = require(game:GetService("ReplicatedStorage"):WaitForChild("Vesper"))`.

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

Change `Name` and `Theme` to customize the window. Replace the `print` calls with your game logic. Keep each saved control's `Flag` unique and stable so [profiles](docs/Profiles.md) keep working when you rename a control.

## Use it in your experience

1. Insert [dist/Vesper.rbxmx](dist/Vesper.rbxmx) into **ReplicatedStorage** using **Insert from File**. Keep the ModuleScript named `Vesper` with all its children.
2. Under **StarterPlayer → StarterPlayerScripts**, create a **LocalScript**. Paste the example below or copy the [full demo script](examples/Example.client.luau).
3. Press **Play**. Edit the window options and callbacks to match your game.

```luau
local Vesper = require(game:GetService("ReplicatedStorage"):WaitForChild("Vesper"))
local window = Vesper:CreateWindow({ Name = "Vesper", Theme = "Eclipse" })
local general = window:Tab("General", "sliders-horizontal")
local camera = general:Section("Camera")

local function applyFov(value)
    local current = workspace.CurrentCamera
    if current then current.FieldOfView = value end
end

local fov = camera:Slider({
    Name = "Field of view", Flag = "camera.fov",
    Min = 60, Max = 110, Default = 80, Suffix = "°",
    Callback = applyFov,
})
applyFov(fov:Get())

window:CreateThemeTab()
window:CreateConfigTab()
window:CreateSettingsTab()
```

For a single ModuleScript, use [dist/Vesper.luau](dist/Vesper.luau) as its source instead of inserting the model. Both versions include the icon index. The library runs on the client and loads no remote Luau code.

## Configuration and documentation

Profiles stay in memory for the current client session by default. **Export** gives you JSON you can keep and import later. To save between visits automatically, follow the [optional server setup](docs/Profiles.md#optional-cross-session-storage). The demo has no server storage script.

- [Window setup, navigation and flags](Documentation.md)
- [Controls, callbacks and examples](docs/Controls.md)
- [Spotlight, the floating logo, notifications and dialogs](docs/Features.md)
- [Themes, built-in pages and profiles](docs/Profiles.md)
- [Release notes](Changelog.md)

## Develop and test

Edit the modules in [src](src), then rebuild the generated files in [dist](dist). The prebuilt Studio files work independently of the development tools. To rebuild locally, put Python 3.10+, Rojo, the Luau CLI and Lune on PATH.

```sh
python tools/build.py --place
python tools/verify.py
```

The tests use Roblox value types and reflection metadata with simulated services, input and tween completion. They do not render pixels or contact Roblox. In Studio, check the fonts, icon loading, mobile emulation, drag targets and controller focus. Test cloud storage separately in a published test experience.

The Lucide atlas metadata comes from [lucide-roblox](https://github.com/latte-soft/lucide-roblox/tree/11213a3a4938c5594e0765d8671f2af52c5ab47e). Keep the [icon notices](licenses/Lucide.md) with redistributions.
