-- ISLAND AFTER THE STORM — server-authoritative survival game.
-- The entire island is generated on a broad anchored foundation. Players are
-- moved to a verified spawn point after every respawn so they never start in the void.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")

local store = DataStoreService:GetDataStore("IslandSurvival_v1")
local remote = ReplicatedStorage:FindFirstChild("IslandRemote") or Instance.new("RemoteEvent")
remote.Name = "IslandRemote"
remote.Parent = ReplicatedStorage

local world = workspace:FindFirstChild("IslandWorld")
if world then world:Destroy() end
world = Instance.new("Folder")
world.Name = "IslandWorld"
world.Parent = workspace

local profiles = {}
local nodeBusy = {}

local function makePart(name, size, position, color, material, parent, shape)
 local p = Instance.new("Part")
 p.Name = name
 p.Size = size
 p.Position = position
 p.Anchored = true
 p.Color = color
 p.Material = material or Enum.Material.SmoothPlastic
 p.TopSurface = Enum.SurfaceType.Smooth
 p.BottomSurface = Enum.SurfaceType.Smooth
 if shape then p.Shape = shape end
 p.Parent = parent or world
 return p
end

local function makeTree(x, z, scale)
 local model = Instance.new("Model")
 model.Name = "PalmTree"
 model.Parent = world
 local trunk = makePart("Trunk", Vector3.new(2*scale, 12*scale, 2*scale),
  Vector3.new(x, 6*scale, z), Color3.fromRGB(116, 77, 45), Enum.Material.Wood, model, Enum.PartType.Cylinder)
 trunk.Orientation = Vector3.new(0, 0, 90)
 for i = 1, 5 do
  local angle = math.rad(i*72)
  local leaf = makePart("PalmLeaf", Vector3.new(3*scale, 1*scale, 11*scale),
   Vector3.new(x + math.cos(angle)*3*scale, 12*scale, z + math.sin(angle)*3*scale),
   Color3.fromRGB(55, 150 + (i%2)*25, 75), Enum.Material.Grass, model)
  leaf.Orientation = Vector3.new(0, math.deg(angle), -18)
 end
 local promptPart = makePart("WoodNode", Vector3.new(3,3,3), Vector3.new(x,2,z), Color3.new(1,1,1), nil, model)
 promptPart.Transparency = 1
 promptPart.CanCollide = false
 local prompt = Instance.new("ProximityPrompt")
 prompt.ActionText = "Собрать древесину"
 prompt.ObjectText = "Пальма"
 prompt.KeyboardKeyCode = Enum.KeyCode.E
 prompt.HoldDuration = 0.6
 prompt.MaxActivationDistance = 11
 prompt.Parent = promptPart
 prompt.Triggered:Connect(function(player)
  if nodeBusy[promptPart] then return end
  nodeBusy[promptPart] = true
  local stats = profiles[player]
  if stats then
   stats.wood += math.random(3,6)
   player.leaderstats:FindFirstChild("Дерево").Value = stats.wood
   remote:FireClient(player, "Notice", "Ты собрал древесину!")
  end
  prompt.Enabled = false
  task.delay(12, function()
   if promptPart.Parent then prompt.Enabled = true end
   nodeBusy[promptPart] = nil
  end)
 end)
end

local function makeRock(x,z)
 local rock = makePart("StoneDeposit", Vector3.new(7,5,6), Vector3.new(x,2.1,z),
  Color3.fromRGB(105,112,120), Enum.Material.Slate, world, Enum.PartType.Ball)
 rock.Size = Vector3.new(7,5,6)
 local prompt = Instance.new("ProximityPrompt")
 prompt.ActionText = "Добыть камень"
 prompt.ObjectText = "Каменная жила"
 prompt.KeyboardKeyCode = Enum.KeyCode.E
 prompt.HoldDuration = 0.8
 prompt.MaxActivationDistance = 11
 prompt.Parent = rock
 prompt.Triggered:Connect(function(player)
  if nodeBusy[rock] then return end
  nodeBusy[rock] = true
  local stats = profiles[player]
  if stats then
   stats.stone += math.random(2,4)
   player.leaderstats:FindFirstChild("Камень").Value = stats.stone
   remote:FireClient(player, "Notice", "Ты добыл камень!")
  end
  prompt.Enabled = false
  task.delay(14, function()
   if rock.Parent then prompt.Enabled = true end
   nodeBusy[rock] = nil
  end)
 end)
