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
 spawn.Size = Vector3.new(18, 1, 18)
 spawn.Position = Vector3.new(0, 1.65, 0)
 spawn.Anchored = true
 spawn.Neutral = true
 spawn.Duration = 0
 spawn.Material = Enum.Material.Sand
 spawn.Color = Color3.fromRGB(205, 184, 126)
 spawn.Parent = safety
end


-- Visible world fallback: the map itself is generated here as well, independently
-- of the gameplay server script. Thus even if that script errors, the player
-- sees a real island rather than only the emergency spawn pad.
local island = workspace:FindFirstChild("IslandEnvironment")
if not island then
 island = Instance.new("Folder")
 island.Name = "IslandEnvironment"
 island.Parent = workspace
end

local function worldPart(name, size, pos, color, material, shape)
 local part = Instance.new("Part")
 part.Name = name
 part.Size = size
 part.Position = pos
 part.Anchored = true
 part.Color = color
 part.Material = material or Enum.Material.SmoothPlastic
 part.TopSurface = Enum.SurfaceType.Smooth
 part.BottomSurface = Enum.SurfaceType.Smooth
 if shape then part.Shape = shape end
 part.Parent = island
 return part
end

if not island:FindFirstChild("IslandGrass") then
 worldPart("IslandFoundation", Vector3.new(520, 14, 520), Vector3.new(0, -7, 0),
  Color3.fromRGB(105, 78, 53), Enum.Material.Rock)
 worldPart("IslandGrass", Vector3.new(520, 1, 520), Vector3.new(0, 0.5, 0),
  Color3.fromRGB(91, 170, 83), Enum.Material.Grass)

 -- A sandy starting clearing makes the arrival point obvious without covering the island.
 worldPart("StartingClearing", Vector3.new(42, 0.15, 42), Vector3.new(0, 1.08, 0),
  Color3.fromRGB(205, 184, 126), Enum.Material.Sand)

 -- Campfire, log bench and a small shelter frame near the spawn.
 worldPart("CampfireStoneRing", Vector3.new(8, 0.6, 8), Vector3.new(0, 1.5, 27),
  Color3.fromRGB(115, 105, 91), Enum.Material.Slate, Enum.PartType.Cylinder)
 worldPart("CampfireGlow", Vector3.new(2.6, 2.6, 2.6), Vector3.new(0, 2.8, 27),
  Color3.fromRGB(255, 130, 35), Enum.Material.Neon, Enum.PartType.Ball)
 worldPart("Workbench", Vector3.new(9, 2.5, 3.5), Vector3.new(17, 2.25, 25),
  Color3.fromRGB(126, 82, 47), Enum.Material.Wood)

 local treeSpots = {
  {-55,-35},{-80,35},{-45,90},{35,-75},{75,-35},{115,20},
  {-130,-65},{-145,45},{45,130},{150,105},{25,65},{-20,-130},
  {-105,125},{135,-115},{-175,0},{175,0},{0,180},{0,-180}
 }
 for index, point in ipairs(treeSpots) do
  local x, z = point[1], point[2]
  local height = 11 + (index % 4) * 1.5
  worldPart("PalmTrunk", Vector3.new(2.2, height, 2.2), Vector3.new(x, 1 + height/2, z),
   Color3.fromRGB(116, 77, 45), Enum.Material.Wood)
  for leaf=1,5 do
   local angle = math.rad(leaf*72)
   local crown = worldPart("PalmCrown", Vector3.new(3, 1.1, 10),
    Vector3.new(x + math.cos(angle)*2.5, height+1, z + math.sin(angle)*2.5),
    Color3.fromRGB(54, 150 + (leaf%2)*18, 70), Enum.Material.Grass)
   crown.Orientation = Vector3.new(0, math.deg(angle), -15)
  end
 end

 local rocks = {{-30,-80},{55,55},{-95,5},{95,-85},{145,65},{-145,-120},{20,155}}
 for _, point in ipairs(rocks) do
  worldPart("StoneBoulder", Vector3.new(7,5,6), Vector3.new(point[1], 3, point[2]),
   Color3.fromRGB(105,112,120), Enum.Material.Slate, Enum.PartType.Ball)
 end

 -- Hills and shoreline rocks give the player landmarks to explore.
 local hills = {{-90,22,-70},{85,17,-95},{110,13,75},{-115,15,85}}
 for _, h in ipairs(hills) do
  worldPart("GreenHill", Vector3.new(55,h[2],48), Vector3.new(h[1], 1+h[2]/2, h[3]),
   Color3.fromRGB(78,150,76), Enum.Material.Grass, Enum.PartType.Ball)
 end
end

island:SetAttribute("MapReady", true)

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
