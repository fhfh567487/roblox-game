local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local remote=ReplicatedStorage:WaitForChild("IslandRemote")
player.CameraMode=Enum.CameraMode.Classic
player.CameraMinZoomDistance=8
player.CameraMaxZoomDistance=22

local gui=Instance.new("ScreenGui")
gui.Name="IslandSurvivalHUD"
gui.ResetOnSpawn=false
gui.Parent=player:WaitForChild("PlayerGui")

local function corner(obj,r)
 local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r); c.Parent=obj
end
local function label(parent,text,size,pos,font,color)
 local l=Instance.new("TextLabel")
 l.BackgroundTransparency=1
 l.Text=text
 l.Size=size
 l.Position=pos
 l.Font=Enum.Font.GothamBold
 l.TextSize=font
 l.TextColor3=color
 l.TextXAlignment=Enum.TextXAlignment.Left
 l.Parent=parent
 return l
end

local panel=Instance.new("Frame")
panel.Size=UDim2.fromOffset(300,116)
panel.Position=UDim2.fromOffset(20,20)
panel.BackgroundColor3=Color3.fromRGB(29,43,58)
panel.Parent=gui
corner(panel,16)
label(panel,"🏝 ОСТРОВ ВЫЖИВАНИЯ",UDim2.new(1,-24,0,30),UDim2.fromOffset(14,8),17,Color3.fromRGB(130,235,170))
local woodLabel=label(panel,"🪵 Дерево: 0",UDim2.new(1,-24,0,25),UDim2.fromOffset(16,45),16,Color3.new(1,1,1))
local stoneLabel=label(panel,"🪨 Камень: 0",UDim2.new(1,-24,0,25),UDim2.fromOffset(16,76),16,Color3.new(1,1,1))

local hint=label(gui,"E — собирать ресурсы и взаимодействовать",UDim2.fromOffset(500,28),UDim2.new(.5,-250,1,-45),15,Color3.new(1,1,1))
hint.TextXAlignment=Enum.TextXAlignment.Center

local notice=Instance.new("TextLabel")
notice.AnchorPoint=Vector2.new(.5,.5)
notice.Position=UDim2.fromScale(.5,.78)
notice.Size=UDim2.fromOffset(420,48)
notice.BackgroundColor3=Color3.fromRGB(29,43,58)
notice.BackgroundTransparency=.08
notice.TextColor3=Color3.new(1,1,1)
notice.Font=Enum.Font.GothamBold
notice.TextSize=17
notice.Visible=false
notice.Parent=gui
corner(notice,12)

local craft=Instance.new("Frame")
craft.AnchorPoint=Vector2.new(.5,.5)
craft.Position=UDim2.fromScale(.5,.5)
craft.Size=UDim2.fromOffset(390,190)
craft.BackgroundColor3=Color3.fromRGB(29,43,58)
craft.Visible=false
craft.Parent=gui
corner(craft,18)
label(craft,"ПОСТРОИТЬ УКРЫТИЕ",UDim2.new(1,-30,0,35),UDim2.fromOffset(18,16),21,Color3.fromRGB(130,235,170))
label(craft,"Стоимость: 20 дерева + 10 камня",UDim2.new(1,-30,0,30),UDim2.fromOffset(18,60),15,Color3.new(1,1,1))
local build=Instance.new("TextButton")
build.Size=UDim2.new(1,-36,0,48)
build.Position=UDim2.fromOffset(18,105)
build.BackgroundColor3=Color3.fromRGB(62,165,112)
build.Text="СТРОИТЬ"
build.TextColor3=Color3.new(1,1,1)
build.Font=Enum.Font.GothamBold
build.TextSize=17
build.Parent=craft
corner(build,11)
local close=Instance.new("TextButton")
close.Size=UDim2.fromOffset(30,30)
close.Position=UDim2.new(1,-40,0,10)
close.BackgroundColor3=Color3.fromRGB(75,88,105)
close.Text="×"
close.TextColor3=Color3.new(1,1,1)
close.Font=Enum.Font.GothamBold
close.TextSize=22
close.Parent=craft
corner(close,9)
build.MouseButton1Click:Connect(function()
 remote:FireServer("CraftShelter")
 craft.Visible=false
end)
close.MouseButton1Click:Connect(function() craft.Visible=false end)

local function bindStats()
 local stats=player:WaitForChild("leaderstats",20)
 if not stats then return end
 local wood=stats:WaitForChild("Дерево")
 local stone=stats:WaitForChild("Камень")
 local function update()
  woodLabel.Text="🪵 Дерево: "..wood.Value
  stoneLabel.Text="🪨 Камень: "..stone.Value
 end
 wood.Changed:Connect(update)
 stone.Changed:Connect(update)
 update()
end
task.spawn(bindStats)

remote.OnClientEvent:Connect(function(kind,message)
 if kind=="Notice" then
  notice.Text=tostring(message)
  notice.Visible=true
  task.delay(2.5,function() notice.Visible=false end)
 elseif kind=="CraftPrompt" then
  craft.Visible=true
 end
end)
