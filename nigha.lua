local Players        = game:GetService("Players")
local UIS            = game:GetService("UserInputService")
local TweenService   = game:GetService("TweenService")
local RunService     = game:GetService("RunService")
local Lighting       = game:GetService("Lighting")
local Stats          = game:GetService("Stats")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local BG    = Color3.fromRGB(12, 16, 26)
local CARD  = Color3.fromRGB(17, 22, 35)
local FIELD = Color3.fromRGB(24, 30, 46)
local ACCENT= Color3.fromRGB(66, 72, 232)
local TEXT  = Color3.fromRGB(232, 236, 248)
local SUB   = Color3.fromRGB(150, 160, 188)
local OFF   = Color3.fromRGB(34, 40, 56)
local KNOB  = Color3.fromRGB(160, 170, 255)
local RED   = Color3.fromRGB(240, 70, 80)

local THEME_NAMES = {"Dark","Void","Midnight","Ocean","Crimson","Emerald","Sunset","Sakura","Gold","Cyber","Light"}
local SKY_PHOTOS = {
    ["My Photo 1"] = {},
    ["My Photo 2"] = {},
    ["My Photo 3"] = {},
}
local SKY_NAMES = {"Game Default","Day","Dawn","Sunset","Night","Starry Night",
    "My Photo 1","My Photo 2","My Photo 3","Custom ID"}

local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local THEMES = {
    Dark     = {BG, CARD, FIELD, ACCENT, TEXT, SUB, OFF, KNOB},
    Void     = {rgb(10,7,18),rgb(19,13,32),rgb(30,21,49),rgb(139,61,255),rgb(240,234,255),rgb(164,148,196),rgb(43,31,66),rgb(190,150,255)},
    Midnight = {rgb(3,4,9),rgb(9,11,20),rgb(16,19,32),rgb(48,92,220),rgb(222,228,244),rgb(128,138,166),rgb(26,31,48),rgb(130,165,255)},
    Ocean    = {rgb(6,20,30),rgb(10,31,44),rgb(16,44,60),rgb(0,145,190),rgb(224,246,252),rgb(130,175,190),rgb(24,60,78),rgb(110,220,245)},
    Crimson  = {rgb(20,8,11),rgb(32,13,18),rgb(48,20,27),rgb(205,35,65),rgb(253,234,238),rgb(190,145,153),rgb(66,29,38),rgb(255,125,145)},
    Emerald  = {rgb(7,19,14),rgb(12,31,23),rgb(19,45,34),rgb(18,155,100),rgb(228,250,240),rgb(137,180,162),rgb(28,62,47),rgb(100,230,170)},
    Sunset   = {rgb(24,13,16),rgb(39,21,24),rgb(55,31,32),rgb(232,98,38),rgb(255,240,230),rgb(199,162,145),rgb(74,43,41),rgb(255,175,110)},
    Sakura   = {rgb(28,15,25),rgb(43,24,38),rgb(60,35,53),rgb(224,82,150),rgb(255,235,246),rgb(202,158,185),rgb(79,47,69),rgb(255,160,205)},
    Gold     = {rgb(17,15,9),rgb(29,25,15),rgb(43,37,23),rgb(171,128,20),rgb(252,245,224),rgb(181,167,128),rgb(60,52,33),rgb(246,205,85)},
    Cyber    = {rgb(7,7,14),rgb(15,14,28),rgb(25,23,45),rgb(215,0,175),rgb(215,255,252),rgb(80,200,205),rgb(38,35,68),rgb(0,240,230)},
    Light    = {rgb(236,239,246),rgb(252,253,255),rgb(222,227,238),rgb(90,100,238),rgb(28,33,50),rgb(92,101,128),rgb(190,197,214),rgb(66,72,200)},
}

local Camera = workspace.CurrentCamera

local SA_PlayerTargeting = false
local SA_NPCTargeting    = false
local SA_Enabled         = false
local SA_ShowFOV         = true
local SA_FOVRadius       = 150
local SA_MaxRange        = 2000
local SA_CurrentTarget   = nil

local SA_FOVCircle = Drawing.new("Circle")
SA_FOVCircle.Color      = Color3.fromRGB(255, 230, 0)
SA_FOVCircle.Thickness  = 2
SA_FOVCircle.NumSides   = 60
SA_FOVCircle.Radius     = SA_FOVRadius
SA_FOVCircle.Filled     = false
SA_FOVCircle.Visible    = false

local SA_Tracer = Drawing.new("Line")
SA_Tracer.Color        = Color3.fromRGB(0, 255, 200)
SA_Tracer.Thickness    = 1.5
SA_Tracer.Transparency = 0.8
SA_Tracer.Visible      = false

local function SA_IsAlive(char)
    if not char then return false end
    local h = char:FindFirstChildOfClass("Humanoid")
    return h and h.Health and h.Health > 0
end

local SA_SelectionMode = "Closest to Crosshair"

local function SA_GetOriginXY()
    local sz = Camera.ViewportSize
    local mode = SA_SelectionMode
    if mode == "Screen Center" then
        return sz.X/2, sz.Y/2
    elseif mode == "Closest to Player" then
        local myHRP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if myHRP then
            local sp, onScreen = Camera:WorldToScreenPoint(myHRP.Position)
            if onScreen then return sp.X, sp.Y end
        end
        return sz.X/2, sz.Y/2
    else
        return sz.X/2, sz.Y/2
    end
end

local function SA_GetClosestInFOV()
    local sz = Camera.ViewportSize
    local cx, cy = SA_GetOriginXY()
    local closest, closestDist = nil, SA_FOVRadius

    if SA_PlayerTargeting then
        for _, plr in pairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character and SA_IsAlive(plr.Character) then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local myHRP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                    local worldDist = myHRP and (myHRP.Position - hrp.Position).Magnitude or 9999
                    if worldDist <= SA_MaxRange then
                        local sp, vis = Camera:WorldToScreenPoint(hrp.Position)
                        if vis then
                            local d = math.sqrt((sp.X-cx)^2+(sp.Y-cy)^2)
                            if d < closestDist then closestDist=d; closest=hrp end
                        end
                    end
                end
            end
        end
    end

    if SA_NPCTargeting then
        local SA_NPC_FOLDERS = {"Enemies","NPCs","Bosses","Mobs","Monsters","Alive","Entities","Characters"}
        local scannedSA = {}
        for _, folderName in ipairs(SA_NPC_FOLDERS) do
            local folder = workspace:FindFirstChild(folderName)
            if folder and not scannedSA[folder] then
                scannedSA[folder] = true
                for _, npc in pairs(folder:GetChildren()) do
                    local hrp = npc:FindFirstChild("HumanoidRootPart")
                    local hum = npc:FindFirstChild("Humanoid")
                    if hrp and hum and hum.Health > 0 then
                        local myHRP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                        local worldDist = myHRP and (myHRP.Position - hrp.Position).Magnitude or 9999
                        if worldDist <= SA_MaxRange then
                            local sp, vis = Camera:WorldToScreenPoint(hrp.Position)
                            if vis then
                                local d = math.sqrt((sp.X-cx)^2+(sp.Y-cy)^2)
                                if d < closestDist then closestDist=d; closest=hrp end
                            end
                        end
                    end
                end
            end
        end
    end

    return closest
end

task.spawn(function()
    while true do
        task.wait()
        if SA_PlayerTargeting or SA_NPCTargeting then
            SA_CurrentTarget = SA_GetClosestInFOV()
        else
            SA_CurrentTarget = nil
        end
    end
end)

RunService.RenderStepped:Connect(function()
    local sz = Camera.ViewportSize
    SA_FOVCircle.Position = Vector2.new(sz.X/2, sz.Y/2)
    SA_FOVCircle.Radius   = SA_FOVRadius
    SA_FOVCircle.Visible  = SA_ShowFOV and SA_Enabled

    if SA_CurrentTarget and SA_Enabled then
        local sp, vis = Camera:WorldToScreenPoint(SA_CurrentTarget.Position)
        if vis then
            SA_Tracer.From    = Vector2.new(sz.X/2, sz.Y/2)
            SA_Tracer.To      = Vector2.new(sp.X, sp.Y)
            SA_Tracer.Visible = true
        else
            SA_Tracer.Visible = false
        end
    else
        SA_Tracer.Visible = false
    end
end)

local _gmt = getrawmetatable(game)
local _oldNC = _gmt.__namecall
setreadonly(_gmt, false)
_gmt.__namecall = newcclosure(function(self, ...)
    local method = getnamecallmethod()
    local args   = {...}
    if SA_Enabled and SA_CurrentTarget and (method == "FireServer" or method == "InvokeServer") then
        for i, v in pairs(args) do
            if typeof(v) == "Vector3" then
                args[i] = SA_CurrentTarget.Position
            elseif typeof(v) == "CFrame" then
                args[i] = CFrame.new(args[i].Position, SA_CurrentTarget.Position)
            end
        end
    end
    return _oldNC(self, unpack(args))
end)
setreadonly(_gmt, true)

local Values, Defaults, Setters, Handlers = {}, {}, {}, {}
local toggleKeys = {}
local connections = {}
local function track(c) table.insert(connections, c) end
local backgrounds = {}
local animSpeed   = 1
local menuKey     = Enum.KeyCode.RightShift
local IS_MOBILE   = false

local function new(class, props, parent)
    local o = Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent = parent
    return o
end
local function corner(o,r) new("UICorner",{CornerRadius=UDim.new(0,r or 6)},o) end
local function frame(parent,x,y,w,h,color,r)
    local f = new("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundColor3=color or CARD, BackgroundTransparency=color and 0 or 1, BorderSizePixel=0},parent)
    if r then corner(f,r) end
    return f
end
local function label(parent,text,x,y,w,h,size,color,bold)
    return new("TextLabel",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundTransparency=1,Text=text,TextSize=size or 12,TextColor3=color or TEXT,
        TextXAlignment=Enum.TextXAlignment.Left,
        Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium},parent)
end
local function button(parent,text,x,y,w,h,color)
    local b = new("TextButton",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BorderSizePixel=0,BackgroundColor3=color or FIELD,
        BackgroundTransparency=color and 0 or 1,AutoButtonColor=false,
        Text=text,TextSize=12,TextColor3=TEXT,Font=Enum.Font.GothamMedium},parent)
    corner(b,6)
    return b
end
local function tween(o,props)
    if animSpeed<=0 then
        for k,v in pairs(props) do o[k]=v end
    else
        TweenService:Create(o,TweenInfo.new(0.15/animSpeed),props):Play()
    end
end
local function register(key,default,apply)
    Defaults[key]=default
    local function set(v)
        Values[key]=v
        apply(v)
        if Handlers[key] then Handlers[key](v) end
    end
    Setters[key]=set
    set(default)
    return set
end
local function icon(parent,kind,x,y,color)
    local f=frame(parent,x,y,16,16)
    local function dot(px,py,w,h,r) return frame(f,px,py,w,h,color,r) end
    local function ring(px,py,w,h)
        local r=frame(f,px,py,w,h,nil,20)
        new("UIStroke",{Color=color,Thickness=2},r)
    end
    if kind=="target" then
        ring(2,2,12,12);dot(7,0,2,5);dot(7,11,2,5);dot(0,7,5,2);dot(11,7,5,2)
    elseif kind=="eye" then
        ring(1,4,14,8);dot(5,5,6,6,6)
    elseif kind=="gear" then
        for i=0,3 do dot(6,0,4,16,1).Rotation=i*45 end
        dot(3,3,10,10,10);frame(f,6,6,4,4,BG,4)
    elseif kind=="run" then
        dot(9,0,4,4,4);dot(7,4,3,7,2).Rotation=25
        dot(3,11,7,2,2).Rotation=-35;dot(8,11,2,6,2).Rotation=-30;dot(8,6,7,2,2).Rotation=20
    else
        ring(2,2,12,12);dot(6,6,4,4,4)
    end
    return f
end

local gui = new("ScreenGui",{Name="VoidX",ResetOnSpawn=false,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling,IgnoreGuiInset=true},
    player:WaitForChild("PlayerGui"))

local chooserDone = false
local chooserFrame = new("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(360,220),
    BackgroundColor3=BG,BorderSizePixel=0,ZIndex=100},gui)
corner(chooserFrame,14)
new("UIStroke",{Color=ACCENT,Thickness=2},chooserFrame)

label(chooserFrame,"VoidX",20,16,200,32,22,TEXT,true)
label(chooserFrame,"Choose your platform to continue",20,50,320,18,13,SUB,false)

local mobBtn = new("TextButton",{
    Position=UDim2.fromOffset(20,84),Size=UDim2.fromOffset(148,66),
    BackgroundColor3=FIELD,BorderSizePixel=0,Text="",ZIndex=101},chooserFrame)
corner(mobBtn,10)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.4},mobBtn)
label(mobBtn,"📱",14,8,32,32,24,TEXT)
label(mobBtn,"Mobile",52,10,90,20,14,TEXT,true)
label(mobBtn,"Touch controls",52,32,110,16,10,SUB)

local pcBtn = new("TextButton",{
    Position=UDim2.fromOffset(192,84),Size=UDim2.fromOffset(148,66),
    BackgroundColor3=FIELD,BorderSizePixel=0,Text="",ZIndex=101},chooserFrame)
corner(pcBtn,10)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.4},pcBtn)
label(pcBtn,"🖥",14,8,32,32,24,TEXT)
label(pcBtn,"PC / Console",52,10,110,20,14,TEXT,true)
label(pcBtn,"Keyboard & mouse",52,32,120,16,10,SUB)

local loaderFrame = new("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(340,180),
    BackgroundColor3=BG,BorderSizePixel=0,ZIndex=100,Visible=false},gui)
corner(loaderFrame,14)
new("UIStroke",{Color=ACCENT,Thickness=2},loaderFrame)

label(loaderFrame,"VoidX",20,18,200,28,20,TEXT,true)
local loaderSub = label(loaderFrame,"Loading... 0%",20,52,300,20,13,SUB)

local barBG = frame(loaderFrame,20,78,300,6,OFF,3)
local barFill= frame(barBG,0,0,0,6,ACCENT,3)

local dotsHolder = frame(loaderFrame,0,110,340,40)
dotsHolder.BackgroundTransparency=1
local dots={}
for i=1,3 do
    local d = new("Frame",{
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new((i-0.5)/3,0,0.5,0),
        Size=UDim2.fromOffset(10,10),
        BackgroundColor3=ACCENT,BorderSizePixel=0},dotsHolder)
    corner(d,10)
    dots[i]=d
end

local window = new("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(750,506),
    BackgroundColor3=BG,BorderSizePixel=0,
    Active=true,Visible=false},gui)
corner(window,12)
table.insert(backgrounds,window)
local scale = new("UIScale",{},window)
local closeBtn = button(window,"X",716,8,26,26)
label(window,"VoidX",20,14,120,28,22,TEXT,true)

local dragBar = new("TextButton",{Size=UDim2.fromOffset(700,36),BackgroundTransparency=1,Text=""},window)
local dragStart,startPos,activeSlider,activeKnob
dragBar.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        dragStart,startPos=i.Position,window.Position
    end
end)
track(UIS.InputChanged:Connect(function(i)
    if i.UserInputType~=Enum.UserInputType.MouseMovement and i.UserInputType~=Enum.UserInputType.Touch then return end
    if activeSlider then activeSlider(i.Position.X) end
    if dragStart then
        local d=i.Position-dragStart
        window.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
    end
end))
track(UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        if activeKnob then activeKnob.Size=UDim2.fromOffset(11,11);activeKnob=nil end
        dragStart,activeSlider=nil,nil
    end
end))

local popup
local function closePopup() if popup then popup:Destroy();popup=nil end end

local function toggle(parent,key,x,y,default)
    local b=button(parent,"",x,y,26,14,OFF);corner(b,7)
    local knob=frame(b,2,2,10,10,SUB,5)
    register(key,default,function(v)
        tween(b,{BackgroundColor3=v and ACCENT or OFF})
        tween(knob,{Position=UDim2.fromOffset(v and 14 or 2,2),BackgroundColor3=v and TEXT or SUB})
    end)
    b.Activated:Connect(function() Setters[key](not Values[key]) end)
    table.insert(toggleKeys,key)
end
local function toggleRow(card,key,text,y,default)
    label(card,text,14,y,180,18)
    toggle(card,key,card.Size.X.Offset-40,y+2,default)
end
local function card(parent,x,y,w,h,title,key,kind,default)
    local c=frame(parent,x,y,w,h,CARD,8);table.insert(backgrounds,c)
    icon(c,kind or "target",14,12,TEXT)
    label(c,title,38,11,160,18,13,TEXT,true)
    if key then toggle(c,key,w-40,13,default~=false) end
    return c
end
local function slider(c,key,text,y,min,max,default,step,suffix)
    local w=c.Size.X.Offset
    label(c,text,14,y,96,18)
    local hit=button(c,"",108,y-3,w-158,24)
    local track2=frame(hit,6,10,w-170,4,OFF,2)
    local fill=frame(track2,0,0,0,4,ACCENT,2)
    local knob=frame(track2,0,2,11,11,KNOB,8)
    knob.AnchorPoint=Vector2.new(0.5,0.5)
    local out=label(c,"",w-48,y,40,18,11,SUB)
    out.TextXAlignment=Enum.TextXAlignment.Right
    local decimals=step<0.1 and 2 or (step<1 and 1 or 0)
    register(key,default,function(v)
        local a=math.clamp((v-min)/(max-min),0,1)
        fill.Size=UDim2.new(a,0,1,0)
        knob.Position=UDim2.new(a,0,0,2)
        out.Text=string.format("%."..decimals.."f",v)..(suffix or "")
    end)
    local function move(px)
        local a=math.clamp((px-track2.AbsolutePosition.X)/math.max(track2.AbsoluteSize.X,1),0,1)
        local v=math.clamp(min+math.floor(a*(max-min)/step+0.5)*step,min,max)
        v=math.floor(v*100+0.5)/100
        if v~=Values[key] then Setters[key](v) end
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            closePopup();knob.Size=UDim2.fromOffset(14,14);activeSlider,activeKnob=move,knob;move(i.Position.X)
        end
    end)
end
local function dropdown(c,key,text,y,options,default)
    local w=c.Size.X.Offset
    label(c,text,14,y,100,20)
    local b=button(c,"",112,y,w-126,20,FIELD)
    b.TextXAlignment=Enum.TextXAlignment.Left
    new("UIPadding",{PaddingLeft=UDim.new(0,8)},b)
    local left=frame(b,w-151,9,6,2,SUB);left.Rotation=45
    local right=frame(b,w-147,9,6,2,SUB);right.Rotation=-45
    register(key,default,function(v) b.Text=v end)
    b.Activated:Connect(function()
        closePopup()
        local s=scale.Scale
        local pos=(b.AbsolutePosition-window.AbsolutePosition)/s
        local h=#options*22
        local top=pos.Y+22
        if top+h>500 then top=pos.Y-h-2 end
        popup=frame(window,pos.X,top,w-126,h,FIELD,6)
        popup.ZIndex=20
        new("UIStroke",{Color=ACCENT,Transparency=0.5},popup)
        for n,opt in ipairs(options) do
            local o=button(popup,opt,0,(n-1)*22,w-126,22)
            o.Activated:Connect(function() Setters[key](opt);closePopup() end)
        end
    end)
end
local function colorBar(c,key,y,x,w,default)
    local swatch=frame(c,x,y,14,14,TEXT,7)
    local bar=button(c,"",x+28,y+4,w,6,Color3.new(1,1,1))
    local keys2={}
    for i=0,6 do table.insert(keys2,ColorSequenceKeypoint.new(i/6,Color3.fromHSV((i/6)*0.85,0.9,1))) end
    new("UIGradient",{Color=ColorSequence.new(keys2)},bar)
    local knob=frame(bar,0,-2,4,10,TEXT,2)
    register(key,default,function(hue)
        swatch.BackgroundColor3=Color3.fromHSV(hue,0.8,1)
        knob.Position=UDim2.new(hue/0.85,-2,0,-2)
    end)
    bar.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            activeSlider=function(px)
                Setters[key](math.clamp((px-bar.AbsolutePosition.X)/math.max(bar.AbsoluteSize.X,1),0,1)*0.85)
            end
            activeSlider(i.Position.X)
        end
    end)
end

local pages,tabs={},{}
local function selectPage(name)
    closePopup()
    for n,p in pairs(pages) do
        p.Visible=n==name
        tween(tabs[n],{BackgroundTransparency=n==name and 0 or 1})
    end
end
local function page(name,kind,subtitle,order)
    local t=button(window,"",14,62+(order-1)*38,122,33,ACCENT)
    t.BackgroundTransparency=1
    icon(t,kind,10,9,TEXT)
    label(t,name,36,0,84,33)
    tabs[name]=t
    local p=frame(window,152,36,588,462)
    icon(p,kind,14,10,TEXT)
    label(p,name,44,4,200,20,16,TEXT,true)
    label(p,subtitle,44,24,350,14,10,SUB)
    frame(p,6,46,576,1,OFF)
    pages[name]=p
    t.Activated:Connect(function() selectPage(name) end)
    return p
end

local combatPage = page("Combat","target","Aimbot, Silent Aim and more...",1)

local combatScroll = new("ScrollingFrame",{
    Position=UDim2.fromOffset(0,50),
    Size=UDim2.fromOffset(576,408),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    ScrollBarThickness=4,
    ScrollBarImageColor3=ACCENT,
    CanvasSize=UDim2.fromOffset(576,900),
    ScrollingDirection=Enum.ScrollingDirection.Y,
    AutomaticCanvasSize=Enum.AutomaticSize.Y,
},combatPage)

local mainCard=frame(combatScroll,6,6,564,102,CARD,8);table.insert(backgrounds,mainCard)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.6},mainCard)
icon(mainCard,"target",14,12,TEXT)
label(mainCard,"Main",38,11,100,18,13,TEXT,true)
frame(mainCard,6,34,552,1,OFF)
label(mainCard,"V3",          14, 44, 36,18,12,TEXT,true); toggle(mainCard,"V3Mode",   54, 46,false)
label(mainCard,"V4",          96, 44, 36,18,12,TEXT,true); toggle(mainCard,"V4Mode",  136, 46,false)
label(mainCard,"Auto Buso",  184, 44, 80,18,12,TEXT,true); toggle(mainCard,"AutoBuso",274, 46,false)
label(mainCard,"Auto Ken",   330, 44, 70,18,12,TEXT,true); toggle(mainCard,"AutoKen", 408, 46,false)
frame(mainCard,6,68,552,1,OFF)
label(mainCard,"Blox Fruits mode: V3 / V4 can both be active at once",14,74,520,18,10,SUB)

local aim=card(combatScroll,6,116,278,262,"Aimbot","Aimbot")
toggleRow(aim,"EnableAimbot","Enable Aimbot",40,true)
dropdown(aim,"AimKey","Keybind",64,{"Mouse 2","Mouse 1","E","Q","Touch"},"Mouse 2")
slider(aim,"AimFOV","FOV",91,1,1000,120,1,"px")
slider(aim,"AimSmooth","Smoothness",116,0,1,0.25,0.01)
dropdown(aim,"TargetPart","Target Part",141,{"Closest","Head","Torso"},"Closest")
dropdown(aim,"TargetPriority","Target Priority",170,{"Closest","Lowest HP","Crosshair"},"Closest")
toggleRow(aim,"VisibleCheck","Visible Check",203,true)
toggleRow(aim,"DrawFOV","Draw FOV",230,true)

