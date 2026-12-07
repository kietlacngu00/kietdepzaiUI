--[[
    ██╗  ██╗███████╗    ████████╗██╗  ██╗ ██████╗ ███╗   ██╗ ██████╗
    ██║  ██║██╔════╝    ╚══██╔══╝██║  ██║██╔═══██╗████╗  ██║██╔════╝
    ███████║█████╗         ██║   ███████║██║   ██║██╔██╗ ██║██║  ███╗
    ██╔══██║██╔══╝         ██║   ██╔══██║██║   ██║██║╚██╗██║██║   ██║
    ██║  ██║███████╗       ██║   ██║  ██║╚██████╔╝██║ ╚████║╚██████╔╝
    ╚═╝  ╚═╝╚══════╝       ╚═╝   ╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚╚═╝ ╚═════╝

    Hệ Thống Giám Sát Realtime — Powered by NightZ UI
    UI:     https://nighthub.site/uilibrary.lua
    Target: Blox Fruits (All Seas)
    Toggle: RightControl
]]

-- ══════════════════════════════════════════════════
--  LOAD NIGHTZ UI LIB
-- ══════════════════════════════════════════════════
local NightZ = loadstring(game:HttpGet("https://nighthub.site/uilibrary.lua"))()

-- ══════════════════════════════════════════════════
--  SERVICES
-- ══════════════════════════════════════════════════
local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP         = Players.LocalPlayer

-- ══════════════════════════════════════════════════
--  HELPERS
-- ══════════════════════════════════════════════════
local function fmt(n)
    -- Format số có dấu phẩy: 1234567 → 1,234,567
    local s = tostring(math.floor(n))
    local result = ""
    local len = #s
    for i = 1, len do
        if i > 1 and (len - i + 1) % 3 == 0 then
            result = result .. ","
        end
        result = result .. s:sub(i, i)
    end
    return result
end

local function formatTime(seconds)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

local function safeGet(parent, ...)
    local node = parent
    for _, key in ipairs({...}) do
        if not node then return nil end
        node = node:FindFirstChild(key)
    end
    return node
end

local function safeVal(parent, ...)
    local node = safeGet(parent, ...)
    return node and node.Value
end