end

local function buildIsland()
 Lighting.ClockTime = 14
 Lighting.Brightness = 2
 Lighting.OutdoorAmbient = Color3.fromRGB(145, 155, 165)
 Lighting.FogEnd = 1200
 Lighting.EnvironmentDiffuseScale = 0.35

 -- Ocean is decorative and far below the island. The huge anchored island slab
 -- is the actual collision floor; it extends well beyond every playable area.
 makePart("DeepOcean", Vector3.new(1200, 3, 1200), Vector3.new(0,-12,0),
  Color3.fromRGB(35,145,190), Enum.Material.Water)
 makePart("IslandFoundation", Vector3.new(520, 14, 520), Vector3.new(0,-7,0),
  Color3.fromRGB(100,75,52), Enum.Material.Rock)
 makePart("GrassTop", Vector3.new(520, 1, 520), Vector3.new(0,0.5,0),
  Color3.fromRGB(91,170,83), Enum.Material.Grass)

 -- A raised, wide arrival pad is placed directly over the solid ground.
 local spawn = Instance.new("SpawnLocation")
 spawn.Name = "SafeIslandSpawn"
 spawn.Size = Vector3.new(22, 1, 22)
 spawn.Position = Vector3.new(0, 1.25, 0)
 spawn.Anchored = true
 spawn.Neutral = true
 spawn.Duration = 0
 spawn.Color = Color3.fromRGB(245, 205, 95)
 spawn.Material = Enum.Material.Neon
 spawn.Parent = world

 -- Low cliffs and a few hills make the island feel less like a flat test map.
 for i=1,18 do
  local a = math.rad(i*20)
  local x,z = math.cos(a)*190, math.sin(a)*190
  makePart("CoastalCliff", Vector3.new(38,18,30), Vector3.new(x,-4,z),
   Color3.fromRGB(100,91,76), Enum.Material.Rock)
 end
 for _,v in ipairs({{-90,22,-70},{85,17,-95},{110,13,75},{-115,15,85}}) do
  makePart("GreenHill", Vector3.new(55,v[2],48), Vector3.new(v[1],v[2]/2,v[3]),
   Color3.fromRGB(78,150,76), Enum.Material.Grass, world, Enum.PartType.Ball)
 end

 -- Spawn plaza, campfire and crafting bench are all close to the safe spawn.
 makePart("CampfireRing", Vector3.new(9,0.6,9), Vector3.new(0,1.3,25),
  Color3.fromRGB(115,91,72), Enum.Material.Slate, world, Enum.PartType.Cylinder)
 makePart("Campfire", Vector3.new(3,2,3), Vector3.new(0,2.5,25),
  Color3.fromRGB(255,125,35), Enum.Material.Neon, world, Enum.PartType.Ball)
 local bench = makePart("CraftingBench", Vector3.new(9,3,4), Vector3.new(17,2,24),
  Color3.fromRGB(125,82,48), Enum.Material.Wood)
 local prompt = Instance.new("ProximityPrompt")
 prompt.ActionText = "Построить укрытие"
 prompt.ObjectText = "Верстак"
 prompt.KeyboardKeyCode = Enum.KeyCode.E
 prompt.HoldDuration = 0.5
 prompt.MaxActivationDistance = 12
 prompt.Parent = bench
 prompt.Triggered:Connect(function(player) remote:FireClient(player,"CraftPrompt") end)

 local positions = {
  {-55,-35,1},{-80,35,1.2},{-45,90,0.9},{35,-75,1.1},{75,-35,1.3},
  {115,20,1},{-130,-65,1.1},{-145,45,1},{45,130,0.9},{150,105,1.1},
  {25,65,1},{-20,-130,1.2},{-105,125,1},{135,-115,1}
 }
 for _,v in ipairs(positions) do makeTree(v[1],v[2],v[3]) end
 for _,v in ipairs({{-30,-80},{55,55},{-95,5},{95,-85},{145,65},{-145,-120},{20,155}}) do
  makeRock(v[1],v[2])
 end

 -- Invisible perimeter walls prevent accidental walks off the playable island.
 local wallColor = Color3.new(1,1,1)
 for _,v in ipairs({
  {Vector3.new(540,120,8),Vector3.new(0,55,-260)},
  {Vector3.new(540,120,8),Vector3.new(0,55,260)},
  {Vector3.new(8,120,540),Vector3.new(-260,55,0)},
  {Vector3.new(8,120,540),Vector3.new(260,55,0)}
 }) do
  local wall=makePart("InvisibleSafetyBoundary",v[1],v[2],wallColor)
  wall.Transparency=1
  wall.CanCollide=true
 end
