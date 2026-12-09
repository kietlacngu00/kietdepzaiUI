--[[
╔══════════════════════════════════════════════════════╗
║        BLOXHUB — Hybrid UI (RedzLib + Nousigi)        ║
║  Layout : RedzLib-style (gọn, resizable, sidebar)     ║
║  Theme  : Nousigi-style (đỏ/vàng, dark)               ║
║  Icons  : Footagesus/Icons (lucide)                   ║
║  Toggle : RightControl                                ║
╚══════════════════════════════════════════════════════╝
]]

-- ══════════════════════════════════════════════════════
-- 1. GUARD + SERVICES
-- ══════════════════════════════════════════════════════
if getgenv().__BH_GUI then pcall(function() getgenv().__BH_GUI:Destroy() end) end

local TS  = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RS  = game:GetService("RunService")
local PL  = game:GetService("Players")
local HS  = game:GetService("HttpService")
local LP  = PL.LocalPlayer
local PG  = LP:WaitForChild("PlayerGui")

local function setid(n) local f=setthreadidentity or set_thread_identity; if f then pcall(f,n) end end
setid(8)

-- ══════════════════════════════════════════════════════
-- 2. LOAD ICON LIB
-- ══════════════════════════════════════════════════════
local Icons
pcall(function()
    Icons = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua", true))()
end)

-- ══════════════════════════════════════════════════════
-- 3. THEME (Nousigi colors: đỏ + viền trắng mỏng)
-- ══════════════════════════════════════════════════════
local T = {
    Bg       = Color3.fromRGB(16, 16, 20),
    Surface  = Color3.fromRGB(22, 22, 27),
    Row      = Color3.fromRGB(26, 26, 32),
    RowH     = Color3.fromRGB(34, 34, 42),
    Accent   = Color3.fromRGB(230, 30, 30),   -- đỏ Nousigi
    Gold     = Color3.fromRGB(230, 180, 40),  -- vàng phụ
    White    = Color3.fromRGB(240, 240, 245),
    Muted    = Color3.fromRGB(145, 140, 160),
    Border   = Color3.fromRGB(255, 255, 255), -- viền trắng mỏng như Nousigi
    Off      = Color3.fromRGB(48, 46, 56),
    Notif    = Color3.fromRGB(16, 16, 20),
}
local Font = { Heavy=Enum.Font.GothamBlack, Bold=Enum.Font.GothamBold, Medium=Enum.Font.GothamSemibold, Normal=Enum.Font.Gotham }

-- ══════════════════════════════════════════════════════
-- 4. HELPERS
-- ══════════════════════════════════════════════════════
local function tw(o,p,t,s,d) local ti=TweenInfo.new(t or 0.18,s or Enum.EasingStyle.Quad,d or Enum.EasingDirection.Out); local x=TS:Create(o,ti,p); x:Play(); return x end
local function inst(cls,props,parent) local o=Instance.new(cls); for k,v in pairs(props or {}) do o[k]=v end; if parent then o.Parent=parent end; return o end
local function corner(o,r) inst("UICorner",{CornerRadius=UDim.new(0,r or 8)},o) end
local function uistroke(o,c,th,tr) return inst("UIStroke",{Color=c or T.Border,Thickness=th or 1,Transparency=tr or 0.7,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},o) end
local function pad(o,l,r,t,b) inst("UIPadding",{PaddingLeft=UDim.new(0,l or 0),PaddingRight=UDim.new(0,r or 0),PaddingTop=UDim.new(0,t or 0),PaddingBottom=UDim.new(0,b or 0)},o) end
local function list(o,dir,ha,va,gap) inst("UIListLayout",{FillDirection=dir or Enum.FillDirection.Vertical,HorizontalAlignment=ha or Enum.HorizontalAlignment.Left,VerticalAlignment=va or Enum.VerticalAlignment.Top,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,gap or 0)},o) end
local function isP(i) return i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch end
local function isM(i) return i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch end

local function mkIcon(name,parent,sz,color,pack)
    if not Icons then return nil end
    local ok,res = pcall(function()
        local o = Icons.Image({Icon=name,Type=pack or "lucide",Colors={color or T.Muted},Size=UDim2.fromOffset(sz or 16,sz or 16)})
        if o and o.IconFrame then o.IconFrame.Parent=parent; return o.IconFrame end
    end)
    if ok then return res end
    return nil
end

-- Drag kiểu RedzLib: dùng tween mượt theo input
local function makeDrag(handle, target, respectScale)
    local dragging, dragStart, startPos = false, nil, nil
    handle.InputBegan:Connect(function(inp)
        if isP(inp) then
            dragging  = true
            dragStart = inp.Position
            startPos  = target.Position
        end
    end)
    handle.InputEnded:Connect(function(inp) if isP(inp) then dragging=false end end)
    UIS.InputChanged:Connect(function(inp)
        if dragging and isM(inp) then
            local delta = inp.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset+delta.X, startPos.Y.Scale, startPos.Y.Offset+delta.Y)
        end
    end)
end

local function fmt(n) n=tonumber(n) or 0; local s=tostring(math.floor(n)); local r,l="",#s
    for i=1,l do if i>1 and (l-i+1)%3==0 then r=r.."," end; r=r..s:sub(i,i) end; return r end
local function fmtT(s) return string.format("%02d:%02d:%02d",math.floor(s/3600),math.floor((s%3600)/60),s%60) end

-- ══════════════════════════════════════════════════════
-- 5. GUI ROOT + BLUR
-- ══════════════════════════════════════════════════════
local gui = inst("ScreenGui",{Name="BH_Hybrid",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=999,IgnoreGuiInset=true})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end; gui.Parent=game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent=PG end
getgenv().__BH_GUI = gui

