# Window features

The following examples assume a client script has required Vesper and created a window. Call these methods on the window to target it explicitly. The same methods on Vesper target its most recently created window.

## Startup and minimizing

```luau
local window = Vesper:CreateWindow({
    Loading = {
        Enabled = true, Title = "Vesper", Subtitle = "Preparing your workspace", Duration = 1.15,
    },
    Minimize = {
        Enabled = true, Keybind = Enum.KeyCode.RightShift, RememberPosition = true,
        Logo = {
            Size = 48, Shape = "Circle", Draggable = true, SnapToEdge = true,
            Glow = true, IdleTransparency = 0.4,
        },
    },
    Notifications = {
        Position = "BottomRight", Duration = 4, MaxVisible = 4,
        Group = true, Enabled = true, DoNotDisturb = false,
    },
})
```

Right Shift or the title bar's minus button runs `window:Minimize()`. Tap the floating logo or press Right Shift again to restore. A drag of at least six pixels moves the logo and releasing snaps it to the closest edge. Set `SnapToEdge = false` for free placement. `RememberPosition` keeps the logo's position during that window's lifetime. `window.LogoPosition` is the center in pixels relative to the stage. `window:Restore()` also reopens a minimized window.

Set `Logo.Image` to a Roblox image ID or asset URI. Omit it to use the window logo. `Shape = "Rounded"` gives a rounded square. Logo size accepts 32–112 pixels. Disabling motion or enabling reduced motion skips the introductory animation. The introductory bar is timed independently of asset loading.

## Spotlight

Ctrl+K opens `window:Spotlight()`. Type words from a tab, section, control, or profile. Use the arrow keys and Enter, or select a row directly. Selecting a profile loads it immediately. The palette keeps the four most recent successful searches until the window closes. Results include controls already built on lazy tabs. Selecting the tab first makes its contents available.

Set `Features.Spotlight = false` to disable the shortcut. Escape or tapping outside closes an overlay. Calling `window:CloseModal()` is safe when no overlay is open.

## Notifications

```luau
local toast = window:Notify({
    Title = "Camera preset saved",
    Content = "The new preset is available under Profiles.",
    Type = "Success",
    Duration = 5,
    Actions = {
        {Name = "Profiles", Callback = function() window:Spotlight() end},
    },
})
-- Optional early dismissal
if toast then toast:Close() end
```

`Notification` is an alias for `Notify`. A string is shorthand for the content. Types include `Information`, `Success`, `Warning`, `Error` and `Custom`. Supply `Icon` for an icon name or asset ID and `SoundId` for an optional sound your experience can play.

- Choose `TopLeft`, `TopRight`, `BottomLeft` or `BottomRight` in the window's notification settings.
- Duration is in seconds. Zero keeps a notice until dismissed or evicted. Timers pause on hover, while a modal is open, and while a message is waiting for space.
- Matching notices without actions share a count and restart the timer. Set `Group = false` per message or for the window to disable this.
- The queue holds up to 12 notices, newest first. The bell or `window:NotificationHistory()` opens the last 50 message groups.
- `window:SetDoNotDisturb(true)` removes current notices and keeps new messages in history without sounds or popups. Suppressed messages return nil. Use `false` to resume. `window:ClearNotifications()` clears the queue and history.

## Dialogs and tooltips

```luau
window:Dialog({
    Title = "Restore defaults?",
    Content = "Your current preferences will change.",
    Actions = {
        {Name = "Cancel"},
        {Name = "Restore", Callback = function() window:ResetConfig() end},
    },
})

local removeTip = window:Tooltip(window.Root, function()
    return "Current profile " .. window.Profile
end)
removeTip()
```

An action closes its overlay before calling its callback. The last dialog action is highlighted unless `Primary` specifies another one-based index. Dialogs return a handle with `:Close()`. A new modal replaces the previous one.

Pass a GUI object and either text or a function returning text to `Tooltip`. Hovering for 0.42 seconds reveals the hint. The returned function detaches the hint.