local silentCard=card(combatScroll,290,116,280,290,"Silent Aim","SilentAimCard","target",false)
toggleRow(silentCard,"SA_EnabledToggle","Enable Silent Aim",40,false)
toggleRow(silentCard,"SA_PlayerToggle","Target Players",65,false)
toggleRow(silentCard,"SA_NPCToggle","Target NPCs",90,false)
toggleRow(silentCard,"SA_ShowFOVToggle","Show FOV Circle",115,true)
slider(silentCard,"SA_FOVSlider","FOV Radius",142,50,500,150,5,"px")
slider(silentCard,"SA_RangeSlider","Max Range",167,100,5000,2000,100,"st")
dropdown(silentCard,"SA_SelectionMode","Target Mode",194,{"Closest to Crosshair","Closest to Player","Screen Center","Selected Player"},"Closest to Crosshair")
label(silentCard,"Metatable hook – redirects all projectiles",14,224,260,18,10,SUB)

local function updateSAEnabled()
    SA_Enabled = Values.SilentAimCard and Values.SA_EnabledToggle
    SA_FOVCircle.Visible = SA_Enabled and SA_ShowFOV
end
Handlers.SilentAimCard    = function(v) updateSAEnabled() end
Handlers.SA_EnabledToggle = function(v) updateSAEnabled() end
Handlers.SA_PlayerToggle  = function(v) SA_PlayerTargeting = v end
Handlers.SA_NPCToggle     = function(v) SA_NPCTargeting = v end
Handlers.SA_ShowFOVToggle = function(v)
    SA_ShowFOV = v
    SA_FOVCircle.Visible = v and SA_Enabled
end
Handlers.SA_FOVSlider     = function(v) SA_FOVRadius = v end
Handlers.SA_RangeSlider   = function(v) SA_MaxRange  = v end
Handlers.SA_SelectionMode = function(v) SA_SelectionMode = v end
Handlers.EnableSilent  = function() end
local _origSilentAimCard = Handlers.SilentAimCard
Handlers.SilentAimCard = function(v)
    Values.EnableSilent = v
    updateSAEnabled()
end

local m1fast=card(combatScroll,6,386,278,152,"Fast Attack M1","FastM1","target",false)
toggleRow(m1fast,"FastM1Player","Fast M1 Player",40,false)
toggleRow(m1fast,"FastM1NPC","Fast M1 NPC",65,false)
slider(m1fast,"FastM1Speed","Speed",90,0.05,1,0.05,0.05,"s")
toggleRow(m1fast,"FastM1Mode2","Mode 2 (Encrypted)",115,false)

local gunm1=card(combatScroll,290,386,280,128,"Gun M1","GunM1","target",false)
toggleRow(gunm1,"GunM1Player","Gun M1 Player",40,false)
toggleRow(gunm1,"GunM1NPC","Gun M1 NPC",65,false)
slider(gunm1,"GunM1Speed","Fire Rate",90,0.05,1,0.1,0.05,"s")

local vis=page("Visuals","eye","ESP, World and more...",2)
local esp=card(vis,6,56,285,398,"ESP","ESP","eye")
local espRows={"Box","Skeleton","HP Bar","Armor Bar","Distance","Weapon","Snaplines","Name","Chams","Glow"}
for i,n in ipairs(espRows) do toggleRow(esp,"ESP_"..n,n,38+(i-1)*25,i<=8) end
label(esp,"ESP Color",14,292,100,18)
colorBar(esp,"ESPColor",318,20,160,0.4)
toggleRow(esp,"Rainbow","Rainbow Mode",358,false)
local espSizeCard=card(vis,6,460,285,220,"ESP Sizes","ESPSizes","eye",true)
slider(espSizeCard,"ESP_NameSize",   "Name Size",   40, 8, 32, 13, 1, "px")
slider(espSizeCard,"ESP_DistSize",   "Dist Size",   66, 8, 28, 11, 1, "px")
slider(espSizeCard,"ESP_HPBarThick", "HP Bar",      92, 2, 10,  4, 1, "px")
slider(espSizeCard,"ESP_BoxThick",   "Box Lines",  118, 1,  6,  2, 1, "px")
slider(espSizeCard,"ESP_SnapThick",  "Snap Line",  144, 1,  6,  1, 1, "px")
dropdown(espSizeCard,"ESP_SnapAnchor","Snap Origin",170,{"Bottom","Center","Top"},"Bottom")

local world=card(vis,297,56,285,398,"World","World",nil,false)
toggleRow(world,"FullBright","Full Bright",36,false)
slider(world,"Gamma","Gamma",60,0,2,1,0.1)
slider(world,"Saturation","Saturation",84,-1,1,0,0.1)
slider(world,"Contrast","Contrast",108,-0.5,0.5,0,0.05)
label(world,"Ambient Color",14,133,96,18)
colorBar(world,"AmbientColor",135,112,130,0.65)
label(world,"Screen Tint",14,157,96,18)
colorBar(world,"TintColor",159,112,130,0.65)
slider(world,"TintStrength","Tint Amount",180,0,1,0,0.05)
label(world,"Sky Color",14,205,96,18)
colorBar(world,"SkyColor",207,112,130,0.55)
slider(world,"SkyTint","Sky Amount",228,0,1,0,0.05)
slider(world,"Fog","Fog",252,0,1,0,0.05)
dropdown(world,"SkyTheme","Sky Theme",280,SKY_NAMES,"Game Default")
label(world,"Photo ID",14,312,96,20)
local photoBox=new("TextBox",{Position=UDim2.fromOffset(112,312),Size=UDim2.fromOffset(106,22),
    BackgroundColor3=FIELD,BorderSizePixel=0,Text="",PlaceholderText="Image ID",
    ClearTextOnFocus=false,TextSize=11,TextColor3=TEXT,Font=Enum.Font.GothamMedium},world)
corner(photoBox,6)
local photoApply=button(world,"Apply",223,312,48,22,ACCENT)
local worldStatus=label(world,"Turn the World switch on to use these",14,344,257,40,11,SUB)
worldStatus.TextWrapped=true
register("SkyPhotoID","",function(v) photoBox.Text=v end)

local VISUAL_KEYS={"World","FullBright","Gamma","Saturation","Contrast","AmbientColor","TintColor",
    "TintStrength","SkyColor","SkyTint","Fog","SkyTheme","SkyPhotoID","ESP","ESPColor","Rainbow",
    "ESP_NameSize","ESP_DistSize","ESP_HPBarThick","ESP_BoxThick","ESP_SnapThick","ESP_SnapAnchor","ESPSizes"}
for _,n in ipairs(espRows) do table.insert(VISUAL_KEYS,"ESP_"..n) end
local visualReset=button(vis,"Reset Visuals",462,12,120,26,Color3.fromRGB(40,20,30))
visualReset.TextColor3=RED
visualReset.Activated:Connect(function()
    closePopup()
    for _,key in ipairs(VISUAL_KEYS) do Setters[key](Defaults[key]) end
end)

local misc=page("Misc","gear","Interface, Information and Utility...",3)
local uiCard=card(misc,6,56,330,202,"Interface","Interface","ring")
if not IS_MOBILE then
    dropdown(uiCard,"MenuKey","Menu Keybind",40,{"RightShift","Insert","RightControl","M"},"RightShift")
else
    label(uiCard,"Tap the ☰ button to toggle menu",14,40,300,18,11,SUB)
end
slider(uiCard,"UIScale","UI Scale",68,0.6,1.3,1,0.05)
slider(uiCard,"UITransparency","UI Opacity",94,0.3,1,1,0.05)
slider(uiCard,"Blur","Blur Strength",120,0,1,0.4,0.05)
slider(uiCard,"AnimSpeed","Anim Speed",146,0.25,2,1,0.25)
dropdown(uiCard,"Theme","Theme Selector",172,THEME_NAMES,"Dark")

local infoCard=card(misc,342,56,240,144,"Information","Information","ring")
toggleRow(infoCard,"FPS","FPS Counter",40,true)
toggleRow(infoCard,"Ping","Ping Counter",65,true)
toggleRow(infoCard,"ServerInfo","Server Info",90,false)
toggleRow(infoCard,"Watermark","Watermark",115,true)

local util=card(misc,6,266,576,188,"Utility","Utility","ring")
toggleRow(util,"Notifications","Notifications",38,true)
toggleRow(util,"AutoSave","Auto Save Settings",62,true)
dropdown(util,"ConfigSlot","Config Slot",92,{"Slot 1","Slot 2","Slot 3"},"Slot 1")
local saveBtn=button(util,"Save Config",14,140,150,30,ACCENT)
local loadBtn=button(util,"Load Config",172,140,150,30,FIELD)
local resetBtn=button(util,"Reset Settings",330,140,150,30,Color3.fromRGB(40,20,30))
resetBtn.TextColor3=RED

local movePage=page("Movement","run","Move faster, jump higher and more...",4)
local m2=card(movePage,6,56,285,100,"Movement","Movement","run")
slider(m2,"WalkSpeed","Walk Speed",42,0,100,16,1)
slider(m2,"JumpPower","Jump Power",70,0,200,50,1)
local moveStatus=label(movePage,"Connecting to server...",20,166,560,18,11,SUB)
local camCard=card(movePage,297,56,285,128,"Camera","Camera","ring")
slider(camCard,"CamFOV","Field Of View",42,1,120,70,1,"°")
slider(camCard,"CamShake","Camera Shake",70,0,1,0.5,0.05)
toggleRow(camCard,"ThirdPerson","Third Person",98,false)
local flyCard=card(movePage,6,196,285,100,"Fly","FlyEnabled","run",false)
slider(flyCard,"FlySpeed","Fly Speed",42,10,300,80,5)
toggleRow(flyCard,"FlyNoclip","Noclip",70,false)

local settingsPage=page("Settings","gear","Account & menu info",5)

local profileCard=frame(settingsPage,6,56,576,148,CARD,10)
table.insert(backgrounds,profileCard)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.5},profileCard)

local avatarCircle=new("Frame",{
    Position=UDim2.fromOffset(16,16),
    Size=UDim2.fromOffset(80,80),
    BackgroundColor3=OFF,BorderSizePixel=0},profileCard)
new("UICorner",{CornerRadius=UDim.new(1,0)},avatarCircle)
new("UIStroke",{Color=ACCENT,Thickness=2},avatarCircle)

local shimmer=new("Frame",{
    Size=UDim2.fromScale(1,1),BackgroundTransparency=0,
    BackgroundColor3=FIELD,BorderSizePixel=0},avatarCircle)
new("UICorner",{CornerRadius=UDim.new(1,0)},shimmer)
new("UIGradient",{
    Color=ColorSequence.new{
        ColorSequenceKeypoint.new(0,Color3.fromRGB(30,38,60)),
        ColorSequenceKeypoint.new(0.5,Color3.fromRGB(55,65,100)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(30,38,60))},
    Rotation=45},shimmer)

local avatarImg=new("ImageLabel",{
    Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
    Image="",ImageTransparency=1,ScaleType=Enum.ScaleType.Crop},avatarCircle)
new("UICorner",{CornerRadius=UDim.new(1,0)},avatarImg)

local function skelLine(x,y,w,h)
    local f=new("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundColor3=OFF,BorderSizePixel=0},profileCard)
    new("UICorner",{CornerRadius=UDim.new(0,4)},f)
    new("UIGradient",{
        Color=ColorSequence.new{
            ColorSequenceKeypoint.new(0,Color3.fromRGB(30,38,60)),
            ColorSequenceKeypoint.new(0.5,Color3.fromRGB(50,60,90)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(30,38,60))},
        Rotation=0},f)
    return f
end
local skelName  =skelLine(114,24,180,16)
local skelSub1  =skelLine(114,48,120,12)
local skelSub2  =skelLine(114,68,150,12)
local skelSub3  =skelLine(114,88,100,12)

local function profileLabel(text,x,y,w,h,size,color,bold)
    local l=label(profileCard,text,x,y,w,h,size,color,bold)
    l.Visible=false;return l
end
local lblName    =profileLabel("",114,20,340,22,16,TEXT,true)
local lblDisplay =profileLabel("",114,46,300,16,11,SUB,false)
local lblAge     =profileLabel("",114,66,300,16,11,SUB,false)
local lblID      =profileLabel("",114,86,300,14,10,SUB,false)

frame(profileCard,16,120,544,1,OFF)
local lblAbout=label(profileCard,"Press your keybind (or ☰ on mobile) to toggle the menu.",16,128,540,18,11,SUB)

local shimT=0
task.spawn(function()
    while profileCard.Parent do
        shimT=shimT+task.wait(0.03)
        local wave=(math.sin(shimT*2)*0.5+0.5)
        shimmer.BackgroundTransparency=wave*0.6
    end
end)

task.spawn(function()
    local ok,thumb=pcall(function()
        return game:GetService("Players"):GetUserThumbnailAsync(
            player.UserId,
            Enum.ThumbnailType.AvatarBust,
            Enum.ThumbnailSize.Size420x420)
    end)
    if ok and thumb then
        avatarImg.Image=thumb
        TweenService:Create(avatarImg,TweenInfo.new(0.4),{ImageTransparency=0}):Play()
        TweenService:Create(shimmer,TweenInfo.new(0.3),{BackgroundTransparency=1}):Play()
    end

    local createdAt=player.AccountAge
    local years  =math.floor(createdAt/365)
    local months =math.floor((createdAt%365)/30)
    local ageStr
    if years>0 then
        ageStr=years.." yr"..(years~=1 and "s" or "").." "..(months>0 and months.." mo" or "")
    elseif months>0 then
        ageStr=months.." month"..(months~=1 and "s" or "")
    else
        ageStr=createdAt.." day"..(createdAt~=1 and "s" or "")
    end

    local displayName=player.DisplayName
    local userName   =player.Name
    local nameStr    = displayName~=userName and displayName or userName
    local subStr     = displayName~=userName and "@"..userName or "Roblox Player"

    lblName.Text    = nameStr
    lblDisplay.Text = subStr
    lblAge.Text     = "⏱  Account age: "..ageStr
    lblID.Text      = "🆔  User ID: "..tostring(player.UserId)

    for _,s in ipairs({skelName,skelSub1,skelSub2,skelSub3}) do
        TweenService:Create(s,TweenInfo.new(0.2),{BackgroundTransparency=1}):Play()
    end
    task.wait(0.2)
    lblName.Visible=true;lblDisplay.Visible=true
    lblAge.Visible=true;lblID.Visible=true
    for _,s in ipairs({skelName,skelSub1,skelSub2,skelSub3}) do s:Destroy() end
end)

local aboutCard=frame(settingsPage,6,214,576,56,CARD,8)
table.insert(backgrounds,aboutCard)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.6},aboutCard)
icon(aboutCard,"gear",14,20,TEXT)
label(aboutCard,"Menu options are in the Misc tab.",38,12,400,18,12,TEXT,true)
label(aboutCard,"Keybind settings, themes, and UI scale are all inside the Misc tab.",38,32,520,18,11,SUB)

local overlay=label(gui,"",0,8,420,20,13,TEXT,true)
overlay.AnchorPoint=Vector2.new(1,0)
overlay.Position=UDim2.new(1,-12,0,8)
overlay.TextXAlignment=Enum.TextXAlignment.Right
local blur=new("BlurEffect",{Name="MenuUIBlur",Size=0},Lighting)

local function updateBlur()
    blur.Size=(window.Visible and Values.Interface) and (Values.Blur or 0)*24 or 0
end

local function notify(text)
    if not Values.Notifications then return end
    local n=label(gui,text,0,0,220,34,12,TEXT)
    n.AnchorPoint=Vector2.new(1,1)
    n.Position=UDim2.new(1,-16,1,-16)
    n.BackgroundColor3,n.BackgroundTransparency=CARD,0
    n.TextXAlignment=Enum.TextXAlignment.Center
    corner(n,8)
    task.delay(2,function() n:Destroy() end)
end

local function setVisible(v)
    closePopup()
    window.Visible=v
    updateBlur()
end

local function applyInterface()
    local on=Values.Interface
    scale.Scale=on and Values.UIScale or 1
    animSpeed=on and Values.AnimSpeed or 1
    for _,f in ipairs(backgrounds) do f.BackgroundTransparency=on and 1-Values.UITransparency or 0 end
    updateBlur()
end
for _,k in ipairs({"Interface","UITransparency","Blur","AnimSpeed"}) do Handlers[k]=applyInterface end
track(UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then applyInterface() end
end))
Handlers.MenuKey=function(v) menuKey=Enum.KeyCode[v] end
Handlers.Theme=function(name)
    local theme=THEMES[name]; if not theme then return end
    local old={BG,CARD,FIELD,ACCENT,TEXT,SUB,OFF,KNOB}
    local function swap(obj,prop)
        for idx,color in ipairs(old) do
            if obj[prop]==color then obj[prop]=theme[idx];return end
        end
    end
    for _,obj in ipairs(gui:GetDescendants()) do
        if obj:IsA("GuiObject") then
            swap(obj,"BackgroundColor3")
            if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then swap(obj,"TextColor3") end
        elseif obj:IsA("UIStroke") then swap(obj,"Color") end
    end
    BG,CARD,FIELD,ACCENT,TEXT,SUB,OFF,KNOB=table.unpack(theme)
    for _,key in ipairs(toggleKeys) do Setters[key](Values[key]) end
end
applyInterface()

local mobileToggleBtn
local function buildMobileToggle()
    local sg=new("ScreenGui",{Name="VoidXMobileToggle",ResetOnSpawn=false,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,IgnoreGuiInset=true},
        player:WaitForChild("PlayerGui"))

    local btn=new("TextButton",{
        Size=UDim2.fromOffset(60,60),
        Position=UDim2.new(0,16,0.5,-30),
        BackgroundColor3=Color3.fromRGB(8,10,18),
        BorderSizePixel=0,Text="",
        Active=true,Selectable=false},sg)
    corner(btn,16)
    new("UIStroke",{Color=ACCENT,Thickness=2},btn)

    new("ImageLabel",{
        Size=UDim2.fromOffset(44,44),
        Position=UDim2.fromOffset(8,8),
        BackgroundTransparency=1,
        Image="rbxassetid://135871441899403",
        ScaleType=Enum.ScaleType.Fit},btn)

    local ring=new("Frame",{
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),
        Size=UDim2.fromOffset(60,60),
        BackgroundTransparency=1,
        BorderSizePixel=0},btn)
    new("UICorner",{CornerRadius=UDim.new(1,0)},ring)
    new("UIStroke",{Color=ACCENT,Thickness=1.5,Transparency=0.5},ring)

    local btnDragStart,btnStartPos
    btn.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then
            btnDragStart=i.Position;btnStartPos=btn.Position
        end
    end)
    btn.InputChanged:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch and btnDragStart then
            local d=i.Position-btnDragStart
            btn.Position=UDim2.new(
                btnStartPos.X.Scale,btnStartPos.X.Offset+d.X,
                btnStartPos.Y.Scale,btnStartPos.Y.Offset+d.Y)
        end
    end)
    btn.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then
            local d=i.Position-btnDragStart
            if math.abs(d.X)<10 and math.abs(d.Y)<10 then
                setVisible(not window.Visible)
            end
            btnDragStart=nil
        end
    end)
    mobileToggleBtn=btn
end

local slots={}
local function snapshot() return table.clone(Values) end
local function restore(data)
    for k,v in pairs(data) do if Setters[k] then Setters[k](v) end end
    applyInterface()
end
saveBtn.Activated:Connect(function()
    slots[Values.ConfigSlot]=snapshot()
    notify("Saved "..Values.ConfigSlot)
end)
loadBtn.Activated:Connect(function()
    local slot=Values.ConfigSlot
    if not slots[slot] then notify(slot.." is empty") return end
    local data=table.clone(slots[slot]);data.ConfigSlot=slot
    restore(data);notify("Loaded "..slot)
end)
resetBtn.Activated:Connect(function() restore(Defaults);notify("Settings reset") end)
task.spawn(function()
    while gui.Parent do
        task.wait(5)
        if Values.Utility and Values.AutoSave and slots[Values.ConfigSlot] then slots[Values.ConfigSlot]=snapshot() end
    end
end)

local frames2,elapsed2=0,0
track(RunService.RenderStepped:Connect(function(dt)
    frames2+=1; elapsed2+=dt
    if elapsed2<0.5 then return end
    local parts={}
    if Values.Information then
        if Values.Watermark then table.insert(parts,"VoidX") end
        if Values.FPS then table.insert(parts,"FPS "..math.floor(frames2/elapsed2+0.5)) end
        if Values.Ping then table.insert(parts,"Ping "..math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()).."ms") end
        if Values.ServerInfo then table.insert(parts,"Players "..#Players:GetPlayers()) end
    end
    overlay.Text=table.concat(parts,"  |  ")
    frames2,elapsed2=0,0
end))

closeBtn.Activated:Connect(function() setVisible(false) end)
track(UIS.InputBegan:Connect(function(i,processed)
    if not processed and i.KeyCode==menuKey then setVisible(not window.Visible) end
end))

local fovGui=new("ScreenGui",{Name="VoidXFov",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=-1},
    player:WaitForChild("PlayerGui"))
local fovCircle=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
    BackgroundTransparency=1,BorderSizePixel=0},fovGui)
new("UICorner",{CornerRadius=UDim.new(1,0)},fovCircle)
local fovStroke=new("UIStroke",{Color=ACCENT,Thickness=1.5},fovCircle)
local function updateFovCircle()
    local radius=Values.AimFOV
    fovCircle.Size=UDim2.fromOffset(radius*2,radius*2)
    fovCircle.Visible=Values.Aimbot and Values.DrawFOV and radius>0
    fovStroke.Color=ACCENT
end
Handlers.Aimbot=updateFovCircle;Handlers.DrawFOV=updateFovCircle;Handlers.AimFOV=updateFovCircle
local applyThemeOld=Handlers.Theme
Handlers.Theme=function(name) applyThemeOld(name);updateFovCircle() end
updateFovCircle()

local LIGHT_PROPS={"Ambient","OutdoorAmbient","Brightness","ClockTime","ExposureCompensation",
    "GlobalShadows","FogStart","FogEnd"}
local PRESETS={
    ["Day"]={time=14,color=Color3.fromRGB(190,215,245),stars=0},
    ["Dawn"]={time=6.4,color=Color3.fromRGB(255,190,170),stars=500},
    ["Sunset"]={time=17.7,color=Color3.fromRGB(255,140,85),stars=300},
    ["Night"]={time=0,color=Color3.fromRGB(60,75,125),stars=2000},
    ["Starry Night"]={time=0,color=Color3.fromRGB(35,30,70),stars=5000},
}
local saved,mySky,myAir,grade,skyKey
local function restoreWorld()
    if not saved then return end
    if mySky then mySky:Destroy() end
    if myAir then myAir:Destroy() end
    if grade then grade:Destroy() end
    mySky,myAir,grade,skyKey=nil,nil,nil,nil
    for _,name in ipairs(LIGHT_PROPS) do Lighting[name]=saved.props[name] end
    for _,obj in ipairs(saved.hidden) do obj.Parent=Lighting end
    saved=nil
end
local function photoFaces(theme)
    if theme=="Custom ID" then
        local id=tonumber(Values.SkyPhotoID)
        return id and {id} or {}
    end
    return SKY_PHOTOS[theme]
