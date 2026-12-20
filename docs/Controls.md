# Controls

Use these methods on a section in your client UI. Each has a `Create` alias, so `section:Toggle(...)` and `section:CreateToggle(...)` create the same control.

```luau
local smooth = section:Toggle("Smoothing", true, function(enabled)
    print("Smoothing", enabled)
end)
local fov = section:Slider("Field of view", 60, 120, 80, function(degrees)
    workspace.CurrentCamera.FieldOfView = degrees
end)
local perspective = section:Dropdown("Perspective", {"Classic", "Follow"}, "Classic", print)

smooth:Set(false)
fov:Set(85, true) -- Updates the control without calling the callback
print(perspective:Get())
```

For named options, use `Name`, `Description`, `Icon`, `Default`, `Callback`, and a unique `Flag` when the value belongs in a configuration. The initial render skips callbacks. To apply an initial value to your experience, read it with `:Get()` and apply it explicitly. The second argument of the table form can supply a flag, as in `section:Toggle({Name = "HUD", Default = true}, "hud")`.

## Actions and switches

```luau
section:Button({
    Name = "Restore camera",
    Confirm = "Return to the default camera settings?",
    LoadingText = "Restoring…",
    Callback = function()
        fov:Set(80)
        smooth:Set(true)
    end,
})

section:Toggle({
    Name = "Show HUD", Icon = "layout-grid", Default = true,
    Keybind = Enum.KeyCode.H, Flag = "hud", Callback = print,
})
section:Checkbox("Reduce motion", false, print)
section:CheckboxGroup({
    Name = "Alerts", Options = {"Friends", "Invites", "Events"},
    Default = {"Friends", "Events"}, Flag = "alerts", Callback = print,
})
```

Buttons show the loading label while a yielding callback runs. Use `:SetLoading(true)` and `:SetLoading(false)` for externally managed work. A button with `Description` or `Text` places a compact action beside its label. `Text` sets the action caption. `Confirm = true` opens a standard prompt, and a string supplies custom prompt text.

Toggles and single checkboxes return booleans. A checkbox with `Options` creates a checkbox group, returning an array of selected names. A toggle's optional fixed `Keybind` switches its value. Use a separate keybind control for a reassignable action.

## Numbers and text

```luau
section:Slider({
    Name = "Sensitivity", Range = {0, 2}, Increment = 0.05,
    Decimals = 2, Default = 0.75, Suffix = "×", Flag = "sensitivity", Callback = print,
})
section:RangeSlider({
    Name = "Zoom limits", Min = 1, Max = 100, Step = 1,
    Default = {10, 65}, Callback = function(pair) print(pair[1], pair[2]) end,
})
section:Input({
    Name = "Profile", Placeholder = "Profile name", MaxLength = 32,
    Validate = function(text) return text:find("%S") ~= nil end,
    Callback = print,
})
```

Click the numeric readout for direct entry. Enter a pair as `10, 65`. Drag either endpoint to adjust a range. With a slider selected, the D-pad adjusts its value and gamepad A switches range endpoints. `Step` and `Increment` control snapping. `Decimals` controls the display.

Inputs return strings, including when `Numeric = true`. Use `tonumber` in your callback if needed. By default, a field commits on focus loss. Choose `Enter = true` to require Enter or `Live = true` for valid edits as you type. Invalid entries revert to the last accepted value on blur. `MaxLength` counts Unicode code points. Use `Multiline = true`, `Height` in pixels, and `control.TextBox` for larger input areas and programmatic focus.

## Choices and shortcuts

