local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local player=Players.LocalPlayer
local remote=ReplicatedStorage:WaitForChild("SimulatorRemote")
local playerModule=require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
local controls=playerModule:GetControls()
player.CameraMode=Enum.CameraMode.LockFirstPerson
local gui=Instance.new("ScreenGui"); gui.Name="WebDevHUD"; gui.ResetOnSpawn=false; gui.Parent=player:WaitForChild("PlayerGui")
local function corner(x,r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r); c.Parent=x end
local function label(parent,text,size,pos,font,color)
 local x=Instance.new("TextLabel"); x.BackgroundTransparency=1; x.Text=text; x.Size=size; x.Position=pos
 x.Font=Enum.Font.GothamBold; x.TextSize=font; x.TextColor3=color; x.TextXAlignment=Enum.TextXAlignment.Left; x.Parent=parent; return x
end
local hud=Instance.new("Frame"); hud.Size=UDim2.fromOffset(300,112); hud.Position=UDim2.fromOffset(20,20); hud.BackgroundColor3=Color3.fromRGB(28,38,56); hud.Parent=gui; corner(hud,15)
label(hud,"WEB DEV STUDIO",UDim2.new(1,-24,0,26),UDim2.fromOffset(14,8),16,Color3.fromRGB(100,235,190))
local stats=label(hud,"$100  •  LEVEL 1",UDim2.new(1,-24,0,26),UDim2.fromOffset(14,39),18,Color3.new(1,1,1))
local details=label(hud,"XP 0  •  PC 1  •  Staff 0",UDim2.new(1,-24,0,22),UDim2.fromOffset(14,72),13,Color3.fromRGB(195,210,225))
local panel=Instance.new("Frame"); panel.AnchorPoint=Vector2.new(.5,.5); panel.Position=UDim2.fromScale(.5,.53); panel.Size=UDim2.fromOffset(460,400); panel.BackgroundColor3=Color3.fromRGB(28,38,56); panel.Visible=false; panel.Parent=gui; corner(panel,20)
local heading=label(panel,"YOUR DEVELOPMENT DESK",UDim2.new(1,-70,0,35),UDim2.fromOffset(22,15),22,Color3.new(1,1,1))
local order=label(panel,"ORDER: Loading...",UDim2.new(1,-40,0,30),UDim2.fromOffset(22,60),17,Color3.fromRGB(100,235,190))
local reward=label(panel,"Reward: --",UDim2.new(1,-40,0,25),UDim2.fromOffset(22,93),14,Color3.fromRGB(210,220,235))
local status=label(panel,"Ready to code.",UDim2.new(1,-40,0,24),UDim2.fromOffset(22,123),13,Color3.fromRGB(255,210,125))
local latest
local function button(txt,y,color,callback)
 local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-44,0,45); b.Position=UDim2.fromOffset(22,y); b.BackgroundColor3=color; b.Text=txt; b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.GothamBold; b.TextSize=15; b.Parent=panel; corner(b,11); b.MouseButton1Click:Connect(callback); return b
end
local work=button("BUILD WEBSITE",165,Color3.fromRGB(45,175,135),function() if latest and not latest.working then remote:FireServer("Work") end end)
local pc=button("UPGRADE PC",220,Color3.fromRGB(80,115,205),function() remote:FireServer("UpgradePC") end)
local office=button("EXPAND OFFICE",275,Color3.fromRGB(155,105,205),function() remote:FireServer("ExpandOffice") end)
local hire=button("HIRE DEVELOPER",330,Color3.fromRGB(205,125,65),function() remote:FireServer("Hire") end)
local close=Instance.new("TextButton"); close.Size=UDim2.fromOffset(34,34); close.Position=UDim2.new(1,-46,0,12); close.Text="X"; close.Font=Enum.Font.GothamBold; close.TextColor3=Color3.new(1,1,1); close.BackgroundColor3=Color3.fromRGB(70,80,100); close.Parent=panel; corner(close,9)
local function setPanel(open)
 panel.Visible=open
 if open then controls:Disable(); workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable; UserInputService.MouseBehavior=Enum.MouseBehavior.Default; UserInputService.MouseIconEnabled=true
 else workspace.CurrentCamera.CameraType=Enum.CameraType.Custom; UserInputService.MouseBehavior=Enum.MouseBehavior.LockCenter; UserInputService.MouseIconEnabled=false; controls:Enable() end
end
close.MouseButton1Click:Connect(function() setPanel(false) end)
UserInputService.InputBegan:Connect(function(input,processed) if not processed and input.KeyCode==Enum.KeyCode.Escape and panel.Visible then setPanel(false) end end)
local function render(s,msg)
 if not s then return end; latest=s
 stats.Text="$"..s.cash.."  •  LEVEL "..s.level
 details.Text="XP "..s.xp.."  •  PC "..s.pc.."  •  Staff "..s.employees.."  •  Office "..s.office
 order.Text="ORDER: "..s.orderName; reward.Text="Reward: $"..s.reward.."  •  "..s.orderXp.." XP"
 status.Text=msg or (s.working and "Building your website..." or "Ready to code.")
 work.Text=s.working and "BUILDING..." or "BUILD WEBSITE"
 pc.Text="UPGRADE PC  •  $"..s.pcCost; office.Text="EXPAND OFFICE  •  $"..s.officeCost; hire.Text="HIRE DEVELOPER  •  $"..s.employeeCost
end
remote.OnClientEvent:Connect(function(kind,s,msg) if kind=="Open" then setPanel(true); render(s,msg) elseif kind=="State" then render(s,msg) end end)
label(gui,"Walk to the computer and press E",UDim2.fromOffset(380,26),UDim2.new(.5,-190,1,-42),14,Color3.new(1,1,1)).TextXAlignment=Enum.TextXAlignment.Center