end
local function applyWorld()
    if not Values.World then restoreWorld();worldStatus.Text="Turn the World switch on to use these";return end
    if not saved then
        saved={props={},hidden={},sky=nil,air=nil}
        for _,name in ipairs(LIGHT_PROPS) do saved.props[name]=Lighting[name] end
        saved.sky=Lighting:FindFirstChildOfClass("Sky")
        saved.air=Lighting:FindFirstChildOfClass("Atmosphere")
        if saved.air then table.insert(saved.hidden,saved.air);saved.air.Parent=nil end
        grade=new("ColorCorrectionEffect",{Name="VoidXGrade"},Lighting)
    end
    for _,name in ipairs(LIGHT_PROPS) do Lighting[name]=saved.props[name] end
    local theme=Values.SkyTheme;local preset=PRESETS[theme]
    local faces=photoFaces(theme);local hasPhoto=faces~=nil and (#faces==1 or #faces==6)
    local message="World lighting is on"
    if faces and not hasPhoto then
        message=theme=="Custom ID" and "Type an Image ID, then press Apply"
            or "No photo yet: add IDs to SKY_PHOTOS in the script"
    end
    local wanted=(preset or hasPhoto) and (theme..":"..Values.SkyPhotoID) or "game"
    if wanted~=skyKey then
        skyKey=wanted
        if mySky then mySky:Destroy();mySky=nil end
        if saved.sky then saved.sky.Parent=wanted=="game" and Lighting or nil end
        if saved.sky and wanted~="game" and not table.find(saved.hidden,saved.sky) then
            table.insert(saved.hidden,saved.sky)
        end
        if wanted~="game" then
            local props={Name="VoidXSky"}
            if preset then props.StarCount=preset.stars
            else
                for idx,side in ipairs({"Bk","Dn","Ft","Lf","Rt","Up"}) do
                    props["Skybox"..side]="rbxassetid://"..(faces[idx] or faces[1])
                end
                props.CelestialBodiesShown=false
            end
            mySky=new("Sky",props,Lighting)
        end
    end
    if preset then Lighting.ClockTime=preset.time end
    Lighting.ExposureCompensation=saved.props.ExposureCompensation+(Values.Gamma-1)
    local ambient=Color3.fromHSV(Values.AmbientColor,0.45,0.65)
    Lighting.Ambient=ambient;Lighting.OutdoorAmbient=ambient
    if Values.FullBright then
        Lighting.Ambient=Color3.new(1,1,1);Lighting.OutdoorAmbient=Color3.new(1,1,1)
        Lighting.Brightness=2;Lighting.GlobalShadows=false
        if not preset then Lighting.ClockTime=14 end
    end
    Lighting.FogStart=0;Lighting.FogEnd=100000
    local density=math.max(Values.Fog*0.6,Values.SkyTint*0.35,preset and 0.25 or 0)
    if density>0 then
        if not myAir then myAir=new("Atmosphere",{Name="VoidXAtmosphere"},Lighting) end
        local color=preset and preset.color or Color3.fromRGB(199,210,225)
        color=color:Lerp(Color3.fromHSV(Values.SkyColor,0.8,1),Values.SkyTint)
        myAir.Density=density;myAir.Color=color;myAir.Decay=color
        myAir.Haze=Values.Fog*3+Values.SkyTint*2;myAir.Glare=0
    elseif myAir then myAir:Destroy();myAir=nil end
    grade.Saturation=Values.Saturation;grade.Contrast=Values.Contrast
    grade.TintColor=Color3.new(1,1,1):Lerp(Color3.fromHSV(Values.TintColor,0.8,1),Values.TintStrength)
    worldStatus.Text=message
end
for _,key in ipairs({"World","FullBright","Gamma","Saturation","Contrast","AmbientColor","TintColor",
    "TintStrength","SkyColor","SkyTint","Fog","SkyTheme","SkyPhotoID"}) do Handlers[key]=applyWorld end
photoApply.Activated:Connect(function()
    local id=string.match(photoBox.Text,"^%s*(%d+)%s*$") or string.match(photoBox.Text,"^%s*rbxassetid://(%d+)%s*$")
    if not id then worldStatus.Text="Enter numbers only, for example your Image ID";return end
    Setters.SkyPhotoID(id);Setters.SkyTheme("Custom ID");Setters.World(true)
end)
applyWorld()

local movementDirty=true
for _,k in ipairs({"Movement","WalkSpeed","JumpPower"}) do Handlers[k]=function() movementDirty=true end end
task.spawn(function()
    local remote=ReplicatedStorage:WaitForChild("MenuMovement",10)
    if not remote then
        moveStatus.Text="Not working: add MovementServer as a Script in ServerScriptService"
        return
    end
    local function showStatus()
        local status=player:GetAttribute("VoidXMovement")
        if status=="active" then moveStatus.Text="Server connected"
        elseif status=="denied" then moveStatus.Text="Not allowed: add your UserId to ADMINS in MovementServer" end
    end
    track(player:GetAttributeChangedSignal("VoidXMovement"):Connect(showStatus));showStatus()
    while gui.Parent do
        if movementDirty then movementDirty=false;remote:FireServer(Values.Movement,Values.WalkSpeed,Values.JumpPower) end
        task.wait(0.1)
    end
end)
local normalFOV=workspace.CurrentCamera.FieldOfView
local function applyCamera()
    workspace.CurrentCamera.FieldOfView=Values.Camera and Values.CamFOV or normalFOV
end
Handlers.Camera=applyCamera;Handlers.CamFOV=applyCamera;applyCamera()
track(player.CharacterAdded:Connect(function() task.defer(applyCamera) end))

local function isKeyHeld()
    local key=Values.AimKey
    if key=="Mouse 2" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    elseif key=="Mouse 1" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    elseif key=="E" then return UIS:IsKeyDown(Enum.KeyCode.E)
    elseif key=="Q" then return UIS:IsKeyDown(Enum.KeyCode.Q)
    elseif key=="Touch" then return true end
    return false
end
local function getTargetPart(char)
    local part=Values.TargetPart
    if part=="Head" then return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    elseif part=="Torso" then return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    else
        local center=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y/2)
        local best,bestDist=char:FindFirstChild("HumanoidRootPart"),math.huge
        for _,name in ipairs({"Head","UpperTorso","Torso","HumanoidRootPart"}) do
            local p=char:FindFirstChild(name)
            if p then
                local sp,onScreen=Camera:WorldToViewportPoint(p.Position)
                if onScreen then
                    local d=(Vector2.new(sp.X,sp.Y)-center).Magnitude
                    if d<bestDist then bestDist=d;best=p end
                end
            end
        end
        return best
    end
end
local function isVisible_check(part)
    local origin=Camera.CFrame.Position
    local dir=(part.Position-origin)
    local ray=RaycastParams.new()
    ray.FilterDescendantsInstances={player.Character}
    ray.FilterType=Enum.RaycastFilterType.Exclude
    local result=workspace:Raycast(origin,dir,ray)
    if result then
        local hit=result.Instance
        for _,plr in ipairs(Players:GetPlayers()) do
            if plr~=player and plr.Character and plr.Character:IsAncestorOf(hit) then return true end
        end
        return false
    end
    return true
end
local function getBestTarget()
    local center=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y/2)
    local best,bestScore,bestPart=nil,math.huge,nil
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr==player then continue end
        local char=plr.Character;if not char then continue end
        local hum=char:FindFirstChildOfClass("Humanoid");if not hum or hum.Health<=0 then continue end
        local part=getTargetPart(char);if not part then continue end
        local sp,onScreen=Camera:WorldToViewportPoint(part.Position);if not onScreen then continue end
        local screenDist=(Vector2.new(sp.X,sp.Y)-center).Magnitude
        if screenDist>Values.AimFOV then continue end
        if Values.VisibleCheck and not isVisible_check(part) then continue end
        local score;local priority=Values.TargetPriority
        if priority=="Lowest HP" then score=hum.Health
        elseif priority=="Crosshair" then score=screenDist
        else
            local myRoot=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            score=myRoot and (myRoot.Position-part.Position).Magnitude or screenDist
        end
        if score<bestScore then best=plr;bestScore=score;bestPart=part end
    end
    return best,bestPart
end
track(RunService.RenderStepped:Connect(function()
    if not Values.EnableAimbot or not Values.Aimbot then return end
    if not isKeyHeld() then return end
    local _,targetPart=getBestTarget();if not targetPart then return end
    local smooth=math.clamp(Values.AimSmooth,0,0.99)
    local targetCF=CFrame.new(Camera.CFrame.Position,targetPart.Position)
    Camera.CFrame=Camera.CFrame:Lerp(targetCF,1-smooth)
end))

local silentConnections={}
local function getSilentTarget_old()
    local center=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y/2)
    local best,bestDist,bestPos=nil,math.huge,nil
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr==player then continue end
        local isNPC=not plr.UserId or plr.UserId==0
        if Values.SilentTarget=="Player" and isNPC then continue end
        if Values.SilentTarget=="NPC" and not isNPC then continue end
        local char=plr.Character;if not char then continue end
        local hum=char:FindFirstChildOfClass("Humanoid");if not hum or hum.Health<=0 then continue end
        local root=char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
        if not root then continue end
        local sp,onScreen=Camera:WorldToViewportPoint(root.Position);if not onScreen then continue end
        local d=(Vector2.new(sp.X,sp.Y)-center).Magnitude
        if d<bestDist then best=plr;bestDist=d;bestPos=root.Position end
    end
    return bestPos
end
local function redirectProjectile(proj)
    if not Values.EnableSilent or not Values.SilentAimCard then return end
    local targetPos=getSilentTarget_old();if not targetPos then return end
    if proj:IsA("BasePart") and proj.AssemblyLinearVelocity.Magnitude>1 then
        local speed=proj.AssemblyLinearVelocity.Magnitude
        local newDir=(targetPos-proj.Position).Unit
        proj.AssemblyLinearVelocity=newDir*speed
        proj.CFrame=CFrame.new(proj.Position,targetPos)
    end
end
local function hookCharacter(char)
    for _,c in ipairs(silentConnections) do c:Disconnect() end
    silentConnections={}
    local function hookTool(tool)
        local conn=workspace.ChildAdded:Connect(function(obj)
            if not Values.EnableSilent or not Values.SilentAimCard then return end
            if not obj:IsA("BasePart") and not obj:IsA("Model") then return end
            task.defer(function()
                if not obj or not obj.Parent then return end
                if obj:IsA("Model") then
                    for _,part in ipairs(obj:GetDescendants()) do
                        if part:IsA("BasePart") then redirectProjectile(part) end
                    end
                else redirectProjectile(obj) end
            end)
        end)
        table.insert(silentConnections,conn)
    end
    for _,tool in ipairs(char:GetChildren()) do if tool:IsA("Tool") then hookTool(tool) end end
    local ca=char.ChildAdded:Connect(function(tool) if tool:IsA("Tool") then hookTool(tool) end end)
    table.insert(silentConnections,ca)
end
track(player.CharacterAdded:Connect(hookCharacter))
if player.Character then hookCharacter(player.Character) end

local v3Thread = nil
local function startV3Loop()
    if v3Thread then return end
    v3Thread = task.spawn(function()
        while Values.V3Mode do
            pcall(function()
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                local CommE   = remotes and remotes:FindFirstChild("CommE")
                if CommE and CommE:IsA("RemoteEvent") then
                    CommE:FireServer("ActivateAbility")
                end
            end)
            task.wait(30)
        end
        v3Thread = nil
    end)
end
local function stopV3Loop()
    v3Thread = nil
end

local v4Thread = nil
local function startV4Loop()
    if v4Thread then return end
    v4Thread = task.spawn(function()
        while Values.V4Mode do
            pcall(function()
                local char = player.Character
                if not char then return end
                local energy      = char:FindFirstChild("RaceEnergy")
                local transformed = char:FindFirstChild("RaceTransformed")
                if energy and energy.Value >= 1 and transformed and not transformed.Value then
                    local awakening = player.Backpack and player.Backpack:FindFirstChild("Awakening")
                        or char:FindFirstChild("Awakening")
                    if awakening and awakening:FindFirstChild("RemoteFunction") then
                        pcall(function() awakening.RemoteFunction:InvokeServer(true) end)
                    end
                end
            end)
            task.wait(1)
        end
        v4Thread = nil
    end)
end
local function stopV4Loop()
    v4Thread = nil
end

Handlers.V3Mode = function(v)
    if v then startV3Loop() else stopV3Loop() end
    notify(v and "V3 Mode ON (every 30 s)" or "V3 Mode OFF")
end
Handlers.V4Mode = function(v)
    if v then startV4Loop() else stopV4Loop() end
    notify(v and "V4 Mode ON (watches race bar)" or "V4 Mode OFF")
end

local busoConn
Handlers.AutoBuso=function(v)
    if busoConn then busoConn:Disconnect();busoConn=nil end
    if not v then notify("Auto Buso OFF");return end
    busoConn=RunService.Heartbeat:Connect(function()
        if not Values.AutoBuso then busoConn:Disconnect();busoConn=nil;return end
        local char=player.Character;if not char then return end
        pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local commF   = remotes and remotes:FindFirstChild("CommF_")
            if commF and not char:FindFirstChild("HasBuso") then
                commF:InvokeServer("Buso")
            end
        end)
        local rs=game:GetService("ReplicatedStorage")
        for _,name in ipairs({"Buso","BusoHaki","Haki","Armament","AutoBuso"}) do
            local rem=rs:FindFirstChild(name,true)
            if rem and rem:IsA("RemoteEvent") then pcall(function() rem:FireServer(true) end);break end
        end
    end)
    notify("Auto Buso ON")
end

local kenConn
Handlers.AutoKen=function(v)
    if kenConn then kenConn:Disconnect();kenConn=nil end
    if not v then notify("Auto Ken OFF");return end
    notify("Auto Ken ON")
    kenConn=task.spawn(function()
        local CollectionService = game:GetService("CollectionService")
        while Values.AutoKen do
            task.wait(1)
            pcall(function()
                local char = player.Character
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                if not (char and hum and hum.Health > 0) then return end
                if char:FindFirstChild("KenDisabled") then return end
                if not CollectionService:HasTag(char, "Ken") then return end
                local Lighting2 = game:GetService("Lighting")
                local blur2     = Lighting2:FindFirstChild("Blur")
                if blur2 and blur2.Enabled then return end
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                local CommE   = remotes and remotes:FindFirstChild("CommE")
                if CommE and CommE:IsA("RemoteEvent") then
                    CommE:FireServer("Ken", true)
                end
            end)
        end
        kenConn = nil
    end)
end

local flyBody,flyConn,noclipConn
local function stopFly()
    if flyConn then flyConn:Disconnect();flyConn=nil end
    if noclipConn then noclipConn:Disconnect();noclipConn=nil end
    if flyBody then flyBody:Destroy();flyBody=nil end
    local char=player.Character
    if char then local hum=char:FindFirstChildOfClass("Humanoid");if hum then hum.PlatformStand=false end end
end
local function startFly()
    stopFly()
    local char=player.Character;if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart")
    local hum=char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end
    hum.PlatformStand=true
    flyBody=Instance.new("BodyVelocity");flyBody.Velocity=Vector3.zero
    flyBody.MaxForce=Vector3.new(1e5,1e5,1e5);flyBody.Parent=root
    local camShake=Instance.new("BodyGyro");camShake.MaxTorque=Vector3.new(1e5,1e5,1e5)
    camShake.P=1e4;camShake.Parent=root
    flyConn=RunService.RenderStepped:Connect(function()
        if not Values.FlyEnabled or not flyBody or not flyBody.Parent then stopFly();return end
        local spd=Values.FlySpeed or 80;local cam2=workspace.CurrentCamera;local dir=Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir+=cam2.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir-=cam2.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir-=cam2.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir+=cam2.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir+=Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir-=Vector3.new(0,1,0) end
        flyBody.Velocity=dir.Magnitude>0 and dir.Unit*spd or Vector3.zero
        camShake.CFrame=cam2.CFrame
    end)
    noclipConn=RunService.Stepped:Connect(function()
        if not Values.FlyNoclip then return end
        local char2=player.Character;if not char2 then return end
        for _,p in ipairs(char2:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end
    end)
end
Handlers.FlyEnabled=function(v) if v then startFly() else stopFly() end;notify(v and "Fly ON" or "Fly OFF") end
track(player.CharacterAdded:Connect(function() task.wait(0.5);if Values.FlyEnabled then startFly() end end))

local function getM1Range() return 500 end

local function collectM1Targets()
    local char   = player.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return {} end
    local targets = {}
    local myPos   = myRoot.Position

    local function scanFolder(folder, includeFlag)
        if not folder or not includeFlag then return end
        for _, model in ipairs(folder:GetChildren()) do
            if model == char then continue end
            local root = model:FindFirstChild("HumanoidRootPart")
            local hum  = model:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                if (root.Position - myPos).Magnitude < getM1Range() then
                    table.insert(targets, {
                        model = model,
                        root  = root,
                        head  = model:FindFirstChild("Head") or root,
                    })
                end
            end
        end
    end

    scanFolder(workspace:FindFirstChild("Enemies"),    Values.FastM1NPC)
    scanFolder(workspace:FindFirstChild("Characters"), Values.FastM1Player)

    if Values.FastM1Player then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum  = plr.Character:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0
                    and (root.Position - myPos).Magnitude < getM1Range() then
                    table.insert(targets, {
                        model = plr.Character,
                        root  = root,
                        head  = plr.Character:FindFirstChild("Head") or root,
                    })
                end
            end
        end
    end
    return targets
end

local BF_Net            = ReplicatedStorage:FindFirstChild("Modules") and
                          ReplicatedStorage.Modules:FindFirstChild("Net")
local BF_RegisterAttack = BF_Net and BF_Net:FindFirstChild("RE/RegisterAttack")
local BF_RegisterHit    = BF_Net and BF_Net:FindFirstChild("RE/RegisterHit")
local BF_RemoteSeed     = BF_Net and BF_Net:FindFirstChild("seed")
local BF_FoundRemote    = nil

task.spawn(function()
    local function checkChild(child)
        if child:IsA("RemoteEvent") and child:GetAttribute("Id") then
            BF_FoundRemote = child
        end
    end
    for _, folder in ipairs({
        ReplicatedStorage:FindFirstChild("Util"),
        ReplicatedStorage:FindFirstChild("Common"),
        ReplicatedStorage:FindFirstChild("Remotes"),
        ReplicatedStorage:FindFirstChild("Assets"),
        ReplicatedStorage:FindFirstChild("FX"),
    }) do
        if folder then
            for _, child in ipairs(folder:GetChildren()) do checkChild(child) end
            folder.ChildAdded:Connect(checkChild)
        end
    end
end)

local M1_RANGE = 500

local function collectM1Targets_BF()
    local char   = player.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return {} end
    local myPos   = myRoot.Position
    local targets = {}

    local selectedOnly = false
    if SA_SelectionMode == "Selected Player" and SA_CurrentTarget then
        selectedOnly = true
        local selChar = SA_CurrentTarget.Parent
        if selChar and selChar:IsA("Model") then
            local hum = selChar:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local head = selChar:FindFirstChild("Head") or SA_CurrentTarget
                table.insert(targets, {model=selChar, root=SA_CurrentTarget, head=head})
            end
        end
        return targets
    end

    local function scanFolder(folder, includeFlag)
        if not folder or not includeFlag then return end
        for _, model in ipairs(folder:GetChildren()) do
            if model == char then continue end
            local root = model:FindFirstChild("HumanoidRootPart")
            local hum  = model:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0
                and (root.Position - myPos).Magnitude < M1_RANGE then
                table.insert(targets, {
                    model = model,
                    root  = root,
                    head  = model:FindFirstChild("Head") or root,
                })
            end
        end
    end

    scanFolder(workspace:FindFirstChild("Enemies"),    Values.FastM1NPC)
    scanFolder(workspace:FindFirstChild("Characters"), Values.FastM1Player)

    if Values.FastM1Player then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum  = plr.Character:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0
                    and (root.Position - myPos).Magnitude < M1_RANGE then
                    local dup = false
                    for _, t in ipairs(targets) do
                        if t.model == plr.Character then dup=true break end
                    end
                    if not dup then
                        table.insert(targets, {
                            model = plr.Character,
                            root  = root,
                            head  = plr.Character:FindFirstChild("Head") or root,
                        })
                    end
                end
            end
        end
    end
    return targets
end

local fastM1Running = false
local function runFastM1()
    if fastM1Running then return end
    if not Values.FastM1 or (not Values.FastM1Player and not Values.FastM1NPC) then return end
    fastM1Running = true
    task.spawn(function()
        while Values.FastM1 and (Values.FastM1Player or Values.FastM1NPC) and gui.Parent do
            pcall(function()
                local targets = collectM1Targets_BF()
                if #targets == 0 then return end
                local main    = targets[1]
                local hitList = {}
                for _, t in ipairs(targets) do
                    table.insert(hitList, {t.model, t.root})
                end

                if BF_RegisterAttack and BF_RegisterHit then
                    BF_RegisterAttack:FireServer(0)
                    BF_RegisterHit:FireServer(main.head, hitList)
                end

                if Values.FastM1Mode2 and BF_FoundRemote then
                    pcall(function()
                        local seedVal = BF_RemoteSeed and BF_RemoteSeed:InvokeServer() or 1
                        local remId   = BF_FoundRemote:GetAttribute("Id")
                        local enc     = bit32.bxor(remId + 909090, seedVal * 2)
                        local rawName = "RE/RegisterHit"
                        local ts      = math.floor(workspace:GetServerTimeNow() / 10 % 10) + 1
                        local encName = string.gsub(rawName, ".", function(c)
                            return string.char(bit32.bxor(string.byte(c), ts))
                        end)
                        BF_FoundRemote:FireServer(encName, enc, main.head, hitList)
                    end)
                end

                if not BF_RegisterAttack then
                    local rs = ReplicatedStorage
                    for _, name in ipairs({"M1","Attack","BasicAttack","PunchEvent","Hit","Swing"}) do
                        local rem = rs:FindFirstChild(name, true)
                        if rem and rem:IsA("RemoteEvent") then
                            pcall(function() rem:FireServer(main.root) end)
                            break
                        end
                    end
                end
            end)
            task.wait(Values.FastM1Speed or 0.05)
        end
        fastM1Running = false
    end)
end
Handlers.FastM1       = function(v) fastM1Running=false; task.wait(0.05); runFastM1(); notify(v and "Fast M1 ON" or "Fast M1 OFF") end
Handlers.FastM1Player = function() fastM1Running=false; task.wait(0.05); runFastM1() end
Handlers.FastM1NPC    = function() fastM1Running=false; task.wait(0.05); runFastM1() end

local BF_ShootGunEvent = BF_Net and BF_Net:FindFirstChild("RE/ShootGunEvent")
local BF_Validator2    = ReplicatedStorage:FindFirstChild("Remotes") and
                         ReplicatedStorage.Remotes:FindFirstChild("Validator2")

local BF_ShootFunc  = nil
local BF_ShootIdx   = {}
local BF_DragonReady = false

task.spawn(function()
    while not BF_DragonReady do
        task.wait(1)
        pcall(function()
            local cc = require(ReplicatedStorage:WaitForChild("Controllers")
                               :WaitForChild("CombatController"))
            for _, v in ipairs(debug.getupvalues(cc.Attack)) do
                if type(v) == "function" then
                    for i, uv in ipairs(debug.getupvalues(v)) do
                        if uv == 727595 then
                            BF_ShootFunc = v
                            BF_ShootIdx = {u25=i-3,u21=i-2,u24=i-1,u20=i,u22=i+1,u23=i+2,u26=i+3}
                            BF_DragonReady = true
                            break
                        end
                    end
                    if BF_DragonReady then break end
                end
            end
        end)
    end
end)

local function fireDragonShot(targetPos, targetPart)
    if not BF_ShootFunc then return end
    pcall(function()
        local u20=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u20)
        local u21=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u21)
        local u22=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u22)
        local u23=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u23)
        local u24=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u24)
        local u25=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u25)
        local u26=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u26)
        local u79 = u25 * u21
        local u80 = (u24 * u21 + u25 * u20) % u22
        u80 = (u80 * u22 + u79) % u23
        u24 = math.floor(u80 / u22)
        u25 = u80 - u24 * u22
        u26 = u26 + 1
        debug.setupvalue(BF_ShootFunc,BF_ShootIdx.u24,u24)
        debug.setupvalue(BF_ShootFunc,BF_ShootIdx.u25,u25)
        debug.setupvalue(BF_ShootFunc,BF_ShootIdx.u26,u26)
        if BF_Validator2 then
            BF_Validator2:FireServer(math.floor(u80 / u23 * 16777215), u26)
        end
        if BF_ShootGunEvent then
            BF_ShootGunEvent:FireServer(targetPos, {targetPart})
        end
    end)
