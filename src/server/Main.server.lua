-- ISLAND AFTER THE STORM — complete survival loop.
-- All rewards, crafting, building, combat and saving are server-authoritative.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

Players.CharacterAutoLoads = true
local Store = DataStoreService:GetDataStore("IslandSurvival_v3")
local Remote = ReplicatedStorage:FindFirstChild("IslandRemote") or Instance.new("RemoteEvent")
Remote.Name = "IslandRemote"
Remote.Parent = ReplicatedStorage

local Island = workspace:WaitForChild("IslandEnvironment", 25)
if not Island then
 Island = Instance.new("Folder")
 Island.Name = "IslandEnvironment"
 Island.Parent = workspace
end
local mapWaitStart = os.clock()
while Island:GetAttribute("MapReady") ~= true and os.clock()-mapWaitStart < 25 do task.wait(0.1) end

local Profiles = {}
local LastAction = {}
local NodeBusy = {}
local Monsters = {}
local Clock = 9
local DayNumber = 1
local IsNight = false
local SaveInterval = 60

local Quests = {
 {title="Заготовка древесины", text="Собери 10 дерева", goal=10, key="totalWood"},
 {title="Каменный век", text="Добудь 8 камня", goal=8, key="totalStone"},
 {title="Охотник", text="Создай копьё", goal=1, key="spear"},
 {title="Ночная угроза", text="Победи 3 ночных монстра", goal=3, key="kills"},
 {title="Первый дом", text="Построй своё укрытие", goal=1, key="shelter"},
}

local function makePart(parent, name, size, pos, color, material, shape)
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
 part.Parent = parent
 return part
end

local function freshProfile()
 return {
  wood=0, stone=0, berries=3, fiber=0, cookedFood=0,
  hunger=90, thirst=90, xp=0, level=1, kills=0,
  totalWood=0, totalStone=0, quest=1,
  axe=false, pickaxe=false, spear=false, bandages=0,
  shelter=false, lastRest=0,
 }
end

local function playerHumanoid(player)
 local character = player.Character
 return character and character:FindFirstChildOfClass("Humanoid")
end

local function playerRoot(player)
 local character = player.Character
 return character and character:FindFirstChild("HumanoidRootPart")
end

local function leaderstat(player, name, value)
 local folder = player:FindFirstChild("leaderstats")
 if not folder then
  folder = Instance.new("Folder")
  folder.Name = "leaderstats"
  folder.Parent = player
 end
 local item = folder:FindFirstChild(name)
 if not item then
  item = Instance.new("IntValue")
  item.Name = name
  item.Parent = folder
 end
 item.Value = math.floor(value or 0)
end

local function syncLeaderstats(player)
 local d = Profiles[player]
 if not d then return end
 leaderstat(player,"Wood",d.wood)
 leaderstat(player,"Stone",d.stone)
 leaderstat(player,"Level",d.level)
 leaderstat(player,"Kills",d.kills)
end

local function questProgress(d, quest)
 if not quest then return 0 end
 if quest.key == "spear" then return d.spear and 1 or 0 end
 if quest.key == "shelter" then return d.shelter and 1 or 0 end
 return d[quest.key] or 0
end

local function stateFor(player)
 local d = Profiles[player]
 if not d then return nil end
 local humanoid = playerHumanoid(player)
 local quest = Quests[d.quest]
 local progress = questProgress(d,quest)
 local enemyCount = 0
 for monster in pairs(Monsters) do
  if monster.Parent then enemyCount += 1 end
 end
 return {
  wood=d.wood, stone=d.stone, berries=d.berries, fiber=d.fiber, cookedFood=d.cookedFood,
  hunger=math.floor(d.hunger), thirst=math.floor(d.thirst),
  health=humanoid and math.floor(humanoid.Health) or 100,
  maxHealth=humanoid and math.floor(humanoid.MaxHealth) or 100,
  xp=d.xp, level=d.level, kills=d.kills,
  axe=d.axe, pickaxe=d.pickaxe, spear=d.spear, bandages=d.bandages,
  shelter=d.shelter, day=DayNumber, time=string.format("%02d:%02d",math.floor(Clock),math.floor((Clock%1)*60)),
  night=IsNight, enemies=enemyCount,
  quest=quest and quest.title or "Остров освоен",
  questText=quest and quest.text or "Ты выполнил все основные задания!",
  questProgress=progress, questGoal=quest and quest.goal or 0,
 }
