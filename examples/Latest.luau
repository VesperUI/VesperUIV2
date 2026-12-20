-- Full demo for a Luau test client with HttpGet and loadstring.
local base = "https://raw.githubusercontent.com/VesperUI/VesperUIV2/main/"
local revision = "?t=" .. os.time()

local function fetch(path)
	local source = game:HttpGet(base .. path .. revision)
	local chunk, problem = loadstring(source, "@" .. path)
	assert(chunk, problem)
	return chunk
end

local buildLibrary = fetch("dist/Vesper.luau")
local runDemo = fetch("examples/Example.client.luau")
local Vesper = buildLibrary()
runDemo(Vesper)
return Vesper.Active