end

local function getGunTarget_BF()
    if SA_Enabled and SA_CurrentTarget then return SA_CurrentTarget end
    local myChar = player.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    local best, bestDist = nil, M1_RANGE

    if Values.GunM1NPC then
        for _, folder in ipairs({workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("SeaBeasts")}) do
            if folder then
                for _, npc in ipairs(folder:GetChildren()) do
                    local root = npc:FindFirstChild("HumanoidRootPart")
                    local hum  = npc:FindFirstChildOfClass("Humanoid")
                    if root and hum and hum.Health > 0 then
                        local d = (root.Position - myRoot.Position).Magnitude
                        if d < bestDist then bestDist=d; best=root end
                    end
                end
            end
        end
    end
    if Values.GunM1Player then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum  = plr.Character:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0 then
                    local d = (root.Position - myRoot.Position).Magnitude
                    if d < bestDist then bestDist=d; best=root end
                end
            end
        end
    end
    return best
end

local gunM1Running = false
local function runGunM1()
    if gunM1Running then return end
    if not Values.GunM1 or (not Values.GunM1Player and not Values.GunM1NPC) then return end
    gunM1Running = true
    task.spawn(function()
        while Values.GunM1 and (Values.GunM1Player or Values.GunM1NPC) and gui.Parent do
            pcall(function()
                local targetPart = getGunTarget_BF()
                if not targetPart then return end
                local targetPos  = targetPart.Position

                local char = player.Character
                if not char then return end

                local currentTool = char:FindFirstChildOfClass("Tool")
                local isDragon    = currentTool and currentTool.Name == "Dragonstorm"

                if isDragon and BF_DragonReady then
                    fireDragonShot(targetPos, targetPart)
                elseif BF_ShootGunEvent and BF_Validator2 then
                    BF_Validator2:FireServer(math.random(1, 16777215), math.random(1, 999))
                    BF_ShootGunEvent:FireServer(targetPos, {targetPart})
                else
                    local rs = ReplicatedStorage
                    for _, name in ipairs({"Shoot","Fire","GunFire","BulletFire","ShootEvent","ShootGunEvent"}) do
                        local rem = rs:FindFirstChild(name, true)
                        if rem and rem:IsA("RemoteEvent") then
                            pcall(function() rem:FireServer(targetPos, {targetPart}) end)
                            break
                        end
                    end
                end
            end)
            task.wait(Values.GunM1Speed or 0.1)
        end
        gunM1Running = false
    end)
end
Handlers.GunM1       = function(v) gunM1Running=false; task.wait(0.05); runGunM1(); notify(v and "Gun M1 ON" or "Gun M1 OFF") end
Handlers.GunM1Player = function() gunM1Running=false; task.wait(0.05); runGunM1() end
Handlers.GunM1NPC    = function() gunM1Running=false; task.wait(0.05); runGunM1() end

local killCard=card(settingsPage,6,154,576,110,"Kill VoidX",nil,"ring")
label(killCard,"Closes the menu and stops its tasks. Run the script again to get it back.",14,38,540,18,12,SUB)
local killButton=button(killCard,"Kill UI",14,66,180,30,Color3.fromRGB(40,20,30))
killButton.TextColor3=RED
local killed,confirming=false,false
local function killUI()
    if killed then return end;killed=true
    local remote=ReplicatedStorage:FindFirstChild("MenuMovement")
    if remote then remote:FireServer("release") end
    for _,connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections);table.clear(Handlers)
    activeSlider,activeKnob,dragStart=nil,nil,nil
    workspace.CurrentCamera.FieldOfView=normalFOV
    blur:Destroy();restoreWorld();fovGui:Destroy()
    SA_FOVCircle:Remove();SA_Tracer:Remove()
    gui:Destroy()
end
killButton.Activated:Connect(function()
    if confirming then killUI();return end
    confirming=true;killButton.Text="Click again to confirm"
    task.delay(3,function() confirming=false;killButton.Text="Kill UI" end)
end)

local function showServerCard()
    local MarketplaceService=game:GetService("MarketplaceService")
    local pop=frame(gui,0,0,260,126,CARD,10)
    pop.AnchorPoint=Vector2.new(1,0)
    pop.Position=UDim2.new(1,-14,0,-140)
    new("UIStroke",{Color=ACCENT,Thickness=1},pop)
    label(pop,"VoidX",14,8,160,20,15,TEXT,true)
    local counter=label(pop,"5s",206,8,40,20,12,SUB,true)
    counter.TextXAlignment=Enum.TextXAlignment.Right
    local nameLabel=label(pop,"Game: loading...",14,34,232,18)
    nameLabel.TextTruncate=Enum.TextTruncate.AtEnd
    local countLabel=label(pop,"",14,56,232,18)
    local countryLabel=label(pop,"Country: loading...",14,78,232,18)
    countryLabel.TextTruncate=Enum.TextTruncate.AtEnd
    local barBack=frame(pop,14,108,232,4,OFF,2)
    local barr=frame(barBack,0,0,232,4,ACCENT,2)
    task.spawn(function()
        local ok,info=pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
        nameLabel.Text="Game: "..((ok and info and info.Name) or game.Name)
    end)
    TweenService:Create(pop,TweenInfo.new(0.4,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
        {Position=UDim2.new(1,-14,0,36)}):Play()
    TweenService:Create(barr,TweenInfo.new(5,Enum.EasingStyle.Linear),{Size=UDim2.fromOffset(0,4)}):Play()
    task.spawn(function()
        for seconds=5,1,-1 do
            counter.Text=seconds.."s"
            countLabel.Text="Players: "..#Players:GetPlayers().." / "..Players.MaxPlayers
            local country=game:GetService("ReplicatedStorage"):GetAttribute("VoidXCountry")
            countryLabel.Text="Country: "..(country or "loading...")
            task.wait(1)
        end
        TweenService:Create(pop,TweenInfo.new(0.3),{Position=UDim2.new(1,-14,0,-140)}):Play()
        task.wait(0.35);pop:Destroy()
    end)
end

local function animateDots()
    local t=0
    task.spawn(function()
        while loaderFrame.Visible do
            t=t+task.wait(0.05)
            for i,d in ipairs(dots) do
                local phase=(t*2.5 - (i-1)*0.4) % (math.pi*2)
                local s=10 + math.max(0, math.sin(phase))*14
                d.Size=UDim2.fromOffset(s,s)
                d.AnchorPoint=Vector2.new(0.5,0.5)
                local alpha=math.max(0.2, math.sin(phase))
                d.BackgroundColor3=ACCENT:Lerp(Color3.new(1,1,1),alpha*0.3)
            end
        end
    end)
end

local function runLoader(isMobile)
    IS_MOBILE = isMobile
    chooserFrame.Visible=false
    loaderFrame.Visible=true
    animateDots()

    local function setProgress(pct)
        loaderSub.Text="Loading... "..math.floor(pct).."%"
        barFill.Size=UDim2.new(pct/100,0,1,0)
    end

    local steps={{0,30,0.6},{30,70,0.9},{70,90,0.5},{90,99,0.7}}
    for _,seg in ipairs(steps) do
        local startP,endP,dur=seg[1],seg[2],seg[3]
        local t0=tick()
        while true do
            local elapsed=(tick()-t0)/dur
            if elapsed>=1 then setProgress(endP);break end
            setProgress(startP+(endP-startP)*elapsed)
            task.wait(0.03)
        end
    end

    task.wait(0.3)
    loaderFrame.Visible=false

    if isMobile then
        window.Size = UDim2.fromOffset(340, 560)
        window.Position = UDim2.fromScale(0.5, 0.5)

        for name, tab in pairs(tabs) do
            tab.Size = UDim2.fromOffset(60, 28)
            tab.BackgroundTransparency = 1
        end
        local tabOrder = {"Combat","Visuals","Misc","Movement","Settings"}
        for i, name in ipairs(tabOrder) do
            local t = tabs[name]
            if t then
                t.Position = UDim2.fromOffset(4 + (i-1)*66, 36)
                t.Size = UDim2.fromOffset(60, 26)
                for _, child in ipairs(t:GetChildren()) do
                    if child:IsA("TextLabel") then child.Visible = false end
                end
            end
        end

        for _, p in pairs(pages) do
            p.Position = UDim2.fromOffset(4, 68)
            p.Size = UDim2.fromOffset(332, 484)
            for _, child in ipairs(p:GetChildren()) do
                if child:IsA("ScrollingFrame") then
                    child.Size = UDim2.fromOffset(332, 440)
                    child.Position = UDim2.fromOffset(0, 44)
                    for _, card2 in ipairs(child:GetChildren()) do
                        if card2:IsA("Frame") then
                            local cw = card2.Size.X.Offset
                            if cw > 320 then
                                card2.Size = UDim2.fromOffset(320, card2.Size.Y.Offset)
                            elseif cw > 160 then
                                if card2.Position.X.Offset > 160 then
                                    card2.Position = UDim2.fromOffset(
                                        4,
                                        card2.Position.Y.Offset + 270)
                                else
                                    card2.Position = UDim2.fromOffset(4, card2.Position.Y.Offset)
                                end
                                card2.Size = UDim2.fromOffset(320, card2.Size.Y.Offset)
                            end
                        end
                    end
                elseif child:IsA("Frame") then
                    if child.Size.X.Offset > 320 then
                        child.Size = UDim2.fromOffset(320, child.Size.Y.Offset)
                    end
                end
            end
        end

        buildMobileToggle()
        applyInterface()
        selectPage("Combat")
        showServerCard()
        return
    end
    window.Visible=true
    applyInterface()
    selectPage("Combat")
    showServerCard()
end

local ESP_Objects = {}
local ESP_RainbowHue = 0

local function espColor(model)
    if Values.Rainbow then
        return Color3.fromHSV(ESP_RainbowHue, 1, 1)
    end
    return Color3.fromHSV(Values.ESPColor or 0.4, 0.9, 1)
end

local function createESP(model, isPlayer)
    if ESP_Objects[model] then return end
    local d = { isPlayer = isPlayer, lines = {} }

    if Values["ESP_Box"] then
        d.boxLines = {}
        for i = 1, 4 do
            local l = Drawing.new("Line")
            l.Thickness = 1.5; l.Visible = false
            table.insert(d.boxLines, l)
        end
    end

    d.skelLines = {}
    local SKEL_PAIRS = {
        {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
        {"LowerTorso","LeftUpperLeg"},{"LowerTorso","RightUpperLeg"},
        {"LeftUpperLeg","LeftLowerLeg"},{"RightUpperLeg","RightLowerLeg"},
        {"UpperTorso","LeftUpperArm"},{"UpperTorso","RightUpperArm"},
    }
    d.skelPairs = SKEL_PAIRS
    for i = 1, #SKEL_PAIRS do
        local l = Drawing.new("Line")
        l.Thickness = 1; l.Visible = false
        table.insert(d.skelLines, l)
    end

    d.hpBG   = Drawing.new("Line"); d.hpBG.Thickness = 4;   d.hpBG.Visible   = false; d.hpBG.Color   = Color3.fromRGB(20,20,20)
    d.hpFill = Drawing.new("Line"); d.hpFill.Thickness = 3;  d.hpFill.Visible = false

    d.arBG   = Drawing.new("Line"); d.arBG.Thickness = 4;   d.arBG.Visible   = false; d.arBG.Color   = Color3.fromRGB(20,20,20)
    d.arFill = Drawing.new("Line"); d.arFill.Thickness = 3;  d.arFill.Visible = false; d.arFill.Color = Color3.fromRGB(100,180,255)

    d.nameLabel        = Drawing.new("Text")
    d.nameLabel.Size   = 13; d.nameLabel.Center = true
    d.nameLabel.Outline= true; d.nameLabel.Visible = false

    d.distLabel        = Drawing.new("Text")
    d.distLabel.Size   = 11; d.distLabel.Center = true
    d.distLabel.Outline= true; d.distLabel.Visible = false

    d.snapLine           = Drawing.new("Line")
    d.snapLine.Thickness = 1; d.snapLine.Visible = false

    d.chamA = Drawing.new("Triangle"); d.chamA.Filled = true; d.chamA.Visible = false; d.chamA.Transparency = 0.6
    d.chamB = Drawing.new("Triangle"); d.chamB.Filled = true; d.chamB.Visible = false; d.chamB.Transparency = 0.6

    d.glowLines = {}
    for i = 1, 4 do
        local l = Drawing.new("Line"); l.Thickness = 6; l.Visible = false; l.Transparency = 0.6
        table.insert(d.glowLines, l)
    end

    ESP_Objects[model] = d
end

local function removeESP(model)
    local d = ESP_Objects[model]
    if not d then return end
    local function rem(obj) if obj then pcall(function() obj:Remove() end) end end
    if d.boxLines then for _,l in ipairs(d.boxLines) do rem(l) end end
    for _,l in ipairs(d.skelLines) do rem(l) end
    rem(d.hpBG); rem(d.hpFill); rem(d.arBG); rem(d.arFill)
    rem(d.nameLabel); rem(d.distLabel); rem(d.snapLine)
    rem(d.chamA); rem(d.chamB)
    for _,l in ipairs(d.glowLines) do rem(l) end
    ESP_Objects[model] = nil
end

local function getScreenBounds(char)
    local cam = workspace.CurrentCamera
    local parts = {"HumanoidRootPart","Head","UpperTorso","LowerTorso","LeftUpperArm","RightUpperArm","LeftUpperLeg","RightUpperLeg"}
    local minX,minY,maxX,maxY = math.huge,math.huge,-math.huge,-math.huge
    local visible = false
    for _,name in ipairs(parts) do
        local p = char:FindFirstChild(name)
        if p then
            local sp, onScreen = cam:WorldToViewportPoint(p.Position)
            if onScreen then
                visible = true
                minX = math.min(minX, sp.X)
                minY = math.min(minY, sp.Y)
                maxX = math.max(maxX, sp.X)
                maxY = math.max(maxY, sp.Y)
            end
        end
    end
    if not visible then return nil end
    minY = minY - 10; maxY = maxY + 4
    return minX, minY, maxX, maxY
end

local function getPartScreenPos(char, partName)
    local p = char:FindFirstChild(partName)
    if not p then return nil end
    local sp, onScreen = workspace.CurrentCamera:WorldToViewportPoint(p.Position)
    if not onScreen then return nil end
    return Vector2.new(sp.X, sp.Y)
end

local NPC_FOLDERS = {"Enemies","NPCs","Bosses","Mobs","Monsters","Alive","Entities","Characters"}

RunService.RenderStepped:Connect(function(dt)
    if Values.Rainbow then
        ESP_RainbowHue = (ESP_RainbowHue + dt * 0.3) % 1
    end

    local espOn  = Values.ESP
    local myChar = player.Character
    local myHRP  = myChar and myChar:FindFirstChild("HumanoidRootPart")

    local targets = {}

    if espOn then

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local char = plr.Character
                local hum  = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local dist = myHRP and math.floor((myHRP.Position - (char:FindFirstChild("HumanoidRootPart") and char.HumanoidRootPart.Position or myHRP.Position)).Magnitude) or 0
                    table.insert(targets, {model=char, isPlayer=true, hum=hum, name=plr.Name, dist=dist})
                end
            end
        end

    end

    local activeModels = {}
    for _, t in ipairs(targets) do activeModels[t.model] = true end

    local toRemove = {}
    for model in pairs(ESP_Objects) do
        if not activeModels[model] then table.insert(toRemove, model) end
    end
    for _, model in ipairs(toRemove) do removeESP(model) end

    if not espOn then
        local allModels = {}
        for model in pairs(ESP_Objects) do table.insert(allModels, model) end
        for _, model in ipairs(allModels) do removeESP(model) end
        return
    end

    for _, t in ipairs(targets) do
        local char  = t.model
        local hum   = t.hum
        local name  = t.name
        local dist  = t.dist

        createESP(char, t.isPlayer)
        local d = ESP_Objects[char]
        if not d then continue end

        local col    = espColor(char)
        local bx1,by1,bx2,by2 = getScreenBounds(char)
        if not bx1 then
            if d.boxLines then for _,l in ipairs(d.boxLines) do l.Visible=false end end
            for _,l in ipairs(d.skelLines) do l.Visible=false end
            d.hpBG.Visible=false; d.hpFill.Visible=false
            d.arBG.Visible=false; d.arFill.Visible=false
            d.nameLabel.Visible=false; d.distLabel.Visible=false
            d.snapLine.Visible=false
            d.chamA.Visible=false; d.chamB.Visible=false
            for _,l in ipairs(d.glowLines) do l.Visible=false end
            continue
        end

        local tl = Vector2.new(bx1, by1)
        local tr = Vector2.new(bx2, by1)
        local bl = Vector2.new(bx1, by2)
        local br = Vector2.new(bx2, by2)
        local mid = Vector2.new((bx1+bx2)/2, (by1+by2)/2)
        local screenH = by2 - by1

        if Values["ESP_Box"] and d.boxLines then
            local pairs2 = {{tl,tr},{tr,br},{br,bl},{bl,tl}}
            local bthick = Values["ESP_BoxThick"] or 1.5
            for i,pr in ipairs(pairs2) do
                d.boxLines[i].From = pr[1]; d.boxLines[i].To = pr[2]
                d.boxLines[i].Color = col; d.boxLines[i].Thickness = bthick
                d.boxLines[i].Visible = true
            end
        elseif d.boxLines then
            for _,l in ipairs(d.boxLines) do l.Visible=false end
        end

        if Values["ESP_Glow"] then
            local pad = 4
            local gtl = tl - Vector2.new(pad,pad); local gtr = tr + Vector2.new(pad,-pad)
            local gbl = bl + Vector2.new(-pad,pad); local gbr = br + Vector2.new(pad,pad)
            local gp = {{gtl,gtr},{gtr,gbr},{gbr,gbl},{gbl,gtl}}
            for i,pr in ipairs(gp) do
                d.glowLines[i].From=pr[1]; d.glowLines[i].To=pr[2]
                d.glowLines[i].Color=col; d.glowLines[i].Visible=true
            end
        else
            for _,l in ipairs(d.glowLines) do l.Visible=false end
        end

        if Values["ESP_Chams"] then
            d.chamA.PointA=tl; d.chamA.PointB=tr; d.chamA.PointC=br
            d.chamA.Color=col; d.chamA.Visible=true
            d.chamB.PointA=tl; d.chamB.PointB=br; d.chamB.PointC=bl
            d.chamB.Color=col; d.chamB.Visible=true
        else
            d.chamA.Visible=false; d.chamB.Visible=false
        end

        if Values["ESP_Skeleton"] then
            for i,pair in ipairs(d.skelPairs) do
                local a = getPartScreenPos(char, pair[1])
                local b = getPartScreenPos(char, pair[2])
                if a and b then
                    d.skelLines[i].From=a; d.skelLines[i].To=b
                    d.skelLines[i].Color=col; d.skelLines[i].Visible=true
                else
                    d.skelLines[i].Visible=false
                end
            end
        else
            for _,l in ipairs(d.skelLines) do l.Visible=false end
        end

        if Values["ESP_HP Bar"] then
            local hp    = math.clamp(hum.Health / math.max(hum.MaxHealth,1), 0, 1)
            local hpTh  = Values["ESP_HPBarThick"] or 4
            local barX  = bx1 - 6
            d.hpBG.Thickness  = hpTh + 1
            d.hpFill.Thickness= hpTh
            d.hpBG.From   = Vector2.new(barX, by1); d.hpBG.To = Vector2.new(barX, by2)
            d.hpBG.Visible = true
            local fillY = by2 - screenH * hp
            d.hpFill.From  = Vector2.new(barX, fillY); d.hpFill.To = Vector2.new(barX, by2)
            d.hpFill.Color = Color3.fromRGB(math.floor(255*(1-hp)), math.floor(255*hp), 60)
            d.hpFill.Visible = true
        else
            d.hpBG.Visible=false; d.hpFill.Visible=false
        end

        if Values["ESP_Armor Bar"] then
            local armor = 0
            pcall(function()
                local armorVal = char:FindFirstChild("Armor") or char:FindFirstChild("Defence") or char:FindFirstChild("Block")
                if armorVal then armor = math.clamp((armorVal.Value or 0)/100, 0, 1) end
            end)
            local barX = bx2 + 6
            d.arBG.From   = Vector2.new(barX, by1); d.arBG.To = Vector2.new(barX, by2)
            d.arBG.Visible = true
            local fillY = by2 - screenH * armor
            d.arFill.From  = Vector2.new(barX, fillY); d.arFill.To = Vector2.new(barX, by2)
            d.arFill.Visible = true
        else
            d.arBG.Visible=false; d.arFill.Visible=false
        end

        if Values["ESP_Name"] then
            d.nameLabel.Text     = name
            d.nameLabel.Size     = Values["ESP_NameSize"] or 13
            d.nameLabel.Position = Vector2.new((bx1+bx2)/2, by1 - 16)
            d.nameLabel.Color    = col
            d.nameLabel.Visible  = true
        else
            d.nameLabel.Visible = false
        end

        if Values["ESP_Distance"] then
            d.distLabel.Text     = dist.."m"
            d.distLabel.Size     = Values["ESP_DistSize"] or 11
            d.distLabel.Position = Vector2.new((bx1+bx2)/2, by2 + 2)
            d.distLabel.Color    = SUB
            d.distLabel.Visible  = true
        else
            d.distLabel.Visible = false
        end

        if Values["ESP_Snaplines"] then
            local vp     = workspace.CurrentCamera.ViewportSize
            local anchor = Values["ESP_SnapAnchor"] or "Bottom"
            local fromY
            if anchor == "Top" then
                fromY = 0
            elseif anchor == "Center" then
                fromY = vp.Y / 2
            else
                fromY = vp.Y
            end
            d.snapLine.Thickness = Values["ESP_SnapThick"] or 1
            d.snapLine.From      = Vector2.new(vp.X/2, fromY)
            d.snapLine.To        = Vector2.new((bx1+bx2)/2, by2)
            d.snapLine.Color     = col
            d.snapLine.Visible   = true
        else
            d.snapLine.Visible = false
        end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    if plr.Character then removeESP(plr.Character) end
end)
Players.PlayerAdded:Connect(function(plr)
    plr.CharacterRemoving:Connect(function(char)
        removeESP(char)
    end)
end)
for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= player then
        plr.CharacterRemoving:Connect(function(char) removeESP(char) end)
    end
end

Handlers.ESP = function(v)
    if not v then
        local all = {}
        for model in pairs(ESP_Objects) do table.insert(all, model) end
        for _, model in ipairs(all) do removeESP(model) end
    end
end

mobBtn.Activated:Connect(function()
    if chooserDone then return end;chooserDone=true
    task.spawn(runLoader, true)
end)
pcBtn.Activated:Connect(function()
    if chooserDone then return end;chooserDone=true
    task.spawn(runLoader, false)
end)

task.spawn(function()
    task.wait(0.5)
    if not chooserDone then
        chooserDone = true
        runLoader(false)
    end
end)local Players        = game:GetService("Players")
local UIS            = game:GetService("UserInputService")
local TweenService   = game:GetService("TweenService")
local RunService     = game:GetService("RunService")
local Lighting       = game:GetService("Lighting")
local Stats          = game:GetService("Stats")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local BG    = Color3.fromRGB(12, 16, 26)
local CARD  = Color3.fromRGB(17, 22, 35)
local FIELD = Color3.fromRGB(24, 30, 46)
local ACCENT= Color3.fromRGB(66, 72, 232)
local TEXT  = Color3.fromRGB(232, 236, 248)
local SUB   = Color3.fromRGB(150, 160, 188)
local OFF   = Color3.fromRGB(34, 40, 56)
local KNOB  = Color3.fromRGB(160, 170, 255)
local RED   = Color3.fromRGB(240, 70, 80)

local THEME_NAMES = {"Dark","Void","Midnight","Ocean","Crimson","Emerald","Sunset","Sakura","Gold","Cyber","Light"}
local SKY_PHOTOS = {
    ["My Photo 1"] = {},
    ["My Photo 2"] = {},
    ["My Photo 3"] = {},
}
local SKY_NAMES = {"Game Default","Day","Dawn","Sunset","Night","Starry Night",
    "My Photo 1","My Photo 2","My Photo 3","Custom ID"}

local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local THEMES = {
    Dark     = {BG, CARD, FIELD, ACCENT, TEXT, SUB, OFF, KNOB},
    Void     = {rgb(10,7,18),rgb(19,13,32),rgb(30,21,49),rgb(139,61,255),rgb(240,234,255),rgb(164,148,196),rgb(43,31,66),rgb(190,150,255)},
    Midnight = {rgb(3,4,9),rgb(9,11,20),rgb(16,19,32),rgb(48,92,220),rgb(222,228,244),rgb(128,138,166),rgb(26,31,48),rgb(130,165,255)},
    Ocean    = {rgb(6,20,30),rgb(10,31,44),rgb(16,44,60),rgb(0,145,190),rgb(224,246,252),rgb(130,175,190),rgb(24,60,78),rgb(110,220,245)},
    Crimson  = {rgb(20,8,11),rgb(32,13,18),rgb(48,20,27),rgb(205,35,65),rgb(253,234,238),rgb(190,145,153),rgb(66,29,38),rgb(255,125,145)},
    Emerald  = {rgb(7,19,14),rgb(12,31,23),rgb(19,45,34),rgb(18,155,100),rgb(228,250,240),rgb(137,180,162),rgb(28,62,47),rgb(100,230,170)},
    Sunset   = {rgb(24,13,16),rgb(39,21,24),rgb(55,31,32),rgb(232,98,38),rgb(255,240,230),rgb(199,162,145),rgb(74,43,41),rgb(255,175,110)},
    Sakura   = {rgb(28,15,25),rgb(43,24,38),rgb(60,35,53),rgb(224,82,150),rgb(255,235,246),rgb(202,158,185),rgb(79,47,69),rgb(255,160,205)},
    Gold     = {rgb(17,15,9),rgb(29,25,15),rgb(43,37,23),rgb(171,128,20),rgb(252,245,224),rgb(181,167,128),rgb(60,52,33),rgb(246,205,85)},
    Cyber    = {rgb(7,7,14),rgb(15,14,28),rgb(25,23,45),rgb(215,0,175),rgb(215,255,252),rgb(80,200,205),rgb(38,35,68),rgb(0,240,230)},
    Light    = {rgb(236,239,246),rgb(252,253,255),rgb(222,227,238),rgb(90,100,238),rgb(28,33,50),rgb(92,101,128),rgb(190,197,214),rgb(66,72,200)},
}

local Camera = workspace.CurrentCamera

local SA_PlayerTargeting = false
local SA_NPCTargeting    = false
local SA_Enabled         = false
local SA_ShowFOV         = true
local SA_FOVRadius       = 150
local SA_MaxRange        = 2000
local SA_CurrentTarget   = nil

local SA_FOVCircle = Drawing.new("Circle")
SA_FOVCircle.Color      = Color3.fromRGB(255, 230, 0)
SA_FOVCircle.Thickness  = 2
SA_FOVCircle.NumSides   = 60
SA_FOVCircle.Radius     = SA_FOVRadius
SA_FOVCircle.Filled     = false
SA_FOVCircle.Visible    = false

local SA_Tracer = Drawing.new("Line")
SA_Tracer.Color        = Color3.fromRGB(0, 255, 200)
SA_Tracer.Thickness    = 1.5
SA_Tracer.Transparency = 0.8
SA_Tracer.Visible      = false

local function SA_IsAlive(char)
    if not char then return false end
    local h = char:FindFirstChildOfClass("Humanoid")
    return h and h.Health and h.Health > 0
end

local SA_SelectionMode = "Closest to Crosshair"

local function SA_GetOriginXY()
    local sz = Camera.ViewportSize
    local mode = SA_SelectionMode
    if mode == "Screen Center" then
        return sz.X/2, sz.Y/2
    elseif mode == "Closest to Player" then
        local myHRP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if myHRP then
            local sp, onScreen = Camera:WorldToScreenPoint(myHRP.Position)
            if onScreen then return sp.X, sp.Y end
        end
        return sz.X/2, sz.Y/2
    else
        return sz.X/2, sz.Y/2
    end
end

local function SA_GetClosestInFOV()
    local sz = Camera.ViewportSize
    local cx, cy = SA_GetOriginXY()
    local closest, closestDist = nil, SA_FOVRadius

    if SA_PlayerTargeting then
        for _, plr in pairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character and SA_IsAlive(plr.Character) then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local myHRP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                    local worldDist = myHRP and (myHRP.Position - hrp.Position).Magnitude or 9999
                    if worldDist <= SA_MaxRange then
                        local sp, vis = Camera:WorldToScreenPoint(hrp.Position)
                        if vis then
                            local d = math.sqrt((sp.X-cx)^2+(sp.Y-cy)^2)
                            if d < closestDist then closestDist=d; closest=hrp end
                        end
                    end
                end
            end
        end
    end

    if SA_NPCTargeting then
        local SA_NPC_FOLDERS = {"Enemies","NPCs","Bosses","Mobs","Monsters","Alive","Entities","Characters"}
        local scannedSA = {}
        for _, folderName in ipairs(SA_NPC_FOLDERS) do
            local folder = workspace:FindFirstChild(folderName)
            if folder and not scannedSA[folder] then
                scannedSA[folder] = true
                for _, npc in pairs(folder:GetChildren()) do
                    local hrp = npc:FindFirstChild("HumanoidRootPart")
                    local hum = npc:FindFirstChild("Humanoid")
                    if hrp and hum and hum.Health > 0 then
                        local myHRP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                        local worldDist = myHRP and (myHRP.Position - hrp.Position).Magnitude or 9999
                        if worldDist <= SA_MaxRange then
                            local sp, vis = Camera:WorldToScreenPoint(hrp.Position)
                            if vis then
                                local d = math.sqrt((sp.X-cx)^2+(sp.Y-cy)^2)
                                if d < closestDist then closestDist=d; closest=hrp end
                            end
                        end
                    end
                end
            end
        end
    end

    return closest
end

task.spawn(function()
    while true do
        task.wait()
        if SA_PlayerTargeting or SA_NPCTargeting then
            SA_CurrentTarget = SA_GetClosestInFOV()
        else
            SA_CurrentTarget = nil
        end
    end
end)

RunService.RenderStepped:Connect(function()
    local sz = Camera.ViewportSize
    SA_FOVCircle.Position = Vector2.new(sz.X/2, sz.Y/2)
    SA_FOVCircle.Radius   = SA_FOVRadius
    SA_FOVCircle.Visible  = SA_ShowFOV and SA_Enabled

    if SA_CurrentTarget and SA_Enabled then
        local sp, vis = Camera:WorldToScreenPoint(SA_CurrentTarget.Position)
        if vis then
            SA_Tracer.From    = Vector2.new(sz.X/2, sz.Y/2)
            SA_Tracer.To      = Vector2.new(sp.X, sp.Y)
            SA_Tracer.Visible = true
        else
            SA_Tracer.Visible = false
        end
    else
        SA_Tracer.Visible = false
    end
end)

local _gmt = getrawmetatable(game)
local _oldNC = _gmt.__namecall
setreadonly(_gmt, false)
_gmt.__namecall = newcclosure(function(self, ...)
    local method = getnamecallmethod()
    local args   = {...}
    if SA_Enabled and SA_CurrentTarget and (method == "FireServer" or method == "InvokeServer") then
        for i, v in pairs(args) do
            if typeof(v) == "Vector3" then
                args[i] = SA_CurrentTarget.Position
            elseif typeof(v) == "CFrame" then
                args[i] = CFrame.new(args[i].Position, SA_CurrentTarget.Position)
            end
        end
    end
    return _oldNC(self, unpack(args))
end)
setreadonly(_gmt, true)

local Values, Defaults, Setters, Handlers = {}, {}, {}, {}
local toggleKeys = {}
local connections = {}
local function track(c) table.insert(connections, c) end
local backgrounds = {}
local animSpeed   = 1
local menuKey     = Enum.KeyCode.RightShift
local IS_MOBILE   = false

local function new(class, props, parent)
    local o = Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent = parent
    return o
end
local function corner(o,r) new("UICorner",{CornerRadius=UDim.new(0,r or 6)},o) end
local function frame(parent,x,y,w,h,color,r)
    local f = new("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundColor3=color or CARD, BackgroundTransparency=color and 0 or 1, BorderSizePixel=0},parent)
    if r then corner(f,r) end
    return f
end
local function label(parent,text,x,y,w,h,size,color,bold)
    return new("TextLabel",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundTransparency=1,Text=text,TextSize=size or 12,TextColor3=color or TEXT,
        TextXAlignment=Enum.TextXAlignment.Left,
        Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium},parent)
end
local function button(parent,text,x,y,w,h,color)
    local b = new("TextButton",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BorderSizePixel=0,BackgroundColor3=color or FIELD,
        BackgroundTransparency=color and 0 or 1,AutoButtonColor=false,
        Text=text,TextSize=12,TextColor3=TEXT,Font=Enum.Font.GothamMedium},parent)
    corner(b,6)
    return b
end
local function tween(o,props)
    if animSpeed<=0 then
        for k,v in pairs(props) do o[k]=v end
    else
        TweenService:Create(o,TweenInfo.new(0.15/animSpeed),props):Play()
    end
end
local function register(key,default,apply)
    Defaults[key]=default
    local function set(v)
        Values[key]=v
        apply(v)
        if Handlers[key] then Handlers[key](v) end
    end
    Setters[key]=set
    set(default)
    return set
end
local function icon(parent,kind,x,y,color)
    local f=frame(parent,x,y,16,16)
    local function dot(px,py,w,h,r) return frame(f,px,py,w,h,color,r) end
    local function ring(px,py,w,h)
        local r=frame(f,px,py,w,h,nil,20)
        new("UIStroke",{Color=color,Thickness=2},r)
    end
    if kind=="target" then
        ring(2,2,12,12);dot(7,0,2,5);dot(7,11,2,5);dot(0,7,5,2);dot(11,7,5,2)
    elseif kind=="eye" then
        ring(1,4,14,8);dot(5,5,6,6,6)
    elseif kind=="gear" then
        for i=0,3 do dot(6,0,4,16,1).Rotation=i*45 end
        dot(3,3,10,10,10);frame(f,6,6,4,4,BG,4)
    elseif kind=="run" then
        dot(9,0,4,4,4);dot(7,4,3,7,2).Rotation=25
        dot(3,11,7,2,2).Rotation=-35;dot(8,11,2,6,2).Rotation=-30;dot(8,6,7,2,2).Rotation=20
    else
        ring(2,2,12,12);dot(6,6,4,4,4)
    end
    return f
end

local gui = new("ScreenGui",{Name="VoidX",ResetOnSpawn=false,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling,IgnoreGuiInset=true},
    player:WaitForChild("PlayerGui"))

local chooserDone = false
local chooserFrame = new("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(360,220),
    BackgroundColor3=BG,BorderSizePixel=0,ZIndex=100},gui)
