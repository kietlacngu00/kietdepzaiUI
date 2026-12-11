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
-- 2. ICON LIB (load ASYNC ở cuối file — không được chặn UI)
-- ══════════════════════════════════════════════════════
-- FIX: trên Arceus X / mobile, game:HttpGet() có thể bị mạng chặn và
-- TREO VÔ THỜI HẠN. Nếu load đồng bộ ở đầu script như bản cũ, UI sẽ
-- KHÔNG BAO GIỜ được tạo (màn hình trắng mãi mãi) vì code bị kẹt ở
-- đây trước khi chạy tới bất kỳ dòng GUI nào. Giờ ta chỉ khai báo biến,
-- và load thật sự bằng task.spawn() ở cuối — không chặn gì cả.
local Icons = nil

-- ══════════════════════════════════════════════════════
-- 3. CONFIG + THEME (đổi Accent tại đây)
-- ══════════════════════════════════════════════════════
local CONFIG = {
    Accent = Color3.fromRGB(104, 142, 255), -- màu chủ đạo Dark Modern
    ToastDuration = 2.6,
    ToastLimit = 4,
    QuestIdleSeconds = 2.8,
}
local T = {
    Bg       = Color3.fromRGB(16, 16, 20),
    Surface  = Color3.fromRGB(22, 22, 27),
    Row      = Color3.fromRGB(26, 26, 32),
    RowH     = Color3.fromRGB(34, 34, 42),
    Accent   = CONFIG.Accent,
    Gold     = Color3.fromRGB(245, 190, 85),
    White    = Color3.fromRGB(240, 240, 245),
    Muted    = Color3.fromRGB(145, 140, 160),
    Border   = Color3.fromRGB(105, 115, 140),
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

-- FIX: gethui() là hàm chuẩn trên hầu hết executor (Arceus X, Delta,
-- Fluxus, KRNL...) để lấy 1 container GUI an toàn mà Roblox engine
-- không tự ý ẩn đi. Parent thẳng vào CoreGui (cách bản cũ làm) có thể
-- "thành công" về mặt code (không báo lỗi) nhưng GUI vẫn bị ẩn trên
-- 1 số executor mobile vì Roblox chặn GUI lạ trong CoreGui.
-- Thứ tự ưu tiên: gethui() → CoreGui → PlayerGui (luôn luôn hoạt động)
local mounted = false
if gethui then
    local ok1 = pcall(function() gui.Parent = gethui() end)
    if ok1 and gui.Parent then mounted = true end
end
if not mounted then
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end; gui.Parent=game:GetService("CoreGui") end)
    if gui.Parent then mounted = true end
end
if not mounted then
    gui.Parent = PG  -- fallback cuối cùng, luôn luôn work trên mọi executor
end
getgenv().__BH_GUI = gui

-- Load Icon lib THỰC SỰ ở đây — bên trong task.spawn, SAU KHI GUI đã
-- mount. Nếu game:HttpGet() bị mạng chặn/chậm trên máy brody, nó chỉ
-- làm icon không hiện (fallback text "B", "›" vẫn còn) — KHÔNG làm
-- treo hay ẩn toàn bộ UI nữa.
task.spawn(function()
    pcall(function()
        Icons = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua", true))()
    end)
end)

local blur = inst("BlurEffect",{Size=0},game:GetService("Lighting"))
tw(blur,{Size=10},0.4)
gui.AncestryChanged:Connect(function() if not gui.Parent then tw(blur,{Size=0},0.3); task.delay(0.4,function() pcall(function() blur:Destroy() end) end) end end)

