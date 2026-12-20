-- Offline contract test for the optional server script. No Roblox network calls.
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local records, remote, leave = {}, {}, nil
local now = 0
local store = {}
function store:GetAsync(key)
	return records[key]
end
function store:UpdateAsync(key, update)
	local value = update(records[key])
	if value then
		records[key] = value
	end
	return value
end
local services = {
	Players = { PlayerRemoving = {
		Connect = function(_, fn)
			leave = fn
		end,
	} },
	ReplicatedStorage = {
		FindFirstChild = function()
			return nil
		end,
	},
	DataStoreService = {
		GetDataStore = function(_, name)
			assert(name == "VesperUI_v2")
			return store
		end,
	},
	HttpService = {
		JSONDecode = function(_, s)
			return serde.decode("json", s)
		end,
	},
}
local env = {
	Instance = {
		new = function(class)
			assert(class == "RemoteFunction")
			return remote
		end,
	},
	game = {
		GetService = function(_, id)
			return assert(services[id])
		end,
	},
	os = {
		clock = function()
			return now
		end,
	},
}
luau.load(fs.readFile("server/VesperData.server.luau"), { environment = env, debugName = "VesperData" })()
assert(remote.Parent == services.ReplicatedStorage and remote.Name == "VesperData")
local request = remote.OnServerInvoke
local player, guest = { UserId = 1 }, { UserId = 2 }
local payload = serde.encode("json", { Version = 2, Profiles = { Demo = { Values = { Zoom = 80 } } } })
local ok, body, version = request(player, "Read")
assert(ok and body == nil and version == 0)
assert(not request(player, "Read"))
assert(request(player, "Write", payload, version))
assert(not request(player, "Write", payload, 1))
now += 6
local loaded, data, revision = request(player, "Read")
assert(loaded and data == payload and revision == 1)
local second, other, initial = request(guest, "Read")
assert(second and other == nil and initial == 0)
assert(not request(guest, "Write", "{}", 0))
now += 6
assert(not request(guest, "Write", string.rep("x", 65537), 0))
records.player_1.Revision = 2
assert(not request(player, "Write", payload, revision))
assert(records.player_1.Revision == 2 and not records.player_2)
leave(player)
now += 6
assert(not request(player, "Write", payload, 2))
print("Server storage contract, cooldown, isolated records and stale revision checks passed")

local V, _, step = require("./Runtime")()
local function start()
	local w =
		V:CreateWindow({ Config = { Namespace = "Tests", AutoLoad = true, AutoSave = true, AutoSaveDelay = 0.5 } })
	step(0)
	return w
end
local w = start()
local toggle = w:Tab("Main"):Toggle({ Name = "Enabled", Flag = "enabled", Default = false })
toggle:Set(true)
step(0)
step(1)
assert(not w.Dirty and w:PreviewConfig("Default"))
w:Destroy()
w = start()
local again = w:Tab("Main"):Toggle({ Name = "Renamed", Flag = "enabled", Default = false })
assert(again:Get())
assert(w:ImportConfig('{"Version":1,"Flags":{"enabled":false}}', "Legacy"))
assert(not again:Get())
w:Destroy()
print("Session autosave, late registration, autoload and v1 import passed")