end

local function sendState(player, message)
 local s = stateFor(player)
 if s then Remote:FireClient(player,"Update",s,message) end
end

local function notify(player, message)
 Remote:FireClient(player,"Notice",tostring(message),stateFor(player))
end

local function savePlayer(player)
 local d = Profiles[player]
 if not d then return end
 local payload = {
  wood=d.wood, stone=d.stone, berries=d.berries, fiber=d.fiber, cookedFood=d.cookedFood,
  hunger=d.hunger, thirst=d.thirst, xp=d.xp, level=d.level, kills=d.kills,
  totalWood=d.totalWood, totalStone=d.totalStone, quest=d.quest,
  axe=d.axe, pickaxe=d.pickaxe, spear=d.spear, bandages=d.bandages, shelter=d.shelter,
 }
 local ok, err = pcall(function()
  Store:SetAsync("player_"..player.UserId,payload)
 end)
 if not ok then warn("[IslandSurvival] Save failed for "..player.Name..": "..tostring(err)) end
end

local function awardXP(player, amount)
 local d = Profiles[player]
 if not d then return end
 d.xp += amount
 while d.xp >= d.level * 100 do
  d.xp -= d.level * 100
  d.level += 1
  local h = playerHumanoid(player)
  if h then h.Health = math.min(h.MaxHealth,h.Health+20) end
  notify(player,"Новый уровень: "..d.level.."! Здоровье восстановлено.")
 end
 syncLeaderstats(player)
end

local function checkQuest(player)
 local d = Profiles[player]
 if not d then return end
 local q = Quests[d.quest]
 if not q or questProgress(d,q) < q.goal then return end
 d.quest += 1
 d.berries += 2
 d.xp += 35
 awardXP(player,0)
 notify(player,"Задание выполнено! +2 ягоды и 35 XP.")
end

local function closePrompt(parent, name)
 local prompt = parent:FindFirstChild(name)
 if prompt and prompt:IsA("ProximityPrompt") then prompt:Destroy() end
end

local function addPrompt(part, actionText, objectText, hold, callback)
 closePrompt(part,"IslandActionPrompt")
 local prompt = Instance.new("ProximityPrompt")
 prompt.Name = "IslandActionPrompt"
 prompt.ActionText = actionText
 prompt.ObjectText = objectText
 prompt.KeyboardKeyCode = Enum.KeyCode.E
 prompt.HoldDuration = hold or 0.4
 prompt.MaxActivationDistance = 12
 prompt.RequiresLineOfSight = false
 prompt.Parent = part
 prompt.Triggered:Connect(callback)
 return prompt
end

local function cooldownNode(part, prompt, seconds)
 prompt.Enabled = false
 task.delay(seconds,function()
  if part.Parent and prompt.Parent then
   prompt.Enabled = true
  end
  NodeBusy[part] = nil
 end)
end

local function gather(player, part, kind, prompt)
 local d = Profiles[player]
 if not d or NodeBusy[part] then return end
 NodeBusy[part] = true
 if kind == "wood" then
  local amount = math.random(3,5) + (d.axe and math.random(2,4) or 0)
  d.wood += amount
  d.totalWood += amount
  notify(player,"+"..amount.." дерева")
  awardXP(player,4)
  checkQuest(player)
  syncLeaderstats(player)
  cooldownNode(part,prompt,15)
 elseif kind == "stone" then
  local amount = math.random(2,4) + (d.pickaxe and math.random(2,3) or 0)
  d.stone += amount
  d.totalStone += amount
  notify(player,"+"..amount.." камня")
  awardXP(player,4)
  checkQuest(player)
  syncLeaderstats(player)
  cooldownNode(part,prompt,18)
 elseif kind == "berries" then
  local amount = math.random(2,4)
  d.berries += amount
  notify(player,"+"..amount.." ягод")
  awardXP(player,2)
  cooldownNode(part,prompt,12)
 elseif kind == "fiber" then
  local amount = math.random(2,4)
  d.fiber += amount
  notify(player,"+"..amount.." волокна")
  awardXP(player,2)
  cooldownNode(part,prompt,12)
 end
 sendState(player)
