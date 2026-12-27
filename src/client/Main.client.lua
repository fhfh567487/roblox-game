local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("SimulatorRemote")
local camera = workspace.CurrentCamera

-- Roblox's default camera keeps consuming mouse movement even when the cursor is visible.
-- Freeze it while the computer UI is open and disable character controls.
local playerScripts = player:WaitForChild("PlayerScripts")
local playerModule = require(playerScripts:WaitForChild("PlayerModule"))
local controls = playerModule:GetControls()

player.CameraMode = Enum.CameraMode.LockFirstPerson
player.CameraMinZoomDistance = 0.5
player.CameraMaxZoomDistance = 0.5

local function setComputerMode(enabled)
	if enabled then
		-- Stop both character movement and the default camera while the UI is open.
		controls:Disable()
		camera.CameraType = Enum.CameraType.Scriptable
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 0.5
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	else
		-- Restore normal first-person controls when the panel closes.
		camera.CameraType = Enum.CameraType.Custom
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		controls:Enable()
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "WebDeveloperSimulatorUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(instance, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = instance
end

local function stroke(instance, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Parent = instance
end

local function makeLabel(parent, text, size, position, fontSize, color, bold)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = text
	label.Size = size
	label.Position = position
	label.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	label.TextSize = fontSize
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local hud = Instance.new("Frame")
hud.Name = "HUD"
hud.Size = UDim2.fromOffset(310, 112)
hud.Position = UDim2.fromOffset(22, 22)
hud.BackgroundColor3 = Color3.fromRGB(31, 39, 57)
hud.BackgroundTransparency = 0.08
hud.Parent = gui
corner(hud, 16)
stroke(hud, Color3.fromRGB(91, 211, 183), 2)

local title = makeLabel(hud, "WEB DEV  •  STUDIO", UDim2.new(1, -28, 0, 28), UDim2.fromOffset(14, 10), 16, Color3.fromRGB(105, 235, 198), true)
local stats = makeLabel(hud, "$100   •   LEVEL 1", UDim2.new(1, -28, 0, 25), UDim2.fromOffset(14, 43), 17, Color3.fromRGB(255, 255, 255), true)
local xp = makeLabel(hud, "XP: 0 / 100", UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 74), 13, Color3.fromRGB(190, 202, 220), false)

local panel = Instance.new("Frame")
panel.Name = "ComputerPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.53)
panel.Size = UDim2.fromOffset(440, 350)
panel.BackgroundColor3 = Color3.fromRGB(31, 39, 57)
panel.Visible = false
panel.Parent = gui
corner(panel, 22)
stroke(panel, Color3.fromRGB(91, 211, 183), 2)

local panelTitle = makeLabel(panel, "Your workspace", UDim2.new(1, -40, 0, 38), UDim2.fromOffset(22, 18), 25, Color3.fromRGB(255, 255, 255), true)
local order = makeLabel(panel, "ORDER: Simple landing page", UDim2.new(1, -44, 0, 30), UDim2.fromOffset(22, 72), 17, Color3.fromRGB(105, 235, 198), true)
local reward = makeLabel(panel, "Reward: $65  •  25 XP", UDim2.new(1, -44, 0, 24), UDim2.fromOffset(22, 106), 14, Color3.fromRGB(215, 222, 235), false)
local timeLabel = makeLabel(panel, "Computer speed: 10 seconds", UDim2.new(1, -44, 0, 24), UDim2.fromOffset(22, 137), 14, Color3.fromRGB(215, 222, 235), false)
local status = makeLabel(panel, "Ready to build.", UDim2.new(1, -44, 0, 24), UDim2.fromOffset(22, 169), 14, Color3.fromRGB(255, 213, 125), false)

local function makeButton(text, y, color)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -44, 0, 48)
	button.Position = UDim2.fromOffset(22, y)
	button.BackgroundColor3 = color
	button.Text = text
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.TextSize = 16
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Parent = panel
	corner(button, 12)
	return button
end

local workButton = makeButton("CREATE WEBSITE", 211, Color3.fromRGB(54, 180, 143))
local upgradeButton = makeButton("UPGRADE PC", 270, Color3.fromRGB(93, 127, 220))

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(34, 34)
close.Position = UDim2.new(1, -48, 0, 14)
close.BackgroundColor3 = Color3.fromRGB(67, 77, 99)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 16
close.Font = Enum.Font.GothamBold
close.Parent = panel
corner(close, 10)

local latestState
local function render(state, message)
	if not state then return end
	latestState = state
	stats.Text = "$" .. tostring(state.cash) .. "   •   LEVEL " .. tostring(state.level)
	xp.Text = "XP: " .. tostring(state.xp) .. " / " .. tostring(state.level * 100)
	order.Text = "ORDER: " .. tostring(state.orderName)
	reward.Text = "Reward: $" .. tostring(state.reward) .. "  •  " .. tostring(state.orderXp) .. " XP"
	timeLabel.Text = "Computer speed: " .. string.format("%.1f", state.buildTime) .. " seconds  •  PC " .. tostring(state.pcLevel)
	upgradeButton.Text = "UPGRADE PC  •  $" .. tostring(state.upgradeCost)
	workButton.Text = state.working and "BUILDING..." or "CREATE WEBSITE"
	workButton.Active = not state.working
	workButton.AutoButtonColor = not state.working
	status.Text = message or (state.working and "Your website is being created..." or "Ready to build.")
end

workButton.MouseButton1Click:Connect(function()
	if latestState and not latestState.working then
		remote:FireServer("Work")
		status.Text = "Starting your project..."
	end
end)

upgradeButton.MouseButton1Click:Connect(function()
	remote:FireServer("Upgrade")
end)

local function closeComputerPanel()
	panel.Visible = false
	setComputerMode(false)
end

close.MouseButton1Click:Connect(closeComputerPanel)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
		closeComputerPanel()
	end
end)

remote.OnClientEvent:Connect(function(kind, state, message)
	if kind == "Open" then
		panel.Visible = true
		setComputerMode(true)
		render(state, message)
	elseif kind == "State" then
		render(state, message)
	end
end)

local hint = makeLabel(gui, "Walk to your computer  •  Press E to work", UDim2.fromOffset(420, 28), UDim2.new(0.5, -210, 1, -48), 14, Color3.fromRGB(255, 255, 255), true)
hint.TextXAlignment = Enum.TextXAlignment.Center