local blur = inst("BlurEffect",{Size=0},game:GetService("Lighting"))
tw(blur,{Size=10},0.4)
gui.AncestryChanged:Connect(function() if not gui.Parent then tw(blur,{Size=0},0.3); task.delay(0.4,function() pcall(function() blur:Destroy() end) end) end end)

-- ══════════════════════════════════════════════════════
-- 6. NOTIFICATIONS
-- ══════════════════════════════════════════════════════
local nHolder = inst("Frame",{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-16,1,-16),Size=UDim2.new(0,280,0,0),BackgroundTransparency=1,AutomaticSize=Enum.AutomaticSize.Y,ZIndex=25},gui)
list(nHolder,Enum.FillDirection.Vertical,nil,Enum.VerticalAlignment.Bottom,8)
local nIdx=0
local function notify(title,msg,dur)
    nIdx=nIdx+1; dur=dur or 4
    local card=inst("Frame",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=T.Notif,BorderSizePixel=0,BackgroundTransparency=1,LayoutOrder=nIdx,ZIndex=25},nHolder)
    corner(card,10); uistroke(card,T.Accent,1,0.3); pad(card,12,12,9,9); list(card,nil,nil,nil,3)
    inst("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,16),Text=tostring(title),Font=Font.Bold,TextSize=12,TextColor3=T.Accent,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=1,ZIndex=26},card)
    inst("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=tostring(msg),Font=Font.Normal,TextSize=11,TextColor3=T.White,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=2,ZIndex=26},card)
    local bb=inst("Frame",{Size=UDim2.new(1,0,0,2),BackgroundColor3=T.Off,BorderSizePixel=0,LayoutOrder=3,ZIndex=26},card); corner(bb,1)
    local bf=inst("Frame",{Size=UDim2.new(1,0,1,0),BackgroundColor3=T.Accent,BorderSizePixel=0,ZIndex=26},bb); corner(bf,1)
    tw(card,{BackgroundTransparency=0.05},0.2)
    task.spawn(function()
        local st=tick()
        while tick()-st<dur do bf.Size=UDim2.new(1-((tick()-st)/dur),0,1,0); task.wait(0.03) end
        tw(card,{BackgroundTransparency=1},0.25); task.wait(0.3); pcall(function() card:Destroy() end)
    end)
end

-- ══════════════════════════════════════════════════════
-- 7. MAIN WINDOW (resizable — RedzLib style)
-- ══════════════════════════════════════════════════════
local MIN_W, MIN_H = 480, 320
local MAX_W, MAX_H = 900, 600
local W, H = 700, 420
local SIDEBAR_MIN, SIDEBAR_MAX = 110, 220
local sidebarW = 140

local win = inst("Frame",{
    Name="Window", AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.new(0.5,0,0.5,0), Size=UDim2.fromOffset(W,H),
    BackgroundColor3=T.Bg, BackgroundTransparency=0.04, BorderSizePixel=0,
    ClipsDescendants=true, ZIndex=2,
},gui)
corner(win,14)
uistroke(win, T.Border, 1.3, 0.55)  -- viền trắng mỏng như Nousigi
-- subtle gradient
inst("UIGradient",{Color=ColorSequence.new(Color3.fromRGB(255,255,255),Color3.fromRGB(200,200,200)),Rotation=45,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.85),NumberSequenceKeypoint.new(1,0.95)})}, win:FindFirstChildOfClass("UIStroke"))

-- ══════════════════════════════════════════════════════
-- 8. MINIMIZE SYSTEM (fix bug: chỉ đổi Size.Y, Position không đổi)
-- ══════════════════════════════════════════════════════
local minimized = false
local savedSize = win.Size

local content -- forward decl

local function setMinimize(v)
    minimized = v
    if v then
        savedSize = win.Size
        tw(win, {Size = UDim2.new(savedSize.X.Scale, savedSize.X.Offset, 0, 46)}, 0.25)
        if content then content.Visible = false end
    else
        tw(win, {Size = savedSize}, 0.25)
        task.delay(0.1, function() if content then content.Visible = true end end)
    end
end

-- ══════════════════════════════════════════════════════
-- 9. OPEN/CLOSE SLIDE (toggle UI hoàn toàn — fix position bug)
-- ══════════════════════════════════════════════════════
local isOpen  = true
local homePos = win.Position
local sliding = false

local function setOpen(v)
    if sliding then return end
    sliding=true; isOpen=v
    if v then
        win.Visible=true
        tw(win,{Position=homePos},0.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out)
        tw(blur,{Size=10},0.3)
        task.delay(0.38,function() sliding=false end)
    else
        homePos = win.Position -- LƯU vị trí hiện tại trước khi ẩn (key fix)
        local closePos = UDim2.new(homePos.X.Scale,homePos.X.Offset,homePos.Y.Scale+1.3,homePos.Y.Offset)
        tw(win,{Position=closePos},0.3,Enum.EasingStyle.Back,Enum.EasingDirection.In)
        tw(blur,{Size=0},0.3)
        task.delay(0.32,function() win.Visible=false; sliding=false end)
    end
end

UIS.InputBegan:Connect(function(i,gp) if gp then return end; if i.KeyCode==Enum.KeyCode.RightControl then setOpen(not isOpen) end end)

-- ══════════════════════════════════════════════════════
-- 10. TOGGLE BUTTON NGOÀI (draggable)
-- ══════════════════════════════════════════════════════
local tBtn=inst("TextButton",{Name="TBtn",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0,46,0.5,0),Size=UDim2.fromOffset(46,46),BackgroundColor3=T.Bg,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=16},gui)
corner(tBtn,23); uistroke(tBtn,T.Accent,1.6,0.15)
local tIconF=inst("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(24,24),BackgroundTransparency=1,ZIndex=17},tBtn)
task.spawn(function() task.wait(0.2); if not mkIcon("shield",tIconF,24,T.Accent,"lucide") then inst("TextLabel",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(24,24),BackgroundTransparency=1,Text="B",Font=Font.Heavy,TextSize=18,TextColor3=T.Accent,ZIndex=17},tBtn) end end)