end

local function ensureNode(name, pos, color, material, shape, size)
 local existing = Island:FindFirstChild(name)
 if existing then return existing end
 return makePart(Island,name,size or Vector3.new(4,3,4),pos,color,material,shape)
end

local function buildExtraGatherables()
 local berryPositions = {{-25, -5},{40, -48},{-95, 55},{100, 90},{-150, -10},{130, -120}}
 for i,pos in ipairs(berryPositions) do
  local bush = ensureNode("BerryBush_"..i,Vector3.new(pos[1],2.2,pos[2]),
   Color3.fromRGB(55,145,66),Enum.Material.Grass,Enum.PartType.Ball,Vector3.new(5,3.8,5))
  for j=1,3 do
   local berry = bush:FindFirstChild("Berry"..j)
   if not berry then
    berry = makePart(bush,"Berry"..j,Vector3.new(.65,.65,.65),
     bush.Position+Vector3.new((j-2)*1.1,1.3,-1.7),Color3.fromRGB(215,60,75),Enum.Material.Neon,Enum.PartType.Ball)
    berry.CanCollide = false
   end
  end
 end
 local fiberPositions = {{-65,25},{65,40},{-120,-100},{115,-40},{15,115},{-15,-165}}
 for i,pos in ipairs(fiberPositions) do
  local plant = ensureNode("FiberPlant_"..i,Vector3.new(pos[1],2.1,pos[2]),
   Color3.fromRGB(100,185,85),Enum.Material.Grass,Enum.PartType.Ball,Vector3.new(2.5,4,2.5))
 end
 local pond = ensureNode("FreshwaterPond",Vector3.new(-24,1.2,24),
  Color3.fromRGB(60,175,210),Enum.Material.Glass,nil,Vector3.new(24,.5,16))
 pond.Transparency = .18
 pond.CanCollide = false
end

local function attachWorldInteractions()
 for _,obj in ipairs(Island:GetDescendants()) do
  if obj:IsA("BasePart") then
   if obj.Name == "PalmTrunk" or obj.Name == "Trunk" then
    local prompt
    prompt = addPrompt(obj,"Срубить дерево","Пальма",0.7,function(player)
     gather(player,obj,"wood",prompt)
    end)
   elseif obj.Name == "StoneBoulder" or obj.Name == "StoneDeposit" then
    local prompt
    prompt = addPrompt(obj,"Добыть камень","Каменная жила",0.7,function(player)
     gather(player,obj,"stone",prompt)
    end)
   elseif obj.Name:match("^BerryBush_") then
    local prompt
    prompt = addPrompt(obj,"Собрать ягоды","Ягодный куст",0.35,function(player)
     gather(player,obj,"berries",prompt)
    end)
   elseif obj.Name:match("^FiberPlant_") then
    local prompt
    prompt = addPrompt(obj,"Собрать волокно","Растение",0.35,function(player)
     gather(player,obj,"fiber",prompt)
    end)
   elseif obj.Name == "Workbench" then
    addPrompt(obj,"Открыть мастерскую","Верстак",0.3,function(player)
     Remote:FireClient(player,"OpenCraft",stateFor(player))
    end)
   elseif obj.Name == "CampfireGlow" then
    addPrompt(obj,"Открыть костёр","Приготовить еду и отдохнуть",0.4,function(player)
     Remote:FireClient(player,"OpenCampfire",stateFor(player))
    end)
   end
  end
 end
 local pond = Island:FindFirstChild("FreshwaterPond")
 if pond then
  addPrompt(pond,"Напиться","Пресная вода",0.35,function(player)
   local d=Profiles[player]
   if not d then return end
   d.thirst=100
   notify(player,"Жажда утолена.")
   sendState(player)
  end)
 end
