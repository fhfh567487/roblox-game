-- Island After The Storm — full survival HUD, crafting and quick actions.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local player=Players.LocalPlayer
local remote=ReplicatedStorage:WaitForChild("IslandRemote")
player.CameraMode=Enum.CameraMode.Classic
player.CameraMinZoomDistance=8
player.CameraMaxZoomDistance=22

local gui=Instance.new("ScreenGui")
gui.Name="IslandSurvivalHUD"
gui.ResetOnSpawn=false
gui.IgnoreGuiInset=false
gui.Parent=player:WaitForChild("PlayerGui")

local function corner(obj,r)
 local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r); c.Parent=obj
end
local function stroke(obj,color,thickness)
 local s=Instance.new("UIStroke"); s.Color=color; s.Thickness=thickness or 1.5; s.Parent=obj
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
 l.TextWrapped=true
 l.Parent=parent
 return l
end
local function button(parent,text,size,pos,color)
 local b=Instance.new("TextButton")
 b.Size=size
 b.Position=pos
 b.BackgroundColor3=color
 b.Text=text
 b.TextColor3=Color3.new(1,1,1)
 b.Font=Enum.Font.GothamBold
 b.TextSize=14
 b.TextWrapped=true
 b.AutoButtonColor=true
 b.Parent=parent
 corner(b,10)
 return b
end
local dark=Color3.fromRGB(25,36,49)
local white=Color3.fromRGB(245,248,250)
local mint=Color3.fromRGB(120,235,174)
local blue=Color3.fromRGB(65,135,190)
local green=Color3.fromRGB(54,155,108)
local orange=Color3.fromRGB(194,124,57)

-- Main resource/status card.
local hud=Instance.new("Frame")
hud.Size=UDim2.fromOffset(330,214)
hud.Position=UDim2.fromOffset(18,18)
hud.BackgroundColor3=dark
hud.BackgroundTransparency=.05
hud.Parent=gui
corner(hud,16); stroke(hud,Color3.fromRGB(75,105,126))
label(hud,"🏝  ISLAND SURVIVAL",UDim2.new(1,-26,0,28),UDim2.fromOffset(14,9),18,mint)
local dayLabel=label(hud,"ДЕНЬ 1  •  09:00",UDim2.new(1,-26,0,22),UDim2.fromOffset(14,39),13,Color3.fromRGB(255,220,150))
local resourceLabel=label(hud,"🪵 0   🪨 0   🍓 3   🌿 0",UDim2.new(1,-26,0,28),UDim2.fromOffset(14,66),15,white)
local foodLabel=label(hud,"Голод 90%     Жажда 90%",UDim2.new(1,-26,0,23),UDim2.fromOffset(14,99),13,white)
local healthBack=Instance.new("Frame")
healthBack.Size=UDim2.new(1,-28,0,13)
healthBack.Position=UDim2.fromOffset(14,128)
healthBack.BackgroundColor3=Color3.fromRGB(75,55,60)
healthBack.Parent=hud
corner(healthBack,7)
local healthFill=Instance.new("Frame")
healthFill.Size=UDim2.fromScale(1,1)
healthFill.BackgroundColor3=Color3.fromRGB(90,205,120)
healthFill.Parent=healthBack
corner(healthFill,7)
local healthText=label(hud,"Здоровье 100 / 100",UDim2.new(1,-28,0,20),UDim2.fromOffset(14,145),12,white)
local gearLabel=label(hud,"Уровень 1  •  Убийства 0  •  Бинты 0",UDim2.new(1,-28,0,23),UDim2.fromOffset(14,174),11,Color3.fromRGB(195,210,220))

