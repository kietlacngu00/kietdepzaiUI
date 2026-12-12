--[[
╔══════════════════════════════════════════════════════╗
║        BLOXHUB — Redz UI Edition        ║
║  Layout : Redz UI library gốc (tỉ lệ theo thư viện)     ║
║  Theme  : Redz default theme               ║
║  Icons  : Redz built-in icons                   ║
║  Toggle : RightControl | Mobile minimizer             ║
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

-- Redz UI tự quản lý icon; không cần tải thư viện icon ngoài.

-- ══════════════════════════════════════════════════════
-- 3. THEME (chỉ dùng cho toast thông báo)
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
gui.AncestryChanged:Connect(function() if not gui.Parent then pcall(function() getgenv().__BH_SAVE_SESSION() end); tw(blur,{Size=0},0.3); task.delay(0.4,function() pcall(function() blur:Destroy() end) end) end end)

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
-- 7-13. REDZ UI — dùng trực tiếp thư viện trong file tham chiếu
-- ══════════════════════════════════════════════════════
local REDZ_UI_URL = "https://raw.githubusercontent.com/bloxfruitsnokey/Redz/refs/heads/main/Redz/ui.luau"
local saveCurrentSession
local pendingCloseSave = false
local redzLib
local redzWindow

-- Dọn phiên Redz cũ khi chạy lại script.
if getgenv().__BH_REDZ_WINDOW then
    pcall(function()
        local old = getgenv().__BH_REDZ_WINDOW
        if type(old.Destroy) == "function" then old:Destroy()
        elseif type(old.Close) == "function" then old:Close() end
    end)
end

local okLib, libOrErr = pcall(function()
    local source = game:HttpGet(REDZ_UI_URL)
    local loader = loadstring(source)
    assert(type(loader) == "function", "Không biên dịch được Redz UI")
    return loader()
end)
if not okLib or type(libOrErr) ~= "table" or type(libOrErr.MakeWindow) ~= "function" then
    notify("BloxHub", "Không tải được Redz UI: " .. tostring(libOrErr), 8)
    error("BloxHub: Redz UI library unavailable")
end
redzLib = libOrErr

redzWindow = redzLib:MakeWindow({
    Title = "BloxHub : Blox Fruits",
    SubTitle = "by Lunyx",
    SaveFolder = "BloxHub_Redz",
})
getgenv().__BH_REDZ_WINDOW = redzWindow

-- Nếu bản Redz hiện tại expose Close/Destroy, chặn đúng thời điểm đóng
-- để ghi session trước khi thư viện dọn cửa sổ.
for _, methodName in ipairs({"Close", "Destroy"}) do
    pcall(function()
        local original = redzWindow[methodName]
        if type(original) == "function" then
            redzWindow[methodName] = function(self, ...)
                if saveCurrentSession then pcall(saveCurrentSession) else pendingCloseSave = true end
                return original(self, ...)
            end
        end
    end)
end

-- Redz minimizer gốc: hotkey + nút thu gọn mobile.
pcall(function()
    redzWindow:NewMinimizer({KeyCode = Enum.KeyCode.RightControl}):CreateMobileMinimizer({
        Image = "rbxassetid://132684424743910",
        BackgroundColor3 = Color3.fromRGB(25, 25, 25),
    })
end)

-- Giữ thông báo trạng thái ngoài UI; phần cửa sổ/tab/control bên dưới
-- đều do thư viện Redz dựng, không còn UI tự vẽ cũ.
local function newTab(iconName, label)
    local tab = redzWindow:MakeTab({Title = label, Icon = iconName or "layout-dashboard"})

    function tab.Section(title)
        tab:AddSection(tostring(title))
        local sec = {}

        function sec.Label(text)
            local paragraph = tab:AddParagraph(tostring(text), "")
            local parentProxy = setmetatable({}, {
                __index = function(_, key)
                    if key == "Destroy" then
                        return function() pcall(function() paragraph:Destroy() end) end
                    end
                end,
                __newindex = function() end,
            })
            local proxy = {Parent = parentProxy, _paragraph = paragraph, _text = tostring(text)}
            return setmetatable(proxy, {
                __index = function(self, key)
                    if key == "Text" then return rawget(self, "_text") end
                    if key == "TextColor3" then return nil end
                    return rawget(self, key)
                end,
                __newindex = function(self, key, value)
                    if key == "Text" then
                        rawset(self, "_text", tostring(value))
                        pcall(function() paragraph:SetDesc(tostring(value)) end)
                    elseif key == "TextColor3" then
                        -- Redz quản lý màu chữ theo theme; giữ tương thích code cũ.
                        rawset(self, "_textColor", value)
                    else
                        rawset(self, key, value)
                    end
                end,
            })
        end

        -- Tương thích cả sec.Toggle(name, default, callback) và
        -- sec.Toggle(name, description, default, callback).
        function sec.Toggle(name, a, b, c)
            local description, default, callback
            if type(a) == "string" then
                description, default, callback = a, b, c
            else
                default, callback = a, b
            end
            return tab:AddToggle({
                Name = tostring(name),
                Description = description or "",
                Default = default == true,
                Callback = callback,
            })
        end

        function sec.Button(name, callback)
            return tab:AddButton({Name = tostring(name), Callback = callback})
        end

        function sec.Slider(name, minValue, maxValue, defaultValue, callback)
            return tab:AddSlider({
                Name = tostring(name),
                Min = minValue,
                Max = maxValue,
                Increase = 1,
                Default = defaultValue,
                Callback = callback,
            })
        end

        function sec.Dropdown(name, options, defaultValue, callback)
            return tab:AddDropdown({
                Name = tostring(name),
                Options = options,
                Default = defaultValue,
                Callback = callback,
            })
        end

        function sec.Input(name, placeholder, defaultValue, callback)
            return tab:AddTextBox({
                Name = tostring(name),
                PlaceholderText = placeholder or "",
                Default = defaultValue or "",
                ClearText = false,
                Callback = callback,
            })
        end

        return sec
    end

    return tab
end

-- Lưu session khi người dùng đóng GUI/thoát phiên nếu executor phát
-- sự kiện unload; vẫn có autosave định kỳ trong vòng lặp runtime.
getgenv().__BH_SAVE_SESSION = function()
    if saveCurrentSession then pcall(saveCurrentSession) else pendingCloseSave = true end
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
    if not writefile then return false end
    local durMin=math.floor((os.time()-ST)/60)
    local combined={{date=os.date("%d/%m %H:%M"),duration=durMin}}
    for i=1,math.min(#prevSessions,4) do combined[#combined+1]=prevSessions[i] end
    local ok = pcall(writefile, SESSLOG_FILE, HS:JSONEncode(combined))
    return ok
end

-- Nếu Close được bấm trước khi Runtime/History khởi tạo xong,
-- hoàn tất lần lưu ngay khi hàm và dữ liệu session đã sẵn sàng.
if pendingCloseSave then
    pendingCloseSave = false
    pcall(saveCurrentSession)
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
        -- Redz Paragraph tự quản lý layout và màu theo theme.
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
        -- Redz Paragraph tự quản lý layout và màu theo theme.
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
uiCfg.Dropdown("Notification Accent",{"Red","Gold","Blue","Purple","Green"},"Red",function(v)
    local m={Red=Color3.fromRGB(230,30,30),Gold=Color3.fromRGB(230,180,40),Blue=Color3.fromRGB(50,130,255),Purple=Color3.fromRGB(120,80,255),Green=Color3.fromRGB(40,200,100)}
    if m[v] then T.Accent=m[v]; notify("Theme","Accent: "..v,2) end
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
aboutCfg.Label("BloxHub Redz Edition v1.1")
aboutCfg.Label("UI: Redz Library — giao diện gốc")
aboutCfg.Label("Toggle: RightControl | Mobile: nút thu gọn Redz")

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
notify("BloxHub", "Redz UI đã khởi tạo. RightControl để ẩn/hiện.", 5)
