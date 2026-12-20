-- Optional companion for VesperUI. Install once in ServerScriptService.
-- Clients own only their own UI preferences. Never use these data for game permissions.
local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local REMOTE = "VesperData"
local STORE = "VesperUI_v2"
local MAX_BYTES = 65536
local sessions = {}

local function validCatalog(json)
	if type(json) ~= "string" or #json > MAX_BYTES or not utf8.len(json) then
		return false
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or type(data) ~= "table" or data.Version ~= 2 or type(data.Profiles) ~= "table" then
		return false
	end
	local count = 0
	for name, record in pairs(data.Profiles) do
		count += 1
		if
			count > 32
			or type(name) ~= "string"
			or #name > 64
			or type(record) ~= "table"
			or type(record.Values) ~= "table"
		then
			return false
		end
	end
	return true
end

local function request(player, action, payload, revision)
	local now = os.clock()
	local session = sessions[player]
	if not session then
		session = { Read = 0, Write = 0 }
		sessions[player] = session
	end
	if action ~= "Read" and action ~= "Write" then
		return false, "Unknown operation"
	end
	if session.Busy or now < session[action] then
		return false, "Please wait a moment before syncing again."
	end
	session[action] = now + (action == "Write" and 5 or 3)
	local write = action == "Write"
	if write and (type(revision) ~= "number" or revision ~= session.Revision or not validCatalog(payload)) then
		return false, "Invalid or stale preferences. Read your profiles again."
	end

	local key = "player_" .. player.UserId
	session.Busy = true
	local ok, result = pcall(function()
		local store = DataStoreService:GetDataStore(STORE)
		if not write then
			return store:GetAsync(key) or { Revision = 0 }
		end
		-- Cancel stale writes if this player saved in another session.
		return store:UpdateAsync(key, function(old)
			if (old and old.Revision or 0) ~= revision then
				return nil
			end
			return { Revision = revision + 1, Body = payload }
		end)
	end)
	session.Busy = false
	if not ok then
		warn("[VesperData] DataStore request failed", result)
		return false, "DataStore unavailable. Check Studio API access and the server log."
	end
	if type(result) ~= "table" or type(result.Revision) ~= "number" then
		return false, "Another session changed your profiles. Reopen the menu to reload."
	end
	session.Revision = result.Revision
	return true, if write then nil else result.Body, result.Revision
end

Players.PlayerRemoving:Connect(function(player)
	sessions[player] = nil
end)

assert(not Storage:FindFirstChild(REMOTE), "VesperData is already installed")
local remote = Instance.new("RemoteFunction")
remote.Name = REMOTE
remote.OnServerInvoke = request
remote.Parent = Storage