end

local function buildShelter(player, restoring)
 local d=Profiles[player]
 if not d then return end
 if not restoring and d.shelter then notify(player,"У тебя уже есть укрытие.") return end
 if not restoring and (d.wood<30 or d.stone<15) then
  notify(player,"Для укрытия нужно 30 дерева и 15 камня.")
  return
 end
 if not restoring then
  d.wood-=30
  d.stone-=15
  d.shelter=true
 end
 local old=Island:FindFirstChild("Shelter_"..player.UserId)
 if old then old:Destroy() end
 local angle=(player.UserId%8)*math.pi/4
 local x,z=math.floor(math.cos(angle)*92),math.floor(math.sin(angle)*92)
 local model=Instance.new("Model")
 model.Name="Shelter_"..player.UserId
 model.Parent=Island
 local woodColor=Color3.fromRGB(139,96,59)
 makePart(model,"Floor",Vector3.new(18,1,16),Vector3.new(x,1.6,z),woodColor,Enum.Material.WoodPlanks)
 makePart(model,"BackWall",Vector3.new(18,9,1),Vector3.new(x,6,z-7.5),woodColor,Enum.Material.Wood)
 makePart(model,"LeftWall",Vector3.new(1,9,16),Vector3.new(x-8.5,6,z),woodColor,Enum.Material.Wood)
 makePart(model,"RightWall",Vector3.new(1,9,16),Vector3.new(x+8.5,6,z),woodColor,Enum.Material.Wood)
 makePart(model,"Roof",Vector3.new(20,1,18),Vector3.new(x,10.8,z),Color3.fromRGB(93,64,43),Enum.Material.WoodPlanks)
 makePart(model,"DoorStep",Vector3.new(5,1,2),Vector3.new(x,1.6,z+9),Color3.fromRGB(173,125,78),Enum.Material.Wood)
 if not restoring then
  awardXP(player,35)
  checkQuest(player)
  notify(player,"Укрытие построено! Теперь у тебя есть безопасная база.")
  savePlayer(player)
 end
 syncLeaderstats(player)
 sendState(player)
end

local function nearNamedPart(player, name, radius)
 local root=playerRoot(player)
 local part=Island:FindFirstChild(name,true)
 return root and part and (root.Position-part.Position).Magnitude<=radius
end

local CraftRecipes = {
 CraftAxe={cost={wood=8,stone=3,fiber=2},field="axe",label="Каменный топор"},
 CraftPickaxe={cost={wood=6,stone=8,fiber=2},field="pickaxe",label="Каменная кирка"},
 CraftSpear={cost={wood=10,stone=5,fiber=4},field="spear",label="Копьё"},
 CraftBandage={cost={fiber=3,berries=2},field=nil,label="Бинт"},
}

local function craftItem(player, action)
 local d=Profiles[player]
 local recipe=CraftRecipes[action]
 if not d or not recipe then return end
 if not nearNamedPart(player,"Workbench",35) then notify(player,"Крафтить инструменты можно у верстака.") return end
 if recipe.field and d[recipe.field] then notify(player,"Этот предмет уже создан.") return end
 for resource,amount in pairs(recipe.cost) do
  if d[resource]<amount then notify(player,"Не хватает ресурсов для: "..recipe.label) return end
 end
 for resource,amount in pairs(recipe.cost) do d[resource]-=amount end
 if recipe.field then
  d[recipe.field]=true
 else
  d.bandages+=1
 end
 awardXP(player,12)
 syncLeaderstats(player)
 notify(player,"Создано: "..recipe.label.."!")
 checkQuest(player)
 savePlayer(player)
 sendState(player)
