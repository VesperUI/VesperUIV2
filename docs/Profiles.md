# Themes, profiles and built-in pages

The default storage mode keeps named profiles for the current client session. Create a control with an explicit, stable `Flag` so its saved value survives changes to the control name, section or tab. Mark transient input fields with `IgnoreConfig = true`.

```luau
local Vesper = require(game:GetService("ReplicatedStorage"):WaitForChild("Vesper"))
local window = Vesper:CreateWindow({
    Name = "Vesper",
    Theme = "Eclipse",
    Config = {
        Enabled = true,
        Profile = "Default",
        Storage = "Memory",
        AutoLoad = true,
        AutoSave = false,
        AutoSaveDelay = 2,
        SaveAppearance = true,
    },
})

window:CreateHomeTab({
    Greeting = "Welcome back",
    Changelog = {{Title = "New this week", Text = "Added camera presets."}},
})
local camera = window:Tab("Camera", "camera"):Section("View", "Left")
camera:Slider({
    Name = "Field of view",
    Flag = "camera.fov",
    Min = 40, Max = 110, Increment = 1, Default = 80,
    Callback = function(value)
        local current = workspace.CurrentCamera
        if current then current.FieldOfView = value end
    end,
})
window:CreateFavoritesTab()
window:CreateKeybindsTab()
window:CreateSettingsTab()
window:CreateThemeTab()
window:CreateConfigTab()
```

Each page is optional. Call its method once on the window to create a regular tab that accepts additional sections. The same methods are available on `Vesper` for the active window. Pass a table with `Name`, `Icon`, `Category`, `Badge`, `Selected` or `Columns` to customize a page.

| Page | Features |
| --- | --- |
| `CreateHomeTab` | Greeting and player details, place information, quick actions, favorites and optional changelog. Set `GameName`, `Description`, `Banner` to a Roblox image ID, `BannerHeight` in pixels, or `QuickActions` to a list of button settings. |
| `CreateFavoritesTab` | Right-click or long-press a setting to add it to Favorites. Choose **Open** to jump to the original control. |
| `CreateKeybindsTab` | Shows the window shortcut, control shortcuts and shared keys. Choose a key to open its control. |
| `CreateSettingsTab` | Motion preferences, window key, notification settings and history. |
| `CreateThemeTab` | Live colors, gradient angle, fonts, spacing, toggles, icons, blur, transparency, scale, window size, animation speed and theme transfer. |
| `CreateConfigTab` | Profile selection, previews, save, load, rename, duplicate, delete, import, export, recovery and automation. |

Aliases include `CreateProfilesTab`, `CreateThemeStudioTab` and `CreateKeybindTab`.

## Theme Studio

Available names are Eclipse, Midnight, Obsidian, Aurora, Amethyst, Rose, Champagne, Glacier, Monochrome and Custom. Custom retains the last edited palette in the current window.

```luau
window:SetTheme("Midnight")
window:SetAccent(Color3.fromHex("A2C2FF"), Color3.fromHex("D4AEFF"))
window:SetTheme({Background = Color3.fromHex("101420"), Border = Color3.fromHex("30394A")})
window:SetScale(1.05)
window:SetTransparency(0.12)
local themeJson, reason = window:ExportTheme()
if themeJson then window:ImportTheme(themeJson) end
```

Use `SetTheme` with a partial token table to edit `Text`, `Muted`, `Background`, `Panel`, `Surface`, `Border`, `Accent`, `Secondary`, `Success`, `Warning` or `Error`. Each color can be a Color3 or a six-digit hex string. `SetScale` accepts 0.65–1.6. `SetTransparency` accepts 0–0.85.

`SaveTheme()` stores a separate appearance snapshot. `LoadTheme()` applies it and `ResetTheme()` restores the window's initial appearance. Set `Config.SaveAppearance = false` to keep profiles independent of the appearance. With that option and autoload enabled, the separately saved theme is applied on startup.

## Profile operations

