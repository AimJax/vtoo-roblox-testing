-- DON'T PRESS IT v0.9
-- Letakkan Script ini di ServerScriptService, lalu tekan Play.
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

-- Audio configuration. Music is optional until a permitted asset ID is supplied.
local MUSIC_ID = ""
local audioFolder = Instance.new("Folder")
audioFolder.Name = "DontPressItAudio"
audioFolder.Parent = SoundService
local sounds = {}
local function makeSound(name, asset, volume, pitch, looped)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = asset
	sound.Volume = volume
	sound.PlaybackSpeed = pitch
	sound.Looped = looped == true
	sound.Parent = audioFolder
	sounds[name] = sound
	return sound
end
local ping = "rbxassetid://12221990"
makeSound("Button", ping, 0.45, 1.15)
makeSound("Countdown", ping, 0.23, 1.5)
makeSound("Start", ping, 0.55, 0.75)
makeSound("Danger", ping, 0.45, 0.55)
makeSound("Victory", ping, 0.55, 1.65)
makeSound("Defeat", ping, 0.35, 0.6)
makeSound("Shop", ping, 0.4, 1.3)
local function playCue(name)
	local sound = sounds[name]
	if sound then
		sound:Stop()
		sound:Play()
	end
end
if MUSIC_ID ~= "" then
	local music = makeSound("Music", MUSIC_ID, 0.15, 1, true)
	music:Play()
end

-- Player economy: session rewards and additive, idempotent persistence.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local store
local available, result = pcall(function()
	return DataStoreService:GetDataStore("DontPressItPlayerData_v1")
end)
if available then store = result else warn("[Don't Press It] DataStore unavailable; session only") end
local WIN_COINS = 25
local profiles = {}
local closing = false
local RunService = game:GetService("RunService")
-- Set true only in a separate published test experience.
local STUDIO_PERSISTENCE = false

local catalog = {
	Blue = {Name = "Blue Aura", Price = 50, Color = Color3.fromRGB(55, 155, 255)},
	Fire = {Name = "Fire Aura", Price = 100, Color = Color3.fromRGB(255, 90, 25)},
	Gold = {Name = "Gold Aura", Price = 150, Color = Color3.fromRGB(255, 210, 55)}
}

local function applyAura(player)
	local p = profiles[player]
	local character = player.Character
	if not p or not character then return end
	local old = character:FindFirstChild("DontPressItAura")
	if old then old:Destroy() end
	local item = p.owned and p.owned[p.equipped] == true and catalog[p.equipped]
	if not item then return end
	local aura = Instance.new("Highlight")
	aura.Name = "DontPressItAura"
	aura.Adornee = character
	aura.FillColor = item.Color
	aura.OutlineColor = item.Color
	aura.FillTransparency = 0.82
	aura.OutlineTransparency = 0.15
	aura.DepthMode = Enum.HighlightDepthMode.Occluded
	aura.Parent = character
end

local function amount(value)
	if type(value) ~= "number" or value ~= value then return 0 end
	return math.clamp(math.floor(value), 0, 1000000000)
end

local function loadPlayer(player)
	if profiles[player] then return end
	local profile = {ready = false, persistent = false, saving = false, coins = 0, wins = 0, savedCoins = 0, savedWins = 0, session = HttpService:GenerateGUID(false)}
	profiles[player] = profile
	profile.owned = {}
	profile.equipped = ""
	player.CharacterAdded:Connect(function()
		task.defer(applyAura, player)
	end)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Parent = stats
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	stats.Parent = player
	profile.coinsValue = coins
	profile.winsValue = wins
	local ok, data
	for attempt = 1, (store and (not RunService:IsStudio() or STUDIO_PERSISTENCE) and 3 or 0) do
		ok, data = pcall(function() return store:GetAsync("player_" .. player.UserId) end)
		if ok or player.Parent ~= Players or closing or string.find(tostring(data), "StudioAccessToApisNotAllowed", 1, true) then break end
		task.wait(attempt)
	end
	if profiles[player] ~= profile or player.Parent ~= Players then return end
	if ok then
		data = type(data) == "table" and data or {}
		coins.Value = amount(data.Coins)
		wins.Value = amount(data.Wins)
		profile.owned = type(data.Owned) == "table" and data.Owned or {}
		profile.equipped = type(data.Equipped) == "string" and profile.owned[data.Equipped] == true and catalog[data.Equipped] and data.Equipped or ""
		profile.persistent = true
	else
		if RunService:IsStudio() and not STUDIO_PERSISTENCE then
			print("[Don't Press It] Studio test mode: session-only data")
		else
			warn("[Don't Press It] Data load failed; session-only rewards for " .. player.Name)
		end
	end
	profile.ready = true
	applyAura(player)
	print("[Don't Press It] Leaderstats ready: " .. player.Name)
