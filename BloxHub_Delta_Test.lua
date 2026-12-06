--[[
    BloxHub UI Framework - Delta Executor Test
    Paste toàn bộ file này vào Delta và Execute
]]

-- ══════════════════════════════════════════════════════════
--  LOAD FRAMEWORK (inline - không cần HttpGet)
-- ══════════════════════════════════════════════════════════

local Framework = (function()

-- GUARD
if getgenv().__BLOXHUB_LOADED == game.JobId then
    return getgenv().__BLOXHUB_RESULT
end
getgenv().__BLOXHUB_LOADED = game.JobId

-- SERVICES
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService      = game:GetService("HttpService")
local LP               = Players.LocalPlayer
local PG               = LP:WaitForChild("PlayerGui")

-- EXECUTOR COMPAT
local function setid(n)
    local f = setthreadidentity or set_thread_identity
             or (syn and syn.set_thread_identity)
    if f then pcall(f, n) end
end
setid(8)

-- THEME
local Theme = {
    Bg       = Color3.fromRGB(14, 14, 20),
    Panel    = Color3.fromRGB(20, 20, 30),
    Row      = Color3.fromRGB(26, 26, 38),
    RowHover = Color3.fromRGB(34, 34, 50),
    Accent   = Color3.fromRGB(124, 92, 255),
    Text     = Color3.fromRGB(230, 230, 240),
    SubText  = Color3.fromRGB(130, 120, 160),
    Stroke   = Color3.fromRGB(50, 45, 70),
    Off      = Color3.fromRGB(55, 50, 75),
    Notif    = Color3.fromRGB(18, 18, 26),
}

local accentListeners = {}
local function onAccentChange(cb) table.insert(accentListeners, cb) end
local function setAccent(c3)
    Theme.Accent = c3
    for _, cb in ipairs(accentListeners) do pcall(cb, c3) end
end

-- SETTINGS
local SETTINGS_FILE = "BloxHub_Settings.json"
local Settings = {}
local function saveSettings()
    if writefile then
        pcall(writefile, SETTINGS_FILE, HttpService:JSONEncode(Settings))
    end
end
local function loadSettings()
    if readfile and isfile and isfile(SETTINGS_FILE) then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(SETTINGS_FILE))
        end)
        if ok and type(data) == "table" then Settings = data end
    end
end
loadSettings()
local function setSetting(k, v) Settings[k] = v; saveSettings() end
local function getSetting(k, d) local v = Settings[k]; return v ~= nil and v or d end

-- HELPERS
local function tw(obj, props, t)
    TweenService:Create(obj, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function stroke(o, col, th)
    return new("UIStroke", {Color = col or Theme.Stroke, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
local function pad(o, l, r, t, b)
    return new("UIPadding", {PaddingLeft=UDim.new(0,l or 0), PaddingRight=UDim.new(0,r or 0), PaddingTop=UDim.new(0,t or 0), PaddingBottom=UDim.new(0,b or 0)}, o)
end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function isMove(i)  return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

local function makeDraggable(handle, frame)
    local dragging, startPos, startFrame = false, nil, nil
    handle.InputBegan:Connect(function(i) if isPress(i) then dragging=true; startPos=i.Position; startFrame=frame.Position end end)
    handle.InputEnded:Connect(function(i) if isPress(i) then dragging=false end end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and isMove(i) then
            local d = i.Position - startPos
            frame.Position = UDim2.new(startFrame.X.Scale, startFrame.X.Offset+d.X, startFrame.Y.Scale, startFrame.Y.Offset+d.Y)
        end
    end)
end

-- NOTIFICATION SYSTEM
local notifHolder
local function initNotif(gui)
    notifHolder = new("Frame", {
        Name="NotifHolder", AnchorPoint=Vector2.new(1,1),
        Position=UDim2.new(1,-14,1,-14), Size=UDim2.new(0,280,0,0),
        BackgroundTransparency=1, AutomaticSize=Enum.AutomaticSize.Y,
    }, gui)
    new("UIListLayout", {SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,6), VerticalAlignment=Enum.VerticalAlignment.Bottom}, notifHolder)
end

local notifIdx = 0
local function notify(title, msg, duration)
    if not notifHolder then return end
    notifIdx = notifIdx + 1
    duration = duration or 4
    local card = new("Frame", {
        Name="Notif_"..notifIdx, Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=Theme.Notif, BorderSizePixel=0, BackgroundTransparency=1,
        LayoutOrder=notifIdx,
    }, notifHolder)
    corner(card, 10)
    local s = stroke(card, Theme.Accent, 1.2)
    onAccentChange(function(c) s.Color = c end)
    pad(card, 12, 12, 10, 10)
    new("UIListLayout", {SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,2)}, card)
    new("TextLabel", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,0,18), Text=tostring(title),
        Font=Enum.Font.GothamBold, TextSize=13, TextColor3=Theme.Accent,
        TextXAlignment=Enum.TextXAlignment.Left, LayoutOrder=1,
    }, card)
    new("TextLabel", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        Text=tostring(msg), Font=Enum.Font.Gotham, TextSize=12, TextColor3=Theme.Text,
        TextXAlignment=Enum.TextXAlignment.Left, TextWrapped=true, LayoutOrder=2,
    }, card)
    local barBg = new("Frame", {Size=UDim2.new(1,0,0,3), BackgroundColor3=Theme.Off, BorderSizePixel=0, LayoutOrder=3}, card)
    corner(barBg, 2)
    local barFill = new("Frame", {Size=UDim2.new(1,0,1,0), BackgroundColor3=Theme.Accent, BorderSizePixel=0}, barBg)
    corner(barFill, 2)
    onAccentChange(function(c) barFill.BackgroundColor3 = c end)
    tw(card, {BackgroundTransparency=0}, 0.2)
    task.spawn(function()
        local start = tick()
        while tick()-start < duration do
            barFill.Size = UDim2.new(1-((tick()-start)/duration), 0, 1, 0)
            task.wait(0.03)
        end
        tw(card, {BackgroundTransparency=1}, 0.3)
        task.wait(0.35)
        card:Destroy()
    end)
end

-- MAIN LIB
local Lib = { Options = {} }
Lib.Notify = notify