end

local function useFood(player)
 local d=Profiles[player]
 if not d then return end
 if d.cookedFood>0 then
  d.cookedFood-=1
  d.hunger=math.min(100,d.hunger+40)
 elseif d.berries>0 then
  d.berries-=1
  d.hunger=math.min(100,d.hunger+22)
 else
  notify(player,"У тебя нет еды. Найди ягодный куст.")
  return
 end
 notify(player,"Ты поел. Голод уменьшился.")
 sendState(player)
end

local function cookFood(player)
 local d=Profiles[player]
 if not d then return end
 if not nearNamedPart(player,"CampfireGlow",22) then notify(player,"Готовить еду можно только у костра.") return end
 if d.berries<2 or d.fiber<1 then notify(player,"Нужно 2 ягоды и 1 волокно.") return end
 d.berries-=2; d.fiber-=1; d.cookedFood+=1
 awardXP(player,5)
 notify(player,"Готовая еда приготовлена. Она утоляет голод сильнее ягод.")
 sendState(player)
end

local function restAtCampfire(player)
 local d=Profiles[player]
 local h=playerHumanoid(player)
 if not d or not h then return end
 if not nearNamedPart(player,"CampfireGlow",22) then notify(player,"Отдохнуть можно только у костра.") return end
 if os.clock()-d.lastRest<20 then notify(player,"Костёр ещё не успел прогреться.") return end
 d.lastRest=os.clock()
 h.Health=math.min(h.MaxHealth,h.Health+18)
 d.hunger=math.min(100,d.hunger+5)
 notify(player,"Ты отдохнул у костра. +18 здоровья.")
 sendState(player)
end

local function useBandage(player)
 local d=Profiles[player]
 local h=playerHumanoid(player)
 if not d or not h then return end
 if d.bandages<1 then notify(player,"Сначала сделай бинт у верстака.") return end
 if h.Health>=h.MaxHealth then notify(player,"Здоровье уже полное.") return end
 d.bandages-=1
 h.Health=math.min(h.MaxHealth,h.Health+40)
 notify(player,"Бинт использован. +40 здоровья.")
 sendState(player)
end

local function attackMonster(player)
 local d=Profiles[player]
 local root=playerRoot(player)
 if not d or not root then return end
 if not d.spear then notify(player,"Сначала создай копьё у верстака.") return end
 local target,dist
 for monster in pairs(Monsters) do
  if monster.Parent then
   local distance=(monster.Position-root.Position).Magnitude
   if distance<=16 and (not dist or distance<dist) then target,dist=monster,distance end
  end
 end
 if not target then notify(player,"Рядом нет монстров.") return end
 local hp=(target:GetAttribute("Health") or 60)-35
 target:SetAttribute("Health",hp)
 target.Color=Color3.fromRGB(255,120,120)
 task.delay(.15,function() if target.Parent then target.Color=Color3.fromRGB(135,70,190) end end)
 if hp<=0 then
  Monsters[target]=nil
  target:Destroy()
  d.kills+=1
  d.stone+=2
  awardXP(player,25)
  syncLeaderstats(player)
  notify(player,"Монстр повержен! +2 камня.")
  checkQuest(player)
  savePlayer(player)
 else
  notify(player,"Попадание! У монстра осталось "..hp.." HP.")
 end
 sendState(player)
end

Remote.OnServerEvent:Connect(function(player, action)
 if type(action)~="string" then return end
 local now=os.clock()
 local minimum=(action=="Attack") and .55 or .2
 if LastAction[player] and now-LastAction[player]<minimum then return end
 LastAction[player]=now
 if action=="RequestState" then
  sendState(player)
 elseif action=="CraftAxe" or action=="CraftPickaxe" or action=="CraftSpear" or action=="CraftBandage" then
  craftItem(player,action)
 elseif action=="BuildShelter" then
  if not nearNamedPart(player,"Workbench",35) then notify(player,"Подойди к верстаку, чтобы построить укрытие.") return end
  buildShelter(player,false)
 elseif action=="Eat" then
  useFood(player)
 elseif action=="CookFood" then
  cookFood(player)
 elseif action=="Rest" then
  restAtCampfire(player)
 elseif action=="Bandage" then
  useBandage(player)
 elseif action=="Attack" then
  attackMonster(player)
 end
end)