end

local function savePlayer(player)
	local p = profiles[player]
	if not p or not p.ready or not p.persistent then return end
	while p.saving do task.wait(0.1) end
	if p.savedCoins == p.coins and p.savedWins == p.wins then return end
	p.saving = true
	local targetCoins, targetWins = p.coins, p.wins
	local ok, err
	for attempt = 1, 3 do
		ok, err = pcall(function()
			return store:UpdateAsync("player_" .. player.UserId, function(old)
				old = type(old) == "table" and old or {}
				local sessions = type(old.Sessions) == "table" and old.Sessions or {}
				local prior = type(sessions[p.session]) == "table" and sessions[p.session] or {}
				local now = os.time()
				-- Retain recent receipts so retrying an uncertain save cannot double-credit.
				for id, receipt in pairs(sessions) do
					if id ~= p.session and type(receipt) == "table" and type(receipt.At) == "number" and now - receipt.At > 604800 then
						sessions[id] = nil
					end
				end
				local newCoins = amount(old.Coins) + math.max(0, targetCoins - amount(prior.Coins))
				local newWins = amount(old.Wins) + math.max(0, targetWins - amount(prior.Wins))
				sessions[p.session] = {Coins = targetCoins, Wins = targetWins, At = now}
				old.Coins, old.Wins, old.Sessions = amount(newCoins), amount(newWins), sessions
				return old
			end)
		end)
		if ok then break end
		if attempt < 3 then task.wait(attempt) end
	end
	if ok then
		p.savedCoins, p.savedWins = targetCoins, targetWins
	else
		warn("[Don't Press It] Save failed for " .. player.Name .. ": " .. tostring(err))
	end
	p.saving = false
end

-- Shop transactions are server-authoritative. Flush earned rewards before spending.
local function shopAction(player, id)
	local p = profiles[player]
	local item = catalog[id]
	if closing or not p or not p.ready or not item or p.shopping or player.Parent ~= Players then return "Tunggu sebentar..." end
	p.shopping = true
	local function finish(message)
		p.shopping = false
		return message
	end
	local wasOwned = p.owned[id] == true
	if not p.persistent and not RunService:IsStudio() then return finish("Penyimpanan offline. Toko sementara ditutup.") end
	local equip = p.equipped == id and "" or id
	if p.persistent then
		savePlayer(player)
		while p.saving do task.wait(0.1) end
		if closing or player.Parent ~= Players or p.savedCoins ~= p.coins or p.savedWins ~= p.wins then
			return finish("Data belum siap. Coba lagi.")
		end
		p.saving = true
		local beforeCoins, beforeWins = p.savedCoins, p.savedWins
		local ok, result = pcall(function()
			return store:UpdateAsync("player_" .. player.UserId, function(old)
				old = type(old) == "table" and old or {}
				local owned = type(old.Owned) == "table" and old.Owned or {}
				if owned[id] ~= true then
					if amount(old.Coins) < item.Price then return old end
					old.Coins = amount(old.Coins) - item.Price
					owned[id] = true
				end
				old.Owned = owned
				old.Equipped = equip
				return old
			end)
		end)
		if ok and type(result) == "table" then
			p.owned = type(result.Owned) == "table" and result.Owned or {}
			p.equipped = type(result.Equipped) == "string" and result.Equipped or ""
			p.coinsValue.Value = amount(result.Coins) + (p.coins - beforeCoins)
			p.winsValue.Value = amount(result.Wins) + (p.wins - beforeWins)
		end
		p.saving = false
		if not ok or type(result) ~= "table" then return finish("Gagal menyimpan transaksi. Coba lagi.") end
		if p.owned[id] ~= true then return finish("Coins tidak cukup!") end
	else
		if not wasOwned then
			if p.coinsValue.Value < item.Price then return finish("Coins tidak cukup!") end
			p.coinsValue.Value -= item.Price
			p.owned[id] = true
		end
		p.equipped = equip
	end
	applyAura(player)
	if not wasOwned then return finish(item.Name .. " dibeli!") end
	return finish(p.equipped == id and item.Name .. " dipakai!" or "Aura dilepas!")