Select a saved profile for the source of **Load**, **Rename**, **Duplicate** and **Delete**. Enter the destination name in **Name** before saving, renaming or duplicating. **Export profile** captures the current controls, including unsaved changes, and selects the JSON for copying. Paste JSON into the transfer field to import it. Keep exports private if they contain personal input.

| Method | Behavior |
| --- | --- |
| `GetProfiles()` | Returns a sorted list of saved names. |
| `PreviewConfig(name)` | Returns the name, update timestamp, count, theme and serialized values. |
| `SaveConfig(name?)` | Saves the current controls and makes that profile active. |
| `LoadConfig(name?)` | Applies saved values and invokes callbacks for changed controls. Unlisted controls retain their current values. |
| `RenameConfig(old, new)`, `DuplicateConfig(old, new)` | Require a new name. Duplicating leaves the active selection unchanged. |
| `DeleteConfig(name?)` | Removes a saved profile. Deleting the active profile pauses autosave until another save or load. |
| `RestoreBackup()` | Recovers and loads the one most recently overwritten or deleted profile. Each subsequent overwrite or deletion replaces this backup. |
| `ResetConfig()` | Resets eligible controls, preferences and favorites. Restores the initial appearance if included. Autosave can commit this reset. |
| `ExportConfig(name?)` | Returns JSON for the named saved profile. Omit the name to export the live window. |
| `ImportConfig(json, name?)` | Saves and applies the imported profile. An explicit destination overrides the name in the JSON. |
| `SetConfigOptions({AutoSave = true, AutoLoad = true})` | Updates saved options. Also accepts `SaveAppearance`. |

Mutations return `true` for a successful local operation or `false, reason` on failure. Export and preview return `nil, reason` on failure. `window.Profile` identifies the active profile. `window.Dirty` tracks differences from the last local save or load, recalculated after changes settle. Direct API calls can replace data without a dialog. The built-in page asks for confirmation before destructive operations.

Autoload runs after window construction. Settings registered later receive pending values as their controls become ready. Stored automation choices take precedence over initial options. Autosave runs after an idle delay of 0.4–60 seconds, defaulting to two seconds. Changes during a slow startup read can pause autosave to protect an existing profile. Save or load explicitly to resume it.

Profile JSON uses version 2. The importer also accepts version 1 objects containing `Flags` or `Values` with optional `Theme` and `Favorites`, and unversioned objects containing `Flags`. Use explicit flags for compatibility between releases. Auto-generated flags depend on tab, section and control names. Keep stable value types. The loader skips incompatible values.

## Optional cross-session storage

1. Install [VesperData.server.luau](../server/VesperData.server.luau) once as a Script in **ServerScriptService**. It creates a RemoteFunction named `VesperData` in ReplicatedStorage.
2. Set `Config.Storage = "DataStore"` in the client window options. For Studio testing, use a separate published test experience with Studio API access enabled.
3. Save a profile and check **Profiles** for **Synced** before leaving. Enable **Load on startup** to reopen the last active profile.

The server uses the `VesperUI_v2` data store for the current experience. It chooses the record from the calling player's UserId. Each player has one cloud collection per experience. Use one cloud-backed window at a time. Memory collections are scoped to the current experience and optional `Config.Namespace`.

Each collection can contain 32 profiles and up to 64 KiB of JSON, including the backup and separately saved theme. Names can contain 1–64 UTF-8 bytes. Server reads have a three-second cooldown. Writes have a five-second cooldown. The client combines pending writes and checks the saved revision before updating. A stale revision cancels the write. Export unsynced edits before reopening a window to get the latest revision.

**Syncing** means a write is queued or in progress. **Unsynced** means a remote write failed. A local save alone does not guarantee persistence if the player exits before a write completes. If the remote is missing or the first read fails, the window reports **Session only** and uses local memory until it is reopened. No API key or external service is needed.

Only use this store for client preferences. Keep currency, inventory, permissions, credentials and other sensitive values out of profiles. Validate gameplay actions independently on the server.