-- ══════════════════════════════════════════════════════
-- 6. TOAST NOTIFICATIONS (Tween-only, no per-toast polling)
-- ══════════════════════════════════════════════════════
local nHolder = inst("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,58),Size=UDim2.fromOffset(270,0),BackgroundTransparency=1,AutomaticSize=Enum.AutomaticSize.Y,ZIndex=40},gui)
list(nHolder,Enum.FillDirection.Vertical,Enum.HorizontalAlignment.Right,Enum.VerticalAlignment.Top,7)
local nIdx, activeToasts = 0, {}
local function notify(title,msg,dur,kind)
    if getgenv().__nn == true then return end
    nIdx=nIdx+1; dur=dur or CONFIG.ToastDuration
    local tint = kind=="off" and Color3.fromRGB(235,105,110) or kind=="success" and Color3.fromRGB(80,205,145) or T.Accent
    local card=inst("Frame",{Size=UDim2.new(1,0,0,54),BackgroundColor3=T.Surface,BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=nIdx,ZIndex=40},nHolder)
    corner(card,10); uistroke(card,tint,1,0.25); pad(card,11,11,7,7)
    local head=inst("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(0,0),Size=UDim2.new(1,0,0,16),Text=tostring(title),Font=Font.Bold,TextSize=12,TextColor3=tint,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=41},card)
    local body=inst("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(0,17),Size=UDim2.new(1,0,0,17),Text=tostring(msg),Font=Font.Normal,TextSize=11,TextColor3=T.White,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=41},card)
    local track=inst("Frame",{Position=UDim2.new(0,0,1,-3),Size=UDim2.new(1,0,0,2),BackgroundColor3=T.Off,BorderSizePixel=0,ZIndex=41},card); corner(track,2)
    local fill=inst("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=tint,BorderSizePixel=0,ZIndex=42},track); corner(fill,2)
    table.insert(activeToasts,card)
    while #activeToasts>CONFIG.ToastLimit do local old=table.remove(activeToasts,1); if old and old.Parent then tw(old,{BackgroundTransparency=1,Position=old.Position+UDim2.fromOffset(18,0)},0.12); task.delay(0.14,function() pcall(function() old:Destroy() end) end) end end
    card.Position=UDim2.fromOffset(22,0)
    tw(card,{BackgroundTransparency=0.04,Position=UDim2.fromOffset(0,0)},0.2,Enum.EasingStyle.Quart)
    tw(fill,{Size=UDim2.new(0,0,1,0)},dur,Enum.EasingStyle.Linear)
    task.delay(dur,function()
        if not card.Parent then return end
        tw(card,{BackgroundTransparency=1,Position=UDim2.fromOffset(22,0)},0.22)
        task.delay(0.24,function()
            for i,v in ipairs(activeToasts) do if v==card then table.remove(activeToasts,i); break end end
            pcall(function() card:Destroy() end)
        end)
    end)
end

-- ══════════════════════════════════════════════════════
-- 6b. QUEST HUD (event-driven; no text polling loop)
-- ══════════════════════════════════════════════════════
local questHud=inst("Frame",{Name="QuestProgressHUD",AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,-54),Size=UDim2.fromOffset(310,48),BackgroundColor3=T.Surface,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=30},gui)
corner(questHud,24); local hudStroke=uistroke(questHud,T.Border,1,0.45)
pad(questHud,14,14,7,7)
local questName=inst("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,-62,0,17),Text="Quest",Font=Font.Bold,TextSize=12,TextColor3=T.White,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=31},questHud)
local questCount=inst("TextLabel",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.fromOffset(60,17),BackgroundTransparency=1,Text="0/0",Font=Font.Heavy,TextSize=12,TextColor3=T.Accent,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=31},questHud)
local hudTrack=inst("Frame",{Position=UDim2.new(0,0,1,-8),Size=UDim2.new(1,0,0,4),BackgroundColor3=T.Off,BorderSizePixel=0,ZIndex=31},questHud); corner(hudTrack,4)
local hudFill=inst("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=T.Accent,BorderSizePixel=0,ZIndex=32},hudTrack); corner(hudFill,4)
local hudConnections, hudRootConnections, hudEnabled, hudGeneration, lastQuestState = {}, {}, false, 0, ""
local function clearHudConnections()
    for _,c in ipairs(hudConnections) do pcall(function() c:Disconnect() end) end
    table.clear(hudConnections)
end
local function clearHudRootConnections()
    for _,c in ipairs(hudRootConnections) do pcall(function() c:Disconnect() end) end
    table.clear(hudRootConnections)
end
local function hideQuestHud(immediate)
    hudGeneration=hudGeneration+1
    local gen=hudGeneration
    if immediate then questHud.Visible=false; questHud.BackgroundTransparency=1; questHud.Position=UDim2.new(0.5,0,0,-54)
    elseif questHud.Visible then
        tw(questHud,{BackgroundTransparency=1,Position=UDim2.new(0.5,0,0,-54)},0.22)
        task.delay(0.24,function() if hudGeneration==gen then questHud.Visible=false end end)
    end
end
local function findQuestData()
    local main=PG:FindFirstChild("Main")
    local q=main and main:FindFirstChild("Quest")
    if not q or not q.Visible then return nil end
    local titleText, progressText = "Quest", nil
    for _,d in ipairs(q:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            local txt=d.Text or ""
            if txt~="" then
                if string.find(string.lower(d.Name),"title") and not string.find(txt,"%d+%s*/%s*%d+") then titleText=txt end
                if string.find(txt,"%d+%s*/%s*%d+") then progressText=txt end
            end
        end
    end
    if not progressText then return nil end
    local a,b=string.match(progressText,"(%d+)%s*/%s*(%d+)")
    a,b=tonumber(a),tonumber(b)
    if not a or not b or b<=0 then return nil end
    local mob=string.match(progressText,"Defeat%s+(.+)%s*%(%d+/%d+%)") or string.match(titleText,"Defeat%s+(.+)")
    local label=mob or titleText
    label=string.gsub(label,"%s*%(%d+/%d+%)%s*$","")
    return label,a,b
end
local function updateQuestHud()
    if not hudEnabled then return end
    local label,kills,total=findQuestData()
    if not label then hideQuestHud(false); lastQuestState=""; return end
    local key=label.."|"..kills.."|"..total
    local changed=key~=lastQuestState
    if not changed then return end
    lastQuestState=key; hudGeneration=hudGeneration+1; local gen=hudGeneration
    questName.Text=label; questCount.Text=tostring(kills).."/"..tostring(total)
    local pct=math.clamp(kills/total,0,1)
    tw(hudFill,{Size=UDim2.new(pct,0,1,0)},0.28)
    questCount.TextColor3=kills>=total and Color3.fromRGB(80,220,145) or T.Accent
    questHud.Visible=true
    if questHud.BackgroundTransparency>=1 then
        questHud.Position=UDim2.new(0.5,0,0,-54)
        tw(questHud,{BackgroundTransparency=0.06,Position=UDim2.new(0.5,0,0,12)},0.25,Enum.EasingStyle.Quart)
    else
        tw(questCount,{TextColor3=Color3.new(1,1,1)},0.08)
        task.delay(0.1,function() if questCount.Parent then tw(questCount,{TextColor3=kills>=total and Color3.fromRGB(80,220,145) or T.Accent},0.18) end end)
    end
    if kills>=total then
        tw(hudFill,{BackgroundColor3=Color3.fromRGB(80,220,145)},0.15)
        task.delay(1,function() if hudGeneration==gen then hideQuestHud(false) end end)
    else
        task.delay(CONFIG.QuestIdleSeconds,function() if hudGeneration==gen then hideQuestHud(false) end end)
    end
end
local function startQuestHud()
    clearHudConnections(); clearHudRootConnections(); hudEnabled=true; lastQuestState=""
    local function bindQuest()
        clearHudConnections()
        local main=PG:FindFirstChild("Main"); local q=main and main:FindFirstChild("Quest")
        if not q then return end
        table.insert(hudConnections,q.DescendantAdded:Connect(function(d)
            if d:IsA("TextLabel") or d:IsA("TextButton") then table.insert(hudConnections,d:GetPropertyChangedSignal("Text"):Connect(updateQuestHud)) end
            task.defer(updateQuestHud)
        end))
        table.insert(hudConnections,q.DescendantRemoving:Connect(function() task.defer(updateQuestHud) end))
        for _,d in ipairs(q:GetDescendants()) do if d:IsA("TextLabel") or d:IsA("TextButton") then table.insert(hudConnections,d:GetPropertyChangedSignal("Text"):Connect(updateQuestHud)) end end
        table.insert(hudConnections,q:GetPropertyChangedSignal("Visible"):Connect(updateQuestHud))
        task.defer(updateQuestHud)
    end
    local main=PG:FindFirstChild("Main")
    if main then
        table.insert(hudRootConnections,main.ChildAdded:Connect(function(c) if c.Name=="Quest" then task.defer(bindQuest) end end))
        table.insert(hudRootConnections,main.ChildRemoved:Connect(function(c) if c.Name=="Quest" then clearHudConnections(); hideQuestHud(true) end end))
    else
        table.insert(hudRootConnections,PG.ChildAdded:Connect(function(c)
            if c.Name=="Main" then
                table.insert(hudRootConnections,c.ChildAdded:Connect(function(child) if child.Name=="Quest" then task.defer(bindQuest) end end))
                task.defer(bindQuest)
            end
        end))
    end
    bindQuest()
end
local function stopQuestHud()
    hudEnabled=false; clearHudConnections(); clearHudRootConnections(); lastQuestState=""; hideQuestHud(true)
end

-- ══════════════════════════════════════════════════════
-- 7. MAIN WINDOW (resizable — RedzLib style)
-- ══════════════════════════════════════════════════════
-- Quy tắc #1: gọn, vừa màn hình điện thoại, không chiếm hết screen
local VIEW = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(900,600)
local MIN_W, MIN_H = 320, 280
local MAX_W, MAX_H = 760, 520
local W, H = math.clamp(VIEW.X-24,MIN_W,560), math.clamp(VIEW.Y-100,MIN_H,380)
local SIDEBAR_MIN, SIDEBAR_MAX = 100, 180
local sidebarW = math.clamp(math.floor(W*0.22),82,120)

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

local saveCurrentSession -- forward declaration for Close
local closeBtn=inst("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(24,20),BackgroundColor3=T.Row,BorderSizePixel=0,Text="✕",Font=Font.Bold,TextSize=11,TextColor3=T.White,AutoButtonColor=true,ZIndex=5},titleBar)
corner(closeBtn,6)
closeBtn.MouseButton1Click:Connect(function()
    if saveCurrentSession then pcall(saveCurrentSession) end
    stopQuestHud()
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

        -- mkRow giờ hỗ trợ desc (mô tả nhỏ dưới title, như ảnh redz Hub:
        -- "Auto Kill Boss Selected" / "Kill boss Selected" xám nhạt)
        local function mkRow(h,lbl,desc)
            rN=rN+1
            local finalH = (h or 32) + (desc and 16 or 0)
            local row=inst("TextButton",{Size=UDim2.new(1,0,0,finalH),BackgroundColor3=T.Row,BackgroundTransparency=0.3,BorderSizePixel=0,AutoButtonColor=false,Text="",LayoutOrder=rN,ZIndex=3},body)
            corner(row,7); uistroke(row,T.Border,1,0.88)
            if lbl then
                inst("TextLabel",{Position=UDim2.new(0,10,0,desc and 6 or 0),Size=UDim2.new(0.5,0,0,desc and 16 or finalH),BackgroundTransparency=1,Text=lbl,Font=Font.Normal,TextSize=12,TextColor3=T.White,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4},row)
                if desc then
                    inst("TextLabel",{Position=UDim2.new(0,10,0,23),Size=UDim2.new(0.5,0,0,14),BackgroundTransparency=1,Text=desc,Font=Font.Normal,TextSize=10,TextColor3=T.Muted,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4},row)
                end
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

        -- TOGGLE — hỗ trợ cả 2 cách gọi:
        -- Cũ: sec.Toggle(label, default, callback)
        -- Mới (có mô tả như ảnh redz Hub): sec.Toggle(label, desc, default, callback)
        function sec.Toggle(lbl,a,b,c)
            local desc,def,cb
            if type(a)=="string" then desc,def,cb=a,b,c
            else desc,def,cb=nil,a,b end
            local row=mkRow(32,lbl,desc)
            local pill=inst("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(34,17),BackgroundColor3=def and T.Accent or T.Off,BorderSizePixel=0,ZIndex=4},row); corner(pill,9)
            local knob=inst("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=def and UDim2.new(1,-14,0.5,0) or UDim2.new(0,3,0.5,0),Size=UDim2.fromOffset(11,11),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,ZIndex=5},pill); corner(knob,6)
            local state=def==true; local obj={}
            local function set(v,fire)
                state=v; tw(pill,{BackgroundColor3=v and T.Accent or T.Off},0.13)
                tw(knob,{Position=v and UDim2.new(1,-14,0.5,0) or UDim2.new(0,3,0.5,0)},0.13)
                if fire then
                    notify(lbl,v and "ĐÃ BẬT" or "ĐÃ TẮT",CONFIG.ToastDuration,v and "on" or "off")
                    if lbl=="Auto Farm" then if v then startQuestHud() else stopQuestHud() end end
                    if cb then task.spawn(cb,v) end
                end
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

        -- DROPDOWN — redesign theo ảnh redz Hub: label trái + mũi tên,
        -- GIÁ TRỊ HIỆN TO/RÕ/BOLD bên phải (không phải nút nhỏ góc phải),
        -- cả row click được để mở popup (không chỉ 1 nút con).
        function sec.Dropdown(lbl,list2,def,cb)
            rN=rN+1
            local row=inst("TextButton",{Size=UDim2.new(1,0,0,36),BackgroundColor3=T.Row,BackgroundTransparency=0.3,BorderSizePixel=0,AutoButtonColor=false,Text="",LayoutOrder=rN,ZIndex=3},body)
            corner(row,7); uistroke(row,T.Border,1,0.88)
            local value=def or list2[1]

            inst("TextLabel",{Position=UDim2.new(0,10,0,0),Size=UDim2.new(0.4,0,1,0),BackgroundTransparency=1,Text=lbl,Font=Font.Normal,TextSize=12,TextColor3=T.White,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4},row)
            inst("TextLabel",{Position=UDim2.new(0.4,0,0,0),Size=UDim2.fromOffset(14,36),BackgroundTransparency=1,Text="⌄",Font=Font.Bold,TextSize=13,TextColor3=T.Muted,ZIndex=4},row)

            local valLbl=inst("TextLabel",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.new(0.48,0,1,0),BackgroundTransparency=1,Text=tostring(value),Font=Font.Bold,TextSize=13,TextColor3=T.White,TextXAlignment=Enum.TextXAlignment.Right,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=4},row)

            row.MouseEnter:Connect(function() tw(row,{BackgroundTransparency=0.1},0.07) end)
            row.MouseLeave:Connect(function() tw(row,{BackgroundTransparency=0.3},0.07) end)

            local obj={}
            row.MouseButton1Click:Connect(function()
                local pop=inst("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,1,2),Size=UDim2.fromOffset(150,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=T.Surface,BorderSizePixel=0,ZIndex=14},row)
                corner(pop,6); uistroke(pop,T.Accent,1,0.3); list(pop,nil,nil,nil,0)
                for _,n in ipairs(list2) do
                    local ib=inst("TextButton",{Size=UDim2.new(1,0,0,28),BackgroundTransparency=1,Font=Font.Normal,TextSize=12,TextColor3=n==value and T.Accent or T.White,Text="  "..n,AutoButtonColor=false,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=15},pop)
                    ib.MouseEnter:Connect(function() tw(ib,{BackgroundTransparency=0.85,BackgroundColor3=T.Accent},0.07) end)
                    ib.MouseLeave:Connect(function() tw(ib,{BackgroundTransparency=1},0.07) end)
                    ib.MouseButton1Click:Connect(function() value=n; valLbl.Text=n; pcall(function() pop:Destroy() end); if cb then task.spawn(cb,n) end end)
                end
                -- FIX: dùng i.Position (có sẵn trong event) thay vì
                -- UIS:GetMouseLocation() — hàm đó không ổn định trên
                -- touch/mobile (Arceus X), có thể trả sai tọa độ hoặc lỗi.
                local conn; conn=UIS.InputBegan:Connect(function(i)
                    if isP(i) then
                        local pos=i.Position
                        task.wait(0.05)
                        local ok2=pcall(function()
                            local ap=pop.AbsolutePosition; local as=pop.AbsoluteSize
                            if pos.X<ap.X or pos.X>ap.X+as.X or pos.Y<ap.Y or pos.Y>ap.Y+as.Y then pop:Destroy(); conn:Disconnect() end
                        end)
                        if not ok2 then pcall(function() pop:Destroy() end); pcall(function() conn:Disconnect() end) end
                    end
                end)
            end)
            obj.Set=function(v) value=v; valLbl.Text=tostring(v); if cb then task.spawn(cb,v) end end
            obj.Get=function() return value end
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

-- 🏠 DASHBOARD (Quy tắc #2: CHỈ info, KHÔNG control gì cả)
local dashT=newTab("home","Dashboard")
local statSec=dashT.Section("Trạng Thái")
local lvlL=statSec.Label("Level: —")
local beliL=statSec.Label("Beli: —")
local fragL=statSec.Label("Fragment: —")
local hpL=statSec.Label("HP: —")

local equipSec=dashT.Section("Trang Bị")
local fruitL=equipSec.Label("Trái: —")
local meleeL=equipSec.Label("Võ: —")
local swordL=equipSec.Label("Kiếm: —")
local gunL=equipSec.Label("Súng: —")

local metaSec=dashT.Section("Thế Giới")
local raceL=metaSec.Label("Tộc: —")
local srvL=metaSec.Label("Players: —")
local timeL=metaSec.Label("Uptime: 00:00:00")

-- FIX scope bug: ST (thời điểm bắt đầu session) phải khai báo Ở ĐÂY,
-- TRƯỚC mọi hàm dùng nó (saveCurrentSession bên dưới). Nếu khai báo ở
-- cuối file như bản cũ, Lua coi ST là global nil tại đây → lỗi runtime
-- "attempt to perform arithmetic on a nil value" khi hàm được gọi.
local ST = os.time()

-- 📊 THỐNG KÊ (Runtime) — Quy tắc #2: CHỈ info, giống Dashboard,
-- đặt ngay sau Dashboard theo đúng thứ tự "xem info" trước "điều khiển"
local statT=newTab("activity","Thống Kê")
local perfSec=statT.Section("Hiệu Năng")
local fpsL=perfSec.Label("FPS: —")
local pingL=perfSec.Label("Ping: —")

local sessSec=statT.Section("Phiên Chơi")
local upL=sessSec.Label("Uptime: 00:00:00")
local lvUpL=sessSec.Label("Level Up: 0 lần")
local killL=sessSec.Label("Kill Count: N/A")
local expHrL=sessSec.Label("EXP/giờ: N/A")

local histSec=statT.Section("Lịch Sử")
local histLbls={}
local SESSLOG_FILE="BloxHub_SessionLog.json"
local function loadHistory()
    if readfile and isfile and isfile(SESSLOG_FILE) then
        local ok,data=pcall(function() return HS:JSONDecode(readfile(SESSLOG_FILE)) end)
        if ok and type(data)=="table" then return data end
    end
    return {}
end
local prevSessions = loadHistory() -- đọc TRƯỚC khi session hiện tại ghi đè, để hiện đúng "session trước"
local function renderHistory()
    for _,l in pairs(histLbls) do pcall(function() l.Parent:Destroy() end) end
    histLbls={}
    if #prevSessions==0 then
        local lbl=histSec.Label("Chưa có session trước đó")
        lbl.Parent.LayoutOrder=-100
        table.insert(histLbls,lbl)
        return
    end
    for i=1,math.min(#prevSessions,5) do
        local s=prevSessions[i]
        local lbl=histSec.Label(s.date.." — "..s.duration.." phút")
        lbl.Parent.LayoutOrder=-100+i -- cố định, tránh bug nhảy LayoutOrder
        table.insert(histLbls,lbl)
    end
end
renderHistory()
saveCurrentSession = function()
    if not writefile then return end
    local durMin=math.floor((os.time()-ST)/60)
    local combined={{date=os.date("%d/%m %H:%M"),duration=durMin}}
    for i=1,math.min(#prevSessions,4) do combined[#combined+1]=prevSessions[i] end
    pcall(writefile, SESSLOG_FILE, HS:JSONEncode(combined))
end

-- 🏃 CHARACTER (tách riêng — Quy tắc #2: CHỈ control, KHÔNG info)
-- Thứ tự Quy tắc #3: Toggle → Slider → Button cuối
local charT=newTab("footprints","Character")
local moveSec=charT.Section("Di Chuyển")
moveSec.Toggle("Anti AFK",true,function(v)
    getgenv().__afk=v
    if v then local vu=game:GetService("VirtualUser")
        LP.Idled:Connect(function() if getgenv().__afk then vu:Button2Down(Vector2.new(0,0),workspace.CurrentCamera.CFrame); task.wait(1); vu:Button2Up(Vector2.new(0,0),workspace.CurrentCamera.CFrame) end end)
    end
end)
moveSec.Toggle("Infinite Jump",false,function(v)
    getgenv().__ij=v
    if v then getgenv().__ijc=UIS.JumpRequest:Connect(function() if getgenv().__ij then local h=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid"); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end end)
    elseif getgenv().__ijc then getgenv().__ijc:Disconnect() end
end)
moveSec.Toggle("No Clip",false,function(v)
    getgenv().__nc=v
    if v then getgenv().__ncc=RS.Stepped:Connect(function() if getgenv().__nc and LP.Character then for _,p in pairs(LP.Character:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end end)
    elseif getgenv().__ncc then getgenv().__ncc:Disconnect() end
end)
moveSec.Slider("Walk Speed",16,500,16,function(v) local h=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=v end end)
moveSec.Slider("Jump Power",7,500,7,function(v) local h=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid"); if h then h.JumpPower=v end end)

local actionSec=charT.Section("Actions")
actionSec.Button("Teleport to Spawn",function()
    local c=LP.Character; if c and c:FindFirstChild("HumanoidRootPart") then c.HumanoidRootPart.CFrame=CFrame.new(0,10,0); notify("TP","Đã TP về spawn!",2) end
end,"map-pin")

-- ⚔️ AUTO FARM
local farmT=newTab("sword","Auto Farm")
local farmSec=farmT.Section("Farming")
farmSec.Toggle("Auto Farm",false,function(v) getgenv().__af=v end)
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
stackSec.Toggle("Skip Lag Server",false,function(v) end)
stackSec.Slider("Stack Size",1,50,10,function(v) end)

-- Boss: theo đúng mẫu ảnh redz Hub — chọn boss (param) đứng TRƯỚC toggle
-- dùng nó, vì "Auto Kill Boss Selected" vô nghĩa nếu chưa chọn boss nào.
local bossSec=farmT.Section("Boss")
local bossList={"Saber Expert","Cake Queen","Awakened Ice Admiral","Diablo Jambe","Greek Soldier","Thunder God Enel","Smoke Admiral","Cyborg","Chrono Warden"}
bossSec.Dropdown("Boss List",bossList,bossList[1],function(v) notify("Boss","Đã chọn: "..v,2) end)
bossSec.Toggle("Auto Kill Boss Selected","Kill boss đã chọn ở trên",false,function(v) getgenv().__killSel=v; notify("Boss",v and "Đang farm boss đã chọn..."or"Dừng",2) end)
bossSec.Toggle("Auto Farm All Bosses","Kill tất cả boss spawn trong server",false,function(v) getgenv().__killAll=v; notify("Boss",v and "Farm ALL boss ON"or"OFF",2) end)
bossSec.Toggle("Take Boss Quest","Tự nhận quest liên quan boss",false,function(v) getgenv().__bossQuest=v end)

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

-- Boss Alert: auto detect + notify (KHÁC với Section "Boss" ở tab Auto
-- Farm — cái đó tự kill, cái này chỉ báo khi boss spawn trong server)
local bossAlertSec=seaT.Section("Boss Alert")
bossAlertSec.Toggle("Auto Detect Boss","Quét server, báo khi boss xuất hiện",true,function(v) getgenv().__bossDetect=v end)
local lastBossL=bossAlertSec.Label("Boss gần nhất: chưa phát hiện")

-- Island Tracker: quét các đảo đặc biệt đang load trong server hiện tại
local islandSec=seaT.Section("Island Tracker")
local islandLbls={}
local SPECIAL_ISLANDS={
    {name="Castle on the Sea", desc="Raid chính — Dragon Claw"},
    {name="Floating Turtle",   desc="Boss Awakened Ice Admiral"},
    {name="Hydra Island",      desc="Boss Hydra — Obs Haki"},
    {name="Fountain of Youth", desc="Fruit Notifier stand"},
    {name="Prison",            desc="Khu vực tù — quest items"},
}
local function scanIslands()
    for _,l in pairs(islandLbls) do pcall(function() l.Parent:Destroy() end) end
    islandLbls={}
    for i,isl in ipairs(SPECIAL_ISLANDS) do
        local found = workspace:FindFirstChild(isl.name) ~= nil
        local icon = found and "✅ " or "⬜ "
        local lbl = islandSec.Label(icon..isl.name.." — "..isl.desc)
        -- FIX: ép LayoutOrder âm cố định — nếu không, mỗi lần refresh
        -- (rN tăng tiếp) labels mới sẽ nhảy xuống DƯỚI nút "Scan Islands
        -- Now", vi phạm quy tắc "Button luôn cuối cùng".
        lbl.Parent.LayoutOrder = -100 + i
        if found then lbl.TextColor3=T.Gold end
        table.insert(islandLbls, lbl)
    end
end
islandSec.Button("Scan Islands Now",function() scanIslands(); notify("Island","Đã quét lại!",2) end,"refresh-cw")

-- 🧬 RACE
local raceT=newTab("dna","Race / Tộc")
local raceSec=raceT.Section("Race Training")
raceSec.Toggle("Auto Train Race",false,function(v) notify("Race",v and "Bắt đầu"or"Dừng",2) end)
raceSec.Toggle("Auto Awakening",false,function(v) end)
raceSec.Toggle("Auto Race Quest",false,function(v) end)
raceSec.Dropdown("Race",{"Human","Mink","Fishman","Skypiean","Ghoul","Cyborg"},"Human",function(v) end)
raceSec.Slider("Race Target V",1,4,4,function(v) end)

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
altSec.Label("⚠️ = account < 30 ngày  |  👑 = bạn")
local altLbls={}
local function refreshAlts()
    for _,l in pairs(altLbls) do pcall(function() l.Parent:Destroy() end) end
    altLbls={}
    for i,plr in ipairs(PL:GetPlayers()) do
        local age="?"; pcall(function() age=tostring(plr.AccountAge).."d" end)
        local isSelf=plr==LP; local isNew=(plr.AccountAge or 999)<30
        local icon=isSelf and "👑 " or (isNew and "⚠️ " or "   ")
        local lbl=altSec.Label(icon..plr.Name.." — "..age)
        -- FIX: cùng lỗi với Island Tracker — ép LayoutOrder âm cố định để
        -- không bao giờ nhảy xuống dưới nút "Refresh Scanner" sau nhiều lần gọi.
        lbl.Parent.LayoutOrder = -100 + i
        if isNew then lbl.TextColor3=T.Gold end
        if isSelf then lbl.TextColor3=T.Accent end
        table.insert(altLbls,lbl)
    end
end
PL.PlayerAdded:Connect(function() task.wait(0.5); refreshAlts() end)
PL.PlayerRemoving:Connect(function() task.wait(0.3); refreshAlts() end)
altSec.Button("Refresh Scanner",function() refreshAlts(); notify("Scanner","Đã cập nhật!",2) end,"refresh-cw")

-- ⚙️ SETTINGS
local cfgT=newTab("settings","Settings")
local uiCfg=cfgT.Section("UI")
uiCfg.Toggle("Notifications",true,function(v) getgenv().__nn=not v end)
uiCfg.Toggle("Blur Background",true,function(v) tw(blur,{Size=v and 10 or 0},0.3) end)
uiCfg.Dropdown("Accent Color",{"Red","Gold","Blue","Purple","Green"},"Red",function(v)
    local m={Red=Color3.fromRGB(230,30,30),Gold=Color3.fromRGB(230,180,40),Blue=Color3.fromRGB(50,130,255),Purple=Color3.fromRGB(120,80,255),Green=Color3.fromRGB(40,200,100)}
    if m[v] then T.Accent=m[v]; CONFIG.Accent=m[v]; notify("Theme","Accent: "..v,2) end
end)

local whCfg=cfgT.Section("Webhook")
whCfg.Toggle("Log Level Up",false,function(v) getgenv().__ll=v end)
whCfg.Input("Webhook URL","https://discord.com/...","",function(v) getgenv().__wh=v end)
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
-- 14b. BOSS DETECTION (scan workspace, không polling toàn bộ mỗi giây
-- vì tốn hiệu năng — chỉ lắng nghe descendant mới xuất hiện)
-- ══════════════════════════════════════════════════════
local KNOWN_BOSSES={"Saber Expert","Cake Queen","Awakened Ice Admiral","Diablo Jambe","Greek Soldier","Greek General","Thunder God Enel","Smoke Admiral","Cyborg","Chrono Warden","Fujitora","Magma Admiral"}
local seenBossModels={}

local function matchBoss(npcName)
    for _,bossName in ipairs(KNOWN_BOSSES) do
        if string.find(npcName, bossName) then return bossName end
    end
    return nil
end

workspace.DescendantAdded:Connect(function(desc)
    if not getgenv().__bossDetect then return end
    if not desc:IsA("Humanoid") then return end
    local npcModel = desc.Parent
    if not npcModel or seenBossModels[npcModel] then return end
    local bossName = matchBoss(npcModel.Name)
    if bossName then
        seenBossModels[npcModel] = true
        lastBossL.Text = "Boss gần nhất: "..bossName.." ("..os.date("%H:%M")..")"
        notify("🔥 Boss Spawned!", bossName.." đã xuất hiện trong server!", 6)
        npcModel.AncestryChanged:Connect(function(_,parent)
            if not parent then seenBossModels[npcModel]=nil end
        end)
    end
end)

-- FPS: đo độc lập mỗi frame qua Heartbeat (không thể đo trong vòng
-- lặp task.wait(1) vì đó chỉ chạy 1 lần/giây, không phản ánh frame rate)
local fpsCount,fpsTimer,currentFPS=0,0,0
RS.Heartbeat:Connect(function(dt)
    fpsCount=fpsCount+1; fpsTimer=fpsTimer+dt
    if fpsTimer>=1 then currentFPS=fpsCount; fpsCount=0; fpsTimer=0 end
end)
local function getPing()
    local ok,v=pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
    return ok and math.floor(v) or 0
end

local LevelUpCount=0
local lastSaveTime=os.time()

-- ══════════════════════════════════════════════════════
-- 15. REALTIME LOOP
-- ══════════════════════════════════════════════════════
local PrevLv=0 -- ST đã khai báo ở trên (phần Thống Kê), dùng lại ở đây
task.spawn(function()
    refreshAlts()
    scanIslands()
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

            -- Tab Thống Kê: FPS/Ping luôn cập nhật; Kill/EXP chỉ hiện
            -- số thật nếu game thực sự expose field đó — KHÔNG bịa số
            -- liệu giả khi field không tồn tại, hiện "N/A" an toàn hơn.
            fpsL.Text="FPS: "..currentFPS
            pingL.Text="Ping: "..getPing().."ms"
            upL.Text="Uptime: "..fmtT(os.time()-ST)

            local killField=data:FindFirstChild("Kills")
            killL.Text="Kill Count: "..(killField and fmt(killField.Value) or "N/A")

            local expField=data:FindFirstChild("Exp") or data:FindFirstChild("EXP")
            if expField then
                local elapsed=math.max(os.time()-ST,1)
                expHrL.Text="EXP/giờ: "..fmt(math.floor(expField.Value/elapsed*3600))
            else
                expHrL.Text="EXP/giờ: N/A"
            end

            if lv>PrevLv and PrevLv~=0 and not getgenv().__nn then
                notify("⬆️ Level Up!","Lên cấp "..lv.."! 🎉",4)
                LevelUpCount=LevelUpCount+1
            end
            lvUpL.Text="Level Up: "..LevelUpCount.." lần"
            PrevLv=lv

            -- Lưu session định kỳ mỗi 60s, phòng script bị crash/kick
            -- mà không kịp lưu lúc đóng UI bằng tay
            if os.time()-lastSaveTime>=60 then
                saveCurrentSession(); lastSaveTime=os.time()
            end
        end)
    end
end)

-- ══════════════════════════════════════════════════════
-- 16. STARTUP
-- ══════════════════════════════════════════════════════
task.wait(0.7)
notify("BloxHub","Icons: "..(Icons and "✅"or"❌").." | Kéo góc dưới phải để resize! 🔥",5)