end

local function rewardWinner(player)
	local p = profiles[player]
	if closing or not p or not p.ready or player.Parent ~= Players then return false end
	p.coins += WIN_COINS
	p.wins += 1
	p.coinsValue.Value += WIN_COINS
	p.winsValue.Value += 1
	return true
end

Players.PlayerAdded:Connect(loadPlayer)
Players.PlayerRemoving:Connect(function(player)
	savePlayer(player)
	profiles[player] = nil
end)
for _, player in Players:GetPlayers() do task.spawn(loadPlayer, player) end
task.spawn(function()
	while not closing do
		task.wait(60)
		if closing then break end
		for player in pairs(profiles) do task.spawn(savePlayer, player) end
	end
end)
game:BindToClose(function()
	closing = true
	local pending = 0
	for player in pairs(profiles) do
		pending += 1
		task.spawn(function()
			savePlayer(player)
			pending -= 1
		end)
	end
	local deadline = time() + 25
	while pending > 0 and time() < deadline do task.wait(0.1) end
end)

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

local floor = part("Floor", Vector3.new(80, 1, 80), Vector3.new(0, 2, 0), Color3.fromRGB(40, 46, 60))
floor.Material = Enum.Material.SmoothPlastic
local function decor(name, size, pos, color, neon)
	local p = part(name, size, pos, color)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Material = neon and Enum.Material.Neon or Enum.Material.Metal
	return p
end
local cyan = Color3.fromRGB(35, 200, 255)
local metal = Color3.fromRGB(24, 30, 43)
for _, side in {-1, 1} do
	decor("ArenaFrame", Vector3.new(82, 4, 2), Vector3.new(0, 0, side * 40), metal)
	decor("ArenaFrame", Vector3.new(2, 4, 80), Vector3.new(side * 40, 0, 0), metal)
	decor("EdgeLight", Vector3.new(80, 0.12, 0.5), Vector3.new(0, 2.57, side * 39), cyan, true)
	decor("EdgeLight", Vector3.new(0.5, 0.12, 80), Vector3.new(side * 39, 2.57, 0), cyan, true)
	for _, z in {-39, 39} do
		decor("CornerTower", Vector3.new(2, 12, 2), Vector3.new(side * 39, 8, z), metal)
		decor("TowerLight", Vector3.new(2.1, 0.6, 2.1), Vector3.new(side * 39, 14, z), cyan, true)
	end
end
part("Pedestal", Vector3.new(5, 2, 5), Vector3.new(0, 3.5, 0), Color3.fromRGB(35, 35, 40))
local button = part("RedButton", Vector3.new(4, 1, 4), Vector3.new(0, 5, 0), Color3.fromRGB(235, 35, 45))
button.Material = Enum.Material.Neon
local buttonLight = Instance.new("PointLight")
buttonLight.Color = button.Color
buttonLight.Range = 10
buttonLight.Brightness = 1.5
buttonLight.Parent = button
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
prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
prompt.ClickablePrompt = true
prompt.MaxActivationDistance = 10
prompt.RequiresLineOfSight = false
prompt.Parent = button

local gui = Instance.new("BillboardGui")
gui.Size = UDim2.fromOffset(280, 65)
gui.StudsOffset = Vector3.new(0, 3, 0)
gui.AlwaysOnTop = true
gui.MaxDistance = 35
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

-- Event state is owned by the server.
local DURATION = 15
local rng = Random.new()
local busy = true
local participants = {}
local roundActive = false
local roundNumber = 0
local INTERMISSION = 10
local PRESS_WINDOW = 20
local requested = false
prompt.Enabled = false
local count = 0
local lastEvent
local home = button.Position
local red = button.Color
local events = {"Lava Floor", "Meteor Shower", "Low Gravity", "Super Speed", "Blackout", "Laser Sweep", "Safe Zone", "Ice Floor", "Poison Rain", "Shockwave"}

local function inArena(root)
	local p = root.Position
	return math.abs(p.X) <= 40 and math.abs(p.Z) <= 40 and p.Y >= 0 and p.Y <= 52
