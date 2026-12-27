-- Emergency safety layer. This script lives in Workspace and is independent
-- from the island gameplay script, so a bug in that script cannot leave players
-- falling forever or spawn them over the void.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local safety = workspace:FindFirstChild("EmergencySafety")
if not safety then
 safety = Instance.new("Folder")
 safety.Name = "EmergencySafety"
 safety.Parent = workspace
end

local floor = safety:FindFirstChild("EmergencyGround")
if not floor then
 floor = Instance.new("Part")
 floor.Name = "EmergencyGround"
 floor.Size = Vector3.new(2048, 2, 2048)
 floor.Position = Vector3.new(0, -2, 0)
 floor.Anchored = true
 floor.CanCollide = true
 floor.CanTouch = true
 floor.Material = Enum.Material.Grass
 floor.Color = Color3.fromRGB(91, 170, 83)
 floor.TopSurface = Enum.SurfaceType.Smooth
 floor.BottomSurface = Enum.SurfaceType.Smooth
 floor.Parent = safety
end

local spawn = safety:FindFirstChild("EmergencySpawn")
if not spawn then
 spawn = Instance.new("SpawnLocation")
 spawn.Name = "EmergencySpawn"
 spawn.Size = Vector3.new(24, 1, 24)
 spawn.Position = Vector3.new(0, 0, 0)
 spawn.Anchored = true
 spawn.Neutral = true
 spawn.Duration = 0
 spawn.Material = Enum.Material.Neon
 spawn.Color = Color3.fromRGB(245, 205, 95)
 spawn.Parent = safety
end

local function protectCharacter(character)
 local root = character:WaitForChild("HumanoidRootPart", 12)
 if not root then return end
 task.wait(0.1)
 root.AssemblyLinearVelocity = Vector3.zero
 root.AssemblyAngularVelocity = Vector3.zero
 root.CFrame = CFrame.new(0, 7, 0)
end

local function bindPlayer(player)
 player.CharacterAdded:Connect(protectCharacter)
 if player.Character then
  task.spawn(protectCharacter, player.Character)
 end
end

Players.PlayerAdded:Connect(bindPlayer)
for _, player in ipairs(Players:GetPlayers()) do
 bindPlayer(player)
end

-- Last-resort recovery for unexpected falls, even if a map part is missing.
local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
 accumulator += dt
 if accumulator < 0.25 then return end
 accumulator = 0
 for _, player in ipairs(Players:GetPlayers()) do
  local character = player.Character
  local root = character and character:FindFirstChild("HumanoidRootPart")
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if root and humanoid and humanoid.Health > 0 and root.Position.Y < -30 then
   root.AssemblyLinearVelocity = Vector3.zero
   root.AssemblyAngularVelocity = Vector3.zero
   root.CFrame = CFrame.new(0, 7, 0)
  end
 end
end)