```luau
local effects = section:Dropdown({
    Name = "Effects", Options = {"Bloom", "Shadows", "Reflections"},
    MultipleOptions = true, Default = {"Bloom"}, Searchable = true,
    MaxVisible = 4, Callback = print,
})
effects:SetOptions({"Bloom", "Shadows", "Depth of field"})
section:Segmented("Quality", {"Low", "Auto", "High"}, "Auto", print)
section:PlayerSelector({Name = "Teammate", ExcludeLocal = true, Callback = print})

section:Keybind({
    Name = "Show map", Default = "M", Mode = "Hold", Flag = "mapKey",
    OnChangedCallback = function(key) print("Reassigned", key) end,
    Callback = function(held) print("Map visible", held) end,
})
```

- Single selection returns a string. Multi-selection returns an array of strings. Dropdowns support `Multi`, `Multiple`, `MultipleOptions`, or `MultiSelect`. A cleared single selection is an empty string.
- Use a function returning a string array as `Options` to refresh a dropdown when opened. `:Refresh()` requests fresh options. `:SetOptions(array)` replaces the source, retaining valid selections. Search is enabled by default. Segmented controls use `Columns` for wrapping.
- Player selectors follow joins and departures. Their values are player usernames. Resolve a username through `game:GetService("Players"):FindFirstChild(name)` when needed.
- Click the key to reassign it. Escape cancels, Backspace clears, and capture times out after eight seconds. `:Get()` returns a key name or `"None"`. `Mode = "Toggle"` alternates true and false, `"Hold"` sends press and release, and `"Press"` sends true on each press. `DisplayOnly = true` lets a separate system own dispatch.

## Color and gradient editors

```luau
section:ColorPicker({
    Name = "Accent", Default = Color3.fromHex("C0ACFF"), Swatches = true,
    Callback = function(color) print(color:ToHex()) end,
})
section:ColorPicker({
    Name = "Tint", Transparency = 0.25, Default = Color3.fromRGB(100, 160, 230),
    Callback = function(value) print(value.Color, value.Transparency) end,
})
section:GradientPicker({
    Name = "Gradient", Colors = {"#C0ACFF", "#95CAFF"}, Rotation = 25,
    Callback = function(value) print(value.Colors, value.Rotation) end,
})
```

Select the preview to expand the saturation and brightness square, hue strip, hex field, and RGB field. A color picker returns a Roblox `Color3` unless `Transparency` is enabled. In that case, it returns `{Color = Color3, Transparency = number}` with transparency from 0 to 1. The editor shows the percentage. `Swatches` accepts up to five preset colors or `true` for the default palette.

The gradient editor returns `{Colors = {Color3, ...}, Rotation = number}`. Select a stop to edit it. The plus and minus buttons maintain two to six evenly spaced stops. Rotation is in degrees.

## Content

```luau
section:Label({Text = "Profile loaded", Style = 2})
local details = section:Paragraph("Camera", "Adjust zoom and movement here.")
details:SetText("Zoom is limited to 10–65 studs.")
section:Divider()
local status = section:Badge({Name = "Sync", Text = "Ready", Color = "Success"})
status:SetText("Saved")
local progress = section:ProgressBar({Name = "Preload", Min = 0, Max = 50, Value = 10})
progress:SetProgress(35)
```

Labels and paragraphs wrap to the available width. Set `RichText = true` for trusted markup. Label style 2 uses the success color and 3 uses the error color. `Color` accepts a theme color name or a `Color3`. A progress bar defaults to 0–100 and displays a percentage. Set `Suffix` to display the original value with units.

```luau
-- bannerId and previewModel are assets supplied by your experience.
local banner = section:Image({Name = "Map", Image = bannerId, Height = 92})
local preview = section:Viewport({
    Name = "Preview", Model = previewModel, Height = 180, AutoRotate = true,
    Speed = 18, FieldOfView = 35,
})
preview:SetRotation(45)
```

Images accept numeric IDs or Roblox content URIs. Change the image with `:SetImage(id)`. Viewports clone an archivable `Model` or `BasePart`, remove scripts from the copy, and fit the camera to the preview. `:SetModel(source)` swaps the model. `:SetModel(nil)` clears the preview. Auto-rotation uses degrees per second and honors reduced motion.