corner(chooserFrame,14)
new("UIStroke",{Color=ACCENT,Thickness=2},chooserFrame)

label(chooserFrame,"VoidX",20,16,200,32,22,TEXT,true)
label(chooserFrame,"Choose your platform to continue",20,50,320,18,13,SUB,false)

local mobBtn = new("TextButton",{
    Position=UDim2.fromOffset(20,84),Size=UDim2.fromOffset(148,66),
    BackgroundColor3=FIELD,BorderSizePixel=0,Text="",ZIndex=101},chooserFrame)
corner(mobBtn,10)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.4},mobBtn)
label(mobBtn,"📱",14,8,32,32,24,TEXT)
label(mobBtn,"Mobile",52,10,90,20,14,TEXT,true)
label(mobBtn,"Touch controls",52,32,110,16,10,SUB)

local pcBtn = new("TextButton",{
    Position=UDim2.fromOffset(192,84),Size=UDim2.fromOffset(148,66),
    BackgroundColor3=FIELD,BorderSizePixel=0,Text="",ZIndex=101},chooserFrame)
corner(pcBtn,10)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.4},pcBtn)
label(pcBtn,"🖥",14,8,32,32,24,TEXT)
label(pcBtn,"PC / Console",52,10,110,20,14,TEXT,true)
label(pcBtn,"Keyboard & mouse",52,32,120,16,10,SUB)

local loaderFrame = new("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(340,180),
    BackgroundColor3=BG,BorderSizePixel=0,ZIndex=100,Visible=false},gui)
corner(loaderFrame,14)
new("UIStroke",{Color=ACCENT,Thickness=2},loaderFrame)

label(loaderFrame,"VoidX",20,18,200,28,20,TEXT,true)
local loaderSub = label(loaderFrame,"Loading... 0%",20,52,300,20,13,SUB)

local barBG = frame(loaderFrame,20,78,300,6,OFF,3)
local barFill= frame(barBG,0,0,0,6,ACCENT,3)

local dotsHolder = frame(loaderFrame,0,110,340,40)
dotsHolder.BackgroundTransparency=1
local dots={}
for i=1,3 do
    local d = new("Frame",{
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new((i-0.5)/3,0,0.5,0),
        Size=UDim2.fromOffset(10,10),
        BackgroundColor3=ACCENT,BorderSizePixel=0},dotsHolder)
    corner(d,10)
    dots[i]=d
end

local window = new("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(750,506),
    BackgroundColor3=BG,BorderSizePixel=0,
    Active=true,Visible=false},gui)
corner(window,12)
table.insert(backgrounds,window)
local scale = new("UIScale",{},window)
local closeBtn = button(window,"X",716,8,26,26)
label(window,"VoidX",20,14,120,28,22,TEXT,true)

local dragBar = new("TextButton",{Size=UDim2.fromOffset(700,36),BackgroundTransparency=1,Text=""},window)
local dragStart,startPos,activeSlider,activeKnob
dragBar.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        dragStart,startPos=i.Position,window.Position
    end
end)
track(UIS.InputChanged:Connect(function(i)
    if i.UserInputType~=Enum.UserInputType.MouseMovement and i.UserInputType~=Enum.UserInputType.Touch then return end
    if activeSlider then activeSlider(i.Position.X) end
    if dragStart then
        local d=i.Position-dragStart
        window.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
    end
end))
track(UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        if activeKnob then activeKnob.Size=UDim2.fromOffset(11,11);activeKnob=nil end
        dragStart,activeSlider=nil,nil
    end
end))

local popup
local function closePopup() if popup then popup:Destroy();popup=nil end end

local function toggle(parent,key,x,y,default)
    local b=button(parent,"",x,y,26,14,OFF);corner(b,7)
    local knob=frame(b,2,2,10,10,SUB,5)
    register(key,default,function(v)
        tween(b,{BackgroundColor3=v and ACCENT or OFF})
        tween(knob,{Position=UDim2.fromOffset(v and 14 or 2,2),BackgroundColor3=v and TEXT or SUB})
    end)
    b.Activated:Connect(function() Setters[key](not Values[key]) end)
    table.insert(toggleKeys,key)
end
local function toggleRow(card,key,text,y,default)
    label(card,text,14,y,180,18)
    toggle(card,key,card.Size.X.Offset-40,y+2,default)
end
local function card(parent,x,y,w,h,title,key,kind,default)
    local c=frame(parent,x,y,w,h,CARD,8);table.insert(backgrounds,c)
    icon(c,kind or "target",14,12,TEXT)
    label(c,title,38,11,160,18,13,TEXT,true)
    if key then toggle(c,key,w-40,13,default~=false) end
    return c
end
local function slider(c,key,text,y,min,max,default,step,suffix)
    local w=c.Size.X.Offset
    label(c,text,14,y,96,18)
    local hit=button(c,"",108,y-3,w-158,24)
    local track2=frame(hit,6,10,w-170,4,OFF,2)
    local fill=frame(track2,0,0,0,4,ACCENT,2)
    local knob=frame(track2,0,2,11,11,KNOB,8)
    knob.AnchorPoint=Vector2.new(0.5,0.5)
    local out=label(c,"",w-48,y,40,18,11,SUB)
    out.TextXAlignment=Enum.TextXAlignment.Right
    local decimals=step<0.1 and 2 or (step<1 and 1 or 0)
    register(key,default,function(v)
        local a=math.clamp((v-min)/(max-min),0,1)
        fill.Size=UDim2.new(a,0,1,0)
        knob.Position=UDim2.new(a,0,0,2)
        out.Text=string.format("%."..decimals.."f",v)..(suffix or "")
    end)
    local function move(px)
        local a=math.clamp((px-track2.AbsolutePosition.X)/math.max(track2.AbsoluteSize.X,1),0,1)
        local v=math.clamp(min+math.floor(a*(max-min)/step+0.5)*step,min,max)
        v=math.floor(v*100+0.5)/100
        if v~=Values[key] then Setters[key](v) end
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            closePopup();knob.Size=UDim2.fromOffset(14,14);activeSlider,activeKnob=move,knob;move(i.Position.X)
        end
    end)
end
local function dropdown(c,key,text,y,options,default)
    local w=c.Size.X.Offset
    label(c,text,14,y,100,20)
    local b=button(c,"",112,y,w-126,20,FIELD)
    b.TextXAlignment=Enum.TextXAlignment.Left
    new("UIPadding",{PaddingLeft=UDim.new(0,8)},b)
    local left=frame(b,w-151,9,6,2,SUB);left.Rotation=45
    local right=frame(b,w-147,9,6,2,SUB);right.Rotation=-45
    register(key,default,function(v) b.Text=v end)
    b.Activated:Connect(function()
        closePopup()
        local s=scale.Scale
        local pos=(b.AbsolutePosition-window.AbsolutePosition)/s
        local h=#options*22
        local top=pos.Y+22
        if top+h>500 then top=pos.Y-h-2 end
        popup=frame(window,pos.X,top,w-126,h,FIELD,6)
        popup.ZIndex=20
        new("UIStroke",{Color=ACCENT,Transparency=0.5},popup)
        for n,opt in ipairs(options) do
            local o=button(popup,opt,0,(n-1)*22,w-126,22)
            o.Activated:Connect(function() Setters[key](opt);closePopup() end)
        end
    end)
end
local function colorBar(c,key,y,x,w,default)
    local swatch=frame(c,x,y,14,14,TEXT,7)
    local bar=button(c,"",x+28,y+4,w,6,Color3.new(1,1,1))
    local keys2={}
    for i=0,6 do table.insert(keys2,ColorSequenceKeypoint.new(i/6,Color3.fromHSV((i/6)*0.85,0.9,1))) end
    new("UIGradient",{Color=ColorSequence.new(keys2)},bar)
    local knob=frame(bar,0,-2,4,10,TEXT,2)
    register(key,default,function(hue)
        swatch.BackgroundColor3=Color3.fromHSV(hue,0.8,1)
        knob.Position=UDim2.new(hue/0.85,-2,0,-2)
    end)
    bar.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            activeSlider=function(px)
                Setters[key](math.clamp((px-bar.AbsolutePosition.X)/math.max(bar.AbsoluteSize.X,1),0,1)*0.85)
            end
            activeSlider(i.Position.X)
        end
    end)
end

local pages,tabs={},{}
local function selectPage(name)
    closePopup()
    for n,p in pairs(pages) do
        p.Visible=n==name
        tween(tabs[n],{BackgroundTransparency=n==name and 0 or 1})
    end
end
local function page(name,kind,subtitle,order)
    local t=button(window,"",14,62+(order-1)*38,122,33,ACCENT)
    t.BackgroundTransparency=1
    icon(t,kind,10,9,TEXT)
    label(t,name,36,0,84,33)
    tabs[name]=t
    local p=frame(window,152,36,588,462)
    icon(p,kind,14,10,TEXT)
    label(p,name,44,4,200,20,16,TEXT,true)
    label(p,subtitle,44,24,350,14,10,SUB)
    frame(p,6,46,576,1,OFF)
    pages[name]=p
    t.Activated:Connect(function() selectPage(name) end)
    return p
end

local combatPage = page("Combat","target","Aimbot, Silent Aim and more...",1)

local combatScroll = new("ScrollingFrame",{
    Position=UDim2.fromOffset(0,50),
    Size=UDim2.fromOffset(576,408),
    BackgroundTransparency=1,
    BorderSizePixel=0,
    ScrollBarThickness=4,
    ScrollBarImageColor3=ACCENT,
    CanvasSize=UDim2.fromOffset(576,900),
    ScrollingDirection=Enum.ScrollingDirection.Y,
    AutomaticCanvasSize=Enum.AutomaticSize.Y,
},combatPage)

local mainCard=frame(combatScroll,6,6,564,102,CARD,8);table.insert(backgrounds,mainCard)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.6},mainCard)
icon(mainCard,"target",14,12,TEXT)
label(mainCard,"Main",38,11,100,18,13,TEXT,true)
frame(mainCard,6,34,552,1,OFF)
label(mainCard,"V3",          14, 44, 36,18,12,TEXT,true); toggle(mainCard,"V3Mode",   54, 46,false)
label(mainCard,"V4",          96, 44, 36,18,12,TEXT,true); toggle(mainCard,"V4Mode",  136, 46,false)
label(mainCard,"Auto Buso",  184, 44, 80,18,12,TEXT,true); toggle(mainCard,"AutoBuso",274, 46,false)
label(mainCard,"Auto Ken",   330, 44, 70,18,12,TEXT,true); toggle(mainCard,"AutoKen", 408, 46,false)
frame(mainCard,6,68,552,1,OFF)
label(mainCard,"Blox Fruits mode: V3 / V4 can both be active at once",14,74,520,18,10,SUB)

local aim=card(combatScroll,6,116,278,262,"Aimbot","Aimbot")
toggleRow(aim,"EnableAimbot","Enable Aimbot",40,true)
dropdown(aim,"AimKey","Keybind",64,{"Mouse 2","Mouse 1","E","Q","Touch"},"Mouse 2")
slider(aim,"AimFOV","FOV",91,1,1000,120,1,"px")
slider(aim,"AimSmooth","Smoothness",116,0,1,0.25,0.01)
dropdown(aim,"TargetPart","Target Part",141,{"Closest","Head","Torso"},"Closest")
dropdown(aim,"TargetPriority","Target Priority",170,{"Closest","Lowest HP","Crosshair"},"Closest")
toggleRow(aim,"VisibleCheck","Visible Check",203,true)
toggleRow(aim,"DrawFOV","Draw FOV",230,true)

