# VesperUI · Release notes

## 2.0.2 · Phone sizing

- Landscape windows open centered and use up to 71.8% of the screen width and 70.8% of its height. A shorter title bar and slimmer sidebar leave more room for controls.
- Portrait windows use up to 87% of the width and 46% of the height. Rotating the phone recalculates the layout without changing saved window dimensions.
- Maximize still expands into the available safe area. Desktop and console sizing are unchanged.

## 2.0.1 · Tab badges and VesperHub branding

- Tabs show a badge only when given a nonblank label or number. Clear it with `:SetBadge(nil)`. Compact mode hides badges and restores configured labels when the sidebar expands.
- A tab with a navigation badge can also create a `:Badge()` control in its content.
- The title bar, loading screen and floating restore button now use the silver and blue VesperHub mark with a white star. Custom logo images still take precedence.

## 2.0.0 · Eclipse

- Added a graphite window, lavender and blue accents, ten theme choices including Custom, live theme editing, reduced motion and text scaling.
- Added responsive sections, sidebar search, collapsible groups, subtabs, lazy pages, Spotlight and favorites.
- Added the draggable floating logo with edge snapping, a configurable shortcut, window resizing, maximize and close confirmation.
- Included interactive controls, range and color editors, gradient stops, searchable lists, player selection, images and rotating 3D previews.
- Added flag dependencies, keybinds, tooltips, action dialogs, grouped notifications and history.
- Added session profiles with JSON transfer, autosave, recovery and an optional Roblox server adapter.
- Included a Studio demo, an importable ModuleScript model, a standalone Luau build, source, guides and offline tests.

### Validation scope

The offline suites exercise application state with simulated Roblox services. Studio rendering, live asset availability, physical device input and live DataStore synchronization require separate in-engine validation.
