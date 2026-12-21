-- VesperUI V2 • Eclipse. Client ModuleScript. The bundled file is generated from src.
export type Condition = { Flag: string, Value: any?, Not: boolean? }
export type ElementOptions = {
	Name: string?,
	Description: string?,
	Icon: (string | number)?,
	Flag: string?,
	Default: any?,
	Callback: ((...any) -> ())?,
	Tooltip: string?,
	IgnoreConfig: boolean?,
	VisibleWhen: (Condition | { Condition })?,
	DisabledWhen: (Condition | { Condition })?,
	EnabledWhen: (Condition | { Condition })?,
	Visible: boolean?,
	Disabled: boolean?,
	NoFavorite: boolean?,
}
export type WindowOptions = {
	Name: string?,
	Subtitle: string?,
	Version: string?,
	Logo: (string | number)?,
	Size: Vector2?,
	Theme: (string | { [string]: Color3 })?,
	Resizable: boolean?,
	ConfirmClose: boolean?,
	SnapToEdge: boolean?,
	DisplayOrder: number?,
	Accent: { Primary: Color3, Secondary: Color3? }?,
	Appearance: { [string]: any }?,
	Sidebar: { [string]: any }?,
	Motion: { [string]: any }?,
	Features: { [string]: boolean }?,
	Config: { [string]: any }?,
	Loading: { [string]: any }?,
	Minimize: { [string]: any }?,
	Notifications: { [string]: any }?,
	Parent: Instance?,
}
local V = { Version = "2.0.1", Window = {}, Container = {}, Element = {}, Flags = {}, Options = {} }
V.Window.__index = V.Window
V.Container.__index = V.Container
V.Element.__index = V.Element
V.Icons = require(script.Icons)
require(script.Core)(V)
require(script.Window)(V)
require(script.Navigation)(V)
require(script.Elements)(V)
require(script.Components)(V)
require(script.Content)(V)
require(script.Features)(V)
require(script.Profiles)(V)
require(script.Pages)(V)
return V