-- Current quest tracker.
local questPanel=Instance.new("Frame")
questPanel.Size=UDim2.fromOffset(300,94)
questPanel.Position=UDim2.new(1,-318,0,18)
questPanel.BackgroundColor3=dark
questPanel.BackgroundTransparency=.05
questPanel.Parent=gui
corner(questPanel,15); stroke(questPanel,Color3.fromRGB(75,105,126))
label(questPanel,"ТВОЯ ЦЕЛЬ",UDim2.new(1,-24,0,22),UDim2.fromOffset(13,8),12,mint)
local questTitle=label(questPanel,"Загружаем задание...",UDim2.new(1,-24,0,25),UDim2.fromOffset(13,31),15,white)
local questProgress=label(questPanel,"0 / 10",UDim2.new(1,-24,0,20),UDim2.fromOffset(13,62),12,Color3.fromRGB(210,220,230))

-- Bottom shortcut buttons.
local shortcuts=Instance.new("Frame")
shortcuts.AnchorPoint=Vector2.new(.5,1)
shortcuts.Position=UDim2.new(.5,0,1,-18)
shortcuts.Size=UDim2.fromOffset(550,54)
shortcuts.BackgroundTransparency=1
shortcuts.Parent=gui
local craftShortcut=button(shortcuts,"КРАФТ [C]",UDim2.fromOffset(125,48),UDim2.fromOffset(0,0),blue)
local eatShortcut=button(shortcuts,"ПОЕСТЬ [F]",UDim2.fromOffset(125,48),UDim2.fromOffset(137,0),green)
local healShortcut=button(shortcuts,"БИНТ [H]",UDim2.fromOffset(125,48),UDim2.fromOffset(274,0),orange)
local attackShortcut=button(shortcuts,"АТАКА [Q]",UDim2.fromOffset(125,48),UDim2.fromOffset(411,0),Color3.fromRGB(155,70,85))

-- Crafting window.
local craft=Instance.new("Frame")
craft.AnchorPoint=Vector2.new(.5,.5)
craft.Position=UDim2.fromScale(.5,.5)
craft.Size=UDim2.fromOffset(520,520)
craft.BackgroundColor3=dark
craft.Visible=false
craft.Parent=gui
corner(craft,18); stroke(craft,Color3.fromRGB(105,145,155),2)
label(craft,"МАСТЕРСКАЯ ВЫЖИВШЕГО",UDim2.new(1,-70,0,34),UDim2.fromOffset(20,14),21,mint)
label(craft,"Инструменты и укрытие — у верстака. Готовка и отдых — рядом с костром.",UDim2.new(1,-40,0,38),UDim2.fromOffset(20,50),12,white)
local close=button(craft,"×",UDim2.fromOffset(34,34),UDim2.new(1,-48,0,12),Color3.fromRGB(75,88,105))
local recipeButtons={}
local recipes={
 {id="CraftAxe",title="КАМЕННЫЙ ТОПОР",desc="8 дерева • 3 камня • 2 волокна",color=green},
 {id="CraftPickaxe",title="КАМЕННАЯ КИРКА",desc="6 дерева • 8 камня • 2 волокна",color=blue},
 {id="CraftSpear",title="КОПЬЁ",desc="10 дерева • 5 камня • 4 волокна",color=Color3.fromRGB(155,105,185)},
 {id="CraftBandage",title="БИНТ",desc="3 волокна • 2 ягоды",color=orange},
 {id="BuildShelter",title="ПОСТРОИТЬ УКРЫТИЕ",desc="30 дерева • 15 камня",color=Color3.fromRGB(145,100,65)},
 {id="CookFood",title="ПРИГОТОВИТЬ ЕДУ",desc="2 ягоды • 1 волокно • у костра",color=Color3.fromRGB(185,105,55)},
 {id="Rest",title="ОТДОХНУТЬ У КОСТРА",desc="Восстановить здоровье • у костра",color=Color3.fromRGB(85,145,145)},
}
for i,recipe in ipairs(recipes) do
 local row=(i-1)%4
 local col=math.floor((i-1)/4)
 local x=20+col*250
 local y=98+row*94
 local b=button(craft,recipe.title.."\n"..recipe.desc,UDim2.fromOffset(230,82),UDim2.fromOffset(x,y),recipe.color)
 b.TextSize=13
 b.MouseButton1Click:Connect(function() remote:FireServer(recipe.id) end)
 table.insert(recipeButtons,b)
