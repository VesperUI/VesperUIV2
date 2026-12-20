-- Optional visual backdrop for the example place only. No assets or HTTP requests.
local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "EclipseBackdrop"
gui.DisplayOrder = -10
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local rng = Random.new(483)
local function plane(parent, x, y, width, height, color)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(width, height)
	frame.Position = UDim2.fromScale(x, y)
	frame.BackgroundColor3 = Color3.fromHex(color)
	frame.Parent = parent
	return frame
end
local function wash(parent, top, base)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromHex(top), Color3.fromHex(base))
	gradient.Rotation = 90
	gradient.Parent = parent
end
local sky = plane(gui, 0, 0, 1, 1, "FFFFFF")
wash(sky, "0E1324", "B5A2BF")
for _ = 1, 95 do
	local star = plane(sky, rng:NextNumber(), rng:NextNumber(0, 0.55), 0, 0, "DDE3FC")
	local pixels = rng:NextInteger(1, 2)
	star.Size = UDim2.fromOffset(pixels, pixels)
	star.BackgroundTransparency = rng:NextNumber(0.36, 0.91)
end
-- Overlapping ridges frame the demo without covering any menu controls.
for i, shade in ipairs({ "484964", "343952", "24283F", "151D31" }) do
	for n = -1, 12 do
		local x = n / 12
		local y = 0.35 + 0.076 * i + rng:NextNumber(-0.07, 0.07) - math.abs(0.5 - x) * 0.13
		local ridge = plane(sky, x, y, 0.24, 0.58, shade)
		ridge.Rotation = rng:NextNumber(-25, 25)
	end
end
local water = plane(gui, 0, 0.72, 1, 0.28, "FFFFFF")
wash(water, "38415D", "101629")
for _ = 1, 128 do
	local glint = plane(water, rng:NextNumber(), rng:NextNumber(), rng:NextNumber(0.01, 0.09), 0, "A2A6C4")
	glint.Size = UDim2.new(glint.Size.X.Scale, 0, 0, 1)
	glint.BackgroundTransparency = rng:NextNumber(0.86, 0.98)
end
