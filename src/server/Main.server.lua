-- Web Developer Simulator: authoritative game server.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local DataStoreService=game:GetService("DataStoreService")
local store=DataStoreService:GetDataStore("WebDevSimulator_v2")
local remote=ReplicatedStorage:FindFirstChild("SimulatorRemote") or Instance.new("RemoteEvent")
remote.Name="SimulatorRemote"; remote.Parent=ReplicatedStorage
local data={}
local busy={}
local orders={
 {name="Landing page",cash=65,xp=25,level=1},{name="Cafe website",cash=90,xp=35,level=1},
 {name="Personal blog",cash=135,xp=50,level=2},{name="Online shop",cash=220,xp=75,level=4},
 {name="Company portal",cash=340,xp=110,level=7},{name="Web platform",cash=550,xp=160,level=10},
}
local function fresh() return {cash=100,xp=0,level=1,pc=1,office=1,employees=0,order=1} end
local function chooseOrder(d)
 local pool={}
 for i,o in ipairs(orders) do if d.level>=o.level then table.insert(pool,i) end end
 d.order=pool[math.random(1,#pool)]
end
local function state(p)
 local d=data[p]; if not d then return nil end
 local o=orders[d.order] or orders[1]
 return {cash=d.cash,xp=d.xp,level=d.level,pc=d.pc,office=d.office,employees=d.employees,
 orderName=o.name,reward=o.cash,orderXp=o.xp,working=busy[p]==true,
 buildTime=math.max(1,10-(d.pc-1)*1.5),pcCost=math.floor(150*1.65^(d.pc-1)),
 officeCost=math.floor(500*1.8^(d.office-1)),employeeCost=math.floor(350*1.7^d.employees)}
end
local function send(p,msg) remote:FireClient(p,"State",state(p),msg) end
local function save(p)
 local d=data[p]; if not d then return end
 local payload=table.clone(d)
 local ok,err=pcall(function() store:SetAsync("u_"..p.UserId,payload) end)
 if not ok then warn("Save failed for "..p.Name..": "..tostring(err)) end
end
local function buildWorld()
 local old=workspace:FindFirstChild("SimulatorWorld"); if old then old:Destroy() end
 local world=Instance.new("Folder"); world.Name="SimulatorWorld"; world.Parent=workspace
 local function part(n,s,pos,c,mat)
  local x=Instance.new("Part"); x.Name=n; x.Size=s; x.Position=pos; x.Anchored=true
  x.Color=c; x.Material=mat or Enum.Material.SmoothPlastic; x.TopSurface=Enum.SurfaceType.Smooth; x.Parent=world; return x
 end
 part("SafetyGround",Vector3.new(500,2,500),Vector3.new(0,-3,0),Color3.fromRGB(90,180,110),Enum.Material.Grass)
 local spawn=Instance.new("SpawnLocation"); spawn.Name="OfficeSpawn"; spawn.Size=Vector3.new(8,1,8); spawn.Position=Vector3.new(0,.5,9); spawn.Anchored=true; spawn.Neutral=true; spawn.Parent=world
 part("OfficeFloor",Vector3.new(44,1,36),Vector3.new(0,-.5,0),Color3.fromRGB(232,220,195),Enum.Material.WoodPlanks)
 part("BackWall",Vector3.new(44,12,1),Vector3.new(0,5.5,-18),Color3.fromRGB(110,185,230))
 part("LeftWall",Vector3.new(1,12,36),Vector3.new(-22,5.5,0),Color3.fromRGB(135,205,238))
 part("RightWall",Vector3.new(1,12,36),Vector3.new(22,5.5,0),Color3.fromRGB(135,205,238))
 part("Ceiling",Vector3.new(44,1,36),Vector3.new(0,12,0),Color3.fromRGB(250,248,238))
 part("Desk",Vector3.new(11,.6,3.5),Vector3.new(0,2.8,-8),Color3.fromRGB(140,90,55),Enum.Material.Wood)
 for _,x in ipairs({-4.8,4.8}) do for _,z in ipairs({-9.2,-6.8}) do part("DeskLeg",Vector3.new(.45,2.8,.45),Vector3.new(x,1.4,z),Color3.fromRGB(85,58,40),Enum.Material.Wood) end end
 part("Monitor",Vector3.new(3.5,2.3,.35),Vector3.new(0,4.2,-9.1),Color3.fromRGB(35,42,55))
 part("Screen",Vector3.new(3.1,1.9,.08),Vector3.new(0,4.2,-8.88),Color3.fromRGB(75,225,180),Enum.Material.Neon)
 part("Keyboard",Vector3.new(3,.18,.8),Vector3.new(0,3.2,-6.7),Color3.fromRGB(45,50,60))
 part("ChairSeat",Vector3.new(2.4,.45,2),Vector3.new(0,1.7,-3.3),Color3.fromRGB(245,140,60))
 part("ChairBack",Vector3.new(2.4,2.3,.4),Vector3.new(0,2.9,-2.4),Color3.fromRGB(245,140,60))
 part("Rug",Vector3.new(14,.08,9),Vector3.new(0,.06,3),Color3.fromRGB(255,190,90),Enum.Material.Fabric)
 part("PlantPot",Vector3.new(1.5,1.2,1.5),Vector3.new(-16,.6,-13),Color3.fromRGB(225,125,85))
 part("Plant",Vector3.new(2.5,3,2.5),Vector3.new(-16,2.5,-13),Color3.fromRGB(70,175,100),Enum.Material.Grass)
 local p=part("ComputerPrompt",Vector3.new(4,3,3),Vector3.new(0,4,-7.2),Color3.new(1,1,1)); p.Transparency=1; p.CanCollide=false
 local prompt=Instance.new("ProximityPrompt"); prompt.ActionText="Open projects"; prompt.ObjectText="Developer computer"; prompt.KeyboardKeyCode=Enum.KeyCode.E; prompt.MaxActivationDistance=10; prompt.Parent=p
 prompt.Triggered:Connect(function(player) remote:FireClient(player,"Open",state(player)) end)
end
local function levelUp(d) while d.xp>=d.level*100 do d.xp-=d.level*100; d.level+=1 end end
local function startWork(p)
 local d=data[p]; if not d or busy[p] then return end
 busy[p]=true; send(p,"Building your website...")
 local duration=math.max(1,10-(d.pc-1)*1.5)
 task.wait(duration)
 if not p.Parent or not data[p] then busy[p]=nil; return end
 local o=orders[d.order] or orders[1]
 d.cash+=o.cash + d.employees*10; d.xp+=o.xp; levelUp(d); chooseOrder(d)
 busy[p]=nil; send(p,"Delivered! +"..o.cash.." coins"); save(p)
end
remote.OnServerEvent:Connect(function(p,action)
 local d=data[p]; if not d or type(action)~="string" then return end
 if action=="Work" then task.spawn(startWork,p); return end
 if busy[p] then return end
 if action=="UpgradePC" then
  local cost=math.floor(150*1.65^(d.pc-1)); if d.cash<cost then send(p,"Not enough coins."); return end
  d.cash-=cost; d.pc+=1; send(p,"PC upgraded!")
 elseif action=="ExpandOffice" then
  local cost=math.floor(500*1.8^(d.office-1)); if d.cash<cost then send(p,"Not enough coins."); return end
  d.cash-=cost; d.office+=1; send(p,"Office expanded! Your next projects earn more.")
 elseif action=="Hire" then
  local cost=math.floor(350*1.7^d.employees); if d.cash<cost then send(p,"Not enough coins."); return end
  d.cash-=cost; d.employees+=1; send(p,"Developer hired! Each delivery earns a bonus.")
 end
 save(p)
end)
Players.PlayerAdded:Connect(function(p)
 local d=fresh()
 local ok,saved=pcall(function() return store:GetAsync("u_"..p.UserId) end)
 if ok and type(saved)=="table" then
  for k,v in pairs(fresh()) do if type(saved[k])==type(v) then d[k]=saved[k] end end
 elseif not ok then warn("Load failed for "..p.Name..": "..tostring(saved)) end
 data[p]=d; if not orders[d.order] or d.level<orders[d.order].level then chooseOrder(d) end
 local stats=Instance.new("Folder"); stats.Name="leaderstats"; stats.Parent=p
 local cash=Instance.new("IntValue"); cash.Name="Cash"; cash.Value=d.cash; cash.Parent=stats
 task.spawn(function() while p.Parent and data[p] do cash.Value=data[p].cash; task.wait(1) end end)
 task.delay(2,function() if p.Parent then remote:FireClient(p,"State",state(p),"Welcome back!") end end)
end)
Players.PlayerRemoving:Connect(function(p) save(p); data[p]=nil; busy[p]=nil end)
game:BindToClose(function() for _,p in ipairs(Players:GetPlayers()) do save(p) end end)
task.spawn(function() while true do task.wait(60); for _,p in ipairs(Players:GetPlayers()) do save(p) end end end)
buildWorld()