end
local inventory=label(craft,"Инструменты: пока ничего нет",UDim2.new(1,-40,0,36),UDim2.fromOffset(20,392),12,white)
close.MouseButton1Click:Connect(function() craft.Visible=false end)
craftShortcut.MouseButton1Click:Connect(function() craft.Visible=not craft.Visible end)

-- Temporary message toast.
local toast=Instance.new("TextLabel")
toast.AnchorPoint=Vector2.new(.5,.5)
toast.Position=UDim2.fromScale(.5,.78)
toast.Size=UDim2.fromOffset(450,48)
toast.BackgroundColor3=dark
toast.BackgroundTransparency=.05
toast.TextColor3=white
toast.Font=Enum.Font.GothamBold
toast.TextSize=17
toast.TextWrapped=true
toast.Visible=false
toast.Parent=gui
corner(toast,12); stroke(toast,Color3.fromRGB(100,140,155))

local function showToast(message)
 toast.Text=tostring(message)
 toast.Visible=true
 local current=message
 task.delay(3,function()
  if toast.Text==current then toast.Visible=false end
 end)
end

local latest=nil
local function render(s)
 if not s then return end
 latest=s
 dayLabel.Text=(s.night and "🌙 НОЧЬ" or "☀ ДЕНЬ").." "..s.day.."  •  "..s.time.."  •  Монстры: "..s.enemies
 resourceLabel.Text="🪵 "..s.wood.."   🪨 "..s.stone.."   🍓 "..s.berries.."   🌿 "..s.fiber
 foodLabel.Text="Голод "..s.hunger.."%     Жажда "..s.thirst.."%"
 local ratio=math.clamp((s.health or 100)/math.max(1,s.maxHealth or 100),0,1)
 healthFill.Size=UDim2.new(ratio,0,1,0)
 healthText.Text="Здоровье "..s.health.." / "..s.maxHealth
 gearLabel.Text="Уровень "..s.level.."  •  Убийства "..s.kills.."  •  Бинты "..s.bandages.."  •  Еда "..(s.cookedFood+s.berries)
 questTitle.Text=s.quest
 questProgress.Text=s.questText.."  ("..s.questProgress.."/"..s.questGoal..")"
 local tools={}
 if s.axe then table.insert(tools,"Топор") end
 if s.pickaxe then table.insert(tools,"Кирка") end
 if s.spear then table.insert(tools,"Копьё") end
 if #tools==0 then table.insert(tools,"инструментов нет") end
 inventory.Text="Инструменты: "..table.concat(tools,", ")
end

eatShortcut.MouseButton1Click:Connect(function() remote:FireServer("Eat") end)
healShortcut.MouseButton1Click:Connect(function() remote:FireServer("Bandage") end)
attackShortcut.MouseButton1Click:Connect(function() remote:FireServer("Attack") end)

UserInputService.InputBegan:Connect(function(input,processed)
 if processed then return end
 if input.KeyCode==Enum.KeyCode.C then craft.Visible=not craft.Visible
 elseif input.KeyCode==Enum.KeyCode.F then remote:FireServer("Eat")
 elseif input.KeyCode==Enum.KeyCode.Q then remote:FireServer("Attack")
 elseif input.KeyCode==Enum.KeyCode.H then remote:FireServer("Bandage")
 elseif input.KeyCode==Enum.KeyCode.Escape then craft.Visible=false end
end)

remote.OnClientEvent:Connect(function(kind,a,b)
 if kind=="Update" then
  render(a)
  if b and b~="" then showToast(b) end
 elseif kind=="OpenCraft" or kind=="OpenCampfire" then
  render(a)
  craft.Visible=true
 elseif kind=="Notice" then
  showToast(a)
  if b then render(b) end
 end
end)

remote:FireServer("RequestState")
