-- DON'T PRESS IT v0.1
-- Letakkan Script ini di ServerScriptService, lalu tekan Play.
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local arena = Instance.new("Model")
arena.Name = "DontPressItArena"
arena.Parent = Workspace

local function part(name, size, position, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = position
	p.Color = color
	p.Anchored = true
	p.Parent = arena
	return p
end

part("Floor", Vector3.new(80, 1, 80), Vector3.new(0, 2, 0), Color3.fromRGB(75, 80, 90))
part("Pedestal", Vector3.new(5, 2, 5), Vector3.new(0, 3.5, 0), Color3.fromRGB(35, 35, 40))
local button = part("RedButton", Vector3.new(4, 1, 4), Vector3.new(0, 5, 0), Color3.fromRGB(235, 35, 45))
button.Material = Enum.Material.Neon
local spawn = Instance.new("SpawnLocation")
spawn.Name = "ArenaSpawn"
spawn.Size = Vector3.new(6, 1, 6)
spawn.Position = Vector3.new(0, 3, 15)
spawn.Anchored = true
spawn.Neutral = true
spawn.Parent = arena

local prompt = Instance.new("ProximityPrompt")
prompt.ActionText = "Tekan"
prompt.ObjectText = "Tombol Merah"
prompt.KeyboardKeyCode = Enum.KeyCode.E
prompt.MaxActivationDistance = 10
prompt.RequiresLineOfSight = false
prompt.Parent = button

local gui = Instance.new("BillboardGui")
gui.Size = UDim2.fromOffset(280, 65)
gui.StudsOffset = Vector3.new(0, 3, 0)
gui.AlwaysOnTop = true
gui.Adornee = button
gui.Parent = button
local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(1, 1)
label.BackgroundTransparency = 1
label.TextColor3 = Color3.new(1, 1, 1)
label.TextStrokeTransparency = 0
label.TextScaled = true
label.Font = Enum.Font.GothamBold
label.Text = "DON'T PRESS IT"
label.Parent = gui

local busy = false
local count = 0
local home = button.Position
prompt.Triggered:Connect(function(player)
	if busy then return end
	busy = true
	prompt.Enabled = false
	count += 1
	label.Text = "Ditekan " .. count .. " kali!"
	print("[Don't Press It] " .. player.Name .. " menekan tombol.")
	local down = TweenService:Create(button, TweenInfo.new(0.15), {Position = home - Vector3.new(0, 0.35, 0), Color = Color3.fromRGB(120, 15, 20)})
	down:Play()
	down.Completed:Wait()
	task.wait(0.5)
	local up = TweenService:Create(button, TweenInfo.new(0.15), {Position = home, Color = Color3.fromRGB(235, 35, 45)})
	up:Play()
	up.Completed:Wait()
	task.wait(1)
	label.Text = "DON'T PRESS IT"
	busy = false
	prompt.Enabled = true
end)