local silentCard=card(combatScroll,290,116,280,290,"Silent Aim","SilentAimCard","target",false)
toggleRow(silentCard,"SA_EnabledToggle","Enable Silent Aim",40,false)
toggleRow(silentCard,"SA_PlayerToggle","Target Players",65,false)
toggleRow(silentCard,"SA_NPCToggle","Target NPCs",90,false)
toggleRow(silentCard,"SA_ShowFOVToggle","Show FOV Circle",115,true)
slider(silentCard,"SA_FOVSlider","FOV Radius",142,50,500,150,5,"px")
slider(silentCard,"SA_RangeSlider","Max Range",167,100,5000,2000,100,"st")
dropdown(silentCard,"SA_SelectionMode","Target Mode",194,{"Closest to Crosshair","Closest to Player","Screen Center","Selected Player"},"Closest to Crosshair")
label(silentCard,"Metatable hook – redirects all projectiles",14,224,260,18,10,SUB)

local function updateSAEnabled()
    SA_Enabled = Values.SilentAimCard and Values.SA_EnabledToggle
    SA_FOVCircle.Visible = SA_Enabled and SA_ShowFOV
end
Handlers.SilentAimCard    = function(v) updateSAEnabled() end
Handlers.SA_EnabledToggle = function(v) updateSAEnabled() end
Handlers.SA_PlayerToggle  = function(v) SA_PlayerTargeting = v end
Handlers.SA_NPCToggle     = function(v) SA_NPCTargeting = v end
Handlers.SA_ShowFOVToggle = function(v)
    SA_ShowFOV = v
    SA_FOVCircle.Visible = v and SA_Enabled
end
Handlers.SA_FOVSlider     = function(v) SA_FOVRadius = v end
Handlers.SA_RangeSlider   = function(v) SA_MaxRange  = v end
Handlers.SA_SelectionMode = function(v) SA_SelectionMode = v end
Handlers.EnableSilent  = function() end
local _origSilentAimCard = Handlers.SilentAimCard
Handlers.SilentAimCard = function(v)
    Values.EnableSilent = v
    updateSAEnabled()
end

local m1fast=card(combatScroll,6,386,278,152,"Fast Attack M1","FastM1","target",false)
toggleRow(m1fast,"FastM1Player","Fast M1 Player",40,false)
toggleRow(m1fast,"FastM1NPC","Fast M1 NPC",65,false)
slider(m1fast,"FastM1Speed","Speed",90,0.05,1,0.05,0.05,"s")
toggleRow(m1fast,"FastM1Mode2","Mode 2 (Encrypted)",115,false)

local gunm1=card(combatScroll,290,386,280,128,"Gun M1","GunM1","target",false)
toggleRow(gunm1,"GunM1Player","Gun M1 Player",40,false)
toggleRow(gunm1,"GunM1NPC","Gun M1 NPC",65,false)
slider(gunm1,"GunM1Speed","Fire Rate",90,0.05,1,0.1,0.05,"s")

local vis=page("Visuals","eye","ESP, World and more...",2)
local esp=card(vis,6,56,285,398,"ESP","ESP","eye")
local espRows={"Box","Skeleton","HP Bar","Armor Bar","Distance","Weapon","Snaplines","Name","Chams","Glow"}
for i,n in ipairs(espRows) do toggleRow(esp,"ESP_"..n,n,38+(i-1)*25,i<=8) end
label(esp,"ESP Color",14,292,100,18)
colorBar(esp,"ESPColor",318,20,160,0.4)
toggleRow(esp,"Rainbow","Rainbow Mode",358,false)
local espSizeCard=card(vis,6,460,285,220,"ESP Sizes","ESPSizes","eye",true)
slider(espSizeCard,"ESP_NameSize",   "Name Size",   40, 8, 32, 13, 1, "px")
slider(espSizeCard,"ESP_DistSize",   "Dist Size",   66, 8, 28, 11, 1, "px")
slider(espSizeCard,"ESP_HPBarThick", "HP Bar",      92, 2, 10,  4, 1, "px")
slider(espSizeCard,"ESP_BoxThick",   "Box Lines",  118, 1,  6,  2, 1, "px")
slider(espSizeCard,"ESP_SnapThick",  "Snap Line",  144, 1,  6,  1, 1, "px")
dropdown(espSizeCard,"ESP_SnapAnchor","Snap Origin",170,{"Bottom","Center","Top"},"Bottom")

local world=card(vis,297,56,285,398,"World","World",nil,false)
toggleRow(world,"FullBright","Full Bright",36,false)
slider(world,"Gamma","Gamma",60,0,2,1,0.1)
slider(world,"Saturation","Saturation",84,-1,1,0,0.1)
slider(world,"Contrast","Contrast",108,-0.5,0.5,0,0.05)
label(world,"Ambient Color",14,133,96,18)
colorBar(world,"AmbientColor",135,112,130,0.65)
label(world,"Screen Tint",14,157,96,18)
colorBar(world,"TintColor",159,112,130,0.65)
slider(world,"TintStrength","Tint Amount",180,0,1,0,0.05)
label(world,"Sky Color",14,205,96,18)
colorBar(world,"SkyColor",207,112,130,0.55)
slider(world,"SkyTint","Sky Amount",228,0,1,0,0.05)
slider(world,"Fog","Fog",252,0,1,0,0.05)
dropdown(world,"SkyTheme","Sky Theme",280,SKY_NAMES,"Game Default")
label(world,"Photo ID",14,312,96,20)
local photoBox=new("TextBox",{Position=UDim2.fromOffset(112,312),Size=UDim2.fromOffset(106,22),
    BackgroundColor3=FIELD,BorderSizePixel=0,Text="",PlaceholderText="Image ID",
    ClearTextOnFocus=false,TextSize=11,TextColor3=TEXT,Font=Enum.Font.GothamMedium},world)
corner(photoBox,6)
local photoApply=button(world,"Apply",223,312,48,22,ACCENT)
local worldStatus=label(world,"Turn the World switch on to use these",14,344,257,40,11,SUB)
worldStatus.TextWrapped=true
register("SkyPhotoID","",function(v) photoBox.Text=v end)

local VISUAL_KEYS={"World","FullBright","Gamma","Saturation","Contrast","AmbientColor","TintColor",
    "TintStrength","SkyColor","SkyTint","Fog","SkyTheme","SkyPhotoID","ESP","ESPColor","Rainbow",
    "ESP_NameSize","ESP_DistSize","ESP_HPBarThick","ESP_BoxThick","ESP_SnapThick","ESP_SnapAnchor","ESPSizes"}
for _,n in ipairs(espRows) do table.insert(VISUAL_KEYS,"ESP_"..n) end
local visualReset=button(vis,"Reset Visuals",462,12,120,26,Color3.fromRGB(40,20,30))
visualReset.TextColor3=RED
visualReset.Activated:Connect(function()
    closePopup()
    for _,key in ipairs(VISUAL_KEYS) do Setters[key](Defaults[key]) end
end)

local misc=page("Misc","gear","Interface, Information and Utility...",3)
local uiCard=card(misc,6,56,330,202,"Interface","Interface","ring")
if not IS_MOBILE then
    dropdown(uiCard,"MenuKey","Menu Keybind",40,{"RightShift","Insert","RightControl","M"},"RightShift")
else
    label(uiCard,"Tap the ☰ button to toggle menu",14,40,300,18,11,SUB)
end
slider(uiCard,"UIScale","UI Scale",68,0.6,1.3,1,0.05)
slider(uiCard,"UITransparency","UI Opacity",94,0.3,1,1,0.05)
slider(uiCard,"Blur","Blur Strength",120,0,1,0.4,0.05)
slider(uiCard,"AnimSpeed","Anim Speed",146,0.25,2,1,0.25)
dropdown(uiCard,"Theme","Theme Selector",172,THEME_NAMES,"Dark")

local infoCard=card(misc,342,56,240,144,"Information","Information","ring")
toggleRow(infoCard,"FPS","FPS Counter",40,true)
toggleRow(infoCard,"Ping","Ping Counter",65,true)
toggleRow(infoCard,"ServerInfo","Server Info",90,false)
toggleRow(infoCard,"Watermark","Watermark",115,true)

local util=card(misc,6,266,576,188,"Utility","Utility","ring")
toggleRow(util,"Notifications","Notifications",38,true)
toggleRow(util,"AutoSave","Auto Save Settings",62,true)
dropdown(util,"ConfigSlot","Config Slot",92,{"Slot 1","Slot 2","Slot 3"},"Slot 1")
local saveBtn=button(util,"Save Config",14,140,150,30,ACCENT)
local loadBtn=button(util,"Load Config",172,140,150,30,FIELD)
local resetBtn=button(util,"Reset Settings",330,140,150,30,Color3.fromRGB(40,20,30))
resetBtn.TextColor3=RED

local movePage=page("Movement","run","Move faster, jump higher and more...",4)
local m2=card(movePage,6,56,285,100,"Movement","Movement","run")
slider(m2,"WalkSpeed","Walk Speed",42,0,100,16,1)
slider(m2,"JumpPower","Jump Power",70,0,200,50,1)
local moveStatus=label(movePage,"Connecting to server...",20,166,560,18,11,SUB)
local camCard=card(movePage,297,56,285,128,"Camera","Camera","ring")
slider(camCard,"CamFOV","Field Of View",42,1,120,70,1,"°")
slider(camCard,"CamShake","Camera Shake",70,0,1,0.5,0.05)
toggleRow(camCard,"ThirdPerson","Third Person",98,false)
local flyCard=card(movePage,6,196,285,100,"Fly","FlyEnabled","run",false)
slider(flyCard,"FlySpeed","Fly Speed",42,10,300,80,5)
toggleRow(flyCard,"FlyNoclip","Noclip",70,false)

local settingsPage=page("Settings","gear","Account & menu info",5)

local profileCard=frame(settingsPage,6,56,576,148,CARD,10)
table.insert(backgrounds,profileCard)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.5},profileCard)

local avatarCircle=new("Frame",{
    Position=UDim2.fromOffset(16,16),
    Size=UDim2.fromOffset(80,80),
    BackgroundColor3=OFF,BorderSizePixel=0},profileCard)
new("UICorner",{CornerRadius=UDim.new(1,0)},avatarCircle)
new("UIStroke",{Color=ACCENT,Thickness=2},avatarCircle)

local shimmer=new("Frame",{
    Size=UDim2.fromScale(1,1),BackgroundTransparency=0,
    BackgroundColor3=FIELD,BorderSizePixel=0},avatarCircle)
new("UICorner",{CornerRadius=UDim.new(1,0)},shimmer)
new("UIGradient",{
    Color=ColorSequence.new{
        ColorSequenceKeypoint.new(0,Color3.fromRGB(30,38,60)),
        ColorSequenceKeypoint.new(0.5,Color3.fromRGB(55,65,100)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(30,38,60))},
    Rotation=45},shimmer)

local avatarImg=new("ImageLabel",{
    Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
    Image="",ImageTransparency=1,ScaleType=Enum.ScaleType.Crop},avatarCircle)
new("UICorner",{CornerRadius=UDim.new(1,0)},avatarImg)

local function skelLine(x,y,w,h)
    local f=new("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundColor3=OFF,BorderSizePixel=0},profileCard)
    new("UICorner",{CornerRadius=UDim.new(0,4)},f)
    new("UIGradient",{
        Color=ColorSequence.new{
            ColorSequenceKeypoint.new(0,Color3.fromRGB(30,38,60)),
            ColorSequenceKeypoint.new(0.5,Color3.fromRGB(50,60,90)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(30,38,60))},
        Rotation=0},f)
    return f
end
local skelName  =skelLine(114,24,180,16)
local skelSub1  =skelLine(114,48,120,12)
local skelSub2  =skelLine(114,68,150,12)
local skelSub3  =skelLine(114,88,100,12)

local function profileLabel(text,x,y,w,h,size,color,bold)
    local l=label(profileCard,text,x,y,w,h,size,color,bold)
    l.Visible=false;return l
end
local lblName    =profileLabel("",114,20,340,22,16,TEXT,true)
local lblDisplay =profileLabel("",114,46,300,16,11,SUB,false)
local lblAge     =profileLabel("",114,66,300,16,11,SUB,false)
local lblID      =profileLabel("",114,86,300,14,10,SUB,false)

frame(profileCard,16,120,544,1,OFF)
local lblAbout=label(profileCard,"Press your keybind (or ☰ on mobile) to toggle the menu.",16,128,540,18,11,SUB)

local shimT=0
task.spawn(function()
    while profileCard.Parent do
        shimT=shimT+task.wait(0.03)
        local wave=(math.sin(shimT*2)*0.5+0.5)
        shimmer.BackgroundTransparency=wave*0.6
    end
end)

task.spawn(function()
    local ok,thumb=pcall(function()
        return game:GetService("Players"):GetUserThumbnailAsync(
            player.UserId,
            Enum.ThumbnailType.AvatarBust,
            Enum.ThumbnailSize.Size420x420)
    end)
    if ok and thumb then
        avatarImg.Image=thumb
        TweenService:Create(avatarImg,TweenInfo.new(0.4),{ImageTransparency=0}):Play()
        TweenService:Create(shimmer,TweenInfo.new(0.3),{BackgroundTransparency=1}):Play()
    end

    local createdAt=player.AccountAge
    local years  =math.floor(createdAt/365)
    local months =math.floor((createdAt%365)/30)
    local ageStr
    if years>0 then
        ageStr=years.." yr"..(years~=1 and "s" or "").." "..(months>0 and months.." mo" or "")
    elseif months>0 then
        ageStr=months.." month"..(months~=1 and "s" or "")
    else
        ageStr=createdAt.." day"..(createdAt~=1 and "s" or "")
    end

    local displayName=player.DisplayName
    local userName   =player.Name
    local nameStr    = displayName~=userName and displayName or userName
    local subStr     = displayName~=userName and "@"..userName or "Roblox Player"

    lblName.Text    = nameStr
    lblDisplay.Text = subStr
    lblAge.Text     = "⏱  Account age: "..ageStr
    lblID.Text      = "🆔  User ID: "..tostring(player.UserId)

    for _,s in ipairs({skelName,skelSub1,skelSub2,skelSub3}) do
        TweenService:Create(s,TweenInfo.new(0.2),{BackgroundTransparency=1}):Play()
    end
    task.wait(0.2)
    lblName.Visible=true;lblDisplay.Visible=true
    lblAge.Visible=true;lblID.Visible=true
    for _,s in ipairs({skelName,skelSub1,skelSub2,skelSub3}) do s:Destroy() end
end)

local aboutCard=frame(settingsPage,6,214,576,56,CARD,8)
table.insert(backgrounds,aboutCard)
new("UIStroke",{Color=ACCENT,Thickness=1,Transparency=0.6},aboutCard)
icon(aboutCard,"gear",14,20,TEXT)
label(aboutCard,"Menu options are in the Misc tab.",38,12,400,18,12,TEXT,true)
label(aboutCard,"Keybind settings, themes, and UI scale are all inside the Misc tab.",38,32,520,18,11,SUB)

local overlay=label(gui,"",0,8,420,20,13,TEXT,true)
overlay.AnchorPoint=Vector2.new(1,0)
overlay.Position=UDim2.new(1,-12,0,8)
overlay.TextXAlignment=Enum.TextXAlignment.Right
local blur=new("BlurEffect",{Name="MenuUIBlur",Size=0},Lighting)

local function updateBlur()
    blur.Size=(window.Visible and Values.Interface) and (Values.Blur or 0)*24 or 0
end

local function notify(text)
    if not Values.Notifications then return end
    local n=label(gui,text,0,0,220,34,12,TEXT)
    n.AnchorPoint=Vector2.new(1,1)
    n.Position=UDim2.new(1,-16,1,-16)
    n.BackgroundColor3,n.BackgroundTransparency=CARD,0
    n.TextXAlignment=Enum.TextXAlignment.Center
    corner(n,8)
    task.delay(2,function() n:Destroy() end)
end

local function setVisible(v)
    closePopup()
    window.Visible=v
    updateBlur()
end

local function applyInterface()
    local on=Values.Interface
    scale.Scale=on and Values.UIScale or 1
    animSpeed=on and Values.AnimSpeed or 1
    for _,f in ipairs(backgrounds) do f.BackgroundTransparency=on and 1-Values.UITransparency or 0 end
    updateBlur()
end
for _,k in ipairs({"Interface","UITransparency","Blur","AnimSpeed"}) do Handlers[k]=applyInterface end
track(UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then applyInterface() end
end))
Handlers.MenuKey=function(v) menuKey=Enum.KeyCode[v] end
Handlers.Theme=function(name)
    local theme=THEMES[name]; if not theme then return end
    local old={BG,CARD,FIELD,ACCENT,TEXT,SUB,OFF,KNOB}
    local function swap(obj,prop)
        for idx,color in ipairs(old) do
            if obj[prop]==color then obj[prop]=theme[idx];return end
        end
    end
    for _,obj in ipairs(gui:GetDescendants()) do
        if obj:IsA("GuiObject") then
            swap(obj,"BackgroundColor3")
            if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then swap(obj,"TextColor3") end
        elseif obj:IsA("UIStroke") then swap(obj,"Color") end
    end
    BG,CARD,FIELD,ACCENT,TEXT,SUB,OFF,KNOB=table.unpack(theme)
    for _,key in ipairs(toggleKeys) do Setters[key](Values[key]) end
end
applyInterface()

local mobileToggleBtn
local function buildMobileToggle()
    local sg=new("ScreenGui",{Name="VoidXMobileToggle",ResetOnSpawn=false,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,IgnoreGuiInset=true},
        player:WaitForChild("PlayerGui"))

    local btn=new("TextButton",{
        Size=UDim2.fromOffset(60,60),
        Position=UDim2.new(0,16,0.5,-30),
        BackgroundColor3=Color3.fromRGB(8,10,18),
        BorderSizePixel=0,Text="",
        Active=true,Selectable=false},sg)
    corner(btn,16)
    new("UIStroke",{Color=ACCENT,Thickness=2},btn)

    new("ImageLabel",{
        Size=UDim2.fromOffset(44,44),
        Position=UDim2.fromOffset(8,8),
        BackgroundTransparency=1,
        Image="rbxassetid://135871441899403",
        ScaleType=Enum.ScaleType.Fit},btn)

    local ring=new("Frame",{
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.fromScale(0.5,0.5),
        Size=UDim2.fromOffset(60,60),
        BackgroundTransparency=1,
        BorderSizePixel=0},btn)
    new("UICorner",{CornerRadius=UDim.new(1,0)},ring)
    new("UIStroke",{Color=ACCENT,Thickness=1.5,Transparency=0.5},ring)

    local btnDragStart,btnStartPos
    btn.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then
            btnDragStart=i.Position;btnStartPos=btn.Position
        end
    end)
    btn.InputChanged:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch and btnDragStart then
            local d=i.Position-btnDragStart
            btn.Position=UDim2.new(
                btnStartPos.X.Scale,btnStartPos.X.Offset+d.X,
                btnStartPos.Y.Scale,btnStartPos.Y.Offset+d.Y)
        end
    end)
    btn.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then
            local d=i.Position-btnDragStart
            if math.abs(d.X)<10 and math.abs(d.Y)<10 then
                setVisible(not window.Visible)
            end
            btnDragStart=nil
        end
    end)
    mobileToggleBtn=btn
end

local slots={}
local function snapshot() return table.clone(Values) end
local function restore(data)
    for k,v in pairs(data) do if Setters[k] then Setters[k](v) end end
    applyInterface()
end
saveBtn.Activated:Connect(function()
    slots[Values.ConfigSlot]=snapshot()
    notify("Saved "..Values.ConfigSlot)
end)
loadBtn.Activated:Connect(function()
    local slot=Values.ConfigSlot
    if not slots[slot] then notify(slot.." is empty") return end
    local data=table.clone(slots[slot]);data.ConfigSlot=slot
    restore(data);notify("Loaded "..slot)
end)
resetBtn.Activated:Connect(function() restore(Defaults);notify("Settings reset") end)
task.spawn(function()
    while gui.Parent do
        task.wait(5)
        if Values.Utility and Values.AutoSave and slots[Values.ConfigSlot] then slots[Values.ConfigSlot]=snapshot() end
    end
end)

local frames2,elapsed2=0,0
track(RunService.RenderStepped:Connect(function(dt)
    frames2+=1; elapsed2+=dt
    if elapsed2<0.5 then return end
    local parts={}
    if Values.Information then
        if Values.Watermark then table.insert(parts,"VoidX") end
        if Values.FPS then table.insert(parts,"FPS "..math.floor(frames2/elapsed2+0.5)) end
        if Values.Ping then table.insert(parts,"Ping "..math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()).."ms") end
        if Values.ServerInfo then table.insert(parts,"Players "..#Players:GetPlayers()) end
    end
    overlay.Text=table.concat(parts,"  |  ")
    frames2,elapsed2=0,0
end))

closeBtn.Activated:Connect(function() setVisible(false) end)
track(UIS.InputBegan:Connect(function(i,processed)
    if not processed and i.KeyCode==menuKey then setVisible(not window.Visible) end
end))

local fovGui=new("ScreenGui",{Name="VoidXFov",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=-1},
    player:WaitForChild("PlayerGui"))
local fovCircle=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
    BackgroundTransparency=1,BorderSizePixel=0},fovGui)
new("UICorner",{CornerRadius=UDim.new(1,0)},fovCircle)
local fovStroke=new("UIStroke",{Color=ACCENT,Thickness=1.5},fovCircle)
local function updateFovCircle()
    local radius=Values.AimFOV
    fovCircle.Size=UDim2.fromOffset(radius*2,radius*2)
    fovCircle.Visible=Values.Aimbot and Values.DrawFOV and radius>0
    fovStroke.Color=ACCENT
end
Handlers.Aimbot=updateFovCircle;Handlers.DrawFOV=updateFovCircle;Handlers.AimFOV=updateFovCircle
local applyThemeOld=Handlers.Theme
Handlers.Theme=function(name) applyThemeOld(name);updateFovCircle() end
updateFovCircle()

local LIGHT_PROPS={"Ambient","OutdoorAmbient","Brightness","ClockTime","ExposureCompensation",
    "GlobalShadows","FogStart","FogEnd"}
local PRESETS={
    ["Day"]={time=14,color=Color3.fromRGB(190,215,245),stars=0},
    ["Dawn"]={time=6.4,color=Color3.fromRGB(255,190,170),stars=500},
    ["Sunset"]={time=17.7,color=Color3.fromRGB(255,140,85),stars=300},
    ["Night"]={time=0,color=Color3.fromRGB(60,75,125),stars=2000},
    ["Starry Night"]={time=0,color=Color3.fromRGB(35,30,70),stars=5000},
}
local saved,mySky,myAir,grade,skyKey
local function restoreWorld()
    if not saved then return end
    if mySky then mySky:Destroy() end
    if myAir then myAir:Destroy() end
    if grade then grade:Destroy() end
    mySky,myAir,grade,skyKey=nil,nil,nil,nil
    for _,name in ipairs(LIGHT_PROPS) do Lighting[name]=saved.props[name] end
    for _,obj in ipairs(saved.hidden) do obj.Parent=Lighting end
    saved=nil
end
local function photoFaces(theme)
    if theme=="Custom ID" then
        local id=tonumber(Values.SkyPhotoID)
        return id and {id} or {}
    end
    return SKY_PHOTOS[theme]
