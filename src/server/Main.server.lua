local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local remote = ReplicatedStorage:FindFirstChild("SimulatorRemote")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SimulatorRemote"
	remote.Parent = ReplicatedStorage
end

local CONFIG = {
	StartingCash = 100,
	StartingBuildTime = 10,
	MinimumBuildTime = 1,
	UpgradeBaseCost = 150,
	UpgradeCostMultiplier = 1.65,
}

local playerData = {}
local currentOrders = {}
local getState
local working = {}

local function makePart(parent, name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildOffice()

	-- Safety ground: prevents falling even if the office build is delayed.
	local safetyGround = workspace:FindFirstChild("SafetyGround")
	if safetyGround then safetyGround:Destroy() end
	safetyGround = Instance.new("Part")
	safetyGround.Name = "SafetyGround"
	safetyGround.Size = Vector3.new(500, 2, 500)
	safetyGround.Position = Vector3.new(0, -4, 0)
	safetyGround.Anchored = true
	safetyGround.Color = Color3.fromRGB(90, 190, 120)
	safetyGround.Material = Enum.Material.Grass
	safetyGround.Parent = workspace

	-- Always create a known spawn point on the safety ground.
	local guaranteedSpawn = workspace:FindFirstChild("OfficeSpawn")
	if not guaranteedSpawn then
		guaranteedSpawn = Instance.new("SpawnLocation")
		guaranteedSpawn.Name = "OfficeSpawn"
	end
	guaranteedSpawn.Size = Vector3.new(8, 1, 8)
	guaranteedSpawn.Position = Vector3.new(0, 0.5, 8)
	guaranteedSpawn.Anchored = true
	guaranteedSpawn.Neutral = true
	guaranteedSpawn.Enabled = true
	guaranteedSpawn.Parent = workspace
	local old = workspace:FindFirstChild("StarterOffice")
	if old then old:Destroy() end

	local office = Instance.new("Folder")
	office.Name = "StarterOffice"
	office.Parent = workspace

	local floor = makePart(office, "Floor", Vector3.new(42, 1, 34), Vector3.new(0, -0.5, 0), Color3.fromRGB(226, 218, 198), Enum.Material.WoodPlanks)
	makePart(office, "BackWall", Vector3.new(42, 12, 1), Vector3.new(0, 5.5, -17), Color3.fromRGB(116, 190, 232))
	makePart(office, "LeftWall", Vector3.new(1, 12, 34), Vector3.new(-21, 5.5, 0), Color3.fromRGB(137, 205, 239))
	makePart(office, "RightWall", Vector3.new(1, 12, 34), Vector3.new(21, 5.5, 0), Color3.fromRGB(137, 205, 239))
	makePart(office, "Ceiling", Vector3.new(42, 1, 34), Vector3.new(0, 12, 0), Color3.fromRGB(248, 248, 238))

	-- Desk, legs, monitor and keyboard.
	makePart(office, "DeskTop", Vector3.new(10, 0.6, 3.5), Vector3.new(0, 2.8, -8), Color3.fromRGB(139, 91, 56), Enum.Material.Wood)
	for _, x in ipairs({-4.4, 4.4}) do
		for _, z in ipairs({-9.2, -6.8}) do
			makePart(office, "DeskLeg", Vector3.new(0.45, 2.8, 0.45), Vector3.new(x, 1.4, z), Color3.fromRGB(91, 61, 43), Enum.Material.Wood)
		end
	end
	makePart(office, "Monitor", Vector3.new(3.2, 2.2, 0.35), Vector3.new(0, 4.15, -9.1), Color3.fromRGB(42, 48, 58), Enum.Material.SmoothPlastic)
	local screen = makePart(office, "MonitorScreen", Vector3.new(2.85, 1.82, 0.08), Vector3.new(0, 4.18, -8.88), Color3.fromRGB(93, 220, 184), Enum.Material.Neon)
	screen.CanCollide = false
	makePart(office, "MonitorStand", Vector3.new(0.45, 0.75, 0.45), Vector3.new(0, 3.15, -9), Color3.fromRGB(60, 65, 75))
	makePart(office, "Keyboard", Vector3.new(2.8, 0.18, 0.85), Vector3.new(0, 3.2, -6.9), Color3.fromRGB(48, 52, 61))

	local chair = makePart(office, "ChairSeat", Vector3.new(2.4, 0.45, 2.2), Vector3.new(0, 1.7, -3.2), Color3.fromRGB(245, 139, 61))
	makePart(office, "ChairBack", Vector3.new(2.4, 2.3, 0.4), Vector3.new(0, 2.9, -2.25), Color3.fromRGB(245, 139, 61))
	makePart(office, "ChairPole", Vector3.new(0.35, 1.3, 0.35), Vector3.new(0, 0.85, -3.2), Color3.fromRGB(80, 85, 95), Enum.Material.Metal)

	-- Colorful details.
	makePart(office, "Rug", Vector3.new(13, 0.08, 8), Vector3.new(0, 0.06, 3), Color3.fromRGB(255, 190, 92), Enum.Material.Fabric)
	makePart(office, "PlantPot", Vector3.new(1.5, 1.2, 1.5), Vector3.new(-15, 0.6, -12), Color3.fromRGB(239, 133, 89))
	makePart(office, "PlantLeaves", Vector3.new(2.5, 3, 2.5), Vector3.new(-15, 2.5, -12), Color3.fromRGB(76, 181, 111), Enum.Material.Grass)
	makePart(office, "WindowFrame", Vector3.new(0.25, 5, 9), Vector3.new(20.35, 6, 3), Color3.fromRGB(250, 250, 250))
	makePart(office, "WindowGlass", Vector3.new(0.12, 4.5, 8.5), Vector3.new(20.15, 6, 3), Color3.fromRGB(137, 218, 255), Enum.Material.Glass)

	local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if not spawn then
		spawn = Instance.new("SpawnLocation")
		spawn.Name = "OfficeSpawn"
		spawn.Size = Vector3.new(5, 1, 5)
		spawn.Position = Vector3.new(0, 0.5, 8)
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Parent = workspace
	end

	local promptPart = makePart(office, "ComputerInteraction", Vector3.new(4, 3, 3), Vector3.new(0, 4.1, -7.3), Color3.new(1, 1, 1))
	promptPart.Transparency = 1
	promptPart.CanCollide = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Work"
	prompt.ObjectText = "Your computer"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.Parent = promptPart
	prompt.Triggered:Connect(function(player)
		remote:FireClient(player, "Open", getState(player))
	end)
end

local function getOrder(level)
	local orders = {
		{ name = "Simple landing page", reward = 65, xp = 25, minLevel = 1 },
		{ name = "Local cafe website", reward = 90, xp = 35, minLevel = 1 },
		{ name = "Personal blog", reward = 135, xp = 50, minLevel = 2 },
		{ name = "Online shop", reward = 220, xp = 75, minLevel = 4 },
		{ name = "Company website", reward = 340, xp = 110, minLevel = 7 },
		{ name = "Web platform", reward = 550, xp = 160, minLevel = 10 },
	}
	local available = {}
	for _, order in ipairs(orders) do
		if level >= order.minLevel then
			table.insert(available, order)
		end
	end
	return available[math.random(1, #available)]
end

getState = function(player)
	local data = playerData[player]
	if not data then return nil end
	local order = currentOrders[player]
	local upgradeCost = math.floor(CONFIG.UpgradeBaseCost * (CONFIG.UpgradeCostMultiplier ^ (data.pcLevel - 1)))
	local buildTime = math.max(CONFIG.MinimumBuildTime, CONFIG.StartingBuildTime - ((data.pcLevel - 1) * 1.5))
	return {
		cash = data.cash,
		xp = data.xp,
		level = data.level,
		pcLevel = data.pcLevel,
		buildTime = buildTime,
		upgradeCost = upgradeCost,
		orderName = order and order.name or "No active order",
		reward = order and order.reward or 0,
		orderXp = order and order.xp or 0,
		working = working[player] == true,
	}
end

local function sendState(player, message)
	remote:FireClient(player, "State", getState(player), message)
end

local function updateLevel(data)
	while data.xp >= data.level * 100 do
		data.xp -= data.level * 100
		data.level += 1
	end
end

local function startWork(player)
	local data = playerData[player]
	if not data or working[player] then return end
	local order = currentOrders[player]
	if not order then return end

	working[player] = true
	local duration = math.max(CONFIG.MinimumBuildTime, CONFIG.StartingBuildTime - ((data.pcLevel - 1) * 1.5))
	sendState(player, "Building your website...")
	task.wait(duration)

	if not player.Parent or not playerData[player] then
		working[player] = nil
		return
	end

	data.cash += order.reward
	data.xp += order.xp
	updateLevel(data)
	currentOrders[player] = getOrder(data.level)
	working[player] = false
	sendState(player, "Website delivered! +" .. order.reward .. " coins")
end

remote.OnServerEvent:Connect(function(player, action)
	local data = playerData[player]
	if not data then return end

	if action == "Work" then
		task.spawn(startWork, player)
	elseif action == "Upgrade" then
		if working[player] then return end
		local cost = math.floor(CONFIG.UpgradeBaseCost * (CONFIG.UpgradeCostMultiplier ^ (data.pcLevel - 1)))
		if data.cash < cost then
			sendState(player, "Not enough coins for this upgrade.")
			return
		end
		data.cash -= cost
		data.pcLevel += 1
		sendState(player, "PC upgraded! Website creation is faster.")
	elseif action == "Refresh" then
		sendState(player)
	end
end)

Players.PlayerAdded:Connect(function(player)
	playerData[player] = {
		cash = CONFIG.StartingCash,
		xp = 0,
		level = 1,
		pcLevel = 1,
	}
	currentOrders[player] = getOrder(1)

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Value = CONFIG.StartingCash
	cash.Parent = leaderstats

	task.spawn(function()
		while player.Parent and playerData[player] do
			cash.Value = playerData[player].cash
			task.wait(0.5)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	playerData[player] = nil
	currentOrders[player] = nil
	working[player] = nil
end)

buildOffice()
