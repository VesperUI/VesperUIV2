local fs = require("@lune/fs")
local luau = require("@lune/luau")
local runtime = require("./Runtime")
local _, _, tick, example = runtime()
local readme = fs.readFile("README.md")
local line = assert(readme:match("\n(loadstring%([^\n]+)"))
local base = "https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/"
local remaining = {
	["examples/Latest.luau"] = true,
	["dist/Vesper.luau"] = true,
	["examples/Example.client.luau"] = true,
}

local window, camera = example(function(env)
	env.require = function()
		error("The remote demo should not need an installed ModuleScript")
	end
	env.loadstring = function(source, name)
		return luau.load(source, { environment = env, debugName = name or "Loader" })
	end
	env.game.HttpGet = function(_, url)
		assert(url:sub(1, #base) == base, url)
		local path = url:sub(#base + 1):match("^([^?]+)%?t=%d+$")
		assert(remaining[path], url)
		remaining[path] = nil
		return fs.readFile(path)
	end
	return env.loadstring("return " .. line)()
end)
tick(2)
assert(next(remaining) == nil)
assert(window and #window.Tabs == 11 and camera.FieldOfView == 80)
for _, tab in ipairs(window.Tabs) do
	tab:Select()
	tick(0)
end
assert(window.Root:FindFirstChild("Preview", true))
window:Minimize()
window:Restore()
window:Destroy()
assert(camera.FieldOfView == 70)
print("README one-line loader, all 11 demo tabs and cleanup passed")