local function bindCharacter(player, character)
 local root=character:WaitForChild("HumanoidRootPart",15)
 if root then
  task.wait(.15)
  root.AssemblyLinearVelocity=Vector3.zero
  root.AssemblyAngularVelocity=Vector3.zero
  root.CFrame=CFrame.new(0,7,0)
 end
 local humanoid=character:FindFirstChildOfClass("Humanoid")
 if humanoid then
  humanoid.MaxHealth=100
  humanoid.Health=math.min(humanoid.Health,100)
 end
 task.delay(1,function() sendState(player) end)
end

local function onPlayerAdded(player)
 local d=freshProfile()
 local ok,saved=pcall(function() return Store:GetAsync("player_"..player.UserId) end)
 if ok and type(saved)=="table" then
  for key,value in pairs(d) do
   if saved[key]~=nil and type(saved[key])==type(value) then d[key]=saved[key] end
  end
  d.wood=math.max(0,math.floor(d.wood))
  d.stone=math.max(0,math.floor(d.stone))
  d.berries=math.max(0,math.floor(d.berries))
  d.fiber=math.max(0,math.floor(d.fiber))
  d.cookedFood=math.max(0,math.floor(d.cookedFood))
  d.level=math.max(1,math.floor(d.level))
  d.quest=math.clamp(math.floor(d.quest),1,#Quests+1)
 elseif not ok then
  warn("[IslandSurvival] Load failed for "..player.Name..": "..tostring(saved))
 end
 Profiles[player]=d
 syncLeaderstats(player)
 player.CharacterAdded:Connect(function(character) bindCharacter(player,character) end)
 if player.Character then task.spawn(bindCharacter,player,player.Character) end
 if d.shelter then task.delay(2,function() if player.Parent then buildShelter(player,true) end end) end
 task.delay(2,function()
  if player.Parent then
   sendState(player,"Добро пожаловать на остров! Собирай ресурсы и выживи.")
   if not ok then notify(player,"Сохранения недоступны: проверь API Services в настройках игры.") end
  end
 end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _,player in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded,player) end
Players.PlayerRemoving:Connect(function(player)
 savePlayer(player)
 Profiles[player]=nil
 LastAction[player]=nil
end)
game:BindToClose(function()
 for _,player in ipairs(Players:GetPlayers()) do savePlayer(player) end
end)

-- Ensure the safety script has created the environment before we bind gameplay.
buildExtraGatherables()
Island:WaitForChild("IslandGrass",10)
Island:WaitForChild("CampfireGlow",10)
Island:WaitForChild("Workbench",10)
task.wait(0.5)
attachWorldInteractions()

-- Day/night cycle: one full Roblox day lasts ten real minutes.
Lighting.ClockTime=Clock
Lighting.Brightness=2
Lighting.FogEnd=1200
task.spawn(function()
 local hungerClock=0
 local syncClock=0
 local spawnClock=0
 while true do
  task.wait(1)
  Clock += .04
  if Clock>=24 then Clock-=24; DayNumber+=1 end
  IsNight=(Clock>=19 or Clock<6)
  Lighting.ClockTime=Clock
  if IsNight then
   Lighting.Brightness=.8
   Lighting.OutdoorAmbient=Color3.fromRGB(55,65,95)
   Lighting.FogEnd=550
  else
   Lighting.Brightness=2
   Lighting.OutdoorAmbient=Color3.fromRGB(145,155,165)
   Lighting.FogEnd=1200
  end
  hungerClock+=1
  syncClock+=1
  spawnClock+=1
  if hungerClock>=12 then
   hungerClock=0
   for player,d in pairs(Profiles) do
    d.hunger=math.max(0,d.hunger-1)
    d.thirst=math.max(0,d.thirst-1.6)
    local h=playerHumanoid(player)
    if h and (d.hunger<=0 or d.thirst<=0) then h:TakeDamage(3) end
   end
  end
  if syncClock>=5 then
   syncClock=0
   for player in pairs(Profiles) do sendState(player) end
  end
  if IsNight and spawnClock>=12 then
   spawnClock=0
   local count=0
   for monster in pairs(Monsters) do if monster.Parent then count+=1 else Monsters[monster]=nil end end
   if count<4 then
    local alive={}
    for player in pairs(Profiles) do
     local root=playerRoot(player)
     local h=playerHumanoid(player)
     if root and h and h.Health>0 then table.insert(alive,root.Position) end
    end
    if #alive>0 then
     local center=alive[math.random(1,#alive)]
     local angle=math.random()*math.pi*2
     local radius=math.random(65,90)
     local pos=Vector3.new(math.clamp(center.X+math.cos(angle)*radius,-210,210),4,math.clamp(center.Z+math.sin(angle)*radius,-210,210))
     local monster=makePart(Island,"NightStalker",Vector3.new(3,4,3),pos,Color3.fromRGB(135,70,190),Enum.Material.Neon,Enum.PartType.Ball)
     monster.Anchored=true
     monster.CanCollide=false
     monster:SetAttribute("Health",70)
     local billboard=Instance.new("BillboardGui")
     billboard.Size=UDim2.fromOffset(120,32)
     billboard.StudsOffset=Vector3.new(0,3,0)
     billboard.AlwaysOnTop=true
     billboard.Parent=monster
     local text=Instance.new("TextLabel")
     text.Size=UDim2.fromScale(1,1)
     text.BackgroundTransparency=1
     text.Text="НОЧНОЙ МОНСТР"
     text.TextColor3=Color3.fromRGB(255,180,210)
     text.TextStrokeTransparency=.3
     text.Font=Enum.Font.GothamBold
     text.TextScaled=true
     text.Parent=billboard
     Monsters[monster]=os.clock()
    end
   end
  elseif not IsNight then
   for monster in pairs(Monsters) do
    if monster.Parent then monster:Destroy() end
    Monsters[monster]=nil
   end
  end
 end
end)

-- Simple server-side monster pursuit and damage. Monsters cannot push players off the island.
task.spawn(function()
 while true do
  task.wait(.18)
  if IsNight then
   for monster in pairs(Monsters) do
    if not monster.Parent then
     Monsters[monster]=nil
    else
     local nearestPlayer,nearestRoot,nearestHumanoid,nearestDistance
     for player in pairs(Profiles) do
      local root=playerRoot(player)
      local humanoid=playerHumanoid(player)
      if root and humanoid and humanoid.Health>0 then
       local distance=(root.Position-monster.Position).Magnitude
       if not nearestDistance or distance<nearestDistance then
        nearestPlayer,nearestRoot,nearestHumanoid,nearestDistance=player,root,humanoid,distance
       end
      end
     end
     if nearestRoot and nearestDistance then
      if nearestDistance>4 then
       local target=Vector3.new(nearestRoot.Position.X,monster.Position.Y,nearestRoot.Position.Z)
       local direction=target-monster.Position
       if direction.Magnitude>0 then
        local step=math.min(1.35,direction.Magnitude)
        monster.CFrame=CFrame.lookAt(monster.Position+direction.Unit*step,target)
       end
      elseif os.clock()-Monsters[monster]>1.4 then
       Monsters[monster]=os.clock()
       nearestHumanoid:TakeDamage(9)
       Remote:FireClient(nearestPlayer,"Notice","Ночной монстр атакует! Защищайся копьём.")
      end
     end
    end
   end
  end
 end
end)

task.spawn(function()
 while true do
  task.wait(SaveInterval)
  for player in pairs(Profiles) do savePlayer(player) end
 end
end)