end
local function applyWorld()
    if not Values.World then restoreWorld();worldStatus.Text="Turn the World switch on to use these";return end
    if not saved then
        saved={props={},hidden={},sky=nil,air=nil}
        for _,name in ipairs(LIGHT_PROPS) do saved.props[name]=Lighting[name] end
        saved.sky=Lighting:FindFirstChildOfClass("Sky")
        saved.air=Lighting:FindFirstChildOfClass("Atmosphere")
        if saved.air then table.insert(saved.hidden,saved.air);saved.air.Parent=nil end
        grade=new("ColorCorrectionEffect",{Name="VoidXGrade"},Lighting)
    end
    for _,name in ipairs(LIGHT_PROPS) do Lighting[name]=saved.props[name] end
    local theme=Values.SkyTheme;local preset=PRESETS[theme]
    local faces=photoFaces(theme);local hasPhoto=faces~=nil and (#faces==1 or #faces==6)
    local message="World lighting is on"
    if faces and not hasPhoto then
        message=theme=="Custom ID" and "Type an Image ID, then press Apply"
            or "No photo yet: add IDs to SKY_PHOTOS in the script"
    end
    local wanted=(preset or hasPhoto) and (theme..":"..Values.SkyPhotoID) or "game"
    if wanted~=skyKey then
        skyKey=wanted
        if mySky then mySky:Destroy();mySky=nil end
        if saved.sky then saved.sky.Parent=wanted=="game" and Lighting or nil end
        if saved.sky and wanted~="game" and not table.find(saved.hidden,saved.sky) then
            table.insert(saved.hidden,saved.sky)
        end
        if wanted~="game" then
            local props={Name="VoidXSky"}
            if preset then props.StarCount=preset.stars
            else
                for idx,side in ipairs({"Bk","Dn","Ft","Lf","Rt","Up"}) do
                    props["Skybox"..side]="rbxassetid://"..(faces[idx] or faces[1])
                end
                props.CelestialBodiesShown=false
            end
            mySky=new("Sky",props,Lighting)
        end
    end
    if preset then Lighting.ClockTime=preset.time end
    Lighting.ExposureCompensation=saved.props.ExposureCompensation+(Values.Gamma-1)
    local ambient=Color3.fromHSV(Values.AmbientColor,0.45,0.65)
    Lighting.Ambient=ambient;Lighting.OutdoorAmbient=ambient
    if Values.FullBright then
        Lighting.Ambient=Color3.new(1,1,1);Lighting.OutdoorAmbient=Color3.new(1,1,1)
        Lighting.Brightness=2;Lighting.GlobalShadows=false
        if not preset then Lighting.ClockTime=14 end
    end
    Lighting.FogStart=0;Lighting.FogEnd=100000
    local density=math.max(Values.Fog*0.6,Values.SkyTint*0.35,preset and 0.25 or 0)
    if density>0 then
        if not myAir then myAir=new("Atmosphere",{Name="VoidXAtmosphere"},Lighting) end
        local color=preset and preset.color or Color3.fromRGB(199,210,225)
        color=color:Lerp(Color3.fromHSV(Values.SkyColor,0.8,1),Values.SkyTint)
        myAir.Density=density;myAir.Color=color;myAir.Decay=color
        myAir.Haze=Values.Fog*3+Values.SkyTint*2;myAir.Glare=0
    elseif myAir then myAir:Destroy();myAir=nil end
    grade.Saturation=Values.Saturation;grade.Contrast=Values.Contrast
    grade.TintColor=Color3.new(1,1,1):Lerp(Color3.fromHSV(Values.TintColor,0.8,1),Values.TintStrength)
    worldStatus.Text=message
end
for _,key in ipairs({"World","FullBright","Gamma","Saturation","Contrast","AmbientColor","TintColor",
    "TintStrength","SkyColor","SkyTint","Fog","SkyTheme","SkyPhotoID"}) do Handlers[key]=applyWorld end
photoApply.Activated:Connect(function()
    local id=string.match(photoBox.Text,"^%s*(%d+)%s*$") or string.match(photoBox.Text,"^%s*rbxassetid://(%d+)%s*$")
    if not id then worldStatus.Text="Enter numbers only, for example your Image ID";return end
    Setters.SkyPhotoID(id);Setters.SkyTheme("Custom ID");Setters.World(true)
end)
applyWorld()

local movementDirty=true
for _,k in ipairs({"Movement","WalkSpeed","JumpPower"}) do Handlers[k]=function() movementDirty=true end end
task.spawn(function()
    local remote=ReplicatedStorage:WaitForChild("MenuMovement",10)
    if not remote then
        moveStatus.Text="Not working: add MovementServer as a Script in ServerScriptService"
        return
    end
    local function showStatus()
        local status=player:GetAttribute("VoidXMovement")
        if status=="active" then moveStatus.Text="Server connected"
        elseif status=="denied" then moveStatus.Text="Not allowed: add your UserId to ADMINS in MovementServer" end
    end
    track(player:GetAttributeChangedSignal("VoidXMovement"):Connect(showStatus));showStatus()
    while gui.Parent do
        if movementDirty then movementDirty=false;remote:FireServer(Values.Movement,Values.WalkSpeed,Values.JumpPower) end
        task.wait(0.1)
    end
end)
local normalFOV=workspace.CurrentCamera.FieldOfView
local function applyCamera()
    workspace.CurrentCamera.FieldOfView=Values.Camera and Values.CamFOV or normalFOV
end
Handlers.Camera=applyCamera;Handlers.CamFOV=applyCamera;applyCamera()
track(player.CharacterAdded:Connect(function() task.defer(applyCamera) end))

local function isKeyHeld()
    local key=Values.AimKey
    if key=="Mouse 2" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    elseif key=="Mouse 1" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    elseif key=="E" then return UIS:IsKeyDown(Enum.KeyCode.E)
    elseif key=="Q" then return UIS:IsKeyDown(Enum.KeyCode.Q)
    elseif key=="Touch" then return true end
    return false
end
local function getTargetPart(char)
    local part=Values.TargetPart
    if part=="Head" then return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    elseif part=="Torso" then return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    else
        local center=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y/2)
        local best,bestDist=char:FindFirstChild("HumanoidRootPart"),math.huge
        for _,name in ipairs({"Head","UpperTorso","Torso","HumanoidRootPart"}) do
            local p=char:FindFirstChild(name)
            if p then
                local sp,onScreen=Camera:WorldToViewportPoint(p.Position)
                if onScreen then
                    local d=(Vector2.new(sp.X,sp.Y)-center).Magnitude
                    if d<bestDist then bestDist=d;best=p end
                end
            end
        end
        return best
    end
end
local function isVisible_check(part)
    local origin=Camera.CFrame.Position
    local dir=(part.Position-origin)
    local ray=RaycastParams.new()
    ray.FilterDescendantsInstances={player.Character}
    ray.FilterType=Enum.RaycastFilterType.Exclude
    local result=workspace:Raycast(origin,dir,ray)
    if result then
        local hit=result.Instance
        for _,plr in ipairs(Players:GetPlayers()) do
            if plr~=player and plr.Character and plr.Character:IsAncestorOf(hit) then return true end
        end
        return false
    end
    return true
end
local function getBestTarget()
    local center=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y/2)
    local best,bestScore,bestPart=nil,math.huge,nil
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr==player then continue end
        local char=plr.Character;if not char then continue end
        local hum=char:FindFirstChildOfClass("Humanoid");if not hum or hum.Health<=0 then continue end
        local part=getTargetPart(char);if not part then continue end
        local sp,onScreen=Camera:WorldToViewportPoint(part.Position);if not onScreen then continue end
        local screenDist=(Vector2.new(sp.X,sp.Y)-center).Magnitude
        if screenDist>Values.AimFOV then continue end
        if Values.VisibleCheck and not isVisible_check(part) then continue end
        local score;local priority=Values.TargetPriority
        if priority=="Lowest HP" then score=hum.Health
        elseif priority=="Crosshair" then score=screenDist
        else
            local myRoot=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            score=myRoot and (myRoot.Position-part.Position).Magnitude or screenDist
        end
        if score<bestScore then best=plr;bestScore=score;bestPart=part end
    end
    return best,bestPart
end
track(RunService.RenderStepped:Connect(function()
    if not Values.EnableAimbot or not Values.Aimbot then return end
    if not isKeyHeld() then return end
    local _,targetPart=getBestTarget();if not targetPart then return end
    local smooth=math.clamp(Values.AimSmooth,0,0.99)
    local targetCF=CFrame.new(Camera.CFrame.Position,targetPart.Position)
    Camera.CFrame=Camera.CFrame:Lerp(targetCF,1-smooth)
end))

local silentConnections={}
local function getSilentTarget_old()
    local center=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y/2)
    local best,bestDist,bestPos=nil,math.huge,nil
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr==player then continue end
        local isNPC=not plr.UserId or plr.UserId==0
        if Values.SilentTarget=="Player" and isNPC then continue end
        if Values.SilentTarget=="NPC" and not isNPC then continue end
        local char=plr.Character;if not char then continue end
        local hum=char:FindFirstChildOfClass("Humanoid");if not hum or hum.Health<=0 then continue end
        local root=char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
        if not root then continue end
        local sp,onScreen=Camera:WorldToViewportPoint(root.Position);if not onScreen then continue end
        local d=(Vector2.new(sp.X,sp.Y)-center).Magnitude
        if d<bestDist then best=plr;bestDist=d;bestPos=root.Position end
    end
    return bestPos
end
local function redirectProjectile(proj)
    if not Values.EnableSilent or not Values.SilentAimCard then return end
    local targetPos=getSilentTarget_old();if not targetPos then return end
    if proj:IsA("BasePart") and proj.AssemblyLinearVelocity.Magnitude>1 then
        local speed=proj.AssemblyLinearVelocity.Magnitude
        local newDir=(targetPos-proj.Position).Unit
        proj.AssemblyLinearVelocity=newDir*speed
        proj.CFrame=CFrame.new(proj.Position,targetPos)
    end
end
local function hookCharacter(char)
    for _,c in ipairs(silentConnections) do c:Disconnect() end
    silentConnections={}
    local function hookTool(tool)
        local conn=workspace.ChildAdded:Connect(function(obj)
            if not Values.EnableSilent or not Values.SilentAimCard then return end
            if not obj:IsA("BasePart") and not obj:IsA("Model") then return end
            task.defer(function()
                if not obj or not obj.Parent then return end
                if obj:IsA("Model") then
                    for _,part in ipairs(obj:GetDescendants()) do
                        if part:IsA("BasePart") then redirectProjectile(part) end
                    end
                else redirectProjectile(obj) end
            end)
        end)
        table.insert(silentConnections,conn)
    end
    for _,tool in ipairs(char:GetChildren()) do if tool:IsA("Tool") then hookTool(tool) end end
    local ca=char.ChildAdded:Connect(function(tool) if tool:IsA("Tool") then hookTool(tool) end end)
    table.insert(silentConnections,ca)
end
track(player.CharacterAdded:Connect(hookCharacter))
if player.Character then hookCharacter(player.Character) end

local v3Thread = nil
local function startV3Loop()
    if v3Thread then return end
    v3Thread = task.spawn(function()
        while Values.V3Mode do
            pcall(function()
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                local CommE   = remotes and remotes:FindFirstChild("CommE")
                if CommE and CommE:IsA("RemoteEvent") then
                    CommE:FireServer("ActivateAbility")
                end
            end)
            task.wait(30)
        end
        v3Thread = nil
    end)
end
local function stopV3Loop()
    v3Thread = nil
end

local v4Thread = nil
local function startV4Loop()
    if v4Thread then return end
    v4Thread = task.spawn(function()
        while Values.V4Mode do
            pcall(function()
                local char = player.Character
                if not char then return end
                local energy      = char:FindFirstChild("RaceEnergy")
                local transformed = char:FindFirstChild("RaceTransformed")
                if energy and energy.Value >= 1 and transformed and not transformed.Value then
                    local awakening = player.Backpack and player.Backpack:FindFirstChild("Awakening")
                        or char:FindFirstChild("Awakening")
                    if awakening and awakening:FindFirstChild("RemoteFunction") then
                        pcall(function() awakening.RemoteFunction:InvokeServer(true) end)
                    end
                end
            end)
            task.wait(1)
        end
        v4Thread = nil
    end)
end
local function stopV4Loop()
    v4Thread = nil
end

Handlers.V3Mode = function(v)
    if v then startV3Loop() else stopV3Loop() end
    notify(v and "V3 Mode ON (every 30 s)" or "V3 Mode OFF")
end
Handlers.V4Mode = function(v)
    if v then startV4Loop() else stopV4Loop() end
    notify(v and "V4 Mode ON (watches race bar)" or "V4 Mode OFF")
end

local busoConn
Handlers.AutoBuso=function(v)
    if busoConn then busoConn:Disconnect();busoConn=nil end
    if not v then notify("Auto Buso OFF");return end
    busoConn=RunService.Heartbeat:Connect(function()
        if not Values.AutoBuso then busoConn:Disconnect();busoConn=nil;return end
        local char=player.Character;if not char then return end
        pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local commF   = remotes and remotes:FindFirstChild("CommF_")
            if commF and not char:FindFirstChild("HasBuso") then
                commF:InvokeServer("Buso")
            end
        end)
        local rs=game:GetService("ReplicatedStorage")
        for _,name in ipairs({"Buso","BusoHaki","Haki","Armament","AutoBuso"}) do
            local rem=rs:FindFirstChild(name,true)
            if rem and rem:IsA("RemoteEvent") then pcall(function() rem:FireServer(true) end);break end
        end
    end)
    notify("Auto Buso ON")
end

local kenConn
Handlers.AutoKen=function(v)
    if kenConn then kenConn:Disconnect();kenConn=nil end
    if not v then notify("Auto Ken OFF");return end
    notify("Auto Ken ON")
    kenConn=task.spawn(function()
        local CollectionService = game:GetService("CollectionService")
        while Values.AutoKen do
            task.wait(1)
            pcall(function()
                local char = player.Character
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                if not (char and hum and hum.Health > 0) then return end
                if char:FindFirstChild("KenDisabled") then return end
                if not CollectionService:HasTag(char, "Ken") then return end
                local Lighting2 = game:GetService("Lighting")
                local blur2     = Lighting2:FindFirstChild("Blur")
                if blur2 and blur2.Enabled then return end
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                local CommE   = remotes and remotes:FindFirstChild("CommE")
                if CommE and CommE:IsA("RemoteEvent") then
                    CommE:FireServer("Ken", true)
                end
            end)
        end
        kenConn = nil
    end)
end

local flyBody,flyConn,noclipConn
local function stopFly()
    if flyConn then flyConn:Disconnect();flyConn=nil end
    if noclipConn then noclipConn:Disconnect();noclipConn=nil end
    if flyBody then flyBody:Destroy();flyBody=nil end
    local char=player.Character
    if char then local hum=char:FindFirstChildOfClass("Humanoid");if hum then hum.PlatformStand=false end end
end
local function startFly()
    stopFly()
    local char=player.Character;if not char then return end
    local root=char:FindFirstChild("HumanoidRootPart")
    local hum=char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end
    hum.PlatformStand=true
    flyBody=Instance.new("BodyVelocity");flyBody.Velocity=Vector3.zero
    flyBody.MaxForce=Vector3.new(1e5,1e5,1e5);flyBody.Parent=root
    local camShake=Instance.new("BodyGyro");camShake.MaxTorque=Vector3.new(1e5,1e5,1e5)
    camShake.P=1e4;camShake.Parent=root
    flyConn=RunService.RenderStepped:Connect(function()
        if not Values.FlyEnabled or not flyBody or not flyBody.Parent then stopFly();return end
        local spd=Values.FlySpeed or 80;local cam2=workspace.CurrentCamera;local dir=Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir+=cam2.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir-=cam2.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir-=cam2.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir+=cam2.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir+=Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir-=Vector3.new(0,1,0) end
        flyBody.Velocity=dir.Magnitude>0 and dir.Unit*spd or Vector3.zero
        camShake.CFrame=cam2.CFrame
    end)
    noclipConn=RunService.Stepped:Connect(function()
        if not Values.FlyNoclip then return end
        local char2=player.Character;if not char2 then return end
        for _,p in ipairs(char2:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end
    end)
end
Handlers.FlyEnabled=function(v) if v then startFly() else stopFly() end;notify(v and "Fly ON" or "Fly OFF") end
track(player.CharacterAdded:Connect(function() task.wait(0.5);if Values.FlyEnabled then startFly() end end))

local function getM1Range() return 500 end

local function collectM1Targets()
    local char   = player.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return {} end
    local targets = {}
    local myPos   = myRoot.Position

    local function scanFolder(folder, includeFlag)
        if not folder or not includeFlag then return end
        for _, model in ipairs(folder:GetChildren()) do
            if model == char then continue end
            local root = model:FindFirstChild("HumanoidRootPart")
            local hum  = model:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                if (root.Position - myPos).Magnitude < getM1Range() then
                    table.insert(targets, {
                        model = model,
                        root  = root,
                        head  = model:FindFirstChild("Head") or root,
                    })
                end
            end
        end
    end

    scanFolder(workspace:FindFirstChild("Enemies"),    Values.FastM1NPC)
    scanFolder(workspace:FindFirstChild("Characters"), Values.FastM1Player)

    if Values.FastM1Player then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum  = plr.Character:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0
                    and (root.Position - myPos).Magnitude < getM1Range() then
                    table.insert(targets, {
                        model = plr.Character,
                        root  = root,
                        head  = plr.Character:FindFirstChild("Head") or root,
                    })
                end
            end
        end
    end
    return targets
end

local BF_Net            = ReplicatedStorage:FindFirstChild("Modules") and
                          ReplicatedStorage.Modules:FindFirstChild("Net")
local BF_RegisterAttack = BF_Net and BF_Net:FindFirstChild("RE/RegisterAttack")
local BF_RegisterHit    = BF_Net and BF_Net:FindFirstChild("RE/RegisterHit")
local BF_RemoteSeed     = BF_Net and BF_Net:FindFirstChild("seed")
local BF_FoundRemote    = nil

task.spawn(function()
    local function checkChild(child)
        if child:IsA("RemoteEvent") and child:GetAttribute("Id") then
            BF_FoundRemote = child
        end
    end
    for _, folder in ipairs({
        ReplicatedStorage:FindFirstChild("Util"),
        ReplicatedStorage:FindFirstChild("Common"),
        ReplicatedStorage:FindFirstChild("Remotes"),
        ReplicatedStorage:FindFirstChild("Assets"),
        ReplicatedStorage:FindFirstChild("FX"),
    }) do
        if folder then
            for _, child in ipairs(folder:GetChildren()) do checkChild(child) end
            folder.ChildAdded:Connect(checkChild)
        end
    end
end)

local M1_RANGE = 500

local function collectM1Targets_BF()
    local char   = player.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return {} end
    local myPos   = myRoot.Position
    local targets = {}

    local selectedOnly = false
    if SA_SelectionMode == "Selected Player" and SA_CurrentTarget then
        selectedOnly = true
        local selChar = SA_CurrentTarget.Parent
        if selChar and selChar:IsA("Model") then
            local hum = selChar:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local head = selChar:FindFirstChild("Head") or SA_CurrentTarget
                table.insert(targets, {model=selChar, root=SA_CurrentTarget, head=head})
            end
        end
        return targets
    end

    local function scanFolder(folder, includeFlag)
        if not folder or not includeFlag then return end
        for _, model in ipairs(folder:GetChildren()) do
            if model == char then continue end
            local root = model:FindFirstChild("HumanoidRootPart")
            local hum  = model:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0
                and (root.Position - myPos).Magnitude < M1_RANGE then
                table.insert(targets, {
                    model = model,
                    root  = root,
                    head  = model:FindFirstChild("Head") or root,
                })
            end
        end
    end

    scanFolder(workspace:FindFirstChild("Enemies"),    Values.FastM1NPC)
    scanFolder(workspace:FindFirstChild("Characters"), Values.FastM1Player)

    if Values.FastM1Player then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum  = plr.Character:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0
                    and (root.Position - myPos).Magnitude < M1_RANGE then
                    local dup = false
                    for _, t in ipairs(targets) do
                        if t.model == plr.Character then dup=true break end
                    end
                    if not dup then
                        table.insert(targets, {
                            model = plr.Character,
                            root  = root,
                            head  = plr.Character:FindFirstChild("Head") or root,
                        })
                    end
                end
            end
        end
    end
    return targets
end

local fastM1Running = false
local function runFastM1()
    if fastM1Running then return end
    if not Values.FastM1 or (not Values.FastM1Player and not Values.FastM1NPC) then return end
    fastM1Running = true
    task.spawn(function()
        while Values.FastM1 and (Values.FastM1Player or Values.FastM1NPC) and gui.Parent do
            pcall(function()
                local targets = collectM1Targets_BF()
                if #targets == 0 then return end
                local main    = targets[1]
                local hitList = {}
                for _, t in ipairs(targets) do
                    table.insert(hitList, {t.model, t.root})
                end

                if BF_RegisterAttack and BF_RegisterHit then
                    BF_RegisterAttack:FireServer(0)
                    BF_RegisterHit:FireServer(main.head, hitList)
                end

                if Values.FastM1Mode2 and BF_FoundRemote then
                    pcall(function()
                        local seedVal = BF_RemoteSeed and BF_RemoteSeed:InvokeServer() or 1
                        local remId   = BF_FoundRemote:GetAttribute("Id")
                        local enc     = bit32.bxor(remId + 909090, seedVal * 2)
                        local rawName = "RE/RegisterHit"
                        local ts      = math.floor(workspace:GetServerTimeNow() / 10 % 10) + 1
                        local encName = string.gsub(rawName, ".", function(c)
                            return string.char(bit32.bxor(string.byte(c), ts))
                        end)
                        BF_FoundRemote:FireServer(encName, enc, main.head, hitList)
                    end)
                end

                if not BF_RegisterAttack then
                    local rs = ReplicatedStorage
                    for _, name in ipairs({"M1","Attack","BasicAttack","PunchEvent","Hit","Swing"}) do
                        local rem = rs:FindFirstChild(name, true)
                        if rem and rem:IsA("RemoteEvent") then
                            pcall(function() rem:FireServer(main.root) end)
                            break
                        end
                    end
                end
            end)
            task.wait(Values.FastM1Speed or 0.05)
        end
        fastM1Running = false
    end)
end
Handlers.FastM1       = function(v) fastM1Running=false; task.wait(0.05); runFastM1(); notify(v and "Fast M1 ON" or "Fast M1 OFF") end
Handlers.FastM1Player = function() fastM1Running=false; task.wait(0.05); runFastM1() end
Handlers.FastM1NPC    = function() fastM1Running=false; task.wait(0.05); runFastM1() end

local BF_ShootGunEvent = BF_Net and BF_Net:FindFirstChild("RE/ShootGunEvent")
local BF_Validator2    = ReplicatedStorage:FindFirstChild("Remotes") and
                         ReplicatedStorage.Remotes:FindFirstChild("Validator2")

local BF_ShootFunc  = nil
local BF_ShootIdx   = {}
local BF_DragonReady = false

task.spawn(function()
    while not BF_DragonReady do
        task.wait(1)
        pcall(function()
            local cc = require(ReplicatedStorage:WaitForChild("Controllers")
                               :WaitForChild("CombatController"))
            for _, v in ipairs(debug.getupvalues(cc.Attack)) do
                if type(v) == "function" then
                    for i, uv in ipairs(debug.getupvalues(v)) do
                        if uv == 727595 then
                            BF_ShootFunc = v
                            BF_ShootIdx = {u25=i-3,u21=i-2,u24=i-1,u20=i,u22=i+1,u23=i+2,u26=i+3}
                            BF_DragonReady = true
                            break
                        end
                    end
                    if BF_DragonReady then break end
                end
            end
        end)
    end
end)

local function fireDragonShot(targetPos, targetPart)
    if not BF_ShootFunc then return end
    pcall(function()
        local u20=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u20)
        local u21=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u21)
        local u22=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u22)
        local u23=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u23)
        local u24=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u24)
        local u25=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u25)
        local u26=debug.getupvalue(BF_ShootFunc,BF_ShootIdx.u26)
        local u79 = u25 * u21
        local u80 = (u24 * u21 + u25 * u20) % u22
        u80 = (u80 * u22 + u79) % u23
        u24 = math.floor(u80 / u22)
        u25 = u80 - u24 * u22
        u26 = u26 + 1
        debug.setupvalue(BF_ShootFunc,BF_ShootIdx.u24,u24)
        debug.setupvalue(BF_ShootFunc,BF_ShootIdx.u25,u25)
        debug.setupvalue(BF_ShootFunc,BF_ShootIdx.u26,u26)
        if BF_Validator2 then
            BF_Validator2:FireServer(math.floor(u80 / u23 * 16777215), u26)
        end
        if BF_ShootGunEvent then
            BF_ShootGunEvent:FireServer(targetPos, {targetPart})
        end
    end)