end

local function fresh()
 return {wood=0,stone=0,shelter=false}
end
local function save(player)
 local d=profiles[player]
 if not d then return end
 local ok,err=pcall(function()
  store:SetAsync("player_"..player.UserId,{wood=d.wood,stone=d.stone,shelter=d.shelter})
 end)
 if not ok then warn("Island save failed for "..player.Name..": "..tostring(err)) end
end
local function placeShelter(player)
 local d=profiles[player]
 if not d or d.shelter then return end
 if d.wood<20 or d.stone<10 then
  remote:FireClient(player,"Notice","Нужно 20 дерева и 10 камня.")
  return
 end
 d.wood-=20; d.stone-=10; d.shelter=true
 player.leaderstats:FindFirstChild("Дерево").Value=d.wood
 player.leaderstats:FindFirstChild("Камень").Value=d.stone
 local model=Instance.new("Model"); model.Name="YourShelter_"..player.UserId; model.Parent=world
 local x,z=34,42
 makePart("ShelterFloor",Vector3.new(18,1,14),Vector3.new(x,1,z),Color3.fromRGB(130,91,55),Enum.Material.Wood,model)
 makePart("ShelterBack",Vector3.new(18,10,1),Vector3.new(x,6,z-7),Color3.fromRGB(150,105,63),Enum.Material.Wood,model)
 makePart("ShelterLeft",Vector3.new(1,10,14),Vector3.new(x-8.5,6,z),Color3.fromRGB(150,105,63),Enum.Material.Wood,model)
 makePart("ShelterRight",Vector3.new(1,10,14),Vector3.new(x+8.5,6,z),Color3.fromRGB(150,105,63),Enum.Material.Wood,model)
 makePart("ShelterRoof",Vector3.new(20,1,16),Vector3.new(x,11,z),Color3.fromRGB(95,65,45),Enum.Material.Wood,model)
 remote:FireClient(player,"Notice","Укрытие построено! Отличная работа.")
 save(player)
end

remote.OnServerEvent:Connect(function(player,action)
 if action=="CraftShelter" then placeShelter(player) end
end)

Players.PlayerAdded:Connect(function(player)
 local d=fresh()
 local ok,saved=pcall(function() return store:GetAsync("player_"..player.UserId) end)
 if ok and type(saved)=="table" then
  if type(saved.wood)=="number" then d.wood=math.max(0,math.floor(saved.wood)) end
  if type(saved.stone)=="number" then d.stone=math.max(0,math.floor(saved.stone)) end
  d.shelter=saved.shelter==true
 elseif not ok then warn("Island load failed for "..player.Name..": "..tostring(saved)) end
 profiles[player]=d
 local stats=Instance.new("Folder"); stats.Name="leaderstats"; stats.Parent=player
 local wood=Instance.new("IntValue"); wood.Name="Дерево"; wood.Value=d.wood; wood.Parent=stats
 local stone=Instance.new("IntValue"); stone.Name="Камень"; stone.Value=d.stone; stone.Parent=stats
 player.CharacterAdded:Connect(function(character)
  local root=character:WaitForChild("HumanoidRootPart",10)
  if root then
   -- Spawn pad is at Y=1.25; this CFrame places the character safely above it.
   task.wait(0.15)
   root.AssemblyLinearVelocity=Vector3.zero
   root.CFrame=CFrame.new(0,6,0)
  end
 end)
 if d.shelter then task.delay(2,function()
  if player.Parent then
   -- Restore shelter through the same construction routine without charging twice.
   -- Reimburse the stored construction cost before calling the normal builder.
   d.wood+=20
   d.stone+=10
   player.leaderstats:FindFirstChild("Дерево").Value=d.wood
   player.leaderstats:FindFirstChild("Камень").Value=d.stone
   d.shelter=false
   placeShelter(player)
  end
 end) end
end)

Players.PlayerRemoving:Connect(function(player)
 save(player)
 profiles[player]=nil
end)
game:BindToClose(function()
 for _,player in ipairs(Players:GetPlayers()) do save(player) end
end)
task.spawn(function()
 while true do task.wait(60); for _,player in ipairs(Players:GetPlayers()) do save(player) end end
end)

buildIsland()