-- ══════════════════════════════════════════════════
--  TÍNH TOÁN REALTIME
-- ══════════════════════════════════════════════════
local StartTime  = os.time()
local Stats = {
    Level    = 0,
    Beli     = 0,
    Fragment = 0,
    Fruit    = "—",
    Melee    = "—",
    Sword    = "—",
    Gun      = "—",
    Race     = "—",
    RaceVer  = "—",
    Sea      = "—",
    XP       = 0,
    MaxXP    = 0,
    Health   = 0,
    MaxHP    = 0,
    PlayTime = "00:00:00",
    Server   = tostring(#Players:GetPlayers()) .. " players",
}

local LevelUp   = 0  -- đếm level up kể từ khi load
local BossKills = 0  -- đếm boss kill

local function getRaceInfo()
    local data = LP:FindFirstChild("Data")
    if not data then return "Loading...", "" end
    local race = safeVal(data, "Race") or "Unknown"
    local ver  = "V1"
    if safeGet(data, "RaceVersion") then
        ver = "V" .. tostring(safeVal(data, "RaceVersion") or 1)
    elseif LP.Backpack:FindFirstChild("Awakening")
        or (LP.Character and LP.Character:FindFirstChild("Awakening")) then
        ver = "V4"
    end
    return race, ver
end

local function getSea()
    local placeId = game.PlaceId
    if placeId == 2753915549 then return "🌊 Sea 1 (Starter)"
    elseif placeId == 4442272183 then return "🌊 Sea 2 (New World)"
    elseif placeId == 11243233subfocused then return "🌊 Sea 3 (Third Sea)"
    else return "🌊 Sea " .. placeId end
end

local function refreshStats()
    local data = safeGet(LP, "Data")
    if not data then return end

    local prevLevel = Stats.Level
    Stats.Level    = safeVal(data, "Level")    or 0
    Stats.Beli     = safeVal(data, "Beli")     or 0
    Stats.Fragment = safeVal(data, "Fragments") or 0

    if Stats.Level > prevLevel and prevLevel ~= 0 then
        LevelUp = LevelUp + 1
    end

    -- Devil Fruit
    local fruit = "Fist / None"
    local sfruit = safeGet(data, "DevilFruit") or safeGet(data, "Fruit")
    if sfruit and sfruit.Value ~= "" then
        fruit = sfruit.Value
    elseif LP.Character then
        for _, t in pairs(LP.Character:GetChildren()) do
            if t:IsA("Tool") and t.ToolTip == "Blox Fruit" then
                fruit = t.Name; break
            end
        end
    end
    Stats.Fruit = fruit

    -- Weapons
    local melee, sword, gun = "—", "—", "—"
    local function checkTool(t)
        if t:IsA("Tool") then
            if t.ToolTip == "Melee" and melee == "—" then melee = t.Name end
            if t.ToolTip == "Sword" and sword == "—" then sword = t.Name end
            if t.ToolTip == "Gun"   and gun   == "—" then gun   = t.Name end
        end
    end
    if LP.Character then for _, t in pairs(LP.Character:GetChildren()) do checkTool(t) end end
    for _, t in pairs(LP.Backpack:GetChildren()) do checkTool(t) end
    Stats.Melee = melee; Stats.Sword = sword; Stats.Gun = gun

    -- Race
    Stats.Race, Stats.RaceVer = getRaceInfo()

    -- HP/XP (humanoid)
    if LP.Character then
        local hum = LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            Stats.Health = math.floor(hum.Health)
            Stats.MaxHP  = math.floor(hum.MaxHealth)
        end
    end

    Stats.PlayTime = formatTime(os.time() - StartTime)
    Stats.Server   = #Players:GetPlayers() .. " players"
end

-- ══════════════════════════════════════════════════
--  TẠO WINDOW
-- ══════════════════════════════════════════════════
local Window = NightZ.CreateWindow({
    Name     = "BloxHub Monitor",
    Language = "Tiếng Việt",
})

-- ══════════════════════════════════════════════════
--  TAB 1: DASHBOARD (tổng quan realtime)
-- ══════════════════════════════════════════════════
local DashTab = Window:AddTab({
    Name = "Dashboard",
    Icon = "user",
    Desc = "Thông tin nhân vật realtime",
})

-- Section: Nhân Vật
local SecChar = DashTab:AddSection({ Name = "Nhân Vật" })

local LevelLabel    = SecChar:AddLabel({ Name = "Level: đang tải..." })
local BeliLabel     = SecChar:AddLabel({ Name = "Beli: đang tải..." })
local FragmentLabel = SecChar:AddLabel({ Name = "Fragment: đang tải..." })
local HPLabel       = SecChar:AddLabel({ Name = "HP: đang tải..." })

-- Section: Trang Bị
local SecEquip = DashTab:AddSection({ Name = "Trang Bị" })

local FruitLabel = SecEquip:AddLabel({ Name = "Trái: đang tải..." })
local MeleeLabel = SecEquip:AddLabel({ Name = "Võ: đang tải..." })
local SwordLabel = SecEquip:AddLabel({ Name = "Kiếm: đang tải..." })
local GunLabel   = SecEquip:AddLabel({ Name = "Súng: đang tải..." })

-- Section: Chủng Tộc & Server
local SecMeta = DashTab:AddSection({ Name = "Tộc & Server" })

local RaceLabel   = SecMeta:AddLabel({ Name = "Tộc: đang tải..." })
local ServerLabel = SecMeta:AddLabel({ Name = "Server: đang tải..." })
local TimeLabel   = SecMeta:AddLabel({ Name = "Thời gian: 00:00:00" })

-- ══════════════════════════════════════════════════
--  TAB 2: THỐNG KÊ SESSION
-- ══════════════════════════════════════════════════
local StatTab = Window:AddTab({
    Name = "Thống Kê",
    Icon = "zap",
    Desc = "Thống kê phiên chơi hiện tại",
})

local SecSession = StatTab:AddSection({ Name = "Phiên Chơi" })

local LvUpLabel   = SecSession:AddLabel({ Name = "Level Up: 0 lần" })
local BossLabel   = SecSession:AddLabel({ Name = "Boss Kill: 0 lần" })
local StartLabel  = SecSession:AddLabel({ Name = "Bắt đầu: " .. os.date("%H:%M:%S") })

StatTab:AddButton({
    Name = "Reset Thống Kê",
    Desc = "Đặt lại bộ đếm phiên",
}, function()
    LevelUp   = 0
    BossKills = 0
    Window:Notify({ Title = "Thống Kê", Desc = "Đã reset!", Duration = 2 })
end)

-- ══════════════════════════════════════════════════
--  TAB 3: SERVER
-- ══════════════════════════════════════════════════
local SrvTab = Window:AddTab({
    Name = "Server",
    Icon = "server",
    Desc = "Thông tin server và player",
})

local SecSrv = SrvTab:AddSection({ Name = "Server Info" })

local JobLabel    = SecSrv:AddLabel({ Name = "Job ID: " .. game.JobId:sub(1, 12) .. "..." })
local PlaceLabel  = SecSrv:AddLabel({ Name = "Place ID: " .. tostring(game.PlaceId) })
local PlayerCount = SecSrv:AddLabel({ Name = "Players: đang tải..." })

local SecPlayers = SrvTab:AddSection({ Name = "Danh Sách Player" })

-- Hiển thị danh sách players
local playerLabels = {}
local function refreshPlayerList()
    for _, lbl in pairs(playerLabels) do
        pcall(function() lbl.Row:Destroy() end)
    end
    playerLabels = {}
    for _, plr in pairs(Players:GetPlayers()) do
        local lbl = SecPlayers:AddLabel({
            Name = (plr == LP and "👑 " or "   ") .. plr.Name
        })
        table.insert(playerLabels, lbl)
    end
end

Players.PlayerAdded:Connect(refreshPlayerList)
Players.PlayerRemoving:Connect(refreshPlayerList)
refreshPlayerList()

SrvTab:AddButton({
    Name = "Hop Server",
    Desc = "Nhảy sang server ít người hơn",
}, function()
    local ok, result = pcall(function()
        return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId
            .. "/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100")
    end)
    if not ok then
        Window:Notify({ Title = "Hop Server", Desc = "Lỗi HTTP!", Duration = 3 })
        return
    end
    local data = game:GetService("HttpService"):JSONDecode(result)
    local servers = {}
    for _, srv in pairs(data.data or {}) do
        if srv.playing < srv.maxPlayers then
            table.insert(servers, srv.id)
        end
    end
    if #servers > 0 then
        game:GetService("TeleportService"):TeleportToPlaceInstance(
            game.PlaceId, servers[math.random(#servers)]
        )
    else
        Window:Notify({ Title = "Hop Server", Desc = "Không tìm được server trống!", Duration = 3 })
    end
end)

-- ══════════════════════════════════════════════════
--  TAB 4: CÀI ĐẶT
-- ══════════════════════════════════════════════════
local CfgTab = Window:AddTab({
    Name = "Settings",
    Icon = "settings",
    Desc = "Cài đặt monitor",
})

local RefreshRate = 1  -- giây
local SecCfg = CfgTab:AddSection({ Name = "Monitor" })

SecCfg:AddSlider({
    Name    = "Refresh Rate",
    Desc    = "Tốc độ cập nhật dữ liệu (giây)",
    Min     = 1,
    Max     = 10,
    Default = 1,
}, function(v)
    RefreshRate = v
end)

SecCfg:AddToggle({
    Name    = "Thông Báo Level Up",
    Desc    = "Hiện popup khi lên cấp",
    Default = true,
}, function(v)
    getgenv().__notifyLevelUp = v
end)
getgenv().__notifyLevelUp = true

SecCfg:AddToggle({
    Name    = "Thông Báo Boss Kill",
    Desc    = "Hiện popup khi giết boss",
    Default = true,
}, function(v)
    getgenv().__notifyBossKill = v
end)
getgenv().__notifyBossKill = true

local SecAbout = CfgTab:AddSection({ Name = "About" })
SecAbout:AddLabel({ Name = "BloxHub Monitor v1.0" })
SecAbout:AddLabel({ Name = "Powered by NightZ UI" })
SecAbout:AddLabel({ Name = "Toggle: RightControl" })

-- ══════════════════════════════════════════════════
--  VÒNG LẶP CẬP NHẬT
-- ══════════════════════════════════════════════════
local prevLevel = 0

task.spawn(function()
    while task.wait(RefreshRate) do
        pcall(function()
            local data = safeGet(LP, "Data")
            if not data then return end

            refreshStats()

            -- Cập nhật labels Dashboard
            LevelLabel.SetText("Level: " .. fmt(Stats.Level))
            BeliLabel.SetText("Beli: 💰 " .. fmt(Stats.Beli))
            FragmentLabel.SetText("Fragment: 💎 " .. fmt(Stats.Fragment))
            HPLabel.SetText("HP: ❤️ " .. fmt(Stats.Health) .. " / " .. fmt(Stats.MaxHP))

            FruitLabel.SetText("🍇 Trái: " .. Stats.Fruit)
            MeleeLabel.SetText("👊 Võ: " .. Stats.Melee)
            SwordLabel.SetText("⚔️ Kiếm: " .. Stats.Sword)
            GunLabel.SetText("🔫 Súng: " .. Stats.Gun)

            RaceLabel.SetText("🧬 Tộc: " .. Stats.Race .. " " .. Stats.RaceVer)
            ServerLabel.SetText("🌐 Server: " .. Stats.Server)
            TimeLabel.SetText("⏱️ Chạy: " .. Stats.PlayTime)

            -- Thống kê
            LvUpLabel.SetText("⬆️ Level Up: " .. LevelUp .. " lần (phiên này)")
            BossLabel.SetText("💀 Boss Kill: " .. BossKills .. " lần (phiên này)")
            PlayerCount.SetText("👥 Players: " .. #Players:GetPlayers())

            -- Notify level up
            if Stats.Level > prevLevel and prevLevel ~= 0 and getgenv().__notifyLevelUp then
                Window:Notify({
                    Title    = "⬆️ Level Up!",
                    Desc     = "Lên cấp " .. Stats.Level .. "! 🎉",
                    Duration = 4,
                })
            end
            prevLevel = Stats.Level
        end)
    end
end)

-- ══════════════════════════════════════════════════
--  THÔNG BÁO KHỞI ĐỘNG
-- ══════════════════════════════════════════════════
task.wait(1)
Window:Notify({
    Title    = "BloxHub Monitor",
    Desc     = "Hệ thống giám sát đã sẵn sàng! ✅",
    Duration = 4,
})