end

local function getGunTarget_BF()
    if SA_Enabled and SA_CurrentTarget then return SA_CurrentTarget end
    local myChar = player.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    local best, bestDist = nil, M1_RANGE

    if Values.GunM1NPC then
        for _, folder in ipairs({workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("SeaBeasts")}) do
            if folder then
                for _, npc in ipairs(folder:GetChildren()) do
                    local root = npc:FindFirstChild("HumanoidRootPart")
                    local hum  = npc:FindFirstChildOfClass("Humanoid")
                    if root and hum and hum.Health > 0 then
                        local d = (root.Position - myRoot.Position).Magnitude
                        if d < bestDist then bestDist=d; best=root end
                    end
                end
            end
        end
    end
    if Values.GunM1Player then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum  = plr.Character:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0 then
                    local d = (root.Position - myRoot.Position).Magnitude
                    if d < bestDist then bestDist=d; best=root end
                end
            end
        end
    end
    return best
end

local gunM1Running = false
local function runGunM1()
    if gunM1Running then return end
    if not Values.GunM1 or (not Values.GunM1Player and not Values.GunM1NPC) then return end
    gunM1Running = true
    task.spawn(function()
        while Values.GunM1 and (Values.GunM1Player or Values.GunM1NPC) and gui.Parent do
            pcall(function()
                local targetPart = getGunTarget_BF()
                if not targetPart then return end
                local targetPos  = targetPart.Position

                local char = player.Character
                if not char then return end

                local currentTool = char:FindFirstChildOfClass("Tool")
                local isDragon    = currentTool and currentTool.Name == "Dragonstorm"

                if isDragon and BF_DragonReady then
                    fireDragonShot(targetPos, targetPart)
                elseif BF_ShootGunEvent and BF_Validator2 then
                    BF_Validator2:FireServer(math.random(1, 16777215), math.random(1, 999))
                    BF_ShootGunEvent:FireServer(targetPos, {targetPart})
                else
                    local rs = ReplicatedStorage
                    for _, name in ipairs({"Shoot","Fire","GunFire","BulletFire","ShootEvent","ShootGunEvent"}) do
                        local rem = rs:FindFirstChild(name, true)
                        if rem and rem:IsA("RemoteEvent") then
                            pcall(function() rem:FireServer(targetPos, {targetPart}) end)
                            break
                        end
                    end
                end
            end)
            task.wait(Values.GunM1Speed or 0.1)
        end
        gunM1Running = false
    end)
end
Handlers.GunM1       = function(v) gunM1Running=false; task.wait(0.05); runGunM1(); notify(v and "Gun M1 ON" or "Gun M1 OFF") end
Handlers.GunM1Player = function() gunM1Running=false; task.wait(0.05); runGunM1() end
Handlers.GunM1NPC    = function() gunM1Running=false; task.wait(0.05); runGunM1() end

local killCard=card(settingsPage,6,154,576,110,"Kill VoidX",nil,"ring")
label(killCard,"Closes the menu and stops its tasks. Run the script again to get it back.",14,38,540,18,12,SUB)
local killButton=button(killCard,"Kill UI",14,66,180,30,Color3.fromRGB(40,20,30))
killButton.TextColor3=RED
local killed,confirming=false,false
local function killUI()
    if killed then return end;killed=true
    local remote=ReplicatedStorage:FindFirstChild("MenuMovement")
    if remote then remote:FireServer("release") end
    for _,connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections);table.clear(Handlers)
    activeSlider,activeKnob,dragStart=nil,nil,nil
    workspace.CurrentCamera.FieldOfView=normalFOV
    blur:Destroy();restoreWorld();fovGui:Destroy()
    SA_FOVCircle:Remove();SA_Tracer:Remove()
    gui:Destroy()
end
killButton.Activated:Connect(function()
    if confirming then killUI();return end
    confirming=true;killButton.Text="Click again to confirm"
    task.delay(3,function() confirming=false;killButton.Text="Kill UI" end)
end)

local function showServerCard()
    local MarketplaceService=game:GetService("MarketplaceService")
    local pop=frame(gui,0,0,260,126,CARD,10)
    pop.AnchorPoint=Vector2.new(1,0)
    pop.Position=UDim2.new(1,-14,0,-140)
    new("UIStroke",{Color=ACCENT,Thickness=1},pop)
    label(pop,"VoidX",14,8,160,20,15,TEXT,true)
    local counter=label(pop,"5s",206,8,40,20,12,SUB,true)
    counter.TextXAlignment=Enum.TextXAlignment.Right
    local nameLabel=label(pop,"Game: loading...",14,34,232,18)
    nameLabel.TextTruncate=Enum.TextTruncate.AtEnd
    local countLabel=label(pop,"",14,56,232,18)
    local countryLabel=label(pop,"Country: loading...",14,78,232,18)
    countryLabel.TextTruncate=Enum.TextTruncate.AtEnd
    local barBack=frame(pop,14,108,232,4,OFF,2)
    local barr=frame(barBack,0,0,232,4,ACCENT,2)
    task.spawn(function()
        local ok,info=pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
        nameLabel.Text="Game: "..((ok and info and info.Name) or game.Name)
    end)
    TweenService:Create(pop,TweenInfo.new(0.4,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
        {Position=UDim2.new(1,-14,0,36)}):Play()
    TweenService:Create(barr,TweenInfo.new(5,Enum.EasingStyle.Linear),{Size=UDim2.fromOffset(0,4)}):Play()
    task.spawn(function()
        for seconds=5,1,-1 do
            counter.Text=seconds.."s"
            countLabel.Text="Players: "..#Players:GetPlayers().." / "..Players.MaxPlayers
            local country=game:GetService("ReplicatedStorage"):GetAttribute("VoidXCountry")
            countryLabel.Text="Country: "..(country or "loading...")
            task.wait(1)
        end
        TweenService:Create(pop,TweenInfo.new(0.3),{Position=UDim2.new(1,-14,0,-140)}):Play()
        task.wait(0.35);pop:Destroy()
    end)
end

local function animateDots()
    local t=0
    task.spawn(function()
        while loaderFrame.Visible do
            t=t+task.wait(0.05)
            for i,d in ipairs(dots) do
                local phase=(t*2.5 - (i-1)*0.4) % (math.pi*2)
                local s=10 + math.max(0, math.sin(phase))*14
                d.Size=UDim2.fromOffset(s,s)
                d.AnchorPoint=Vector2.new(0.5,0.5)
                local alpha=math.max(0.2, math.sin(phase))
                d.BackgroundColor3=ACCENT:Lerp(Color3.new(1,1,1),alpha*0.3)
            end
        end
    end)
end

local function runLoader(isMobile)
    IS_MOBILE = isMobile
    chooserFrame.Visible=false
    loaderFrame.Visible=true
    animateDots()

    local function setProgress(pct)
        loaderSub.Text="Loading... "..math.floor(pct).."%"
        barFill.Size=UDim2.new(pct/100,0,1,0)
    end

    local steps={{0,30,0.6},{30,70,0.9},{70,90,0.5},{90,99,0.7}}
    for _,seg in ipairs(steps) do
        local startP,endP,dur=seg[1],seg[2],seg[3]
        local t0=tick()
        while true do
            local elapsed=(tick()-t0)/dur
            if elapsed>=1 then setProgress(endP);break end
            setProgress(startP+(endP-startP)*elapsed)
            task.wait(0.03)
        end
    end

    task.wait(0.3)
    loaderFrame.Visible=false

    if isMobile then
        window.Size = UDim2.fromOffset(340, 560)
        window.Position = UDim2.fromScale(0.5, 0.5)

        for name, tab in pairs(tabs) do
            tab.Size = UDim2.fromOffset(60, 28)
            tab.BackgroundTransparency = 1
        end
        local tabOrder = {"Combat","Visuals","Misc","Movement","Settings"}
        for i, name in ipairs(tabOrder) do
            local t = tabs[name]
            if t then
                t.Position = UDim2.fromOffset(4 + (i-1)*66, 36)
                t.Size = UDim2.fromOffset(60, 26)
                for _, child in ipairs(t:GetChildren()) do
                    if child:IsA("TextLabel") then child.Visible = false end
                end
            end
        end

        for _, p in pairs(pages) do
            p.Position = UDim2.fromOffset(4, 68)
            p.Size = UDim2.fromOffset(332, 484)
            for _, child in ipairs(p:GetChildren()) do
                if child:IsA("ScrollingFrame") then
                    child.Size = UDim2.fromOffset(332, 440)
                    child.Position = UDim2.fromOffset(0, 44)
                    for _, card2 in ipairs(child:GetChildren()) do
                        if card2:IsA("Frame") then
                            local cw = card2.Size.X.Offset
                            if cw > 320 then
                                card2.Size = UDim2.fromOffset(320, card2.Size.Y.Offset)
                            elseif cw > 160 then
                                if card2.Position.X.Offset > 160 then
                                    card2.Position = UDim2.fromOffset(
                                        4,
                                        card2.Position.Y.Offset + 270)
                                else
                                    card2.Position = UDim2.fromOffset(4, card2.Position.Y.Offset)
                                end
                                card2.Size = UDim2.fromOffset(320, card2.Size.Y.Offset)
                            end
                        end
                    end
                elseif child:IsA("Frame") then
                    if child.Size.X.Offset > 320 then
                        child.Size = UDim2.fromOffset(320, child.Size.Y.Offset)
                    end
                end
            end
        end

        buildMobileToggle()
        applyInterface()
        selectPage("Combat")
        showServerCard()
        return
    end
    window.Visible=true
    applyInterface()
    selectPage("Combat")
    showServerCard()
end

local ESP_Objects = {}
local ESP_RainbowHue = 0

local function espColor(model)
    if Values.Rainbow then
        return Color3.fromHSV(ESP_RainbowHue, 1, 1)
    end
    return Color3.fromHSV(Values.ESPColor or 0.4, 0.9, 1)
end

local function createESP(model, isPlayer)
    if ESP_Objects[model] then return end
    local d = { isPlayer = isPlayer, lines = {} }

    if Values["ESP_Box"] then
        d.boxLines = {}
        for i = 1, 4 do
            local l = Drawing.new("Line")
            l.Thickness = 1.5; l.Visible = false
            table.insert(d.boxLines, l)
        end
    end

    d.skelLines = {}
    local SKEL_PAIRS = {
        {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
        {"LowerTorso","LeftUpperLeg"},{"LowerTorso","RightUpperLeg"},
        {"LeftUpperLeg","LeftLowerLeg"},{"RightUpperLeg","RightLowerLeg"},
        {"UpperTorso","LeftUpperArm"},{"UpperTorso","RightUpperArm"},
    }
    d.skelPairs = SKEL_PAIRS
    for i = 1, #SKEL_PAIRS do
        local l = Drawing.new("Line")
        l.Thickness = 1; l.Visible = false
        table.insert(d.skelLines, l)
    end

    d.hpBG   = Drawing.new("Line"); d.hpBG.Thickness = 4;   d.hpBG.Visible   = false; d.hpBG.Color   = Color3.fromRGB(20,20,20)
    d.hpFill = Drawing.new("Line"); d.hpFill.Thickness = 3;  d.hpFill.Visible = false

    d.arBG   = Drawing.new("Line"); d.arBG.Thickness = 4;   d.arBG.Visible   = false; d.arBG.Color   = Color3.fromRGB(20,20,20)
    d.arFill = Drawing.new("Line"); d.arFill.Thickness = 3;  d.arFill.Visible = false; d.arFill.Color = Color3.fromRGB(100,180,255)

    d.nameLabel        = Drawing.new("Text")
    d.nameLabel.Size   = 13; d.nameLabel.Center = true
    d.nameLabel.Outline= true; d.nameLabel.Visible = false

    d.distLabel        = Drawing.new("Text")
    d.distLabel.Size   = 11; d.distLabel.Center = true
    d.distLabel.Outline= true; d.distLabel.Visible = false

    d.snapLine           = Drawing.new("Line")
    d.snapLine.Thickness = 1; d.snapLine.Visible = false

    d.chamA = Drawing.new("Triangle"); d.chamA.Filled = true; d.chamA.Visible = false; d.chamA.Transparency = 0.6
    d.chamB = Drawing.new("Triangle"); d.chamB.Filled = true; d.chamB.Visible = false; d.chamB.Transparency = 0.6

    d.glowLines = {}
    for i = 1, 4 do
        local l = Drawing.new("Line"); l.Thickness = 6; l.Visible = false; l.Transparency = 0.6
        table.insert(d.glowLines, l)
    end

    ESP_Objects[model] = d
end

local function removeESP(model)
    local d = ESP_Objects[model]
    if not d then return end
    local function rem(obj) if obj then pcall(function() obj:Remove() end) end end
    if d.boxLines then for _,l in ipairs(d.boxLines) do rem(l) end end
    for _,l in ipairs(d.skelLines) do rem(l) end
    rem(d.hpBG); rem(d.hpFill); rem(d.arBG); rem(d.arFill)
    rem(d.nameLabel); rem(d.distLabel); rem(d.snapLine)
    rem(d.chamA); rem(d.chamB)
    for _,l in ipairs(d.glowLines) do rem(l) end
    ESP_Objects[model] = nil
end

local function getScreenBounds(char)
    local cam = workspace.CurrentCamera
    local parts = {"HumanoidRootPart","Head","UpperTorso","LowerTorso","LeftUpperArm","RightUpperArm","LeftUpperLeg","RightUpperLeg"}
    local minX,minY,maxX,maxY = math.huge,math.huge,-math.huge,-math.huge
    local visible = false
    for _,name in ipairs(parts) do
        local p = char:FindFirstChild(name)
        if p then
            local sp, onScreen = cam:WorldToViewportPoint(p.Position)
            if onScreen then
                visible = true
                minX = math.min(minX, sp.X)
                minY = math.min(minY, sp.Y)
                maxX = math.max(maxX, sp.X)
                maxY = math.max(maxY, sp.Y)
            end
        end
    end
    if not visible then return nil end
    minY = minY - 10; maxY = maxY + 4
    return minX, minY, maxX, maxY
end

local function getPartScreenPos(char, partName)
    local p = char:FindFirstChild(partName)
    if not p then return nil end
    local sp, onScreen = workspace.CurrentCamera:WorldToViewportPoint(p.Position)
    if not onScreen then return nil end
    return Vector2.new(sp.X, sp.Y)
end

local NPC_FOLDERS = {"Enemies","NPCs","Bosses","Mobs","Monsters","Alive","Entities","Characters"}

RunService.RenderStepped:Connect(function(dt)
    if Values.Rainbow then
        ESP_RainbowHue = (ESP_RainbowHue + dt * 0.3) % 1
    end

    local espOn  = Values.ESP
    local myChar = player.Character
    local myHRP  = myChar and myChar:FindFirstChild("HumanoidRootPart")

    local targets = {}

    if espOn then

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character then
                local char = plr.Character
                local hum  = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local dist = myHRP and math.floor((myHRP.Position - (char:FindFirstChild("HumanoidRootPart") and char.HumanoidRootPart.Position or myHRP.Position)).Magnitude) or 0
                    table.insert(targets, {model=char, isPlayer=true, hum=hum, name=plr.Name, dist=dist})
                end
            end
        end

    end

    local activeModels = {}
    for _, t in ipairs(targets) do activeModels[t.model] = true end

    local toRemove = {}
    for model in pairs(ESP_Objects) do
        if not activeModels[model] then table.insert(toRemove, model) end
    end
    for _, model in ipairs(toRemove) do removeESP(model) end

    if not espOn then
        local allModels = {}
        for model in pairs(ESP_Objects) do table.insert(allModels, model) end
        for _, model in ipairs(allModels) do removeESP(model) end
        return
    end

    for _, t in ipairs(targets) do
        local char  = t.model
        local hum   = t.hum
        local name  = t.name
        local dist  = t.dist

        createESP(char, t.isPlayer)
        local d = ESP_Objects[char]
        if not d then continue end

        local col    = espColor(char)
        local bx1,by1,bx2,by2 = getScreenBounds(char)
        if not bx1 then
            if d.boxLines then for _,l in ipairs(d.boxLines) do l.Visible=false end end
            for _,l in ipairs(d.skelLines) do l.Visible=false end
            d.hpBG.Visible=false; d.hpFill.Visible=false
            d.arBG.Visible=false; d.arFill.Visible=false
            d.nameLabel.Visible=false; d.distLabel.Visible=false
            d.snapLine.Visible=false
            d.chamA.Visible=false; d.chamB.Visible=false
            for _,l in ipairs(d.glowLines) do l.Visible=false end
            continue
        end

        local tl = Vector2.new(bx1, by1)
        local tr = Vector2.new(bx2, by1)
        local bl = Vector2.new(bx1, by2)
        local br = Vector2.new(bx2, by2)
        local mid = Vector2.new((bx1+bx2)/2, (by1+by2)/2)
        local screenH = by2 - by1

        if Values["ESP_Box"] and d.boxLines then
            local pairs2 = {{tl,tr},{tr,br},{br,bl},{bl,tl}}
            local bthick = Values["ESP_BoxThick"] or 1.5
            for i,pr in ipairs(pairs2) do
                d.boxLines[i].From = pr[1]; d.boxLines[i].To = pr[2]
                d.boxLines[i].Color = col; d.boxLines[i].Thickness = bthick
                d.boxLines[i].Visible = true
            end
        elseif d.boxLines then
            for _,l in ipairs(d.boxLines) do l.Visible=false end
        end

        if Values["ESP_Glow"] then
            local pad = 4
            local gtl = tl - Vector2.new(pad,pad); local gtr = tr + Vector2.new(pad,-pad)
            local gbl = bl + Vector2.new(-pad,pad); local gbr = br + Vector2.new(pad,pad)
            local gp = {{gtl,gtr},{gtr,gbr},{gbr,gbl},{gbl,gtl}}
            for i,pr in ipairs(gp) do
                d.glowLines[i].From=pr[1]; d.glowLines[i].To=pr[2]
                d.glowLines[i].Color=col; d.glowLines[i].Visible=true
            end
        else
            for _,l in ipairs(d.glowLines) do l.Visible=false end
        end

        if Values["ESP_Chams"] then
            d.chamA.PointA=tl; d.chamA.PointB=tr; d.chamA.PointC=br
            d.chamA.Color=col; d.chamA.Visible=true
            d.chamB.PointA=tl; d.chamB.PointB=br; d.chamB.PointC=bl
            d.chamB.Color=col; d.chamB.Visible=true
        else
            d.chamA.Visible=false; d.chamB.Visible=false
        end

        if Values["ESP_Skeleton"] then
            for i,pair in ipairs(d.skelPairs) do
                local a = getPartScreenPos(char, pair[1])
                local b = getPartScreenPos(char, pair[2])
                if a and b then
                    d.skelLines[i].From=a; d.skelLines[i].To=b
                    d.skelLines[i].Color=col; d.skelLines[i].Visible=true
                else
                    d.skelLines[i].Visible=false
                end
            end
        else
            for _,l in ipairs(d.skelLines) do l.Visible=false end
        end

        if Values["ESP_HP Bar"] then
            local hp    = math.clamp(hum.Health / math.max(hum.MaxHealth,1), 0, 1)
            local hpTh  = Values["ESP_HPBarThick"] or 4
            local barX  = bx1 - 6
            d.hpBG.Thickness  = hpTh + 1
            d.hpFill.Thickness= hpTh
            d.hpBG.From   = Vector2.new(barX, by1); d.hpBG.To = Vector2.new(barX, by2)
            d.hpBG.Visible = true
            local fillY = by2 - screenH * hp
            d.hpFill.From  = Vector2.new(barX, fillY); d.hpFill.To = Vector2.new(barX, by2)
            d.hpFill.Color = Color3.fromRGB(math.floor(255*(1-hp)), math.floor(255*hp), 60)
            d.hpFill.Visible = true
        else
            d.hpBG.Visible=false; d.hpFill.Visible=false
        end

        if Values["ESP_Armor Bar"] then
            local armor = 0
            pcall(function()
                local armorVal = char:FindFirstChild("Armor") or char:FindFirstChild("Defence") or char:FindFirstChild("Block")
                if armorVal then armor = math.clamp((armorVal.Value or 0)/100, 0, 1) end
            end)
            local barX = bx2 + 6
            d.arBG.From   = Vector2.new(barX, by1); d.arBG.To = Vector2.new(barX, by2)
            d.arBG.Visible = true
            local fillY = by2 - screenH * armor
            d.arFill.From  = Vector2.new(barX, fillY); d.arFill.To = Vector2.new(barX, by2)
            d.arFill.Visible = true
        else
            d.arBG.Visible=false; d.arFill.Visible=false
        end

        if Values["ESP_Name"] then
            d.nameLabel.Text     = name
            d.nameLabel.Size     = Values["ESP_NameSize"] or 13
            d.nameLabel.Position = Vector2.new((bx1+bx2)/2, by1 - 16)
            d.nameLabel.Color    = col
            d.nameLabel.Visible  = true
        else
            d.nameLabel.Visible = false
        end

        if Values["ESP_Distance"] then
            d.distLabel.Text     = dist.."m"
            d.distLabel.Size     = Values["ESP_DistSize"] or 11
            d.distLabel.Position = Vector2.new((bx1+bx2)/2, by2 + 2)
            d.distLabel.Color    = SUB
            d.distLabel.Visible  = true
        else
            d.distLabel.Visible = false
        end

        if Values["ESP_Snaplines"] then
            local vp     = workspace.CurrentCamera.ViewportSize
            local anchor = Values["ESP_SnapAnchor"] or "Bottom"
            local fromY
            if anchor == "Top" then
                fromY = 0
            elseif anchor == "Center" then
                fromY = vp.Y / 2
            else
                fromY = vp.Y
            end
            d.snapLine.Thickness = Values["ESP_SnapThick"] or 1
            d.snapLine.From      = Vector2.new(vp.X/2, fromY)
            d.snapLine.To        = Vector2.new((bx1+bx2)/2, by2)
            d.snapLine.Color     = col
            d.snapLine.Visible   = true
        else
            d.snapLine.Visible = false
        end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    if plr.Character then removeESP(plr.Character) end
end)
Players.PlayerAdded:Connect(function(plr)
    plr.CharacterRemoving:Connect(function(char)
        removeESP(char)
    end)
end)
for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= player then
        plr.CharacterRemoving:Connect(function(char) removeESP(char) end)
    end
end

Handlers.ESP = function(v)
    if not v then
        local all = {}
        for model in pairs(ESP_Objects) do table.insert(all, model) end
        for _, model in ipairs(all) do removeESP(model) end
    end
end

mobBtn.Activated:Connect(function()
    if chooserDone then return end;chooserDone=true
    task.spawn(runLoader, true)
end)
pcBtn.Activated:Connect(function()
    if chooserDone then return end;chooserDone=true
    task.spawn(runLoader, false)
end)

task.spawn(function()
    task.wait(0.5)
    if not chooserDone then
        chooserDone = true
        runLoader(false)
    end
end)