end

-- High transparent walls keep normal movement inside the arena.
for _, wall in {
	{Vector3.new(82, 50, 1), Vector3.new(0, 27.5, -40.5)},
	{Vector3.new(82, 50, 1), Vector3.new(0, 27.5, 40.5)},
	{Vector3.new(1, 50, 80), Vector3.new(-40.5, 27.5, 0)},
	{Vector3.new(1, 50, 80), Vector3.new(40.5, 27.5, 0)}
} do
	local boundary = part("ArenaBoundary", wall[1], wall[2], Color3.fromRGB(100, 140, 180))
	boundary.Transparency = 0.94
end
local lobby = part("WaitingPlatform", Vector3.new(36, 1, 36), Vector3.new(0, 2, 75), Color3.fromRGB(65, 100, 140))
spawn.Position = Vector3.new(0, 3, 75)
spawn.Duration = 0
lobby.Material = Enum.Material.SmoothPlastic
lobby.Color = Color3.fromRGB(32, 46, 66)
spawn.Transparency = 1
spawn.CanCollide = false
for _, side in {-1, 1} do
	local a = part("LobbyBoundary", Vector3.new(36, 12, 1), Vector3.new(0, 8.5, 75 + side * 18), cyan)
	a.Transparency = 1
	local b = part("LobbyBoundary", Vector3.new(1, 12, 36), Vector3.new(side * 18, 8.5, 75), cyan)
	b.Transparency = 1
end
for _, side in {-1, 1} do
	decor("LobbyEdge", Vector3.new(36, 0.12, 0.5), Vector3.new(0, 2.57, 75 + side * 17.5), cyan, true)
	decor("LobbyEdge", Vector3.new(0.5, 0.12, 36), Vector3.new(side * 17.5, 2.57, 75), cyan, true)
end
for _, x in {-10, 0, 10} do
	decor("DisplayBase", Vector3.new(7, 0.25, 7), Vector3.new(x, 2.65, 84), metal)
end
local lobbyTitle = decor("LobbyTitle", Vector3.new(25, 4, 1), Vector3.new(0, 8, 58), metal)
local titleGui = Instance.new("BillboardGui")
titleGui.Size = UDim2.fromOffset(300, 65)
titleGui.MaxDistance = 65
titleGui.AlwaysOnTop = true
titleGui.Parent = lobbyTitle
local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.fromScale(1, 1)
titleText.BackgroundTransparency = 1
titleText.Text = "DON'T PRESS IT | LOBBY"
titleText.TextColor3 = cyan
titleText.Font = Enum.Font.GothamBold
titleText.TextScaled = true
titleText.Parent = titleGui

-- Physical shop: no additional LocalScript required.
local shopSign = part("ShopSign", Vector3.new(20, 3, 1), Vector3.new(0, 8, 87), Color3.fromRGB(32, 38, 48))
local function sign(object, message, offset)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(220, 65)
	board.StudsOffset = Vector3.new(0, offset, 0)
	board.AlwaysOnTop = true
	board.MaxDistance = 55
	board.Parent = object
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.2
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.Text = message
	text.Parent = board
end
sign(shopSign, "COSMETIC SHOP", 2)
local function shopFeedback(player, message)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local old = pg:FindFirstChild("DontPressItShopMessage")
	if old then old:Destroy() end
	local screen = Instance.new("ScreenGui")
	screen.Name = "DontPressItShopMessage"
	screen.ResetOnSpawn = false
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.8)
	text.Size = UDim2.fromScale(0.7, 0.08)
	text.BackgroundColor3 = Color3.fromRGB(25, 28, 35)
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.Text = message
	text.Parent = screen
	screen.Parent = pg
	task.delay(4, function() screen:Destroy() end)