function Lib.CreateMain(cfg)
    cfg = type(cfg) == "table" and cfg or {}
    local HUB_NAME = tostring(cfg.Title or "BloxHub")
    local HUB_DESC = tostring(cfg.Desc  or "Blox Fruits")

    -- Mount GUI
    local gui = new("ScreenGui", {
        Name="BloxHub_"..HUB_NAME, ResetOnSpawn=false,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=999, IgnoreGuiInset=true,
    })
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    gui.Parent = ok and cg or PG
    initNotif(gui)

    -- Sizing
    local cam = workspace.CurrentCamera
    local vp  = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local W   = math.clamp(vp.X - 40, 320, 720)
    local H   = math.clamp(vp.Y - 60, 260, 440)
    local twoCols = W >= 540
    local CW  = twoCols and 120 or 160

    -- Window
    local win = new("Frame", {
        Name="Window", AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(0.5,0,0.5,0), Size=UDim2.fromOffset(W,H),
        BackgroundColor3=Theme.Bg, BorderSizePixel=0, ClipsDescendants=true,
    }, gui)
    corner(win, 12)
    local winStroke = stroke(win, Theme.Accent, 1.5)
    winStroke.Transparency = 0.4
    onAccentChange(function(c) winStroke.Color = c end)

    -- Title bar
    local titleBar = new("Frame", {
        Name="TitleBar", Size=UDim2.new(1,0,0,44),
        BackgroundColor3=Theme.Panel, BorderSizePixel=0,
    }, win)

    local titleLbl = new("TextLabel", {
        BackgroundTransparency=1, Position=UDim2.new(0,14,0,4),
        Size=UDim2.new(1,-100,0,20), RichText=true,
        Text='<font color="#7C5CFF"><b>'..HUB_NAME..'</b></font>',
        Font=Enum.Font.GothamBold, TextSize=15, TextColor3=Theme.Text,
        TextXAlignment=Enum.TextXAlignment.Left,
    }, titleBar)
    onAccentChange(function(c)
        local hex = string.format("#%02X%02X%02X", math.floor(c.R*255), math.floor(c.G*255), math.floor(c.B*255))
        titleLbl.Text = '<font color="'..hex..'"><b>'..HUB_NAME..'</b></font>'
    end)
    new("TextLabel", {
        BackgroundTransparency=1, Position=UDim2.new(0,14,0,26),
        Size=UDim2.new(1,-100,0,14),
        Text=HUB_DESC.."  —  "..os.date("%A"),
        Font=Enum.Font.Gotham, TextSize=11, TextColor3=Theme.SubText,
        TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd,
    }, titleBar)

    -- Close btn
    local closeBtn = new("TextButton", {
        AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-8,0.5,0),
        Size=UDim2.fromOffset(26,22), BackgroundColor3=Theme.Row, BorderSizePixel=0,
        Text="✕", Font=Enum.Font.GothamBold, TextSize=13, TextColor3=Theme.Text, AutoButtonColor=true,
    }, titleBar)
    corner(closeBtn, 6)
    closeBtn.MouseButton1Click:Connect(function()
        tw(win, {Size=UDim2.fromOffset(W,0)}, 0.2)
        task.wait(0.22); gui:Destroy()
    end)

    -- Min btn
    local minimised = false
    local minBtn = new("TextButton", {
        AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-40,0.5,0),
        Size=UDim2.fromOffset(26,22), BackgroundColor3=Theme.Row, BorderSizePixel=0,
        Text="—", Font=Enum.Font.GothamBold, TextSize=13, TextColor3=Theme.Text, AutoButtonColor=true,
    }, titleBar)
    corner(minBtn, 6)

    local content = new("Frame", {
        Name="Content", Position=UDim2.new(0,0,0,44),
        Size=UDim2.new(1,0,1,-44), BackgroundTransparency=1, ClipsDescendants=true,
    }, win)
    minBtn.MouseButton1Click:Connect(function()
        minimised = not minimised
        if minimised then
            content.Visible = false; tw(win, {Size=UDim2.fromOffset(W,44)}, 0.2)
        else
            content.Visible = true; tw(win, {Size=UDim2.fromOffset(W,H)}, 0.2)
        end
    end)
    makeDraggable(titleBar, win)

    -- Tab bar
    local tabBarWrapper = new("Frame", {
        Name="TabBarWrapper", Size=UDim2.new(1,0,0,36),
        BackgroundColor3=Theme.Panel, BorderSizePixel=0,
    }, content)
    local searchBox = new("TextBox", {
        Name="Search", AnchorPoint=Vector2.new(0,0.5),
        Position=UDim2.new(0,8,0.5,0), Size=UDim2.fromOffset(twoCols and 110 or 80, 24),
        BackgroundColor3=Theme.Row, BorderSizePixel=0, Text="",
        PlaceholderText="Search…", PlaceholderColor3=Theme.SubText,
        TextColor3=Theme.Text, Font=Enum.Font.Gotham, TextSize=12, ClearTextOnFocus=false,
        TextXAlignment=Enum.TextXAlignment.Left,
    }, tabBarWrapper)
    corner(searchBox, 6); stroke(searchBox, Theme.Stroke, 1); pad(searchBox, 8,0,0,0)

    local tabStrip = new("ScrollingFrame", {
        Position=UDim2.new(0,(twoCols and 126 or 96),0,4),
        Size=UDim2.new(1,-(twoCols and 134 or 104),0,28),
        BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=0,
        CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.X,
        ScrollingDirection=Enum.ScrollingDirection.X,
    }, tabBarWrapper)
    new("UIListLayout", {
        FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder,
        VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0,2),
    }, tabStrip)

    new("Frame", {
        AnchorPoint=Vector2.new(0,1), Position=UDim2.new(0,0,1,0),
        Size=UDim2.new(1,0,0,1), BackgroundColor3=Theme.Stroke, BorderSizePixel=0,
    }, tabBarWrapper)

    local pagesHolder = new("Frame", {
        Name="PagesHolder", Position=UDim2.new(0,0,0,36),
        Size=UDim2.new(1,0,1,-36), BackgroundTransparency=1, ClipsDescendants=true,
    }, content)

    local overlay = new("Frame", {
        Name="Overlay", Size=UDim2.new(1,0,1,0),
        BackgroundTransparency=1, ZIndex=10, Visible=false,
    }, content)
    local activePopup = nil
    local function closePopup()
        if activePopup then activePopup:Destroy(); activePopup=nil end
        overlay.Visible = false
    end
    overlay.InputBegan:Connect(function(inp) if isPress(inp) then closePopup() end end)

    local Pages     = {}
    local activePage = nil
    local searchRows = {}

    local function selectPage(page)
        if activePage == page then return end
        if activePage then
            activePage.frame.Visible = false
            activePage.button.TextColor3 = Theme.SubText
            activePage.underline.Visible = false
        end
        activePage = page
        page.frame.Visible = true
        page.button.TextColor3 = Theme.Text
        page.underline.Visible = true
        closePopup()
    end

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local q = string.lower(searchBox.Text)
        for _, rec in ipairs(searchRows) do
            rec.frame.Visible = q=="" or string.find(rec.key, q, 1, true)~=nil
        end
    end)

    local function newRow(parent, class, title, height)
        local r = new(class, {BackgroundColor3=Theme.Row, BorderSizePixel=0, Size=UDim2.new(1,0,0,height or 36)}, parent)
        corner(r, 6)
        table.insert(searchRows, {frame=r, key=string.lower(title)})
        return r
    end

    local function addTitle(row, title, desc, rightW)
        local lbl = new("TextLabel", {
            BackgroundTransparency=1, Position=UDim2.new(0,10,0,0),
            Size=UDim2.new(1,-(rightW+24),0,0), AutomaticSize=Enum.AutomaticSize.Y,
            RichText=true, TextWrapped=true, Font=Enum.Font.GothamMedium, TextSize=13,
            TextColor3=Theme.Text, TextXAlignment=Enum.TextXAlignment.Left,
        }, row)
        pad(lbl,0,0,8,8)
        new("UISizeConstraint",{MinSize=Vector2.new(0,34)},lbl)
        row.AutomaticSize = Enum.AutomaticSize.Y
        local text = title
        if desc and desc~="" then text=text..'\n<font size="11" color="#9C94B0">'..desc..'</font>' end
        lbl.Text = text
        return lbl
    end

    local function hover(row)
        row.MouseEnter:Connect(function() tw(row,{BackgroundColor3=Theme.RowHover},0.08) end)
        row.MouseLeave:Connect(function() tw(row,{BackgroundColor3=Theme.Row},0.08) end)
    end

    local mainObj = { Options=Lib.Options, Notify=notify, SetAccent=setAccent }

    function mainObj.CreatePage(pageName)
        pageName = tostring(pageName or "Page")
        local page = {name=pageName}

        page.button = new("TextButton", {
            Size=UDim2.new(0,0,0,26), AutomaticSize=Enum.AutomaticSize.X,
            BackgroundTransparency=1, BorderSizePixel=0, Text=pageName,
            Font=Enum.Font.GothamMedium, TextSize=12, TextColor3=Theme.SubText,
            AutoButtonColor=false, LayoutOrder=#Pages+1,
        }, tabStrip)
        pad(page.button,10,10,0,0)

        page.underline = new("Frame", {
            AnchorPoint=Vector2.new(0.5,1), Position=UDim2.new(0.5,0,1,0),
            Size=UDim2.new(1,0,0,2), BackgroundColor3=Theme.Accent, BorderSizePixel=0, Visible=false,
        }, page.button)
        corner(page.underline, 1)
        onAccentChange(function(c) page.underline.BackgroundColor3=c end)

        page.frame = new("ScrollingFrame", {
            Name=pageName, Size=UDim2.new(1,0,1,0), BackgroundTransparency=1,
            BorderSizePixel=0, ScrollBarThickness=4, ScrollBarImageColor3=Theme.Accent,
            CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y, Visible=false,
        }, pagesHolder)
        onAccentChange(function(c) page.frame.ScrollBarImageColor3=c end)
        pad(page.frame,10,12,8,10)

        local colsHolder = new("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y}, page.frame)
        new("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,8)}, colsHolder)
        page.cols = {}
        for i=1,(twoCols and 2 or 1) do
            local col = new("Frame", {
                BackgroundTransparency=1,
                Size=twoCols and UDim2.new(0.5,-4,0,0) or UDim2.new(1,0,0,0),
                AutomaticSize=Enum.AutomaticSize.Y, LayoutOrder=i,
            }, colsHolder)
            new("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,8)},col)
            page.cols[i]=col
        end

        Pages[#Pages+1]=page
        page.button.MouseButton1Click:Connect(function() selectPage(page) end)
        if #Pages==1 then selectPage(page) end

        local pageObj = {}
        function pageObj.CreateSection(sectionName)
            sectionName = tostring(sectionName or "Section")
            local colIdx = 1
            if #page.cols>1 then
                local w={0,0}
                for i,c in ipairs(page.cols) do w[i]=#c:GetChildren() end
                colIdx = (w[2]<w[1]) and 2 or 1
            end
            local card = new("Frame", {
                Name="Section", BackgroundColor3=Theme.Panel, BorderSizePixel=0,
                Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
                LayoutOrder=#page.cols[colIdx]:GetChildren()+1,
            }, page.cols[colIdx])
            corner(card,8); stroke(card,Theme.Stroke,1)
            new("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder},card)

            local header = new("TextButton", {Size=UDim2.new(1,0,0,30), BackgroundTransparency=1, Text="", AutoButtonColor=false, LayoutOrder=0}, card)
            new("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, HorizontalAlignment=Enum.HorizontalAlignment.Center, VerticalAlignment=Enum.VerticalAlignment.Center, SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,8)}, header)
            local barL = new("Frame", {Size=UDim2.fromOffset(20,3), BackgroundColor3=Theme.Accent, BorderSizePixel=0, LayoutOrder=1}, header)
            corner(barL,2); onAccentChange(function(c) barL.BackgroundColor3=c end)
            new("TextLabel", {BackgroundTransparency=1, Size=UDim2.new(0,0,1,0), AutomaticSize=Enum.AutomaticSize.X, Text=sectionName, Font=Enum.Font.GothamBold, TextSize=13, TextColor3=Theme.Text, LayoutOrder=2}, header)
            local barR = new("Frame", {Size=UDim2.fromOffset(20,3), BackgroundColor3=Theme.Accent, BorderSizePixel=0, LayoutOrder=3}, header)
            corner(barR,2); onAccentChange(function(c) barR.BackgroundColor3=c end)

            local body = new("Frame", {Name="Body", BackgroundTransparency=1, Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, LayoutOrder=1}, card)
            new("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,4)},body)
            pad(body,6,6,0,6)

            local collapsed=false
            header.MouseButton1Click:Connect(function()
                collapsed=not collapsed; body.Visible=not collapsed
                local t=collapsed and 0.7 or 0
                tw(barL,{BackgroundTransparency=t},0.12); tw(barR,{BackgroundTransparency=t},0.12)
            end)

            local rowN=0
            local function makeRow(class,title,height)
                rowN=rowN+1
                local r=newRow(body,class,title,height)
                r.LayoutOrder=rowN; return r
            end

            local secObj={}

            -- TOGGLE
            function secObj.CreateToggle(cfg2,callback)
                cfg2=type(cfg2)=="table" and cfg2 or {Title=cfg2}
                local title=tostring(cfg2.Title or "Toggle")
                local default=cfg2.Default==true
                local row=makeRow("TextButton",title,36)
                row.Text=""; row.AutoButtonColor=false
                addTitle(row,title,cfg2.Desc,44); hover(row)
                local pill=new("Frame",{AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-10,0.5,0), Size=UDim2.fromOffset(36,18), BackgroundColor3=default and Theme.Accent or Theme.Off, BorderSizePixel=0},row)
                corner(pill,9)
                local knob=new("Frame",{AnchorPoint=Vector2.new(0,0.5), Position=default and UDim2.new(1,-15,0.5,0) or UDim2.new(0,3,0.5,0), Size=UDim2.fromOffset(12,12), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0},pill)
                corner(knob,6)
                local state=default
                local obj={}
                local function paint(anim)
                    local pos=state and UDim2.new(1,-15,0.5,0) or UDim2.new(0,3,0.5,0)
                    local col=state and Theme.Accent or Theme.Off
                    if anim then tw(knob,{Position=pos},0.12); tw(pill,{BackgroundColor3=col},0.12)
                    else knob.Position=pos; pill.BackgroundColor3=col end
                end
                local function set(v,fire)
                    state=v and true or false; paint(true)
                    Lib.Options[title]=state
                    if fire and callback then task.spawn(callback,state) end
                end
                row.MouseButton1Click:Connect(function() set(not state,true) end)
                Lib.Options[title]=state
                if state and callback then task.spawn(callback,state) end
                obj.SetValue=function(v) set(v,true) end
                obj.GetValue=function() return state end
                return obj
            end

            -- BUTTON
            function secObj.CreateButton(cfg2,callback)
                cfg2=type(cfg2)=="table" and cfg2 or {Title=cfg2}
                local title=tostring(cfg2.Title or "Button")
                local row=makeRow("TextButton",title,36)
                row.Text=""; row.AutoButtonColor=false
                addTitle(row,title,cfg2.Desc,28); hover(row)
                local arrow=new("TextLabel",{BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-10,0.5,0), Size=UDim2.fromOffset(16,16), Text="▶", Font=Enum.Font.GothamBold, TextSize=12, TextColor3=Theme.Accent},row)
                onAccentChange(function(c) arrow.TextColor3=c end)
                local obj={}
                obj.Fire=function() if callback then task.spawn(callback) end end
                row.MouseButton1Click:Connect(function()
                    tw(row,{BackgroundColor3=Theme.Accent},0.06)
                    task.delay(0.12,function() tw(row,{BackgroundColor3=Theme.Row},0.15) end)
                    obj.Fire()
                end)
                return obj
            end

            -- LABEL
            function secObj.CreateLabel(cfg2)
                cfg2=type(cfg2)=="table" and cfg2 or {Title=cfg2}
                local title=tostring(cfg2.Title or "")
                local row=makeRow("Frame",title,30)
                local lbl=new("TextLabel",{BackgroundTransparency=1, Position=UDim2.new(0,10,0,0), Size=UDim2.new(1,-20,0,0), AutomaticSize=Enum.AutomaticSize.Y, Text=title, TextWrapped=true, Font=Enum.Font.Gotham, TextSize=12, TextColor3=Theme.SubText, TextXAlignment=Enum.TextXAlignment.Left},row)
                pad(lbl,0,0,7,7); new("UISizeConstraint",{MinSize=Vector2.new(0,30)},lbl)
                row.AutomaticSize=Enum.AutomaticSize.Y
                local obj={}
                obj.SetText=function(t) lbl.Text=tostring(t) end
                obj.GetText=function() return lbl.Text end
                return obj
            end

            -- SLIDER
            function secObj.CreateSlider(cfg2,callback)
                cfg2=type(cfg2)=="table" and cfg2 or {Title=cfg2}
                local title=tostring(cfg2.Title or "Slider")
                local minV=tonumber(cfg2.Min) or 0
                local maxV=tonumber(cfg2.Max) or 100
                if maxV<=minV then maxV=minV+1 end
                local step=(cfg2.Precise and (maxV-minV)<=20) and 0.01 or 1
                local function snap(v) v=math.clamp(v,minV,maxV); return math.floor(v/step+0.5)*step end
                local value=snap(tonumber(cfg2.Default) or minV)
                local row=makeRow("Frame",title,56)
                new("TextLabel",{BackgroundTransparency=1, Position=UDim2.new(0,10,0,6), Size=UDim2.new(1,-86,0,20), Text=title, Font=Enum.Font.GothamMedium, TextSize=13, TextColor3=Theme.Text, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd},row)
                local valBox=new("TextBox",{AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-10,0,6), Size=UDim2.fromOffset(68,20), BackgroundColor3=Theme.Bg, BorderSizePixel=0, Font=Enum.Font.Gotham, TextSize=12, TextColor3=Theme.Text, ClearTextOnFocus=false, Text=tostring(value)},row)
                corner(valBox,5)
                local hit=new("Frame",{Position=UDim2.new(0,10,0,34), Size=UDim2.new(1,-20,0,16), BackgroundTransparency=1},row)
                local barBg=new("Frame",{AnchorPoint=Vector2.new(0,0.5), Position=UDim2.new(0,0,0.5,0), Size=UDim2.new(1,0,0,6), BackgroundColor3=Theme.Off, BorderSizePixel=0},hit)
                corner(barBg,3)
                local barFill=new("Frame",{Size=UDim2.new((value-minV)/(maxV-minV),0,1,0), BackgroundColor3=Theme.Accent, BorderSizePixel=0},barBg)
                corner(barFill,3); onAccentChange(function(c) barFill.BackgroundColor3=c end)
                local obj={}
                local function paint() barFill.Size=UDim2.new((value-minV)/(maxV-minV),0,1,0); valBox.Text=tostring(value); Lib.Options[title]=value end
                local function fire() if callback then task.spawn(callback,value) end end
                local function set(v,doFire) value=snap(v); paint(); if doFire then fire() end end
                local function fromInput(inp) local rel=(inp.Position.X-barBg.AbsolutePosition.X)/math.max(barBg.AbsoluteSize.X,1); set(minV+rel*(maxV-minV),false) end
                hit.InputBegan:Connect(function(inp)
                    if not isPress(inp) then return end
                    page.frame.ScrollingEnabled=false; fromInput(inp)
                    local mv,en
                    mv=UserInputService.InputChanged:Connect(function(i) if isMove(i) then fromInput(i) end end)
                    en=UserInputService.InputEnded:Connect(function(i) if isPress(i) then mv:Disconnect(); en:Disconnect(); page.frame.ScrollingEnabled=true; fire() end end)
                end)
                valBox.FocusLost:Connect(function() local n=tonumber(valBox.Text); if n then set(n,true) else paint() end end)
                paint(); if callback then task.spawn(callback,value) end
                obj.SetValue=function(v) set(v,true) end
                obj.GetValue=function() return value end
                return obj
            end

            -- DROPDOWN
            function secObj.CreateDropdown(cfg2,callback)
                cfg2=type(cfg2)=="table" and cfg2 or {Title=cfg2}
                local title=tostring(cfg2.Title or "Dropdown")
                local multi=cfg2.Multi==true
                local row=makeRow("Frame",title,36)
                addTitle(row,title,cfg2.Desc,CW)
                local btn=new("TextButton",{AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-10,0.5,0), Size=UDim2.fromOffset(CW,24), BackgroundColor3=Theme.Bg, BorderSizePixel=0, Font=Enum.Font.Gotham, TextSize=12, TextColor3=Theme.Text, TextTruncate=Enum.TextTruncate.AtEnd, AutoButtonColor=false, Text=""},row)
                corner(btn,5); pad(btn,6,6,0,0)
                local names,states={},{}
                local value=cfg2.Default
                local obj={}
                local function loadList(list,keep)
                    names,states={},{}
                    if type(list)=="table" then
                        for _,n in ipairs(list) do n=tostring(n); names[#names+1]=n; states[n]=(keep and keep[n]) or false end
                    end
                end
                local function refreshLabel()
                    if multi then local n=0; for _,v in pairs(states) do if v then n=n+1 end end; btn.Text=n.." selected"
                    else btn.Text=value~=nil and tostring(value) or "None" end
                    Lib.Options[title]=multi and states or value
                end
                loadList(cfg2.List,nil); refreshLabel()
                local function openList()
                    closePopup(); overlay.Visible=true
                    local popup=new("Frame",{BackgroundColor3=Theme.Panel, BorderSizePixel=0},overlay)
                    activePopup=popup; corner(popup,8)
                    local ps=stroke(popup,Theme.Accent,1); onAccentChange(function(c) ps.Color=c end)
                    local listH=math.min(#names*28,200)
                    local ph=36+listH+6
                    local width=math.max(btn.AbsoluteSize.X,190)
                    local ap=btn.AbsolutePosition-overlay.AbsolutePosition
                    local x=math.clamp(ap.X+btn.AbsoluteSize.X-width,4,math.max(4,overlay.AbsoluteSize.X-width-4))
                    local y=ap.Y+btn.AbsoluteSize.Y+4
                    if y+ph>overlay.AbsoluteSize.Y-4 then y=math.max(4,ap.Y-ph-4) end
                    popup.Position=UDim2.fromOffset(x,y); popup.Size=UDim2.fromOffset(width,ph)
                    local qbox=new("TextBox",{Position=UDim2.new(0,6,0,6), Size=UDim2.new(1,-12,0,24), BackgroundColor3=Theme.Bg, BorderSizePixel=0, Text="", PlaceholderText="search…", PlaceholderColor3=Theme.SubText, Font=Enum.Font.Gotham, TextSize=12, TextColor3=Theme.Text, ClearTextOnFocus=false},popup)
                    corner(qbox,5); pad(qbox,6,0,0,0)
                    local listFrame=new("ScrollingFrame",{Position=UDim2.new(0,4,0,36), Size=UDim2.new(1,-8,0,listH), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=Theme.Accent, CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y},popup)
                    new("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder},listFrame)
                    local items={}
                    local function paintItem(it)
                        local on=multi and (states[it.name]==true) or (tostring(value)==it.name)
                        it.btn.TextColor3=on and Theme.Accent or Theme.Text; it.mark.Text=on and "✓" or ""
                    end
                    for i,n in ipairs(names) do
                        local ib=new("TextButton",{Size=UDim2.new(1,0,0,28), BackgroundTransparency=1, Text=n, Font=Enum.Font.Gotham, TextSize=12, TextColor3=Theme.Text, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd, AutoButtonColor=false, LayoutOrder=i},listFrame)
                        pad(ib,8,24,0,0)
                        local mark=new("TextLabel",{BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,18,0.5,0), Size=UDim2.fromOffset(14,14), Text="", Font=Enum.Font.GothamBold, TextSize=12, TextColor3=Theme.Accent},ib)
                        local it={name=n,btn=ib,mark=mark}; items[#items+1]=it; paintItem(it)
                        ib.MouseEnter:Connect(function() ib.BackgroundTransparency=0.8; ib.BackgroundColor3=Theme.Accent end)
                        ib.MouseLeave:Connect(function() ib.BackgroundTransparency=1 end)
                        ib.MouseButton1Click:Connect(function()
                            if multi then states[n]=not states[n]; paintItem(it); refreshLabel(); if callback then task.spawn(callback,n,states[n]) end
                            else value=n; refreshLabel(); closePopup(); if callback then task.spawn(callback,n) end end
                        end)
                    end
                    qbox:GetPropertyChangedSignal("Text"):Connect(function()
                        local q=string.lower(qbox.Text)
                        for _,it in ipairs(items) do it.btn.Visible=q=="" or string.find(string.lower(it.name),q,1,true)~=nil end
                    end)
                end
                btn.MouseButton1Click:Connect(openList)
                obj.GetNewList=function(list) closePopup(); loadList(list,multi and states or nil); refreshLabel() end
                obj.SetValue=function(v)
                    if multi then if type(v)=="table" then for n,s in pairs(v) do if states[n]~=nil then states[n]=s end end; refreshLabel() end
                    else value=v; refreshLabel(); if callback and v then task.spawn(callback,v) end end
                end
                obj.GetValue=function() return multi and states or value end
                return obj
            end

            -- TEXTBOX
            function secObj.CreateBox(cfg2,callback)
                cfg2=type(cfg2)=="table" and cfg2 or {Title=cfg2}
                local title=tostring(cfg2.Title or "Input")
                local row=makeRow("Frame",title,36); addTitle(row,title,cfg2.Desc,CW)
                local initial=cfg2.Default~=nil and tostring(cfg2.Default) or ""
                local tb=new("TextBox",{AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-10,0.5,0), Size=UDim2.fromOffset(CW,24), BackgroundColor3=Theme.Bg, BorderSizePixel=0, Text=initial, PlaceholderText=tostring(cfg2.Placeholder or ""), PlaceholderColor3=Theme.SubText, Font=Enum.Font.Gotham, TextSize=12, TextColor3=Theme.Text, ClearTextOnFocus=false, TextTruncate=Enum.TextTruncate.AtEnd},row)
                corner(tb,5); pad(tb,6,6,0,0)
                local obj={}
                local function commit() Lib.Options[title]=tb.Text; if callback then task.spawn(callback,tb.Text) end end
                tb.FocusLost:Connect(commit)
                obj.SetValue=function(v) tb.Text=tostring(v or ""); commit() end
                obj.GetValue=function() return tb.Text end
                return obj
            end

            -- KEYBIND
            function secObj.CreateBind(cfg2,callback)
                cfg2=type(cfg2)=="table" and cfg2 or {Title=cfg2}
                local title=tostring(cfg2.Title or "Bind")
                local key=cfg2.Key or Enum.KeyCode.Unknown
                local row=makeRow("Frame",title,36); addTitle(row,title,cfg2.Desc,90)
                local btn=new("TextButton",{AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-10,0.5,0), Size=UDim2.fromOffset(84,24), BackgroundColor3=Theme.Bg, BorderSizePixel=0, Text=key.Name, Font=Enum.Font.GothamMedium, TextSize=12, TextColor3=Theme.Accent, AutoButtonColor=false},row)
                corner(btn,5); onAccentChange(function(c) btn.TextColor3=c end)
                local listening=false
                btn.MouseButton1Click:Connect(function() listening=true; btn.Text="press key…" end)
                UserInputService.InputBegan:Connect(function(inp,gp)
                    if gp then return end
                    if listening then listening=false; if inp.KeyCode~=Enum.KeyCode.Escape then key=inp.KeyCode end; btn.Text=key.Name; return end
                    if UserInputService:GetFocusedTextBox() then return end
                    if inp.KeyCode==key and callback then task.spawn(callback) end
                end)
                return {}
            end

            return secObj
        end -- CreateSection
        return pageObj
    end -- CreatePage

    -- Toggle UI: RightShift
    UserInputService.InputBegan:Connect(function(inp,gp)
        if gp then return end
        if inp.KeyCode==Enum.KeyCode.RightShift then win.Visible=not win.Visible end
    end)

    return mainObj
end

getgenv().__BLOXHUB_RESULT = Lib
return Lib
end)()

-- ══════════════════════════════════════════════════════════
--  TEST: TẤT CẢ TABS BLOX FRUITS
-- ══════════════════════════════════════════════════════════

local Main = Framework.CreateMain({ Title = "BloxHub", Desc = "Blox Fruits" })

-- ── 1. STATUS AND SERVER ─────────────────────────────────
local StatusTab = Main.CreatePage("Status & Server")
local SecStatus = StatusTab.CreateSection("Server Info")
local serverLabel = SecStatus.CreateLabel({ Title = "Server: Loading..." })
local pingLabel   = SecStatus.CreateLabel({ Title = "Ping: --ms" })
task.spawn(function()
    while task.wait(2) do
        local players = #game:GetService("Players"):GetPlayers()
        serverLabel.SetText("Players in server: " .. players)
        pingLabel.SetText("JobId: " .. game.JobId:sub(1,8) .. "...")
    end
end)
local SecAntiAFK = StatusTab.CreateSection("Anti AFK")
SecAntiAFK.CreateToggle({ Title = "Anti AFK", Desc = "Ngăn bị kick do AFK", Default = true }, function(v)
    if v then
        getgenv().__antiAFK = game:GetService("VirtualUser")
        game:GetService("Players").LocalPlayer.Idled:Connect(function()
            if getgenv().__antiAFK then
                getgenv().__antiAFK:Button2Down(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
                task.wait(1)
                getgenv().__antiAFK:Button2Up(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
            end
        end)
    end
end)
SecAntiAFK.CreateToggle({ Title = "Rejoin Empty Server", Desc = "Tự rejoin nếu server ít người" }, function(v)
    Main.Notify("Anti AFK", v and "Bật rejoin tự động" or "Tắt rejoin", 2)
end)

-- ── 2. LOCAL PLAYER ──────────────────────────────────────
local LocalTab = Main.CreatePage("Local Player")
local SecWalk = LocalTab.CreateSection("Movement")
SecWalk.CreateSlider({ Title = "Walk Speed", Min = 16, Max = 500, Default = 16 }, function(v)
    local char = game.Players.LocalPlayer.Character
    if char and char:FindFirstChild("Humanoid") then
        char.Humanoid.WalkSpeed = v
    end
end)
SecWalk.CreateSlider({ Title = "Jump Power", Min = 7, Max = 500, Default = 7 }, function(v)
    local char = game.Players.LocalPlayer.Character
    if char and char:FindFirstChild("Humanoid") then
        char.Humanoid.JumpPower = v
    end
end)
SecWalk.CreateToggle({ Title = "Infinite Jump", Desc = "Nhảy vô hạn" }, function(v)
    getgenv().__infJump = v
    if v then
        getgenv().__infJumpConn = game:GetService("UserInputService").JumpRequest:Connect(function()
            if getgenv().__infJump then
                local char = game.Players.LocalPlayer.Character
                if char and char:FindFirstChild("Humanoid") then
                    char.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end
        end)
    else
        if getgenv().__infJumpConn then
            getgenv().__infJumpConn:Disconnect()
        end
    end
end)
SecWalk.CreateToggle({ Title = "No Clip", Desc = "Xuyên tường" }, function(v)
    getgenv().__noClip = v
    if v then
        getgenv().__noClipConn = game:GetService("RunService").Stepped:Connect(function()
            if getgenv().__noClip then
                local char = game.Players.LocalPlayer.Character
                if char then
                    for _, p in pairs(char:GetDescendants()) do
                        if p:IsA("BasePart") then p.CanCollide = false end
                    end
                end
            end
        end)
    else
        if getgenv().__noClipConn then getgenv().__noClipConn:Disconnect() end
    end
end)

local SecTP = LocalTab.CreateSection("Teleport")
SecTP.CreateButton({ Title = "Teleport to Spawn", Desc = "TP về điểm spawn" }, function()
    local char = game.Players.LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        char.HumanoidRootPart.CFrame = CFrame.new(0, 10, 0)
        Main.Notify("Teleport", "Đã TP về spawn!", 2)
    end
end)

-- ── 3. FARMING ───────────────────────────────────────────
local FarmTab = Main.CreatePage("Farming")
local SecFarm = FarmTab.CreateSection("Auto Farm")
SecFarm.CreateToggle({ Title = "Auto Farm", Desc = "Tự động farm mob" }, function(v)
    getgenv().__autoFarm = v
    Main.Notify("Auto Farm", v and "Đã bật Auto Farm" or "Đã tắt Auto Farm", 2)
end)
SecFarm.CreateToggle({ Title = "Auto Attack", Desc = "Tự động tấn công" }, function(v)
    getgenv().__autoAttack = v
end)
SecFarm.CreateSlider({ Title = "Farm Radius", Min = 10, Max = 2000, Default = 200 }, function(v)
    getgenv().__farmRadius = v
end)
SecFarm.CreateDropdown({ Title = "Farm Method", List = { "Kill Mob", "Quest Farm", "Boss Farm", "Chest Farm" }, Default = "Kill Mob" }, function(v)
    Main.Notify("Farm Method", "Đã chọn: " .. v, 2)
end)

local SecQuest = FarmTab.CreateSection("Quest")
SecQuest.CreateToggle({ Title = "Auto Quest", Desc = "Tự nhận và hoàn thành quest" }, function(v)
    getgenv().__autoQuest = v
end)
SecQuest.CreateToggle({ Title = "Auto Skip Quest", Desc = "Skip quest không phù hợp" }, function(v)
    getgenv().__autoSkipQuest = v
end)

-- ── 4. STACK FARMING ─────────────────────────────────────
local StackTab = Main.CreatePage("Stack Farm")
local SecStack = StackTab.CreateSection("Stack Settings")
SecStack.CreateToggle({ Title = "Auto Stack Farm", Desc = "Farm nhiều mob cùng lúc" }, function(v)
    Main.Notify("Stack Farm", v and "Bật stack farm" or "Tắt stack farm", 2)
end)
SecStack.CreateSlider({ Title = "Stack Size", Min = 1, Max = 50, Default = 10 }, function(v)
    getgenv().__stackSize = v
end)
SecStack.CreateToggle({ Title = "Auto Collect", Desc = "Tự nhặt item rớt" }, function(v)
    getgenv().__autoCollect = v
end)

-- ── 5. FARMING OTHER ─────────────────────────────────────
local FarmOtherTab = Main.CreatePage("Farm Other")
local SecFarmOther = FarmOtherTab.CreateSection("Other Farm")
SecFarmOther.CreateToggle({ Title = "Auto Chest Farm", Desc = "Tự mở rương" }, function(v) end)
SecFarmOther.CreateToggle({ Title = "Auto Material Farm", Desc = "Tự farm nguyên liệu" }, function(v) end)
SecFarmOther.CreateSlider({ Title = "Hop Server After (chests)", Min = 1, Max = 100, Default = 10 }, function(v)
    getgenv().__hopChestCount = v
end)
SecFarmOther.CreateButton({ Title = "Hop Server Now" }, function()
    local servers = {}
    for _, v in pairs(game:GetService("HttpService"):JSONDecode(
        game:GetService("HttpService"):GetAsync("https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?limit=100")
    ).data or {}) do
        if v.playing < v.maxPlayers then table.insert(servers, v.id) end
    end
    if #servers > 0 then
        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, servers[math.random(#servers)])
    else
        Main.Notify("Hop Server", "Không tìm được server trống!", 3)
    end
end)

-- ── 6. FRUIT & RAID & DUNGEON ────────────────────────────
local FruitTab = Main.CreatePage("Fruit & Raid")
local SecFruit = FruitTab.CreateSection("Devil Fruit Sniper")
SecFruit.CreateToggle({ Title = "Fruit Sniper", Desc = "Tự lấy trái ác quỷ rơi" }, function(v)
    getgenv().__fruitSniper = v
    Main.Notify("Fruit Sniper", v and "Đang snipe trái..." or "Đã tắt sniper", 2)
end)
SecFruit.CreateDropdown({
    Title = "Target Fruits",
    Multi = true,
    List  = { "Dragon", "Leopard", "Dough", "Shadow", "Venom", "Soul", "Blizzard", "Rumble", "Buddha", "Phoenix" }
}, function(name, state)
    -- multi select callback
end)
SecFruit.CreateToggle({ Title = "Auto Eat Fruit", Desc = "Tự ăn trái nếu chưa có" }, function(v)
    getgenv().__autoEatFruit = v
end)

local SecRaid = FruitTab.CreateSection("Raid / Dungeon")
SecRaid.CreateToggle({ Title = "Auto Raid", Desc = "Tự làm raid" }, function(v)
    getgenv().__autoRaid = v
end)
SecRaid.CreateToggle({ Title = "Auto Dungeon", Desc = "Tự làm dungeon" }, function(v) end)
SecRaid.CreateSlider({ Title = "Raid Floor Target", Min = 1, Max = 10, Default = 5 }, function(v) end)

-- ── 7. SEA EVENT ─────────────────────────────────────────
local SeaTab = Main.CreatePage("Sea Event")
local SecSea = SeaTab.CreateSection("Sea Events")
SecSea.CreateToggle({ Title = "Auto Sea Event", Desc = "Tự làm sự kiện biển" }, function(v)
    Main.Notify("Sea Event", v and "Bật auto sea event" or "Tắt", 2)
end)
SecSea.CreateToggle({ Title = "Leviathan Event", Desc = "Tự đánh Leviathan" }, function(v) end)
SecSea.CreateToggle({ Title = "Kitsune Event", Desc = "Tự làm Kitsune event" }, function(v) end)
SecSea.CreateToggle({ Title = "Auto Boat", Desc = "Tự điều khiển thuyền" }, function(v) end)

-- ── 8. VOLCANO EVENT ─────────────────────────────────────
local VolcanoTab = Main.CreatePage("Volcano Event")
local SecVolcano = VolcanoTab.CreateSection("Volcano")
SecVolcano.CreateToggle({ Title = "Auto Volcano Event", Desc = "Tự làm sự kiện núi lửa" }, function(v)
    Main.Notify("Volcano", v and "Đang làm Volcano event..." or "Đã tắt", 2)
end)
SecVolcano.CreateToggle({ Title = "Collect Lava Fragments", Desc = "Tự nhặt mảnh dung nham" }, function(v) end)

-- ── 9. UPGRADE RACE ──────────────────────────────────────
local RaceTab = Main.CreatePage("Upgrade Race")
local SecRace = RaceTab.CreateSection("Race Training")
SecRace.CreateToggle({ Title = "Auto Train Race", Desc = "Tự training tộc" }, function(v)
    Main.Notify("Race", v and "Bắt đầu train race..." or "Dừng train", 2)
end)
SecRace.CreateDropdown({ Title = "Race", List = { "Human", "Mink", "Fishman", "Skypiean", "Ghoul", "Cyborg" }, Default = "Human" }, function(v) end)
SecRace.CreateSlider({ Title = "Race Target V", Min = 1, Max = 4, Default = 4 }, function(v) end)

-- ── 10. GET & UPGRADE ITEMS ──────────────────────────────
local ItemsTab = Main.CreatePage("Get Items")
local SecItems = ItemsTab.CreateSection("Auto Get Items")
SecItems.CreateToggle({ Title = "Auto Get Fragments", Desc = "Tự lấy mảnh" }, function(v) end)
SecItems.CreateToggle({ Title = "Auto Upgrade Stats", Desc = "Tự upgrade stats" }, function(v) end)
SecItems.CreateDropdown({ Title = "Stat Priority", List = { "Melee", "Defense", "Sword", "Gun", "Fruit" }, Default = "Fruit" }, function(v) end)

-- ── 11. ESP ───────────────────────────────────────────────
local ESPTab = Main.CreatePage("ESP")
local SecESP = ESPTab.CreateSection("ESP Settings")
local espToggle = SecESP.CreateToggle({ Title = "Player ESP", Desc = "Hiển thị vị trí player" }, function(v)
    Main.Notify("ESP", v and "ESP đã bật" or "ESP đã tắt", 2)
end)
SecESP.CreateToggle({ Title = "Mob ESP", Desc = "Hiển thị vị trí mob" }, function(v) end)
SecESP.CreateToggle({ Title = "Fruit ESP", Desc = "Hiển thị trái ác quỷ" }, function(v) end)
SecESP.CreateToggle({ Title = "Chest ESP", Desc = "Hiển thị rương" }, function(v) end)
SecESP.CreateSlider({ Title = "ESP Max Distance", Min = 100, Max = 10000, Default = 2000 }, function(v) end)

-- ── 12. PVP ───────────────────────────────────────────────
local PVPTab = Main.CreatePage("PVP")
local SecPVP = PVPTab.CreateSection("Combat")
SecPVP.CreateToggle({ Title = "Auto Parry", Desc = "Tự động đỡ đòn" }, function(v) end)
SecPVP.CreateToggle({ Title = "Silent Aim", Desc = "Aim tự động không nhìn thấy" }, function(v)
    Main.Notify("PVP", v and "Silent Aim ON" or "Silent Aim OFF", 2)
end)
SecPVP.CreateSlider({ Title = "Silent Aim FOV", Min = 1, Max = 360, Default = 90 }, function(v) end)
SecPVP.CreateToggle({ Title = "Kill Aura", Desc = "Tấn công tất cả xung quanh" }, function(v) end)
SecPVP.CreateSlider({ Title = "Kill Aura Range", Min = 10, Max = 500, Default = 60 }, function(v) end)

-- ── 13. WEBHOOK ───────────────────────────────────────────
local WebhookTab = Main.CreatePage("Webhook")
local SecWebhook = WebhookTab.CreateSection("Discord Webhook")
SecWebhook.CreateBox({ Title = "Webhook URL", Placeholder = "https://discord.com/api/webhooks/..." }, function(v)
    getgenv().__webhookURL = v
end)
SecWebhook.CreateToggle({ Title = "Log Fruit Spawn", Desc = "Gửi thông báo khi trái spawn" }, function(v) end)
SecWebhook.CreateToggle({ Title = "Log Level Up", Desc = "Gửi thông báo khi lên level" }, function(v) end)
SecWebhook.CreateButton({ Title = "Test Webhook" }, function()
    if not getgenv().__webhookURL or getgenv().__webhookURL == "" then
        Main.Notify("Webhook", "Chưa nhập URL!", 3)
        return
    end
    local ok = pcall(function()
        game:GetService("HttpService"):RequestAsync({
            Url    = getgenv().__webhookURL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body   = game:GetService("HttpService"):JSONEncode({ content = "✅ BloxHub Webhook Test!" })
        })
    end)
    Main.Notify("Webhook", ok and "Gửi thành công!" or "Lỗi URL hoặc network!", 3)
end)

-- ── 14. SETTING ───────────────────────────────────────────
local SettingTab = Main.CreatePage("Settings")
local SecUI = SettingTab.CreateSection("UI Settings")
SecUI.CreateToggle({ Title = "Show UI on Start", Default = true }, function(v) end)
SecUI.CreateBind({ Title = "Toggle UI Key", Key = Enum.KeyCode.RightShift }, function()
    -- handled globally
end)

local SecTheme = SettingTab.CreateSection("Theme / Accent Color")
SecTheme.CreateDropdown({
    Title   = "Accent Color",
    List    = { "Purple", "Blue", "Green", "Red", "Orange", "Pink", "Cyan", "Gold" },
    Default = "Purple"
}, function(v)
    local colors = {
        Purple = Color3.fromRGB(124,  92, 255),
        Blue   = Color3.fromRGB( 65, 135, 255),
        Green  = Color3.fromRGB( 50, 200, 100),
        Red    = Color3.fromRGB(220,  60,  60),
        Orange = Color3.fromRGB(255, 140,  30),
        Pink   = Color3.fromRGB(230,  80, 180),
        Cyan   = Color3.fromRGB( 30, 210, 220),
        Gold   = Color3.fromRGB(220, 180,  30),
    }
    if colors[v] then
        setAccent(colors[v])
        Main.Notify("Theme", "Accent đổi sang " .. v, 2)
    end
end)

local SecLang = SettingTab.CreateSection("Language")
SecLang.CreateDropdown({ Title = "Language", List = { "Vietnamese", "English" }, Default = "Vietnamese" }, function(v)
    Main.Notify("Language", "Đổi ngôn ngữ: " .. v, 2)
end)

local SecCredit = SettingTab.CreateSection("Credits")
SecCredit.CreateLabel({ Title = "BloxHub v1.0 - Built from scratch" })
SecCredit.CreateLabel({ Title = "Toggle UI: RightShift" })
SecCredit.CreateButton({ Title = "Copy Discord" }, function()
    if setclipboard then
        setclipboard("discord.gg/bloxhub")
        Main.Notify("Discord", "Đã copy link Discord!", 2)
    end
end)

-- ══════════════════════════════════════════════════════════
-- STARTUP NOTIFICATION
-- ══════════════════════════════════════════════════════════
task.wait(0.5)
Main.Notify("BloxHub", "Load thành công! Nhấn RightShift để ẩn/hiện UI 🔥", 4)