local tbD,tbS,tbM,tbMov=false,nil,nil,false
tBtn.InputBegan:Connect(function(i) if isP(i) then tbD=true;tbS=tBtn.Position;tbM=i.Position;tbMov=false; tw(tBtn,{Size=UDim2.fromOffset(40,40)},0.1) end end)
tBtn.InputEnded:Connect(function(i) if isP(i) then tbD=false; tw(tBtn,{Size=UDim2.fromOffset(46,46)},0.1); if not tbMov then setOpen(not isOpen) end end end)
UIS.InputChanged:Connect(function(i)
    if tbD and isM(i) then
        local d=i.Position-tbM; if d.Magnitude>5 then tbMov=true end
        tBtn.Position=UDim2.new(tbS.X.Scale,tbS.X.Offset+d.X,tbS.Y.Scale,tbS.Y.Offset+d.Y)
    end
end)

-- ══════════════════════════════════════════════════════
-- 11. TITLE BAR
-- ══════════════════════════════════════════════════════
local titleBar=inst("Frame",{Size=UDim2.new(1,0,0,46),BackgroundColor3=T.Surface,BackgroundTransparency=0.1,BorderSizePixel=0,ZIndex=3},win)
-- Divider đỏ dưới titlebar
inst("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,0),Size=UDim2.new(1,0,0,1),BackgroundColor3=T.Accent,BackgroundTransparency=0.4,BorderSizePixel=0,ZIndex=4},titleBar)

local logoF=inst("Frame",{Position=UDim2.new(0,12,0,11),Size=UDim2.fromOffset(22,22),BackgroundTransparency=1,ZIndex=4},titleBar)
task.spawn(function() task.wait(0.15); mkIcon("flame",logoF,22,T.Accent,"lucide") end)
inst("TextLabel",{Position=UDim2.new(0,42,0,6),Size=UDim2.new(0,200,0,18),BackgroundTransparency=1,Text="BLOXHUB",Font=Font.Heavy,TextSize=15,TextColor3=T.Accent,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=4},titleBar)
inst("TextLabel",{Position=UDim2.new(0,42,0,24),Size=UDim2.new(0,250,0,14),BackgroundTransparency=1,Text="Blox Fruits · "..os.date("%H:%M"),Font=Font.Normal,TextSize=10,TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=4},titleBar)

local closeBtn=inst("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(24,20),BackgroundColor3=T.Row,BorderSizePixel=0,Text="✕",Font=Font.Bold,TextSize=11,TextColor3=T.White,AutoButtonColor=true,ZIndex=5},titleBar)
corner(closeBtn,6)
closeBtn.MouseButton1Click:Connect(function()
    tw(blur,{Size=0},0.25); tw(win,{Size=UDim2.fromOffset(win.AbsoluteSize.X,0)},0.2)
    task.delay(0.22,function() pcall(function() gui:Destroy() end) end)
end)

local minBtn=inst("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-38,0.5,0),Size=UDim2.fromOffset(24,20),BackgroundColor3=T.Row,BorderSizePixel=0,Text="—",Font=Font.Bold,TextSize=11,TextColor3=T.White,AutoButtonColor=true,ZIndex=5},titleBar)
corner(minBtn,6)
minBtn.MouseButton1Click:Connect(function() setMinimize(not minimized) end)

makeDrag(titleBar, win)

-- ══════════════════════════════════════════════════════
-- 12. CONTENT: SIDEBAR + PAGES + RESIZE HANDLES
-- ══════════════════════════════════════════════════════
content = inst("Frame",{Name="Content",Position=UDim2.new(0,0,0,46),Size=UDim2.new(1,0,1,-46),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},win)

local sidebar = inst("ScrollingFrame",{
    Name="Sidebar", Size=UDim2.new(0,sidebarW,1,0),
    BackgroundColor3=T.Surface, BackgroundTransparency=0.15, BorderSizePixel=0,
    ScrollBarThickness=2, ScrollBarImageColor3=T.Accent, ScrollBarImageTransparency=0.3,
    CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y,
    ZIndex=3,
},content)
list(sidebar,nil,Enum.HorizontalAlignment.Center,nil,2); pad(sidebar,6,6,8,8)

local pages = inst("Frame",{Name="Pages",Position=UDim2.new(0,sidebarW,0,0),Size=UDim2.new(1,-sidebarW,1,0),BackgroundTransparency=1,ClipsDescendants=true,ZIndex=2},content)

-- Sidebar resize handle (kéo ngang để resize sidebar width)
local sbHandle = inst("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0,sidebarW,0,0),Size=UDim2.new(0,6,1,0),BackgroundTransparency=1,ZIndex=10},content)
local sbHDrag=false
sbHandle.InputBegan:Connect(function(i) if isP(i) then sbHDrag=true end end)
sbHandle.InputEnded:Connect(function(i) if isP(i) then sbHDrag=false end end)
UIS.InputChanged:Connect(function(i)
    if sbHDrag and isM(i) then
        local relX = i.Position.X - win.AbsolutePosition.X
        sidebarW = math.clamp(relX, SIDEBAR_MIN, SIDEBAR_MAX)
        sidebar.Size = UDim2.new(0,sidebarW,1,0)
        pages.Position = UDim2.new(0,sidebarW,0,0)
        pages.Size = UDim2.new(1,-sidebarW,1,0)
        sbHandle.Position = UDim2.new(0,sidebarW,0,0)
    end
end)

-- Corner resize handle (kéo để resize cả window)
local resizeHandle = inst("Frame",{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,0,1,0),Size=UDim2.fromOffset(16,16),BackgroundTransparency=1,ZIndex=10},win)
inst("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="◢",Font=Font.Bold,TextSize=12,TextColor3=T.Muted,Rotation=0,ZIndex=10},resizeHandle)
local rzDrag, rzStart, rzSize = false, nil, nil
resizeHandle.InputBegan:Connect(function(i) if isP(i) then rzDrag=true; rzStart=i.Position; rzSize=win.Size end end)
resizeHandle.InputEnded:Connect(function(i) if isP(i) then rzDrag=false end end)
UIS.InputChanged:Connect(function(i)
    if rzDrag and isM(i) and not minimized then
        local d = i.Position - rzStart
        local newW = math.clamp(rzSize.X.Offset + d.X, MIN_W, MAX_W)
        local newH = math.clamp(rzSize.Y.Offset + d.Y, MIN_H, MAX_H)
        win.Size = UDim2.fromOffset(newW, newH)
    end
end)

-- ══════════════════════════════════════════════════════
-- 13. TAB SYSTEM (RedzLib style: flat rows, no big cards)
-- ══════════════════════════════════════════════════════
local Pages, ActiveTab = {}, nil

local function selTab(tab)
    if ActiveTab==tab then return end
    if ActiveTab then
        ActiveTab.page.Visible=false
        tw(ActiveTab.btn,{BackgroundTransparency=1},0.1)
        ActiveTab.txt.TextColor3=T.Muted
        ActiveTab.bar.Visible=false
    end
    ActiveTab=tab; tab.page.Visible=true
    tw(tab.btn,{BackgroundTransparency=0.88},0.1)
    tab.txt.TextColor3=T.White; tab.bar.Visible=true
end

local function newTab(iconName, label)
    local idx=#Pages+1
    local btn=inst("TextButton",{Size=UDim2.new(1,0,0,38),BackgroundColor3=T.Accent,BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false,LayoutOrder=idx,ZIndex=4},sidebar)
    corner(btn,7)
    local row=inst("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,8,0.5,0),Size=UDim2.new(1,-16,0,22),BackgroundTransparency=1,ZIndex=4},btn)
    list(row,Enum.FillDirection.Horizontal,nil,Enum.VerticalAlignment.Center,7)
    local iconF=inst("Frame",{Size=UDim2.fromOffset(16,16),BackgroundTransparency=1,LayoutOrder=1,ZIndex=5},row)
    task.spawn(function() task.wait(0.1) mkIcon(iconName,iconF,16,T.Muted,"lucide") end)
    local txt=inst("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,-23,1,0),Text=label,Font=Font.Medium,TextSize=11,TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,LayoutOrder=2,ZIndex=5},row)
    local bar=inst("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(2,20),BackgroundColor3=T.Accent,BorderSizePixel=0,Visible=false,ZIndex=5},btn)

    btn.MouseEnter:Connect(function() if ActiveTab and ActiveTab.btn==btn then return end; tw(btn,{BackgroundTransparency=0.94},0.08) end)
    btn.MouseLeave:Connect(function() if ActiveTab and ActiveTab.btn==btn then return end; tw(btn,{BackgroundTransparency=1},0.08) end)

    local page=inst("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=T.Accent,ScrollBarImageTransparency=0.4,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,Visible=false,ZIndex=2},pages)
    pad(page,12,14,10,10)
    list(page,nil,nil,nil,0)

    local tab={btn=btn,txt=txt,bar=bar,page=page,sN=0}
    Pages[idx]=tab
    btn.MouseButton1Click:Connect(function() selTab(tab) end)
    if idx==1 then selTab(tab) end

    -- ── Section (flat, RedzLib-style: header + divider, no card bg) ──
    local function newSec(title)
        tab.sN=tab.sN+1
        local wrap = inst("Frame",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=tab.sN},tab.page)
        list(wrap,nil,nil,nil,2)

        local head=inst("Frame",{Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,LayoutOrder=0},wrap)
        inst("TextLabel",{Position=UDim2.new(0,0,0,0),Size=UDim2.new(0,0,1,0),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,Text=string.upper(title),Font=Font.Bold,TextSize=11,TextColor3=T.Accent,TextXAlignment=Enum.TextXAlignment.Left},head)
        inst("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,-2),Size=UDim2.new(1,0,0,1),BackgroundColor3=T.Off,BorderSizePixel=0},head)

        local body=inst("Frame",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=1},wrap)
        list(body,nil,nil,nil,1)
        pad(wrap,0,0,0,10)

        local rN=0
        local sec={}

        local function mkRow(h,lbl)
            rN=rN+1
            local row=inst("TextButton",{Size=UDim2.new(1,0,0,h or 32),BackgroundColor3=T.Row,BackgroundTransparency=0.3,BorderSizePixel=0,AutoButtonColor=false,Text="",LayoutOrder=rN,ZIndex=3},body)
            corner(row,6)
            if lbl then
                inst("TextLabel",{Position=UDim2.new(0,10,0,0),Size=UDim2.new(0.55,0,1,0),BackgroundTransparency=1,Text=lbl,Font=Font.Normal,TextSize=12,TextColor3=T.White,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4},row)
            end
            row.MouseEnter:Connect(function() tw(row,{BackgroundTransparency=0.1},0.07) end)
            row.MouseLeave:Connect(function() tw(row,{BackgroundTransparency=0.3},0.07) end)
            return row
        end

        -- LABEL
        function sec.Label(text)
            rN=rN+1
            local row=inst("Frame",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=rN},body)
            pad(row,10,10,3,3)
            local lbl=inst("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text=tostring(text),Font=Font.Normal,TextSize=11,TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true},row)
            return lbl
        end

        -- TOGGLE
        function sec.Toggle(lbl,def,cb)
            local row=mkRow(32,lbl)
            local pill=inst("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(34,17),BackgroundColor3=def and T.Accent or T.Off,BorderSizePixel=0,ZIndex=4},row); corner(pill,9)
            local knob=inst("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=def and UDim2.new(1,-14,0.5,0) or UDim2.new(0,3,0.5,0),Size=UDim2.fromOffset(11,11),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=5},pill); corner(knob,6)
            local state=def==true; local obj={}
            local function set(v,fire)
                state=v; tw(pill,{BackgroundColor3=v and T.Accent or T.Off},0.1)
                tw(knob,{Position=v and UDim2.new(1,-14,0.5,0) or UDim2.new(0,3,0.5,0)},0.1)
                if fire and cb then task.spawn(cb,v) end
            end
            row.MouseButton1Click:Connect(function() set(not state,true) end)
            obj.Set=function(v) set(v,true) end; obj.Get=function() return state end
            if def and cb then task.spawn(cb,def) end
            return obj
        end

        -- BUTTON
        function sec.Button(lbl,cb,iconN)
            local row=mkRow(32,lbl)
            local rf=inst("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(16,16),BackgroundTransparency=1,ZIndex=4},row)
            if iconN then task.spawn(function() task.wait(0.1); mkIcon(iconN,rf,14,T.Accent,"lucide") end)
            else inst("TextLabel",{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text="›",Font=Font.Heavy,TextSize=16,TextColor3=T.Accent,ZIndex=4},rf) end
            row.MouseButton1Click:Connect(function()
                tw(row,{BackgroundTransparency=0},0.06); task.delay(0.1,function() tw(row,{BackgroundTransparency=0.3},0.12) end)
                if cb then task.spawn(cb) end
            end)
        end

        -- SLIDER
        function sec.Slider(lbl,min,max,def,cb)
            local row=mkRow(46,lbl)
            local value=math.clamp(def or min,min,max)
            local vb=inst("TextBox",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-8,0,4),Size=UDim2.fromOffset(50,16),BackgroundColor3=T.Bg,BorderSizePixel=0,Font=Font.Normal,TextSize=10,TextColor3=T.White,ClearTextOnFocus=false,Text=tostring(value),ZIndex=4},row); corner(vb,4)
            local track=inst("Frame",{Position=UDim2.new(0,10,0,28),Size=UDim2.new(1,-20,0,5),BackgroundColor3=T.Off,BorderSizePixel=0,ZIndex=4},row); corner(track,3)
            local fill=inst("Frame",{Size=UDim2.new((value-min)/math.max(max-min,1),0,1,0),BackgroundColor3=T.Accent,BorderSizePixel=0,ZIndex=5},track); corner(fill,3)
            local obj={}
            local function paint() fill.Size=UDim2.new((value-min)/math.max(max-min,1),0,1,0); vb.Text=tostring(value) end
            local function fire() if cb then task.spawn(cb,value) end end
            local function fromX(x) local r=math.clamp((x-track.AbsolutePosition.X)/math.max(track.AbsoluteSize.X,1),0,1); value=math.floor(min+r*(max-min)); paint() end
            track.InputBegan:Connect(function(inp)
                if not isP(inp) then return end; fromX(inp.Position.X)
                local mv,en
                mv=UIS.InputChanged:Connect(function(i) if isM(i) then fromX(i.Position.X) end end)
                en=UIS.InputEnded:Connect(function(i) if isP(i) then mv:Disconnect();en:Disconnect();fire() end end)
            end)
            vb.FocusLost:Connect(function() local n=tonumber(vb.Text); if n then value=math.clamp(n,min,max);paint();fire() else paint() end end)
            paint(); if cb then task.spawn(cb,value) end
            obj.Set=function(v) value=math.clamp(v,min,max);paint();fire() end; obj.Get=function() return value end
            return obj
        end

        -- DROPDOWN
        function sec.Dropdown(lbl,list2,def,cb)
            local row=mkRow(32,lbl)
            local value=def or list2[1]
            local dbtn=inst("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(110,22),BackgroundColor3=T.Off,BorderSizePixel=0,Font=Font.Normal,TextSize=11,TextColor3=T.White,AutoButtonColor=false,Text="  "..tostring(value),TextXAlignment=Enum.TextXAlignment.Left,ZIndex=4},row)
            corner(dbtn,5)
            local obj={}
            dbtn.MouseButton1Click:Connect(function()
                local pop=inst("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,1,2),Size=UDim2.fromOffset(110,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=T.Surface,BorderSizePixel=0,ZIndex=14},dbtn)
                corner(pop,6); uistroke(pop,T.Accent,1,0.3); list(pop,nil,nil,nil,0)
                for _,n in ipairs(list2) do
                    local ib=inst("TextButton",{Size=UDim2.new(1,0,0,26),BackgroundTransparency=1,Font=Font.Normal,TextSize=11,TextColor3=n==value and T.Accent or T.White,Text="  "..n,AutoButtonColor=false,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=15},pop)
                    ib.MouseEnter:Connect(function() tw(ib,{BackgroundTransparency=0.85,BackgroundColor3=T.Accent},0.07) end)
                    ib.MouseLeave:Connect(function() tw(ib,{BackgroundTransparency=1},0.07) end)
                    ib.MouseButton1Click:Connect(function() value=n; dbtn.Text="  "..n; pcall(function() pop:Destroy() end); if cb then task.spawn(cb,n) end end)
                end
                local conn; conn=UIS.InputBegan:Connect(function(i)
                    if isP(i) then task.wait(0.05)
                        local ok2=pcall(function()
                            local mp=UIS:GetMouseLocation(); local ap=pop.AbsolutePosition; local as=pop.AbsoluteSize
                            if mp.X<ap.X or mp.X>ap.X+as.X or mp.Y<ap.Y or mp.Y>ap.Y+as.Y then pop:Destroy(); conn:Disconnect() end
                        end)
                        if not ok2 then pcall(function() pop:Destroy() end); conn:Disconnect() end
                    end
                end)
            end)
            obj.Set=function(v) value=v;dbtn.Text="  "..v; if cb then task.spawn(cb,v) end end; obj.Get=function() return value end
            return obj
        end

        -- INPUT
        function sec.Input(lbl,ph,def,cb)
            local row=mkRow(32,lbl)
            local tb=inst("TextBox",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(130,22),BackgroundColor3=T.Bg,BorderSizePixel=0,Text=def or "",PlaceholderText=ph or "",PlaceholderColor3=T.Muted,Font=Font.Normal,TextSize=11,TextColor3=T.White,ClearTextOnFocus=false,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4},row)
            corner(tb,5); pad(tb,6,6,0,0)
            tb.FocusLost:Connect(function() if cb then task.spawn(cb,tb.Text) end end)
            local obj={}; obj.Set=function(v) tb.Text=tostring(v or "") end; obj.Get=function() return tb.Text end
            return obj
        end

        return sec
    end

    tab.Section = newSec
    return tab
end

-- ══════════════════════════════════════════════════════
-- 14. ALL TABS
-- ══════════════════════════════════════════════════════

-- 🏠 DASHBOARD
local dashT=newTab("home","Dashboard")
local charSec=dashT.Section("Nhân Vật")
local lvlL=charSec.Label("Level: —")
local beliL=charSec.Label("Beli: —")
local fragL=charSec.Label("Fragment: —")
local hpL=charSec.Label("HP: —")
charSec.Toggle("Anti AFK",true,function(v)
    getgenv().__afk=v
    if v then local vu=game:GetService("VirtualUser")
        LP.Idled:Connect(function() if getgenv().__afk then vu:Button2Down(Vector2.new(0,0),workspace.CurrentCamera.CFrame); task.wait(1); vu:Button2Up(Vector2.new(0,0),workspace.CurrentCamera.CFrame) end end)
    end
end)
charSec.Toggle("Infinite Jump",false,function(v)
    getgenv().__ij=v
    if v then getgenv().__ijc=UIS.JumpRequest:Connect(function() if getgenv().__ij then local h=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end end)
    elseif getgenv().__ijc then getgenv().__ijc:Disconnect() end
end)
charSec.Toggle("No Clip",false,function(v)
    getgenv().__nc=v
    if v then getgenv().__ncc=RS.Stepped:Connect(function() if getgenv().__nc and LP.Character then for _,p in pairs(LP.Character:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end end)
    elseif getgenv().__ncc then getgenv().__ncc:Disconnect() end
end)
charSec.Slider("Walk Speed",16,500,16,function(v) local h=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=v end end)
charSec.Slider("Jump Power",7,500,7,function(v) local h=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid"); if h then h.JumpPower=v end end)

local equipSec=dashT.Section("Trang Bị")
local fruitL=equipSec.Label("Trái: —")
local meleeL=equipSec.Label("Võ: —")
local swordL=equipSec.Label("Kiếm: —")
local gunL=equipSec.Label("Súng: —")

local metaSec=dashT.Section("Server")
local raceL=metaSec.Label("Tộc: —")
local srvL=metaSec.Label("Players: —")
local timeL=metaSec.Label("Uptime: 00:00:00")
metaSec.Button("Teleport to Spawn",function()
    local c=LP.Character; if c and c:FindFirstChild("HumanoidRootPart") then c.HumanoidRootPart.CFrame=CFrame.new(0,10,0); notify("TP","Đã TP về spawn!",2) end
end,"map-pin")

-- ⚔️ AUTO FARM
local farmT=newTab("sword","Auto Farm")
local farmSec=farmT.Section("Farming")
farmSec.Toggle("Auto Farm",false,function(v) getgenv().__af=v; notify("Farm",v and "Bật ✅"or"Tắt",2) end)
farmSec.Toggle("Auto Attack",false,function(v) getgenv().__aa=v end)
farmSec.Toggle("Auto Skill",false,function(v) getgenv().__as=v end)
farmSec.Toggle("Auto Collect",false,function(v) getgenv().__ac=v end)
farmSec.Slider("Farm Radius",10,2000,250,function(v) getgenv().__fr=v end)
farmSec.Dropdown("Farm Method",{"Kill Mob","Quest Farm","Boss Farm","Chest Farm","Stack Farm"},"Kill Mob",function(v) notify("Method",v,2) end)
farmSec.Dropdown("Target Sea",{"Sea 1","Sea 2","Sea 3"},"Sea 1",function(v) end)

local questSec=farmT.Section("Quest")
questSec.Toggle("Auto Quest",false,function(v) getgenv().__aq=v end)
questSec.Toggle("Skip Bad Quest",false,function(v) end)
questSec.Toggle("Auto Revive",false,function(v) end)
questSec.Toggle("Auto Rejoin",false,function(v) end)
questSec.Slider("Kill Count Target",1,500,50,function(v) end)

local stackSec=farmT.Section("Stack Farm")
stackSec.Toggle("Auto Stack Farm",false,function(v) notify("Stack",v and "Bật"or"Tắt",2) end)
stackSec.Slider("Stack Size",1,50,10,function(v) end)
stackSec.Toggle("Skip Lag Server",false,function(v) end)

-- 🌊 SEA EVENT
local seaT=newTab("waves","Sea Event")
local seaSec=seaT.Section("Sea Events")
seaSec.Toggle("Auto Sea Event",false,function(v) notify("Sea",v and "Bật"or"Tắt",2) end)
seaSec.Toggle("Leviathan Event",false,function(v) end)
seaSec.Toggle("Kitsune Event",false,function(v) end)
seaSec.Toggle("Sea Beast Kill",false,function(v) end)
seaSec.Toggle("Auto Boat",false,function(v) end)
seaSec.Dropdown("Sea Event Target",{"Sea 1","Sea 2","Sea 3"},"Sea 1",function(v) end)
seaSec.Slider("Event Radius",50,3000,500,function(v) end)

local volSec=seaT.Section("Volcano")
volSec.Toggle("Auto Volcano",false,function(v) notify("Volcano",v and "Bắt đầu"or"Dừng",2) end)
volSec.Toggle("Collect Lava Frag",false,function(v) end)
volSec.Toggle("Auto Escape Lava",false,function(v) end)
volSec.Slider("Check Interval",1,30,5,function(v) end)

-- 🧬 RACE
local raceT=newTab("dna","Race / Tộc")
local raceSec=raceT.Section("Race Training")
raceSec.Toggle("Auto Train Race",false,function(v) notify("Race",v and "Bắt đầu"or"Dừng",2) end)
raceSec.Dropdown("Race",{"Human","Mink","Fishman","Skypiean","Ghoul","Cyborg"},"Human",function(v) end)
raceSec.Slider("Race Target V",1,4,4,function(v) end)
raceSec.Toggle("Auto Awakening",false,function(v) end)
raceSec.Toggle("Auto Race Quest",false,function(v) end)

local fragSec=raceT.Section("Fragments")
fragSec.Toggle("Auto Get Fragments",false,function(v) end)
fragSec.Slider("Fragment Target",0,999999,50000,function(v) end)
fragSec.Button("TP to Fragment NPC",function() notify("TP","Đang teleport...",2) end,"map-pin")
fragSec.Button("TP to Race NPC",function() notify("TP","Đang teleport...",2) end,"map-pin")

-- 🍇 FRUIT
local fruitT=newTab("apple","Fruit")
local fruitSec=fruitT.Section("Devil Fruit Sniper")
fruitSec.Toggle("Fruit Sniper",false,function(v) notify("Sniper",v and "Đang snipe..."or"Tắt",2) end)
fruitSec.Toggle("Auto Eat Fruit",false,function(v) end)
fruitSec.Toggle("Fruit ESP",false,function(v) end)
fruitSec.Toggle("Notify on Spawn",true,function(v) end)
fruitSec.Dropdown("Priority Fruit",{"Dragon","Leopard","Dough","Shadow","Venom","Soul","Blizzard","Kitsune"},"Dragon",function(v) end)
fruitSec.Slider("Snipe Radius",50,5000,1000,function(v) end)

local raidSec=fruitT.Section("Raid & Dungeon")
raidSec.Toggle("Auto Raid",false,function(v) notify("Raid",v and "Bật"or"Tắt",2) end)
raidSec.Toggle("Auto Dungeon",false,function(v) end)
raidSec.Toggle("Skip Easy Floors",false,function(v) end)
raidSec.Slider("Raid Floor Target",1,10,5,function(v) end)
raidSec.Dropdown("Raid Island",{"Island 1","Island 2","Island 3","Any"},"Any",function(v) end)

-- 👁️ ESP + PVP
local espT=newTab("eye","ESP / PVP")
local espSec=espT.Section("ESP")
espSec.Toggle("Player ESP",false,function(v) notify("ESP",v and "ON"or"OFF",2) end)
espSec.Toggle("Mob ESP",false,function(v) end)
espSec.Toggle("Fruit ESP",false,function(v) end)
espSec.Toggle("Chest ESP",false,function(v) end)
espSec.Toggle("Boss ESP",false,function(v) end)
espSec.Slider("ESP Distance",100,10000,3000,function(v) end)

local pvpSec=espT.Section("PVP")
pvpSec.Toggle("Silent Aim",false,function(v) notify("PVP",v and "ON"or"OFF",2) end)
pvpSec.Toggle("Kill Aura",false,function(v) end)
pvpSec.Toggle("Auto Parry",false,function(v) end)
pvpSec.Toggle("Fly Hack",false,function(v) notify("Fly",v and "ON"or"OFF",2) end)
pvpSec.Slider("Kill Aura Range",10,500,80,function(v) end)
pvpSec.Slider("Silent Aim FOV",1,360,90,function(v) end)
pvpSec.Slider("Fly Speed",10,500,100,function(v) end)

-- 🌐 SERVER
local srvT=newTab("server","Server")
local srvISec=srvT.Section("Server Info")
srvISec.Label("Job: "..game.JobId:sub(1,14).."...")
srvISec.Label("Place: "..tostring(game.PlaceId))
local pcL=srvISec.Label("Players: —")
srvISec.Button("Hop Server",function()
    local ok2,res=pcall(game.HttpGet,game,"https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?limit=100",true)
    if not ok2 then notify("Hop","Lỗi HTTP!",3); return end
    local d=HS:JSONDecode(res); local ss={}
    for _,s in pairs(d.data or {}) do if s.playing<s.maxPlayers then table.insert(ss,s.id) end end
    if #ss>0 then game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId,ss[math.random(#ss)])
    else notify("Hop","Không có server trống!",3) end
end,"log-out")

local altSec=srvT.Section("Đa Nick Scanner")
local altLbls={}
local function refreshAlts()
    for _,l in pairs(altLbls) do pcall(function() l.Parent:Destroy() end) end
    altLbls={}
    for _,plr in pairs(PL:GetPlayers()) do
        local age="?"; pcall(function() age=tostring(plr.AccountAge).."d" end)
        local isSelf=plr==LP; local isNew=(plr.AccountAge or 999)<30
        local icon=isSelf and "👑 " or (isNew and "⚠️ " or "   ")
        local lbl=altSec.Label(icon..plr.Name.." — "..age)
        if isNew then lbl.TextColor3=T.Gold end
        if isSelf then lbl.TextColor3=T.Accent end
        table.insert(altLbls,lbl)
    end
end
PL.PlayerAdded:Connect(function() task.wait(0.5); refreshAlts() end)
PL.PlayerRemoving:Connect(function() task.wait(0.3); refreshAlts() end)
altSec.Button("Refresh Scanner",function() refreshAlts(); notify("Scanner","Đã cập nhật!",2) end,"refresh-cw")
altSec.Label("⚠️ = account < 30 ngày  |  👑 = bạn")

-- ⚙️ SETTINGS
local cfgT=newTab("settings","Settings")
local uiCfg=cfgT.Section("UI")
uiCfg.Toggle("Notifications",true,function(v) getgenv().__nn=not v end)
uiCfg.Toggle("Blur Background",true,function(v) tw(blur,{Size=v and 10 or 0},0.3) end)
uiCfg.Dropdown("Accent Color",{"Red","Gold","Blue","Purple","Green"},"Red",function(v)
    local m={Red=Color3.fromRGB(230,30,30),Gold=Color3.fromRGB(230,180,40),Blue=Color3.fromRGB(50,130,255),Purple=Color3.fromRGB(120,80,255),Green=Color3.fromRGB(40,200,100)}
    if m[v] then T.Accent=m[v]; notify("Theme","Accent: "..v,2) end
end)

local whCfg=cfgT.Section("Webhook")
whCfg.Input("Webhook URL","https://discord.com/...","",function(v) getgenv().__wh=v end)
whCfg.Toggle("Log Level Up",false,function(v) getgenv().__ll=v end)
whCfg.Button("Test Webhook",function()
    local url=getgenv().__wh
    if not url or url=="" then notify("Webhook","Chưa nhập URL!",3); return end
    local ok2=pcall(function() local req=request or http_request or (syn and syn.request); if req then req({Url=url,Method="POST",Headers={["Content-Type"]="application/json"},Body=HS:JSONEncode({content="✅ BloxHub Test!"})}) end end)
    notify("Webhook",ok2 and "OK ✅"or"Lỗi ❌",3)
end,"send")

local aboutCfg=cfgT.Section("About")
aboutCfg.Label("BloxHub Hybrid v1.0")
aboutCfg.Label("Layout: RedzLib | Theme: Nousigi")
aboutCfg.Label("Toggle: RightControl | Resize: góc dưới phải")

-- ══════════════════════════════════════════════════════
-- 15. REALTIME LOOP
-- ══════════════════════════════════════════════════════
local ST=os.time(); local PrevLv=0
task.spawn(function()
    refreshAlts()
    while task.wait(1) do
        pcall(function()
            local data=LP:FindFirstChild("Data"); if not data then lvlL.Text="Level: đang chờ..."; return end
            local function sv(k) local c=data:FindFirstChild(k); return c and c.Value or 0 end
            local lv=sv("Level"); local be=sv("Beli"); local fr=sv("Fragments")
            local hp,mhp=0,0
            if LP.Character then local h=LP.Character:FindFirstChildOfClass("Humanoid"); if h then hp=math.floor(h.Health);mhp=math.floor(h.MaxHealth) end end
            local m,s,g="—","—","—"
            local function sc(t) if t:IsA("Tool") then if t.ToolTip=="Melee" and m=="—" then m=t.Name end; if t.ToolTip=="Sword" and s=="—" then s=t.Name end; if t.ToolTip=="Gun" and g=="—" then g=t.Name end end end
            if LP.Character then for _,t in pairs(LP.Character:GetChildren()) do sc(t) end end
            for _,t in pairs(LP.Backpack:GetChildren()) do sc(t) end
            local fruit="Fist/None"; local sf=data:FindFirstChild("DevilFruit") or data:FindFirstChild("Fruit"); if sf and sf.Value~="" then fruit=sf.Value end
            local race=sv("Race"); if race==0 then race="Unknown" end
            local rv=data:FindFirstChild("RaceVersion")

            lvlL.Text="Level: "..fmt(lv)
            beliL.Text="💰 "..fmt(be)
            fragL.Text="💎 "..fmt(fr)
            hpL.Text="❤️ "..fmt(hp).."/"..fmt(mhp)
            fruitL.Text="🍇 "..tostring(fruit)
            meleeL.Text="👊 "..m; swordL.Text="⚔️ "..s; gunL.Text="🔫 "..g
            raceL.Text="🧬 "..tostring(race).." "..(rv and "V"..tostring(rv.Value) or "V1")
            srvL.Text="🌐 "..(#PL:GetPlayers()).." players"
            timeL.Text="⏱️ "..fmtT(os.time()-ST)
            pcL.Text="Players: "..#PL:GetPlayers()

            if lv>PrevLv and PrevLv~=0 and not getgenv().__nn then
                notify("⬆️ Level Up!","Lên cấp "..lv.."! 🎉",4)
            end
            PrevLv=lv
        end)
    end
end)

-- ══════════════════════════════════════════════════════
-- 16. STARTUP
-- ══════════════════════════════════════════════════════
task.wait(0.7)
notify("BloxHub","Icons: "..(Icons and "✅"or"❌").." | Kéo góc dưới phải để resize! 🔥",5)