end
for index, id in {"Blue", "Fire", "Gold"} do
	local item = catalog[id]
	local stand = part("Shop_" .. id, Vector3.new(5, 3, 5), Vector3.new((index - 2) * 10, 4, 84), item.Color)
	stand.Material = Enum.Material.Neon
	sign(stand, item.Name .. " | " .. item.Price .. " Coins", 3)
	local action = Instance.new("ProximityPrompt")
	action.ActionText = "Beli / Pakai / Lepas"
	action.KeyboardKeyCode = Enum.KeyCode.E
	action.GamepadKeyCode = Enum.KeyCode.ButtonX
	action.ClickablePrompt = true
	action.ObjectText = item.Name
	action.MaxActivationDistance = 7
	action.RequiresLineOfSight = false
	action.Parent = stand
	action.Triggered:Connect(function(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local h = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not h or h.Health <= 0 or (root.Position - stand.Position).Magnitude > 9 or participants[player] then return end
		local p = profiles[player]
		if not p or (p.nextShop and time() < p.nextShop) then return end
		p.nextShop = time() + 0.8
		local message = shopAction(player, id)
		shopFeedback(player, message)
		if string.find(message, "dibeli!", 1, true) or string.find(message, "dipakai!", 1, true) or message == "Aura dilepas!" then
			-- Shop sound is scoped to the buyer's GUI.
			local pg = player:FindFirstChildOfClass("PlayerGui")
			local feedback = pg and pg:FindFirstChild("DontPressItShopMessage")
			if feedback then
				local sound = sounds.Shop:Clone()
				sound.Parent = feedback
				sound:Play()
			end
		end
	end)
end

local function alive(player)
	local original = participants[player]
	if player.Parent ~= Players or not original or player.Character ~= original then return false end
	local h = original:FindFirstChildOfClass("Humanoid")
	local root = original:FindFirstChild("HumanoidRootPart")
	return h ~= nil and h.Health > 0 and root ~= nil and inArena(root)
end

local function eachPlayer(callback)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and root and humanoid.Health > 0 and alive(player) then
			callback(player, humanoid, root)
		end
	end
end

local function styleHud(object, accent, maxSize)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = object
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = accent
	stroke.Transparency = 0.35
	stroke.Thickness = 1.5
	stroke.Parent = object
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = object
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = maxSize
	constraint.MinTextSize = 10
	constraint.Parent = object
end

local function showStatus(message)
	label.Text = roundActive and "DON\'T PRESS IT" or "STANDBY"
	for _, player in Players:GetPlayers() do
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if pg then
			local screen = pg:FindFirstChild("DontPressItStatus")
			if not screen then
				screen = Instance.new("ScreenGui")
				screen.Name = "DontPressItStatus"
				screen.ResetOnSpawn = false
				local banner = Instance.new("TextLabel")
				banner.Name = "Banner"
				banner.AnchorPoint = Vector2.new(0.5, 0)
				banner.Position = UDim2.new(0.5, 0, 0, 12)
				banner.Size = UDim2.new(0.86, 0, 0, 54)
				banner.TextWrapped = true
				banner.BackgroundColor3 = Color3.fromRGB(25, 28, 35)
				banner.BackgroundTransparency = 0.15
				banner.TextColor3 = Color3.new(1, 1, 1)
				banner.TextScaled = true
				banner.Font = Enum.Font.GothamBold
				styleHud(banner, cyan, 22)
				banner.Parent = screen
				screen.Parent = pg
			end
			screen.Banner.Text = message
			local wallet = screen:FindFirstChild("Wallet")
			if not wallet then
				wallet = Instance.new("TextLabel")
				wallet.Name = "Wallet"
				wallet.Position = UDim2.new(0.02, 0, 0, 78)
				wallet.Size = UDim2.new(0.56, 0, 0, 38)
				wallet.BackgroundColor3 = Color3.fromRGB(25, 28, 35)
				wallet.TextColor3 = Color3.fromRGB(255, 218, 100)
				wallet.Font = Enum.Font.GothamBold
				wallet.TextScaled = true
				styleHud(wallet, Color3.fromRGB(255, 218, 100), 18)
				wallet.Parent = screen
			end
			local p = profiles[player]
			if p and p.ready then
				wallet.Text = "Coins: " .. p.coinsValue.Value .. " | Wins: " .. p.winsValue.Value .. (p.persistent and "" or " | Sesi")
			else
				wallet.Text = "Memuat data..."
			end
		end
	end
end

local checkEliminations
local function runEvent(name)
	local oldGravity = Workspace.Gravity
	local oldColor, oldMaterial = floor.Color, floor.Material
	local oldClock, oldBrightness = Lighting.ClockTime, Lighting.Brightness
	local oldAmbient, oldOutdoor = Lighting.Ambient, Lighting.OutdoorAmbient
	local speeds = {}
	local oldPhysics = floor.CustomPhysicalProperties
	local laser, zone
	local zoneCenter
	local rain = {}
	local wave
	local nextWave = 0
	local waveStart = 0
	local hitWave = {}
	local nextHazard = 0
	local objects = Instance.new("Folder")
	objects.Name = "EventObjects"
	objects.Parent = arena

	local function meteor()
		local x, z = rng:NextNumber(-35, 35), rng:NextNumber(-35, 35)
		local warning = part("MeteorWarning", Vector3.new(8, 0.12, 8), Vector3.new(x, 2.6, z), Color3.fromRGB(255, 70, 0))
		warning.CanCollide = false
		warning.CanTouch = false
		warning.Material = Enum.Material.Neon
		warning.Parent = objects
		local rock = part("Meteor", Vector3.new(5, 5, 5), Vector3.new(x, 45, z), Color3.fromRGB(255, 105, 25))
		rock.Shape = Enum.PartType.Ball
		rock.Material = Enum.Material.Neon
		rock.CanCollide = false
		rock.CanTouch = false
		rock.Parent = objects
		local fall = TweenService:Create(rock, TweenInfo.new(0.8, Enum.EasingStyle.Linear), {Position = Vector3.new(x, 5, z)})
		fall:Play()
		fall.Completed:Wait()
		eachPlayer(function(_, humanoid, root)
			if inArena(root) and (root.Position - Vector3.new(x, 5, z)).Magnitude <= 8 then
				humanoid:TakeDamage(35)
			end
		end)
		warning:Destroy()
		rock:Destroy()
	end

	local ok, err = pcall(function()
		if name == "Lava Floor" then
			floor.Color = Color3.fromRGB(255, 65, 0)
			floor.Material = Enum.Material.Neon
			for _, pos in {Vector3.new(-16, 4, -16), Vector3.new(16, 4, 16), Vector3.new(-16, 4, 16), Vector3.new(16, 4, -16)} do
				local safe = part("SafePlatform", Vector3.new(9, 3, 9), pos, Color3.fromRGB(40, 180, 100))
				safe.Parent = objects
			end
		elseif name == "Laser Sweep" then
			laser = part("SweepLaser", Vector3.new(78, 1, 1.5), Vector3.new(0, 3.5, -39), Color3.fromRGB(255, 35, 50))
			laser.Material = Enum.Material.Neon
			laser.CanCollide = false
			laser.CanTouch = false
			laser.Parent = objects
		elseif name == "Safe Zone" then
			zoneCenter = Vector3.new(rng:NextNumber(-20, 20), 2.6, rng:NextNumber(-20, 20))
			zone = part("SafeZone", Vector3.new(0.2, 22, 22), zoneCenter, Color3.fromRGB(50, 255, 120))
			zone.Shape = Enum.PartType.Cylinder
			zone.CFrame = CFrame.new(zoneCenter) * CFrame.Angles(0, 0, math.pi / 2)
			zone.Material = Enum.Material.Neon
			zone.CanCollide = false
			zone.CanTouch = false
			zone.Parent = objects
		elseif name == "Ice Floor" then
			floor.Color = Color3.fromRGB(140, 215, 255)
			floor.Material = Enum.Material.Ice
			floor.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.01, 0, 100, 1)
		elseif name == "Shockwave" then
			wave = part("ShockwaveRing", Vector3.new(0.2, 1, 1), Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 160, 35))
			wave.Shape = Enum.PartType.Cylinder
			wave.CFrame = CFrame.new(0, 2.8, 0) * CFrame.Angles(0, 0, math.pi / 2)
			wave.Material = Enum.Material.Neon
			wave.Transparency = 0.65
			wave.CanCollide = false
			wave.CanTouch = false
			wave.Parent = objects
		elseif name == "Low Gravity" then
			Workspace.Gravity = 65
		elseif name == "Blackout" then
			Lighting.ClockTime = 0
			Lighting.Brightness = 0
			Lighting.Ambient = Color3.fromRGB(12, 12, 18)
			Lighting.OutdoorAmbient = Color3.fromRGB(12, 12, 18)
		end

		local started = time()
		local deadline = started + DURATION
		local nextMeteor = 0
		local nextDamage = time() + 3
		local lastShown = -1
		while time() < deadline do
			checkEliminations()
			if closing or next(participants) == nil then break end
			local remaining = math.ceil(deadline - time())
			if remaining ~= lastShown then
				local tips = {["Laser Sweep"] = "Lompat!", ["Safe Zone"] = "Masuk lingkaran hijau!", ["Ice Floor"] = "Lantai licin!", ["Poison Rain"] = "Hindari tanda ungu!", ["Shockwave"] = "Lompat saat gelombang lewat!"}
				showStatus(name .. " | " .. remaining .. "s" .. (tips[name] and (" | " .. tips[name]) or ""))
				lastShown = remaining
			end
			if name == "Laser Sweep" then
				local elapsed = time() - started
				local z = -39 + 78 * (1 - math.abs((elapsed % 8) / 4 - 1))
				laser.Position = Vector3.new(0, 3.5, z)
				if time() >= nextHazard then
					nextHazard = time() + 0.25
					eachPlayer(function(_, h, root)
						if math.abs(root.Position.Z - z) < 3 and root.Position.Y < 7 then h:TakeDamage(18) end
					end)
				end
			elseif name == "Safe Zone" and time() >= nextDamage then
				nextDamage = time() + 1
				eachPlayer(function(_, h, root)
					local delta = root.Position - zoneCenter
					if Vector2.new(delta.X, delta.Z).Magnitude > 11 then h:TakeDamage(15) end
				end)
			elseif name == "Poison Rain" then
				if time() >= nextHazard and remaining > 2 then
					nextHazard = time() + 1.2
					for i = 1, 4 do
						local pos = Vector3.new(rng:NextNumber(-34, 34), 2.65, rng:NextNumber(-34, 34))
						local mark = part("PoisonWarning", Vector3.new(10, 0.15, 10), pos, Color3.fromRGB(165, 65, 235))
						mark.Material = Enum.Material.Neon
						mark.Transparency = 0.3
						mark.CanCollide = false
						mark.CanTouch = false
						mark.Parent = objects
						table.insert(rain, {Part = mark, At = time() + 1, Pos = pos})
					end
				end
				for i = #rain, 1, -1 do
					local drop = rain[i]
					if time() >= drop.At then
						eachPlayer(function(_, h, root)
							local delta = root.Position - drop.Pos
							if math.abs(delta.X) <= 5 and math.abs(delta.Z) <= 5 then h:TakeDamage(25) end
						end)
						drop.Part:Destroy()
						table.remove(rain, i)
					end
				end
			elseif name == "Shockwave" then
				if time() >= nextWave then
					nextWave = time() + 4
					waveStart = time()
					hitWave = {}
				end
				local radius = math.max(0.5, (time() - waveStart) * 16)
				wave.Size = Vector3.new(0.2, radius * 2, radius * 2)
				eachPlayer(function(player, h, root)
					local distance = Vector2.new(root.Position.X, root.Position.Z).Magnitude
					if not hitWave[player] and math.abs(distance - radius) <= 2.5 and root.Position.Y < 7 then
						hitWave[player] = true
						h:TakeDamage(35)
					end
				end)
			elseif name == "Super Speed" then
				eachPlayer(function(_, humanoid, root)
					if inArena(root) then
						if speeds[humanoid] == nil then speeds[humanoid] = humanoid.WalkSpeed end
						humanoid.WalkSpeed = 32
					elseif speeds[humanoid] ~= nil then
						humanoid.WalkSpeed = speeds[humanoid]
						speeds[humanoid] = nil
					end
				end)
			elseif name == "Lava Floor" and time() >= nextDamage then
				nextDamage = time() + 1
				eachPlayer(function(_, humanoid, root)
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = {root.Parent}
					local hit = Workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
					if inArena(root) and hit and hit.Instance == floor and humanoid.FloorMaterial ~= Enum.Material.Air then
						humanoid:TakeDamage(15)
					end
				end)
			elseif name == "Meteor Shower" and time() >= nextMeteor and remaining > 1 then
				nextMeteor = time() + 1.3
				meteor()
			end
			task.wait(0.1)
		end
	end)

	-- Restore all changed state even if an event fails.
	Workspace.Gravity = oldGravity
	floor.Color, floor.Material = oldColor, oldMaterial
	floor.CustomPhysicalProperties = oldPhysics
	Lighting.ClockTime, Lighting.Brightness = oldClock, oldBrightness
	Lighting.Ambient, Lighting.OutdoorAmbient = oldAmbient, oldOutdoor
	for humanoid, speed in pairs(speeds) do
		if humanoid.Parent then humanoid.WalkSpeed = speed end
	end
	objects:Destroy()
	if not ok then warn("[Don't Press It] Event error: " .. tostring(err)) end
	return ok and not closing
end

-- A round consists of a preparation period, one event, and results.
prompt.Triggered:Connect(function(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if busy or not roundActive or not alive(player) or not root or (root.Position - button.Position).Magnitude > 13 then return end
	busy = true
	prompt.Enabled = false
	requested = true
	playCue("Button")
	print("[Don't Press It] " .. player.Name .. " started round " .. roundNumber)
end)

local function moveCharacter(character, destination)
	if character and character:FindFirstChild("HumanoidRootPart") then
		character:PivotTo(CFrame.new(destination))
		local root = character.HumanoidRootPart
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

local function preparePlayers()
	participants = {}
	local index = 0
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		if profiles[player] and profiles[player].ready and not profiles[player].shopping and h and h.Health > 0 and character:FindFirstChild("HumanoidRootPart") then
			index += 1
			local angle = index * 2.399963
			moveCharacter(character, Vector3.new(math.cos(angle) * 12, 7, math.sin(angle) * 12))
			h.Health = h.MaxHealth
			participants[player] = character
		end
	end
	return index
end

checkEliminations = function()
	for player, character in pairs(participants) do
		if not alive(player) then
			participants[player] = nil
			if player.Character == character then
				local h = character:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then
					moveCharacter(character, Vector3.new(0, 7, 75))
				end
			end
		end
	end
end

local function chooseEvent()
	local choices = {}
	for _, name in events do
		if name ~= lastEvent then table.insert(choices, name) end
	end
	local name = choices[rng:NextInteger(1, #choices)]
	lastEvent = name
	return name
end

while not closing do
	roundActive = false
	busy = true
	prompt.Enabled = false
	for seconds = INTERMISSION, 1, -1 do
		showStatus("Ronde berikutnya: " .. seconds .. "s")
		if seconds <= 3 then playCue("Countdown") end
		task.wait(1)
	end
	if preparePlayers() == 0 then
		showStatus("Menunggu pemain...")
		task.wait(2)
		continue
	end
	roundNumber += 1
	playCue("Start")
	roundActive = true
	requested = false
	busy = false
	prompt.Enabled = true
	local waitUntil = time() + PRESS_WINDOW
	while not requested and time() < waitUntil do
		checkEliminations()
		if next(participants) == nil then break end
		showStatus("Ronde " .. roundNumber .. " | Tekan tombol | " .. math.max(0, math.ceil(waitUntil - time())) .. "s")
		task.wait(0.2)
	end
	busy = true
	prompt.Enabled = false
	checkEliminations()
	local success = false
	if next(participants) ~= nil then
		count += 1
		local name = chooseEvent()
		local down = TweenService:Create(button, TweenInfo.new(0.15), {Position = home - Vector3.new(0, 0.35, 0), Color = Color3.fromRGB(120, 15, 20)})
		down:Play()
		down.Completed:Wait()
		print("[Don't Press It] Round " .. roundNumber .. " | " .. name)
		playCue("Danger")
		success = runEvent(name)
	end
	checkEliminations()
	roundActive = false
	button.Position = home
	button.Color = red
	local winners = {}
	if success and not closing then
		for player in pairs(participants) do
			if alive(player) then
				table.insert(winners, player.DisplayName)
				if rewardWinner(player) then
					print("[Don't Press It] Reward: " .. player.Name .. " +25 Coins, +1 Win")
				end
			end
		end
	end
	if not success and next(participants) ~= nil then
		showStatus("Ronde dibatalkan")
	elseif #winners == 0 then
		showStatus("Tidak ada pemenang!")
		playCue("Defeat")
	else
		playCue("Victory")
		showStatus("Pemenang (" .. #winners .. "): " .. table.concat(winners, ", ") .. " | +25 Coins")
	end
	print("[Don't Press It] Round " .. roundNumber .. " | Winners: " .. table.concat(winners, ", "))
	task.wait(5)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then
			moveCharacter(character, Vector3.new(0, 7, 75))
			h.Health = h.MaxHealth
		end
	end
	participants = {}
end
