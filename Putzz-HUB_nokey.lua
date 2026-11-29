-- ================== DRIP CLIENT V8.2 PREMIUM - CUSTOM UI ==================

-- ================== LOAD SERVICES ==================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = workspace.CurrentCamera end)
local LocalPlayer = Players.LocalPlayer
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")

-- ================== DETEKSI NAMA EXECUTOR ==================
local function detectExecutor()
    local executorName = "Unknown Executor"
    local executors = {
        {name = "Delta", check = function() return syn and syn.request and syn.crypt end},
        {name = "Arceus X", check = function() return game:GetService("CoreGui"):FindFirstChild("Arceus X V2") or (identifyexecutor and identifyexecutor() == "Arceus X") end},
        {name = "CodeX", check = function() return CodeX and CodeX.Execute end},
        {name = "Hydrogen", check = function() return isfile and readfile and writefile and (not syn) end},
        {name = "Fluxus", check = function() return fluxus and fluxus.ismobile end},
        {name = "Krnl", check = function() return krnl and krnl.loadlibrary end},
        {name = "ScriptWare", check = function() return scriptware and scriptware.loader end},
        {name = "Synapse X", check = function() return syn and syn.crypt and syn.request end},
        {name = "Evon", check = function() return evon and evon.execute end},
        {name = "Vega X", check = function() return game:GetService("CoreGui"):FindFirstChild("Vega Hub") end},
        {name = "Swift", check = function() return Swift and Swift.Execute end},
        {name = "Nexus", check = function() return Nexus and Nexus.Load end}
    }
    for _, exec in ipairs(executors) do
        local success, result = pcall(exec.check)
        if success and result then executorName = exec.name break end
    end
    local success, idName = pcall(function() if identifyexecutor then return identifyexecutor() end return nil end)
    if success and idName and idName ~= "" then executorName = idName end
    return executorName
end

local userExecutor = detectExecutor()

local mainWindowLoaded = false


local espEnabled = false
local lineEnabled = false
local lineColor = Color3.fromRGB(255, 255, 255)
local skeletonEnabled = false
local espNameEnabled = false
local espHealthEnabled = false
local ESPTable = {}
local SkeletonESP = {}

-- HOLOGRAM CHAMS
local chamsEnabled = false
local chamsColor = Color3.fromRGB(0, 255, 0)
local chamsTransparency = 0.2
local chamsParts = {}
local chamsConnections = {}

local playerCounterEnabled = false
local enemyCountText = nil

local autoParryEnabled = false
local parryDistance = 8
local parryCooldown = 0.5
local lastParryTime = 0
local parryConnection = nil

local noclipEnabled = false
local noclipConnection = nil

local speedEnabled = false
local normalSpeed = 16
local fastSpeed = 60

local jumpPowerEnabled = false
local jumpPowerValue = 50
local infinityJumpEnabled = false

local antiDamageEnabled = false
local antiDamageConnection = nil

local spinEnabled = false
local spinSpeed = 50
local spinConnection = nil
local spinDirection = 1

local invisibleEnabled = false
local invisibleConnection = nil
local invisibleParts = {}
local invisibleRootPart = nil
local invisibleHumanoid = nil

local skeletonColor = Color3.fromRGB(0, 255, 0)
local boxColor = Color3.fromRGB(255, 255, 255)
local MAX_ESP_DISTANCE = 200000

-- FITUR BYPASS
local fullBrightEnabled = false
local originalBrightness = Lighting.Brightness
local originalClockTime = Lighting.ClockTime
local originalAmbient = Lighting.Ambient
local originalColorShift_Bottom = Lighting.ColorShift_Bottom
local originalColorShift_Top = Lighting.ColorShift_Top
local originalOutdoorAmbient = Lighting.OutdoorAmbient

local noFogEnabled = false
local originalFogEnd = Lighting.FogEnd
local originalFogStart = Lighting.FogStart
local originalFogColor = Lighting.FogColor

-- ================== CUSTOM UI (buatan sendiri, tanpa library eksternal) ==================
local UI = {}
do
    local T = {
        Bg     = Color3.fromRGB(13, 14, 30),
        Panel  = Color3.fromRGB(21, 22, 44),
        Raised = Color3.fromRGB(30, 31, 62),
        Line   = Color3.fromRGB(46, 48, 92),
        Text   = Color3.fromRGB(240, 241, 255),
        Sub    = Color3.fromRGB(150, 154, 196),
        Blue   = Color3.fromRGB(59, 130, 246),
        Violet = Color3.fromRGB(139, 92, 246),
        Mid    = Color3.fromRGB(99, 111, 246),
        Bad    = Color3.fromRGB(240, 98, 130),
        Good   = Color3.fromRGB(96, 199, 128),
    }
    local WHITE = Color3.new(1, 1, 1)
    local ACCENT = ColorSequence.new(T.Blue, T.Violet)
    local FONT, BOLD = Enum.Font.GothamMedium, Enum.Font.GothamBold
    local FOLDER = "PutzzdevXIT"
    UI.ConfigPath = FOLDER .. "/PutzzConfig.json"

    -- ---------- helper ----------
    local function new(class, props)
        local o = Instance.new(class)
        local parent = nil
        for k, v in pairs(props or {}) do
            if k == "Parent" then parent = v else o[k] = v end
        end
        if parent then o.Parent = parent end
        return o
    end
    local function tween(obj, t, props, style, dir)
        TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props):Play()
    end
    local function round(obj, r)
        new("UICorner", {CornerRadius = UDim.new(0, r), Parent = obj})
    end
    local function stroke(obj, col, th, tr)
        return new("UIStroke", {
            Color = col or T.Line, Thickness = th or 1, Transparency = tr or 0,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = obj,
        })
    end
    local function grad(obj, rot)
        return new("UIGradient", {Color = ACCENT, Rotation = rot or 0, Parent = obj})
    end
    local function padding(obj, l, t, r, b)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t),
            PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b), Parent = obj,
        })
    end
    local function text(parent, props)
        local d = {
            BackgroundTransparency = 1, Font = FONT, TextSize = 14, TextColor3 = T.Text,
            TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = parent,
        }
        for k, v in pairs(props) do d[k] = v end
        return new("TextLabel", d)
    end
    local function isPress(i)
        return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
    end
    local function fire(cb, ...)
        if cb then
            local ok, err = pcall(cb, ...)
            if not ok then warn("[UI] " .. tostring(err)) end
        end
    end

    -- efek tekan: mengecil halus lalu memantul balik
    local function pressFx(hit, scaleObj, down)
        down = down or 0.96
        hit.MouseButton1Down:Connect(function() tween(scaleObj, 0.09, {Scale = down}) end)
        local function release() tween(scaleObj, 0.3, {Scale = 1}, Enum.EasingStyle.Back) end
        hit.MouseButton1Up:Connect(release)
        hit.MouseLeave:Connect(release)
    end

    local function makeDraggable(handle, target, onClick)
        local dragging, moved, dragStart, startPos, dragInput = false, false, nil, nil, nil
        handle.InputBegan:Connect(function(input)
            if isPress(input) then
                dragging, moved = true, false
                dragStart, startPos, dragInput = input.Position, target.Position, input
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                        if onClick and not moved then onClick() end
                    end
                end)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
                local d = input.Position - dragStart
                if d.Magnitude > 6 then moved = true end
                if moved then
                    target.Position = UDim2.new(
                        startPos.X.Scale, startPos.X.Offset + d.X,
                        startPos.Y.Scale, startPos.Y.Offset + d.Y
                    )
                end
            end
        end)
    end

    local function guiParent()
        local ok, h = pcall(function() return gethui and gethui() end)
        if ok and typeof(h) == "Instance" then return h end
        local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
        if ok2 and cg then
            local probe = Instance.new("ScreenGui")
            local ok3 = pcall(function() probe.Parent = cg end)
            probe:Destroy()
            if ok3 then return cg end
        end
        return LocalPlayer:WaitForChild("PlayerGui")
    end

    -- ---------- config (simpan otomatis) ----------
    local Flags, loading, savePending = {}, false, false

    local function encodeVal(v)
        if typeof(v) == "Color3" then
            return {r = math.floor(v.R * 255 + 0.5), g = math.floor(v.G * 255 + 0.5), b = math.floor(v.B * 255 + 0.5)}
        end
        return v
    end
    local function saveNow()
        pcall(function()
            if not writefile then return end
            if makefolder and isfolder and not isfolder(FOLDER) then makefolder(FOLDER) end
            local data = {}
            for k, f in pairs(Flags) do data[k] = encodeVal(f.Get()) end
            writefile(UI.ConfigPath, HttpService:JSONEncode(data))
        end)
    end
    local function queueSave()
        if loading or savePending then return end
        savePending = true
        task.delay(0.6, function()
            savePending = false
            saveNow()
        end)
    end

    function UI:LoadConfiguration()
        local ok, raw = pcall(function()
            if isfile and readfile and isfile(UI.ConfigPath) then return readfile(UI.ConfigPath) end
        end)
        if not ok or not raw then return end
        local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if not ok2 or type(data) ~= "table" then return end
        loading = true
        for k, v in pairs(data) do
            local f = Flags[k]
            if f then
                if type(v) == "table" and v.r then v = Color3.fromRGB(v.r, v.g, v.b) end
                pcall(f.Set, v)
            end
        end
        loading = false
    end

    -- ---------- state GUI ----------
    local gui, toastHolder = nil, nil

    function UI:Destroy()
        if gui then gui:Destroy() gui = nil toastHolder = nil end
    end

    -- ---------- notifikasi ----------
    function UI:Notify(o)
        if not toastHolder then return end
        o = o or {}
        local toast = new("CanvasGroup", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = T.Panel, BorderSizePixel = 0, GroupTransparency = 1, Parent = toastHolder,
        })
        round(toast, 10)
        local ts = stroke(toast, T.Line, 1, 0)
        local bar = new("Frame", {Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = toast})
        local barGrad = grad(bar, 90)
        if o.Kind == "bad" then barGrad:Destroy() bar.BackgroundColor3 = T.Bad end
        local body = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = toast,
        })
        padding(body, 16, 10, 12, 10)
        new("UIListLayout", {Padding = UDim.new(0, 3), Parent = body})
        local title = text(body, {
            Size = UDim2.new(1, 0, 0, 16), Font = BOLD, TextSize = 12, TextColor3 = WHITE,
            Text = string.upper(tostring(o.Title or "")), LayoutOrder = 1,
        })
        grad(title, 0)
        text(body, {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 13, TextColor3 = T.Text,
            TextWrapped = true, Text = tostring(o.Content or ""), LayoutOrder = 2,
        })
        tween(toast, 0.3, {GroupTransparency = 0})
        task.delay(o.Duration or 3, function()
            if toast and toast.Parent then
                tween(toast, 0.35, {GroupTransparency = 1})
                task.wait(0.4)
                toast:Destroy()
            end
        end)
    end

    -- ---------- window ----------
    function UI:CreateWindow(cfg)
        cfg = cfg or {}
        local parent = guiParent()
        local old = parent:FindFirstChild("PutzzdevXIT_UI")
        if old then old:Destroy() end

        gui = new("ScreenGui", {
            Name = "PutzzdevXIT_UI", ResetOnSpawn = false, DisplayOrder = 999,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        })
        pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
        gui.Parent = parent

        local vp = Camera.ViewportSize
        local W = math.clamp(math.floor(vp.X * 0.90), 340, 600)
        local H = math.clamp(math.floor(vp.Y * 0.86), 240, 380)

        local main = new("Frame", {
            Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0, W, 0, H), BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, Parent = gui,
        })
        round(main, 14)
        new("UIGradient", {
            Color = ColorSequence.new(Color3.fromRGB(22, 21, 48), Color3.fromRGB(11, 12, 27)),
            Rotation = 90, Parent = main,
        })
        local mainStroke = stroke(main, WHITE, 1.5, 0.15)
        grad(mainStroke, 45)
        local scale = new("UIScale", {Scale = 0.92, Parent = main})
        tween(scale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)

        -- header
        local header = new("Frame", {Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Parent = main})
        text(header, {
            Position = UDim2.new(0, 16, 0, 0), Size = UDim2.new(1, -110, 1, 0), TextSize = 15, RichText = true,
            TextTruncate = Enum.TextTruncate.AtEnd, Font = BOLD,
            Text = string.upper(tostring(cfg.Name or "Hub")) .. '  <font color="#9699C4" size="12">' .. tostring(cfg.LoadingSubtitle or "") .. "</font>",
        })

        local function iconBtn(xOff, kind)
            local b = new("TextButton", {
                Size = UDim2.new(0, 36, 0, 36), AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(1, xOff, 0, 22), BackgroundColor3 = T.Raised, BackgroundTransparency = 1,
                AutoButtonColor = false, Text = "", Parent = header,
            })
            round(b, 10)
            local s = new("UIScale", {Scale = 1, Parent = b})
            local parts = {}
            local function bar(w, rot)
                local f = new("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
                    Size = UDim2.new(0, w, 0, 2), Rotation = rot or 0, BackgroundColor3 = T.Sub, BorderSizePixel = 0, Parent = b,
                })
                round(f, 1)
                table.insert(parts, f)
            end
            if kind == "min" then bar(12) else bar(14, 45) bar(14, -45) end
            local function paint(c) for _, p in ipairs(parts) do tween(p, 0.2, {BackgroundColor3 = c}) end end
            b.MouseButton1Down:Connect(function()
                tween(s, 0.09, {Scale = 0.88})
                tween(b, 0.1, {BackgroundTransparency = 0.4})
            end)
            local function up()
                tween(s, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
                tween(b, 0.3, {BackgroundTransparency = 1})
            end
            b.MouseButton1Up:Connect(up)
            b.MouseLeave:Connect(up)
            return b, paint
        end
        local minBtn = iconBtn(-58, "min")
        local closeBtn, paintClose = iconBtn(-20, "close")
        makeDraggable(header, main)

        -- tombol P untuk buka/tutup menu
        local float = new("Frame", {
            Name = "Float", Size = UDim2.new(0, 46, 0, 46), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, 33, 0.5, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = gui,
        })
        round(float, 14)
        grad(float, 45)
        stroke(float, WHITE, 1, 0.75)
        local floatScale = new("UIScale", {Scale = 1, Parent = float})
        text(float, {
            Size = UDim2.new(1, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, Font = BOLD, TextSize = 20,
            TextColor3 = WHITE, Text = "P",
        })
        float.InputBegan:Connect(function(i)
            if isPress(i) then
                tween(floatScale, 0.09, {Scale = 0.88})
                i.Changed:Connect(function()
                    if i.UserInputState == Enum.UserInputState.End then
                        tween(floatScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
                    end
                end)
            end
        end)

        local visible = true
        local function setVisible(v)
            visible = v
            if v then
                main.Visible = true
                scale.Scale = 0.92
                tween(scale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
            else
                tween(scale, 0.14, {Scale = 0.92}, Enum.EasingStyle.Quad)
                task.delay(0.14, function()
                    if not visible and main.Parent then main.Visible = false end
                end)
            end
        end
        makeDraggable(float, float, function() setVisible(not visible) end)
        minBtn.MouseButton1Click:Connect(function() setVisible(false) end)
        UserInputService.InputBegan:Connect(function(i, gp)
            if not gp and i.KeyCode == Enum.KeyCode.RightShift then setVisible(not visible) end
        end)

        local closing = false
        closeBtn.MouseButton1Click:Connect(function()
            if closing then UI:Destroy() return end
            closing = true
            paintClose(T.Bad)
            UI:Notify({Title = "Tutup UI", Content = "Tekan x sekali lagi untuk menutup. Fitur yang aktif tetap jalan.", Duration = 2.5})
            task.delay(2.5, function()
                closing = false
                if closeBtn.Parent then paintClose(T.Sub) end
            end)
        end)

        -- toast
        toastHolder = new("Frame", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10),
            Size = UDim2.new(0, 260, 1, -20), BackgroundTransparency = 1, Parent = gui,
        })
        new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = toastHolder})

        -- tab strip + konten
        new("Frame", {Size = UDim2.new(1, -24, 0, 1), Position = UDim2.new(0, 12, 0, 44), BackgroundColor3 = T.Line, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = main})
        local tabBar = new("Frame", {Position = UDim2.new(0, 0, 0, 45), Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Parent = main})
        local tabList = new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabBar})
        padding(tabBar, 6, 0, 6, 0)
        new("Frame", {Size = UDim2.new(1, -24, 0, 1), Position = UDim2.new(0, 12, 0, 83), BackgroundColor3 = T.Line, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = main})
        local content = new("Frame", {Position = UDim2.new(0, 0, 0, 84), Size = UDim2.new(1, 0, 1, -84), BackgroundTransparency = 1, Parent = main})

        -- garis aktif yang meluncur antar tab
        local indicator = new("Frame", {
            Size = UDim2.new(0, 20, 0, 3), Position = UDim2.new(0, 0, 1, -3), BackgroundColor3 = WHITE,
            BorderSizePixel = 0, ZIndex = 3, Parent = tabBar,
        })
        round(indicator, 2)
        grad(indicator, 0)

        local Window = {}
        local tabs = {}

        local function moveIndicator(btn, instant)
            task.spawn(function()
                if instant then task.wait(0.12) end
                if not btn.Parent then return end
                local s = scale.Scale
                if s <= 0 then s = 1 end
                local x = (btn.AbsolutePosition.X - tabBar.AbsolutePosition.X) / s
                local w = btn.AbsoluteSize.X / s
                local goalPos = UDim2.new(0, x + 14, 1, -3)
                local goalSize = UDim2.new(0, math.max(w - 28, 8), 0, 3)
                if instant then
                    indicator.Position, indicator.Size = goalPos, goalSize
                else
                    tween(indicator, 0.32, {Position = goalPos, Size = goalSize})
                end
            end)
        end

        local function selectTab(t, instant)
            for _, x in ipairs(tabs) do
                local on = (x == t)
                if on and not x.page.Visible then
                    x.page.Position = UDim2.new(0, 0, 0, 10)
                    x.page.Visible = true
                    tween(x.page, 0.3, {Position = UDim2.new(0, 0, 0, 0)})
                elseif not on then
                    x.page.Visible = false
                end
                tween(x.btn, 0.2, {TextColor3 = on and T.Text or T.Sub})
            end
            moveIndicator(t.btn, instant)
        end

        function Window:CreateTab(name)
            local btn = new("TextButton", {
                Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
                AutoButtonColor = false, Font = BOLD, TextSize = 12, TextColor3 = T.Sub,
                Text = string.upper(tostring(name)), LayoutOrder = #tabs + 1, Parent = tabBar,
            })
            padding(btn, 14, 0, 14, 0)
            local page = new("ScrollingFrame", {
                Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
                ScrollBarImageColor3 = T.Mid, CanvasSize = UDim2.new(0, 0, 0, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = content,
            })
            padding(page, 14, 4, 16, 14)
            new("UIListLayout", {Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page})

            local tabData = {btn = btn, page = page}
            table.insert(tabs, tabData)
            btn.MouseButton1Click:Connect(function() selectTab(tabData) end)
            if #tabs == 1 then selectTab(tabData, true) end

            local Tab = {}
            local order = 0
            local function nextOrder() order = order + 1 return order end

            local function row(h)
                local f = new("Frame", {
                    Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, BorderSizePixel = 0,
                    LayoutOrder = nextOrder(), Parent = page,
                })
                local glow = new("Frame", {
                    Size = UDim2.new(1, 0, 1, -2), BackgroundColor3 = T.Mid, BackgroundTransparency = 1,
                    BorderSizePixel = 0, ZIndex = 0, Parent = f,
                })
                round(glow, 8)
                new("Frame", {
                    Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = T.Line,
                    BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = f,
                })
                return f, glow
            end
            local function glowFx(hit, glow)
                hit.MouseButton1Down:Connect(function() tween(glow, 0.12, {BackgroundTransparency = 0.88}) end)
                local function up() tween(glow, 0.35, {BackgroundTransparency = 1}) end
                hit.MouseButton1Up:Connect(up)
                hit.MouseLeave:Connect(up)
            end
            local function rowLabel(r, txt, h)
                return text(r, {
                    Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(1, -54, 0, h or 46),
                    TextTruncate = Enum.TextTruncate.AtEnd, Text = tostring(txt),
                })
            end

            function Tab:CreateDivider()
                new("Frame", {Size = UDim2.new(1, 0, 0, 4), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = page})
            end

            function Tab:CreateSection(txt)
                local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = page})
                local l = text(r, {
                    Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(1, -4, 1, -5), Font = BOLD, TextSize = 12,
                    TextColor3 = WHITE, TextYAlignment = Enum.TextYAlignment.Bottom, Text = string.upper(tostring(txt)),
                })
                grad(l, 0)
            end

            function Tab:CreateLabel(txt)
                local l = text(page, {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 13, TextColor3 = T.Sub,
                    TextWrapped = true, Text = tostring(txt), LayoutOrder = nextOrder(),
                })
                padding(l, 2, 6, 2, 6)
                return {Set = function(_, t) l.Text = tostring(t) end}
            end

            function Tab:CreateStat(name, value)
                local r = row(38)
                text(r, {Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(0.45, 0, 1, -1), TextSize = 13, TextColor3 = T.Sub, Text = tostring(name)})
                local v = text(r, {
                    Position = UDim2.new(0.45, 0, 0, 0), Size = UDim2.new(0.55, -2, 1, -1), TextSize = 13,
                    TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Text = tostring(value or ""),
                })
                return {Set = function(_, t, kind)
                    v.Text = tostring(t)
                    v.TextColor3 = (kind == "bad" and T.Bad) or (kind == "good" and T.Good) or T.Text
                end}
            end

            function Tab:CreateParagraph(o)
                local f = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
                    LayoutOrder = nextOrder(), Parent = page,
                })
                padding(f, 2, 8, 2, 8)
                new("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f})
                local t1 = text(f, {Size = UDim2.new(1, 0, 0, 20), Font = BOLD, TextColor3 = WHITE, Text = tostring(o.Title or ""), LayoutOrder = 1})
                grad(t1, 0)
                text(f, {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 13, TextColor3 = T.Sub,
                    TextWrapped = true, Text = tostring(o.Content or ""), LayoutOrder = 2,
                })
            end

            function Tab:CreateButton(o)
                local r = row(54)
                local holder = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 38), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -1),
                    BackgroundTransparency = 1, Parent = r,
                })
                local bg = new("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 1, Parent = holder})
                round(bg, 10)
                local g = grad(bg, 0)
                stroke(bg, WHITE, 1, 0.85)
                local b = new("TextButton", {
                    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, AutoButtonColor = false, Font = BOLD, TextSize = 14,
                    TextColor3 = WHITE, Text = tostring(o.Name), ZIndex = 2, Parent = holder,
                })
                local s = new("UIScale", {Scale = 1, Parent = holder})
                pressFx(b, s, 0.96)
                b.MouseButton1Down:Connect(function() tween(g, 0.15, {Rotation = 40}) end)
                local function up() tween(g, 0.4, {Rotation = 0}) end
                b.MouseButton1Up:Connect(up)
                b.MouseLeave:Connect(up)
                b.MouseButton1Click:Connect(function() fire(o.Callback) end)
            end

            function Tab:CreateToggle(o)
                local state = (o.CurrentValue == true)
                local r, glow = row(46)
                rowLabel(r, o.Name)
                local track = new("Frame", {
                    Size = UDim2.new(0, 44, 0, 24), Position = UDim2.new(1, -44, 0.5, -12),
                    BackgroundColor3 = T.Raised, BorderSizePixel = 0, Parent = r,
                })
                round(track, 12)
                stroke(track, T.Line, 1, 0)
                local fill = new("Frame", {
                    Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = state and 0 or 1,
                    BorderSizePixel = 0, Parent = track,
                })
                round(fill, 12)
                grad(fill, 0)
                local knob = new("Frame", {
                    Size = UDim2.new(0, 18, 0, 18), AnchorPoint = Vector2.new(state and 1 or 0, 0.5),
                    Position = state and UDim2.new(1, -3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                    BackgroundColor3 = state and WHITE or Color3.fromRGB(170, 174, 214), BorderSizePixel = 0, ZIndex = 2, Parent = track,
                })
                round(knob, 9)
                local hit = new("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = r})
                glowFx(hit, glow)
                hit.MouseButton1Down:Connect(function() tween(knob, 0.12, {Size = UDim2.new(0, 24, 0, 18)}) end)
                local function release() tween(knob, 0.3, {Size = UDim2.new(0, 18, 0, 18)}, Enum.EasingStyle.Back) end
                hit.MouseButton1Up:Connect(release)
                hit.MouseLeave:Connect(release)

                local function set(v, silent)
                    v = (v == true)
                    if v == state then return end
                    state = v
                    tween(fill, 0.3, {BackgroundTransparency = state and 0 or 1})
                    tween(knob, 0.3, {
                        AnchorPoint = Vector2.new(state and 1 or 0, 0.5),
                        Position = state and UDim2.new(1, -3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                        BackgroundColor3 = state and WHITE or Color3.fromRGB(170, 174, 214),
                    })
                    if not silent then fire(o.Callback, state) end
                    queueSave()
                end
                hit.MouseButton1Click:Connect(function() set(not state) end)
                if o.Flag then Flags[o.Flag] = {Get = function() return state end, Set = set} end
                return {Set = function(_, v) set(v) end, Get = function() return state end}
            end

            function Tab:CreateSlider(o)
                local min, max = o.Range[1], o.Range[2]
                local inc = o.Increment or 1
                local value = math.clamp(o.CurrentValue or min, min, max)
                local suffix = o.Suffix or ""
                local r, glow = row(64)
                text(r, {
                    Position = UDim2.new(0, 2, 0, 4), Size = UDim2.new(1, -86, 0, 26),
                    TextTruncate = Enum.TextTruncate.AtEnd, Text = tostring(o.Name),
                })
                local valLbl = text(r, {
                    Position = UDim2.new(1, -82, 0, 4), Size = UDim2.new(0, 82, 0, 26),
                    TextXAlignment = Enum.TextXAlignment.Right, Font = BOLD, TextSize = 13, TextColor3 = WHITE,
                })
                grad(valLbl, 0)
                local track = new("Frame", {
                    Position = UDim2.new(0, 2, 0, 44), Size = UDim2.new(1, -4, 0, 6),
                    BackgroundColor3 = T.Raised, BorderSizePixel = 0, Parent = r,
                })
                round(track, 3)
                local fill = new("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track})
                round(fill, 3)
                grad(fill, 0)
                local thumb = new("Frame", {
                    Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
                    BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Parent = track,
                })
                round(thumb, 8)
                stroke(thumb, T.Mid, 2, 0.2)
                local hit = new("TextButton", {
                    Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0, 30),
                    BackgroundTransparency = 1, Text = "", Parent = r,
                })

                local function render(animate)
                    local rel = (max > min) and ((value - min) / (max - min)) or 0
                    if animate then
                        tween(fill, 0.1, {Size = UDim2.new(rel, 0, 1, 0)}, Enum.EasingStyle.Quad)
                        tween(thumb, 0.1, {Position = UDim2.new(rel, 0, 0.5, 0)}, Enum.EasingStyle.Quad)
                    else
                        fill.Size = UDim2.new(rel, 0, 1, 0)
                        thumb.Position = UDim2.new(rel, 0, 0.5, 0)
                    end
                    valLbl.Text = tostring(value) .. suffix
                end
                local function set(v, silent)
                    v = math.clamp(math.floor(v / inc + 0.5) * inc, min, max)
                    v = math.floor(v * 100 + 0.5) / 100
                    if v == value then return end
                    value = v
                    render(true)
                    if not silent then fire(o.Callback, v) end
                    queueSave()
                end
                render(false)

                local sliding, dragInput = false, nil
                local function fromX(x)
                    local w = track.AbsoluteSize.X
                    if w <= 0 then return end
                    local rel = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
                    set(min + (max - min) * rel)
                end
                hit.InputBegan:Connect(function(i)
                    if isPress(i) then
                        sliding, dragInput = true, i
                        page.ScrollingEnabled = false
                        tween(thumb, 0.15, {Size = UDim2.new(0, 22, 0, 22)}, Enum.EasingStyle.Back)
                        tween(glow, 0.12, {BackgroundTransparency = 0.9})
                        fromX(i.Position.X)
                        i.Changed:Connect(function()
                            if i.UserInputState == Enum.UserInputState.End then
                                sliding = false
                                page.ScrollingEnabled = true
                                tween(thumb, 0.3, {Size = UDim2.new(0, 16, 0, 16)}, Enum.EasingStyle.Back)
                                tween(glow, 0.35, {BackgroundTransparency = 1})
                            end
                        end)
                    end
                end)
                UserInputService.InputChanged:Connect(function(i)
                    if sliding and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
                        fromX(i.Position.X)
                    end
                end)

                if o.Flag then Flags[o.Flag] = {Get = function() return value end, Set = set} end
                return {Set = function(_, v) set(v) end, Get = function() return value end}
            end

            function Tab:CreateColorPicker(o)
                local color = o.Color or Color3.new(1, 1, 1)
                local hue = 0
                do
                    local hh, ss = color:ToHSV()
                    if ss > 0.05 then hue = hh end
                end
                local r, glow = row(46)
                r.ClipsDescendants = true
                rowLabel(r, o.Name)
                local sw = new("Frame", {
                    Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(1, -26, 0, 10),
                    BackgroundColor3 = color, BorderSizePixel = 0, Parent = r,
                })
                round(sw, 8)
                stroke(sw, WHITE, 1.5, 0.6)
                local hit = new("TextButton", {Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Text = "", Parent = r})
                glowFx(hit, glow)

                local panel = new("Frame", {Position = UDim2.new(0, 0, 0, 52), Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1, Parent = r})
                local presets = new("Frame", {Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = panel})
                new("UIGridLayout", {
                    CellSize = UDim2.new(0.11, 0, 0, 28), CellPadding = UDim2.new(0.0171, 0, 0, 0),
                    SortOrder = Enum.SortOrder.LayoutOrder, Parent = presets,
                })
                local hueBar = new("Frame", {
                    Position = UDim2.new(0, 0, 0, 44), Size = UDim2.new(1, 0, 0, 12),
                    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = panel,
                })
                round(hueBar, 6)
                new("UIGradient", {
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
                        ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1)),
                    }),
                    Parent = hueBar,
                })
                local hueKnob = new("Frame", {
                    Size = UDim2.new(0, 6, 1, 8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(hue, 0, 0.5, 0),
                    BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = hueBar,
                })
                round(hueKnob, 3)
                stroke(hueKnob, T.Bg, 1, 0)
                local hueHit = new("TextButton", {
                    Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0, 34),
                    BackgroundTransparency = 1, Text = "", Parent = panel,
                })

                local function apply(c, silent)
                    if c == color then return end
                    color = c
                    tween(sw, 0.2, {BackgroundColor3 = c})
                    local hh, ss = c:ToHSV()
                    if ss > 0.05 then
                        hue = hh
                        hueKnob.Position = UDim2.new(hue, 0, 0.5, 0)
                    end
                    if not silent then fire(o.Callback, c) end
                    queueSave()
                end

                local PRESETS = {
                    Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 150, 40),
                    Color3.fromRGB(255, 230, 60), Color3.fromRGB(60, 255, 100), Color3.fromRGB(60, 230, 255),
                    Color3.fromRGB(80, 120, 255), Color3.fromRGB(190, 90, 255),
                }
                for idx, pc in ipairs(PRESETS) do
                    local s = new("TextButton", {
                        BackgroundColor3 = pc, Text = "", AutoButtonColor = false, BorderSizePixel = 0,
                        LayoutOrder = idx, Parent = presets,
                    })
                    round(s, 8)
                    s.MouseButton1Click:Connect(function() apply(pc) end)
                end

                local sliding, dragInput = false, nil
                local function fromX(x)
                    local w = hueBar.AbsoluteSize.X
                    if w <= 0 then return end
                    local rel = math.clamp((x - hueBar.AbsolutePosition.X) / w, 0, 1)
                    hue = rel
                    hueKnob.Position = UDim2.new(rel, 0, 0.5, 0)
                    apply(Color3.fromHSV(rel, 1, 1))
                end
                hueHit.InputBegan:Connect(function(i)
                    if isPress(i) then
                        sliding, dragInput = true, i
                        page.ScrollingEnabled = false
                        fromX(i.Position.X)
                        i.Changed:Connect(function()
                            if i.UserInputState == Enum.UserInputState.End then
                                sliding = false
                                page.ScrollingEnabled = true
                            end
                        end)
                    end
                end)
                UserInputService.InputChanged:Connect(function(i)
                    if sliding and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
                        fromX(i.Position.X)
                    end
                end)

                local open = false
                hit.MouseButton1Click:Connect(function()
                    open = not open
                    tween(r, 0.3, {Size = UDim2.new(1, 0, 0, open and 120 or 46)})
                end)

                if o.Flag then Flags[o.Flag] = {Get = function() return color end, Set = apply} end
                return {Set = function(_, c) apply(c) end, Get = function() return color end}
            end

            function Tab:CreateDropdown(o)
                local options = o.Options or {}
                local selected = nil
                local r, glow = row(46)
                r.ClipsDescendants = true
                text(r, {Position = UDim2.new(0, 2, 0, 0), Size = UDim2.new(0.45, 0, 0, 46), TextTruncate = Enum.TextTruncate.AtEnd, Text = tostring(o.Name)})
                local valLbl = text(r, {
                    Position = UDim2.new(0.45, 0, 0, 0), Size = UDim2.new(0.55, -26, 0, 46), TextXAlignment = Enum.TextXAlignment.Right,
                    Font = BOLD, TextSize = 13, TextColor3 = WHITE, TextTruncate = Enum.TextTruncate.AtEnd, Text = "Pilih...",
                })
                grad(valLbl, 0)
                local arrow = text(r, {
                    Position = UDim2.new(1, -22, 0, 0), Size = UDim2.new(0, 22, 0, 46), TextXAlignment = Enum.TextXAlignment.Center,
                    Font = BOLD, TextColor3 = T.Sub, Text = "+",
                })
                local hit = new("TextButton", {Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Text = "", Parent = r})
                glowFx(hit, glow)
                local list = new("ScrollingFrame", {
                    Position = UDim2.new(0, 0, 0, 50), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, BorderSizePixel = 0,
                    ScrollBarThickness = 3, ScrollBarImageColor3 = T.Mid, CanvasSize = UDim2.new(0, 0, 0, 0),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = r,
                })
                new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list})

                local open = false
                local function applyHeight()
                    local lh = math.max(math.min(#options, 4) * 37, 36)
                    list.Size = UDim2.new(1, 0, 0, lh)
                    arrow.Text = open and "-" or "+"
                    tween(r, 0.3, {Size = UDim2.new(1, 0, 0, open and (46 + 6 + lh) or 46)})
                end
                local build
                build = function()
                    for _, ch in ipairs(list:GetChildren()) do
                        if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
                    end
                    if #options == 0 then
                        text(list, {Size = UDim2.new(1, 0, 0, 34), TextColor3 = T.Sub, Text = "Tidak ada player lain"})
                    end
                    for i, name in ipairs(options) do
                        local on = (name == selected)
                        local item = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = i, Parent = list})
                        local ibg = new("Frame", {
                            Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = on and WHITE or T.Raised, BorderSizePixel = 0, ZIndex = 1, Parent = item,
                        })
                        round(ibg, 8)
                        if on then grad(ibg, 0) end
                        local b = new("TextButton", {
                            Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, AutoButtonColor = false, Font = FONT, TextSize = 13,
                            TextColor3 = on and WHITE or T.Text, TextXAlignment = Enum.TextXAlignment.Left,
                            Text = "  " .. tostring(name), ZIndex = 2, Parent = item,
                        })
                        b.MouseButton1Click:Connect(function()
                            selected = name
                            valLbl.Text = tostring(name)
                            open = false
                            build()
                            fire(o.Callback, name)
                        end)
                    end
                    applyHeight()
                end
                hit.MouseButton1Click:Connect(function()
                    open = not open
                    applyHeight()
                end)
                build()

                local obj = {}
                function obj:Refresh(newOptions)
                    options = newOptions or {}
                    local found = false
                    for _, n in ipairs(options) do if n == selected then found = true break end end
                    if not found then selected = nil valLbl.Text = "Pilih..." end
                    build()
                end
                function obj:Get() return selected end
                return obj
            end

            return Tab
        end

        return Window
    end
end

-- ================== TEAM CHECK (otomatis, ikut semua ESP) ==================
local Teams = game:GetService("Teams")
local function isTeammate(p)
    if not p or p == LocalPlayer then return false end
    local myTeam = LocalPlayer.Team
    if not myTeam or LocalPlayer.Neutral then return false end
    if #Teams:GetTeams() < 2 then return false end -- map tanpa tim / cuma 1 tim: semua dianggap lawan
    return p.Team == myTeam
end

-- Warna tim: lawan = MERAH, teman satu tim = BIRU
local ENEMY_COLOR = Color3.fromRGB(255, 0, 0)
local TEAM_COLOR  = Color3.fromRGB(0, 120, 255)
local function getTeamColor(p)
    return isTeammate(p) and TEAM_COLOR or ENEMY_COLOR
end

-- ================== ENGINE ACTIONS ==================
local function startNoclip()
    if noclipConnection then noclipConnection:Disconnect() end
    noclipConnection = RunService.Stepped:Connect(function()
        if noclipEnabled and LocalPlayer.Character then
            for _, p in pairs(LocalPlayer.Character:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end)
end

local function stopNoclip()
    if noclipConnection then noclipConnection:Disconnect() noclipConnection = nil end
end

local function toggleSpin(state)
    spinEnabled = state
    if spinConnection then spinConnection:Disconnect() spinConnection = nil end
    if state then
        spinConnection = RunService.Heartbeat:Connect(function()
            if spinEnabled and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                LocalPlayer.Character.HumanoidRootPart.CFrame *= CFrame.Angles(0, math.rad(spinSpeed * spinDirection), 0)
            end
        end)
    end
end

local invisibleHidden = false
local invisibleOldCF = nil
local invisibleOldOffset = nil

local function restoreInvisiblePosition()
    if invisibleHidden and invisibleRootPart and invisibleRootPart.Parent then
        pcall(function()
            invisibleRootPart.CFrame = invisibleOldCF
            if invisibleHumanoid then invisibleHumanoid.CameraOffset = invisibleOldOffset end
        end)
    end
    invisibleHidden = false
end

local function applyInvisible(state)
    invisibleEnabled = state
    if invisibleConnection then invisibleConnection:Disconnect() invisibleConnection = nil end
    -- kembalikan posisi dulu kalau lagi "disembunyikan", biar karakter ga jatuh/mati
    restoreInvisiblePosition()

    local char = LocalPlayer.Character
    if state and char then
        invisibleParts = {}
        invisibleRootPart = char:FindFirstChild("HumanoidRootPart")
        invisibleHumanoid = char:FindFirstChildOfClass("Humanoid")
        for _, v in pairs(char:GetDescendants()) do
            if v:IsA("BasePart") and v.Transparency == 0 then
                table.insert(invisibleParts, {part = v, origTrans = v.Transparency})
                v.Transparency = 0.5
            end
        end
        invisibleConnection = RunService.Heartbeat:Connect(function()
            if not invisibleEnabled or invisibleHidden then return end
            local root, hum = invisibleRootPart, invisibleHumanoid
            if not (root and root.Parent and hum and hum.Parent and hum.Health > 0) then return end
            invisibleHidden = true
            invisibleOldCF = root.CFrame
            invisibleOldOffset = hum.CameraOffset
            local hideCF = invisibleOldCF * CFrame.new(0, -200000, 0)
            pcall(function()
                root.CFrame = hideCF
                hum.CameraOffset = hideCF:ToObjectSpace(CFrame.new(invisibleOldCF.Position)).Position
            end)
            RunService.RenderStepped:Wait()
            restoreInvisiblePosition()
        end)
    else
        if char then
            for _, data in pairs(invisibleParts) do
                pcall(function()
                    if data.part and data.part.Parent then
                        data.part.Transparency = data.origTrans
                    end
                end)
            end
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") and v.Transparency == 0.5 then v.Transparency = 0 end
            end
        end
        invisibleParts = {}
        invisibleRootPart = nil
        invisibleHumanoid = nil
    end
end

-- GUI invisible terpisah (muncul saat Invisible Mode dinyalakan)
local invisibleGui, invisibleBtn, invisibleStroke = nil, nil, nil

local function setInvisibleVisual()
    if not invisibleBtn then return end
    invisibleStroke.Color = invisibleEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    invisibleBtn.TextColor3 = invisibleEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 255, 255)
end

local function destroyInvisibleGui()
    if invisibleGui then invisibleGui:Destroy() end
    invisibleGui, invisibleBtn, invisibleStroke = nil, nil, nil
end

local function createInvisibleGui()
    if invisibleGui then return end
    local sg = Instance.new("ScreenGui")
    sg.Name = "InvisibleGuiSystem"
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 998
    local okParent = pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not okParent or not sg.Parent then sg.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local btn = Instance.new("TextButton", sg)
    btn.Size = UDim2.new(0, 130, 0, 45)
    btn.Position = UDim2.new(0.5, -65, 0.1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    btn.Text = "Invisible"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 14
    btn.AutoButtonColor = false
    btn.Active = true
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
    local stroke = Instance.new("UIStroke", btn)
    stroke.Color = Color3.fromRGB(255, 0, 0)
    stroke.Thickness = 2

    invisibleGui, invisibleBtn, invisibleStroke = sg, btn, stroke

    local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            dragStart, startPos = input.Position, btn.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    btn.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging and sg.Parent then
            local d = input.Position - dragStart
            if d.Magnitude > 6 then moved = true end
            btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    btn.MouseButton1Click:Connect(function()
        if moved then return end
        applyInvisible(not invisibleEnabled)
        setInvisibleVisual()
    end)
    setInvisibleVisual()
end

-- dipanggil dari toggle "Invisible Mode" di hub
local function toggleInvisible(state)
    applyInvisible(state)
    if state then
        createInvisibleGui()
        setInvisibleVisual()
    else
        destroyInvisibleGui()
    end
end

-- aktifkan ulang invisible otomatis setelah respawn
LocalPlayer.CharacterAdded:Connect(function()
    if invisibleEnabled then
        task.wait(1)
        if invisibleEnabled then applyInvisible(true) end
    end
end)

-- HOLOGRAM CHAMS
local function applyChams(player)
    if player == LocalPlayer then return end
    local char = player.Character
    if not char then return end

    pcall(function()
        local old = char:FindFirstChild("ChamsHighlight")
        if old then old:Destroy() end

        local hl = Instance.new("Highlight")
        hl.Name = "ChamsHighlight"
        hl.FillColor = getTeamColor(player)
        hl.FillTransparency = chamsTransparency
        hl.OutlineColor = getTeamColor(player)
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = char
        hl.Parent = char
        chamsParts[player] = hl
    end)
end

local function removeChams(player)
    if not player then return end
    local hl = chamsParts[player]
    if hl then pcall(function() hl:Destroy() end) end
    chamsParts[player] = nil
    if player.Character then
        local stray = player.Character:FindFirstChild("ChamsHighlight")
        if stray then pcall(function() stray:Destroy() end) end
    end
end

local function toggleChams(state)
    chamsEnabled = state
    if state then
        for _, player in pairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then applyChams(player) end
        end
        local conn = Players.PlayerAdded:Connect(function(player)
            player.CharacterAdded:Connect(function()
                task.wait(0.5)
                if chamsEnabled and player ~= LocalPlayer then applyChams(player) end
            end)
            if chamsEnabled and player ~= LocalPlayer then
                task.wait(0.5)
                applyChams(player)
            end
        end)
        table.insert(chamsConnections, conn)
        local conn2 = Players.PlayerRemoving:Connect(function(player)
            removeChams(player)
        end)
        table.insert(chamsConnections, conn2)
    else
        for _, player in pairs(Players:GetPlayers()) do removeChams(player) end
        for _, conn in pairs(chamsConnections) do pcall(function() conn:Disconnect() end) end
        chamsConnections = {}
    end
end

-- Hologram ikut aturan tim (cek tiap 1 detik: ganti tim / respawn)
task.spawn(function()
    while true do
        task.wait(1)
        if chamsEnabled then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then
                    if p.Character and not (chamsParts[p] and chamsParts[p].Parent == p.Character) then
                        applyChams(p)
                    elseif chamsParts[p] then
                        local c = getTeamColor(p)
                        chamsParts[p].FillColor = c
                        chamsParts[p].OutlineColor = c
                    end
                end
            end
        end
    end
end)

-- FULL BRIGHT
local function toggleFullBright(state)
    fullBrightEnabled = state
    if state then
        originalBrightness = Lighting.Brightness
        originalClockTime = Lighting.ClockTime
        originalAmbient = Lighting.Ambient
        originalColorShift_Bottom = Lighting.ColorShift_Bottom
        originalColorShift_Top = Lighting.ColorShift_Top
        originalOutdoorAmbient = Lighting.OutdoorAmbient

        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
        Lighting.ColorShift_Top = Color3.fromRGB(0, 0, 0)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000

        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("Atmosphere") or v:IsA("ColorCorrectionEffect") or v:IsA("BlurEffect") then
                v.Enabled = false
            end
        end
    else
        Lighting.Brightness = originalBrightness
        Lighting.ClockTime = originalClockTime
        Lighting.Ambient = originalAmbient
        Lighting.ColorShift_Bottom = originalColorShift_Bottom
        Lighting.ColorShift_Top = originalColorShift_Top
        Lighting.OutdoorAmbient = originalOutdoorAmbient
        Lighting.GlobalShadows = true
        Lighting.FogEnd = originalFogEnd or 1000
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("Atmosphere") or v:IsA("ColorCorrectionEffect") or v:IsA("BlurEffect") then
                v.Enabled = true
            end
        end
    end
end

-- NO FOG
local originalAtmosphereDensity = nil
local originalAtmosphereHaze = nil

local function toggleNoFog(state)
    noFogEnabled = state
    if state then
        originalFogEnd = Lighting.FogEnd
        originalFogStart = Lighting.FogStart
        originalFogColor = Lighting.FogColor
        Lighting.FogEnd = 10000000
        Lighting.FogStart = 10000000
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("Atmosphere") then
                originalAtmosphereDensity = v.Density
                originalAtmosphereHaze = v.Haze
                v.Density = 0
                v.Haze = 0
            end
        end
    else
        Lighting.FogEnd = originalFogEnd or 1000
        Lighting.FogStart = originalFogStart or 0
        Lighting.FogColor = originalFogColor or Color3.fromRGB(127, 127, 127)
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("Atmosphere") then
                v.Density = originalAtmosphereDensity or 0.3
                v.Haze = originalAtmosphereHaze or 0
            end
        end
    end
end

-- REJOIN SERVER
local function rejoinServer()
    if UI then
        UI:Notify({
            Title = "Rejoin",
            Content = "Sedang merejoin server...",
            Duration = 3
        })
    end
    task.wait(1)
    if #Players:GetPlayers() <= 1 then
        LocalPlayer:Kick("\nRejoining...")
        task.wait(0.5)
        TeleportService:Teleport(game.PlaceId, LocalPlayer)
    else
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
    end
end

-- SERVER HOP
local function serverHop()
    if UI then
        UI:Notify({
            Title = "Server Hop",
            Content = "Mencari server baru...",
            Duration = 3
        })
    end
    task.wait(1)

    local success, err = pcall(function()
        local serverList = {}
        local req = game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
        local decoded = HttpService:JSONDecode(req)

        if decoded and decoded.data then
            for _, server in ipairs(decoded.data) do
                if server.playing < server.maxPlayers and server.id ~= game.JobId then
                    table.insert(serverList, server.id)
                end
            end
        end

        if #serverList > 0 then
            TeleportService:TeleportToPlaceInstance(game.PlaceId, serverList[math.random(1, #serverList)], LocalPlayer)
        else
            error("Tidak menemukan server alternatif.")
        end
    end)

    if not success then
        if UI then
            UI:Notify({
                Title = "Server Hop",
                Content = "Mencoba metode alternatif...",
                Duration = 3
            })
        end
        task.wait(1)
        TeleportService:Teleport(game.PlaceId, LocalPlayer)
    end
end

-- GOD MODE
local function toggleGodMode(state)
    antiDamageEnabled = state
    if antiDamageConnection then antiDamageConnection:Disconnect() antiDamageConnection = nil end

    if state then
        antiDamageConnection = RunService.Heartbeat:Connect(function()
            if antiDamageEnabled and LocalPlayer.Character then
                local humanoid = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    if humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
                        humanoid.Health = humanoid.MaxHealth
                    end
                end
            end
        end)
    end
end

UserInputService.JumpRequest:Connect(function()
    if infinityJumpEnabled and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

RunService.Heartbeat:Connect(function()
    if LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum and jumpPowerEnabled then
            hum.UseJumpPower = true
            hum.JumpPower = jumpPowerValue
        end
    end
end)

-- ================== ESP SYSTEM ==================
local function createPlayerCounter()
    if enemyCountText then pcall(function() enemyCountText:Remove() end) end
    enemyCountText = Drawing.new("Text")
    enemyCountText.Size = 22
    enemyCountText.Color = Color3.fromRGB(255, 255, 255)
    enemyCountText.Center = true
    enemyCountText.Outline = true
    enemyCountText.Position = Vector2.new(Camera.ViewportSize.X / 2, 55)
    enemyCountText.Visible = false
    enemyCountText.Text = "PLAYERS: 0"
end

local function createESP(player)
    if player == LocalPlayer then return end
    local box = Drawing.new("Square") box.Thickness = 1.8 box.Filled = false box.Visible = false
    box.Color = boxColor

    local name = Drawing.new("Text") name.Size = 15 name.Center = true name.Outline = true name.Visible = false
    name.Color = Color3.fromRGB(255, 0, 0)

    local dist = Drawing.new("Text") dist.Size = 12 dist.Center = true dist.Outline = true dist.Visible = false
    dist.Color = Color3.fromRGB(200, 200, 200)

    local line = Drawing.new("Line") line.Thickness = 1.8 line.Visible = false
    line.Color = lineColor

    local healthBg = Drawing.new("Square") healthBg.Filled = true healthBg.Visible = false
    local healthFg = Drawing.new("Square") healthFg.Filled = true healthFg.Visible = false

    ESPTable[player] = {box, name, dist, line, healthBg, healthFg}
end

local function createSkeleton(player)
    if player == LocalPlayer then return end
    local lines = {}
    local joints = {
        {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
        {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},
        {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},
        {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},
        {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"}
    }
    for i=1, #joints do
        local l = Drawing.new("Line") l.Thickness = 2 l.Color = Color3.fromRGB(255, 255, 255) l.Visible = false
        table.insert(lines, {l, joints[i][1], joints[i][2]})
    end
    SkeletonESP[player] = lines
end

-- ================== RAINBOW COLOR HELPER ==================
local rainbowHue = 0
local function getRainbowColor()
    rainbowHue = (rainbowHue + 0.005) % 1
    return Color3.fromHSV(rainbowHue, 1, 1)
end

RunService.RenderStepped:Connect(function()
    local myChar = LocalPlayer.Character
    local myPos = myChar and myChar:FindFirstChild("HumanoidRootPart") and myChar.HumanoidRootPart.Position
    local screenCount = 0
    local rainbowColor = getRainbowColor()

    for player, esp in pairs(ESPTable) do
        local box, name, distText, line, hBg, hFg = unpack(esp)
        -- pemain keluar / mati / karakter hilang -> semua ESP langsung disembunyikan
        local pChar = player.Parent and player.Character
        local pHum  = pChar and pChar:FindFirstChildOfClass("Humanoid")
        local alive = pChar and pChar:FindFirstChild("HumanoidRootPart") and pChar:FindFirstChild("Head")
                      and pHum and pHum.Health > 0
        if not alive then
            box.Visible = false; name.Visible = false; distText.Visible = false
            line.Visible = false; hBg.Visible = false; hFg.Visible = false
            continue
        end
        local char = player.Character
        if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Head") then
            local hrp = char.HumanoidRootPart
            local head = char.Head
            local hum = char:FindFirstChildOfClass("Humanoid")
            local pos, visible = Camera:WorldToViewportPoint(hrp.Position)
            local distance = myPos and (myPos - hrp.Position).Magnitude or 9999

            local vp = Camera.ViewportSize
            local screenX = math.clamp(pos.X, 10, vp.X - 10)
            local screenY = math.clamp(pos.Y, 10, vp.Y - 10)
            local isOnScreen = visible and pos.Z > 0

            if isOnScreen and distance <= MAX_ESP_DISTANCE then
                screenCount = screenCount + 1
                local top    = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                local bottom = Camera:WorldToViewportPoint(hrp.Position  - Vector3.new(0, 3,   0))
                local height = math.abs(top.Y - bottom.Y)
                local width  = height / 2

                height = math.max(height, 10)
                width  = math.max(width,  5)

                local boxX = math.clamp(screenX - width/2, 2, vp.X - width - 2)
                local boxTopY = math.clamp(top.Y, 2, vp.Y - height - 2)

                if espEnabled then
                    box.Size     = Vector2.new(width, height)
                    box.Position = Vector2.new(boxX, boxTopY)
                    box.Color    = getTeamColor(player)
                    box.Visible  = true

                    distText.Text     = math.floor(distance).."m"
                    distText.Position = Vector2.new(screenX, boxTopY + height + 4)
                    distText.Color    = Color3.fromRGB(200, 200, 200)
                    distText.Visible  = true

                    if espNameEnabled then
                        name.Position = Vector2.new(screenX, boxTopY - 18)
                        name.Text     = player.Name
                        name.Color    = Color3.fromRGB(255, 255, 255)
                        name.Visible  = true
                    else
                        name.Visible = false
                    end

                    if espHealthEnabled and hum then
                        local pct = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                        hBg.Size     = Vector2.new(4, height)
                        hBg.Position = Vector2.new(boxX + width + 3, boxTopY)
                        hBg.Color    = Color3.fromRGB(40, 40, 40)
                        hBg.Visible  = true
                        hFg.Size     = Vector2.new(4, height * pct)
                        hFg.Position = Vector2.new(boxX + width + 3, boxTopY + height - (height * pct))
                        hFg.Color    = Color3.fromRGB(255*(1-pct), 255*pct, 0)
                        hFg.Visible  = true
                    else
                        hBg.Visible = false
                        hFg.Visible = false
                    end
                else
                    box.Visible = false; name.Visible = false; distText.Visible = false
                    hBg.Visible = false; hFg.Visible = false
                end
            else
                box.Visible = false; name.Visible = false; distText.Visible = false
                hBg.Visible = false; hFg.Visible = false
            end

            if lineEnabled and visible and pos.Z > 0 and distance <= MAX_ESP_DISTANCE then
                local top2 = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                local lineToX = math.clamp(top2.X, 2, vp.X - 2)
                local lineToY = math.clamp(top2.Y, 2, vp.Y - 2)
                line.From    = Vector2.new(vp.X / 2, 0)
                line.To      = Vector2.new(lineToX, lineToY)
                line.Color   = getTeamColor(player)
                line.Visible = true
            else
                line.Visible = false
            end
        end
    end

    if skeletonEnabled then
        for player, lines in pairs(SkeletonESP) do
            local char = player.Parent and player.Character
            local sHum = char and char:FindFirstChildOfClass("Humanoid")
            if char and char:FindFirstChild("HumanoidRootPart") and myPos and sHum and sHum.Health > 0 then
                for _, lData in pairs(lines) do
                    local l, p1, p2 = lData[1], char:FindFirstChild(lData[2]), char:FindFirstChild(lData[3])
                    if p1 and p2 then
                        local pos1, vis1 = Camera:WorldToViewportPoint(p1.Position)
                        local pos2, vis2 = Camera:WorldToViewportPoint(p2.Position)
                        if vis1 and vis2 then
                            l.From = Vector2.new(pos1.X, pos1.Y)
                            l.To = Vector2.new(pos2.X, pos2.Y)
                            l.Color = getTeamColor(player)
                            l.Visible = true
                        else l.Visible = false end
                    else l.Visible = false end
                end
            else
                for _, ld in pairs(lines) do ld[1].Visible = false end
            end
        end
    else
        for _, lines in pairs(SkeletonESP) do for _, ld in pairs(lines) do ld[1].Visible = false end end
    end

    if playerCounterEnabled and enemyCountText then
        enemyCountText.Text = "PLAYERS: " .. screenCount
        enemyCountText.Visible = true
    elseif enemyCountText then
        enemyCountText.Visible = false
    end
end)

task.spawn(function()
    while true do
        task.wait(5)
        for part, _ in pairs(chamsParts) do
            if not part or not part.Parent then
                chamsParts[part] = nil
            end
        end
    end
end)

-- ================== MAIN UI (custom) ==================
local function loadMainScript()
    if mainWindowLoaded then return end
    mainWindowLoaded = true

    createPlayerCounter()

    local Window = UI:CreateWindow({
        Name = "Putzzdev XIT",
        LoadingTitle = "Drip Client",
        LoadingSubtitle = "Premium v8.2",
    })

    -- ================== TAB MAIN ==================
    local TabMain = Window:CreateTab("Main", "zap")

    TabMain:CreateDivider()

    TabMain:CreateToggle({
        Name = "Speed Boost",
        CurrentValue = false,
        Flag = "SpeedBoost",
        Callback = function(state)
            speedEnabled = state
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.WalkSpeed = state and fastSpeed or normalSpeed end
        end,
    })

    TabMain:CreateSlider({
        Name = "Walk Speed",
        Range = {16, 500},
        Increment = 1,
        Suffix = "",
        CurrentValue = fastSpeed,
        Flag = "WalkSpeed",
        Callback = function(val)
            fastSpeed = val
            if speedEnabled then
                local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if hum then hum.WalkSpeed = val end
            end
        end,
    })

    TabMain:CreateDivider()

    TabMain:CreateToggle({
        Name = "NoClip",
        CurrentValue = false,
        Flag = "NoClip",
        Callback = function(state)
            noclipEnabled = state
            if state then startNoclip() else stopNoclip() end
        end,
    })

    TabMain:CreateToggle({
        Name = "Infinity Jump",
        CurrentValue = false,
        Flag = "InfJump",
        Callback = function(state)
            infinityJumpEnabled = state
        end,
    })

    TabMain:CreateToggle({
        Name = "God Mode",
        CurrentValue = false,
        Flag = "GodMode",
        Callback = function(state)
            toggleGodMode(state)
        end,
    })

    TabMain:CreateDivider()

    TabMain:CreateToggle({
        Name = "Spin Muter",
        CurrentValue = false,
        Flag = "Spin",
        Callback = function(state)
            toggleSpin(state)
        end,
    })

    TabMain:CreateSlider({
        Name = "Spin Speed",
        Range = {1, 200},
        Increment = 1,
        Suffix = "",
        CurrentValue = spinSpeed,
        Flag = "SpinSpeed",
        Callback = function(val)
            spinSpeed = val
        end,
    })

    TabMain:CreateToggle({
        Name = "Invisible Mode",
        CurrentValue = false,
        Flag = "Invisible",
        Callback = function(state)
            toggleInvisible(state)
        end,
    })

    -- ================== AIMBOT (SNAP INSTAN, JARAK MAKS 250 STUD) ==================
    TabMain:CreateDivider()

    local AIM_RANGE = 250                                                   -- jarak maksimal (stud)
    local AIM_PARTS = {"Head", "UpperTorso", "Torso", "HumanoidRootPart"}   -- urutan prioritas bagian yang dibidik
    local AIM_GRACE = 0.3                                                   -- detik: target tetap dikunci walau sekejap ketutup
    local AIM_BIND  = "PutzzAimbot"
    local aimbotEnabled  = false
    local aimbotTarget   = nil
    local aimbotLastPart = nil
    local aimbotLastSeen = 0

    local aimRayParams = RaycastParams.new()
    aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
    aimRayParams.IgnoreWater = true

    -- garis pandang bebas? viewmodel kamera, pemain lain, efek/peluru, dan part tembus ga dianggap tembok
    local function lineClear(cam, from, to, targetChar)
        local ignore = {LocalPlayer.Character, targetChar, cam}
        local dir = to - from
        for _ = 1, 6 do
            aimRayParams.FilterDescendantsInstances = ignore
            local hit = workspace:Raycast(from, dir, aimRayParams)
            if not hit then return true end
            local inst = hit.Instance
            local model = inst:FindFirstAncestorOfClass("Model")
            if model and model:FindFirstChildOfClass("Humanoid") then
                table.insert(ignore, model)
            else
                local ok, passable = pcall(function() return (not inst.CanCollide) or inst.Transparency >= 0.8 end)
                if ok and passable then
                    table.insert(ignore, inst)
                else
                    return false
                end
            end
        end
        return false
    end

    -- bagian tubuh musuh yang kelihatan di layar (dalam jarak, hidup, bukan tim)
    local function getVisibleAimPart(p, cam, camPos, myPos)
        if not p or p == LocalPlayer or isTeammate(p) then return nil end
        local char = p.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return nil end
        for _, name in ipairs(AIM_PARTS) do
            local part = char:FindFirstChild(name)
            if part and (part.Position - myPos).Magnitude <= AIM_RANGE then
                local _, onScreen = cam:WorldToViewportPoint(part.Position)
                if onScreen and lineClear(cam, camPos, part.Position, char) then
                    return part
                end
            end
        end
        return nil
    end

    -- pilih musuh terlihat yang paling dekat ke crosshair (tengah layar)
    local function pickAimTarget(cam, camPos, myPos)
        local vp = cam.ViewportSize
        local center = Vector2.new(vp.X / 2, vp.Y / 2)
        local bestPart, bestPlayer, bestScore = nil, nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            local part = getVisibleAimPart(p, cam, camPos, myPos)
            if part then
                local sp = cam:WorldToViewportPoint(part.Position)
                local score = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                if score < bestScore then
                    bestScore, bestPart, bestPlayer = score, part, p
                end
            end
        end
        return bestPart, bestPlayer
    end

    local function aimbotStep()
        local cam    = workspace.CurrentCamera   -- selalu ambil kamera terbaru (game bisa ganti kamera)
        local char   = LocalPlayer.Character
        local myRoot = char and char:FindFirstChild("HumanoidRootPart")
        if not (cam and myRoot) then return end
        local camPos = cam.CFrame.Position
        local myPos  = myRoot.Position
        local now    = os.clock()

        local part = aimbotTarget and getVisibleAimPart(aimbotTarget, cam, camPos, myPos)
        if part then
            aimbotLastPart, aimbotLastSeen = part, now
        elseif aimbotTarget and aimbotLastPart and now - aimbotLastSeen < AIM_GRACE then
            -- sekejap ketutup (debu, voxel, efek): tetap ikut target, jangan dilepas
            local tChar = aimbotTarget.Character
            local h = tChar and tChar:FindFirstChildOfClass("Humanoid")
            if h and h.Health > 0 and aimbotLastPart:IsDescendantOf(tChar) then
                part = aimbotLastPart
            end
        end
        if not part then
            part, aimbotTarget = pickAimTarget(cam, camPos, myPos)
            if part then aimbotLastPart, aimbotLastSeen = part, now end
        end
        if part then
            cam.CFrame = CFrame.new(camPos, part.Position)   -- snap instan, tanpa smoothing
        end
    end

    TabMain:CreateToggle({
        Name = "Aimbot",
        CurrentValue = false,
        Flag = "AimlockToggle",
        Callback = function(state)
            aimbotEnabled = state
            aimbotTarget, aimbotLastPart = nil, nil
            pcall(function() RunService:UnbindFromRenderStep(AIM_BIND) end)
            if state then
                -- priority paling akhir: jalan setelah semua script kamera game, jadi ga ditimpa
                RunService:BindToRenderStep(AIM_BIND, Enum.RenderPriority.Last.Value, function()
                    local ok, err = pcall(aimbotStep)
                    if not ok then warn("[Aimbot] " .. tostring(err)) end
                end)
            end
        end,
    })

    -- ================== TAB ESP ==================
    local TabESP = Window:CreateTab("ESP", "eye")

    TabESP:CreateToggle({
        Name = "ESP Box",
        CurrentValue = false,
        Flag = "ESPBox",
        Callback = function(state)
            espEnabled = state
        end,
    })

    TabESP:CreateToggle({
        Name = "ESP Name",
        CurrentValue = false,
        Flag = "ESPName",
        Callback = function(state)
            espNameEnabled = state
        end,
    })

    TabESP:CreateToggle({
        Name = "ESP Health",
        CurrentValue = false,
        Flag = "ESPHealth",
        Callback = function(state)
            espHealthEnabled = state
        end,
    })

    TabESP:CreateToggle({
        Name = "ESP Line",
        CurrentValue = false,
        Flag = "ESPLine",
        Callback = function(state)
            lineEnabled = state
        end,
    })

    TabESP:CreateToggle({
        Name = "ESP Skeleton",
        CurrentValue = false,
        Flag = "ESPSkeleton",
        Callback = function(state)
            skeletonEnabled = state
        end,
    })

    TabESP:CreateToggle({
        Name = "Player Counter",
        CurrentValue = false,
        Flag = "PlayerCounter",
        Callback = function(state)
            playerCounterEnabled = state
        end,
    })

    TabESP:CreateToggle({
        Name = "HOLOGRAM",
        CurrentValue = false,
        Flag = "Hologram",
        Callback = function(state)
            toggleChams(state)
            if UI then
                UI:Notify({
                    Title = "Hologram",
                    Content = state and "Hologram DI-AKTIFKAN" or "Hologram Dinonaktifkan",
                    Duration = 2
                })
            end
        end,
    })

    -- ================== TAB MISC ==================
    local TabMisc = Window:CreateTab("Misc", "map-pin")

    TabMisc:CreateSection("Teleport ke Player")

    local function playerNames(exclude)
        local t = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p ~= exclude then table.insert(t, p.Name) end
        end
        table.sort(t)
        return t
    end

    local tpDropdown = TabMisc:CreateDropdown({
        Name = "Pilih player",
        Options = playerNames(),
    })
    Players.PlayerAdded:Connect(function()
        task.wait(0.2)
        tpDropdown:Refresh(playerNames())
    end)
    Players.PlayerRemoving:Connect(function(p)
        tpDropdown:Refresh(playerNames(p))
    end)

    TabMisc:CreateButton({
        Name = "Teleport",
        Callback = function()
            local name = tpDropdown:Get()
            if not name then
                UI:Notify({Title = "Teleport", Content = "Pilih player dulu.", Duration = 2})
                return
            end
            local target = Players:FindFirstChild(name)
            local tRoot  = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not (tRoot and myRoot) then
                UI:Notify({Title = "Teleport", Content = "Karakter player tidak ditemukan.", Duration = 2.5})
                return
            end
            local pos = tRoot.Position - tRoot.CFrame.LookVector * 4 + Vector3.new(0, 2, 0)
            local goal = CFrame.new(pos, tRoot.Position)
            if invisibleHidden then invisibleOldCF = goal end
            myRoot.AssemblyLinearVelocity = Vector3.zero
            myRoot.CFrame = goal
        end,
    })

    do
        local tpRange, tpTarget, lockOffset = 100, "Musuh", 4
        local lockOn, lockPlayer = false, nil

        local function getAliveRoot(p)
            local char = p.Parent and p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp and hum and hum.Health > 0 then return hrp end
        end

        local function pickRandomPlayer()
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not myRoot then return nil end
            local list = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then
                    local mate = isTeammate(p)
                    if tpTarget == "Semua" or (tpTarget == "Musuh" and not mate) or (tpTarget == "Tim" and mate) then
                        local hrp = getAliveRoot(p)
                        if hrp and (hrp.Position - myRoot.Position).Magnitude <= tpRange then
                            table.insert(list, p)
                        end
                    end
                end
            end
            if #list == 0 then return nil end
            return list[math.random(1, #list)]
        end

        local function moveBehind(myRoot, tRoot, offset)
            local goal = CFrame.new((tRoot.CFrame * CFrame.new(0, 0, offset)).Position, tRoot.Position)
            if invisibleHidden then invisibleOldCF = goal end
            myRoot.AssemblyLinearVelocity = Vector3.zero
            myRoot.CFrame = goal
        end

        TabMisc:CreateDropdown({
            Name = "Target",
            Options = {"Musuh", "Tim", "Semua"},
            Callback = function(v) tpTarget = v end,
        })

        TabMisc:CreateSlider({
            Name = "Jarak maksimal",
            Range = {20, 500},
            Increment = 10,
            CurrentValue = 100,
            Callback = function(v) tpRange = v end,
        })

        TabMisc:CreateButton({
            Name = "Teleport acak",
            Callback = function()
                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                local target = pickRandomPlayer()
                local tRoot = target and getAliveRoot(target)
                if not (myRoot and tRoot) then
                    UI:Notify({Title = "Teleport", Content = "Tidak ada player.", Duration = 2})
                    return
                end
                moveBehind(myRoot, tRoot, 4)
            end,
        })

        TabMisc:CreateSlider({
            Name = "Jarak nempel",
            Range = {2, 15},
            Increment = 1,
            CurrentValue = 4,
            Callback = function(v) lockOffset = v end,
        })

        TabMisc:CreateToggle({
            Name = "Lock player",
            CurrentValue = false,
            Callback = function(v)
                lockOn = v
                lockPlayer = v and pickRandomPlayer() or nil
            end,
        })

        RunService.Heartbeat:Connect(function()
            if not lockOn then return end
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end
            if not (lockPlayer and getAliveRoot(lockPlayer)) then
                lockPlayer = pickRandomPlayer()
            end
            local tRoot = lockPlayer and getAliveRoot(lockPlayer)
            if tRoot then moveBehind(myRoot, tRoot, lockOffset) end
        end)
    end

    TabMisc:CreateDivider()
    TabMisc:CreateSection("Anti Void")

    local antiVoidConn  = nil
    local lastSafeCF    = nil
    local lastVoidTp    = 0

    LocalPlayer.CharacterAdded:Connect(function() lastSafeCF = nil end)

    TabMisc:CreateToggle({
        Name = "Anti Void",
        CurrentValue = false,
        Flag = "AntiVoid",
        Callback = function(state)
            if antiVoidConn then antiVoidConn:Disconnect() antiVoidConn = nil end
            if not state then return end
            antiVoidConn = RunService.Heartbeat:Connect(function()
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                if not (root and hum) or hum.Health <= 0 then return end

                -- batas void: ikut FallenPartsDestroyHeight map, dikasih jarak aman
                local limit = math.max(workspace.FallenPartsDestroyHeight, -3000) + 100
                local y = root.Position.Y

                -- simpan posisi aman terakhir saat napak di tanah
                if hum.FloorMaterial ~= Enum.Material.Air and y > limit then
                    lastSafeCF = root.CFrame + Vector3.new(0, 3, 0)
                end

                if y < limit and lastSafeCF and lastSafeCF.Position.Y > y + 50 and os.clock() - lastVoidTp > 1 then
                    lastVoidTp = os.clock()
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                    if invisibleHidden then invisibleOldCF = lastSafeCF end
                    root.CFrame = lastSafeCF
                end
            end)
        end,
    })

    -- ================== TAB SETTINGS ==================
    local TabSettings = Window:CreateTab("Settings", "settings")

    -- ================== ESP COLOR PICKER ==================
    TabSettings:CreateDivider()
    TabSettings:CreateSection("ESP Color (Line + Box)")

    TabSettings:CreateColorPicker({
        Name = "ESP Line & Box Color",
        Color = Color3.fromRGB(255, 255, 255),
        Flag = "ESPColorPicker",
        Callback = function(color)
            lineColor = color
            boxColor = color
        end,
    })

    -- ================== FULL BRIGHT ==================
    TabSettings:CreateDivider()
    TabSettings:CreateSection("Full Bright")

    TabSettings:CreateToggle({
        Name = "Full Bright",
        CurrentValue = false,
        Flag = "FullBright",
        Callback = function(state)
            toggleFullBright(state)
            if UI then
                UI:Notify({
                    Title = "Full Bright",
                    Content = state and "Full Bright diaktifkan" or "Full Bright dinonaktifkan",
                    Duration = 2
                })
            end
        end,
    })

    -- ================== NO FOG ==================
    TabSettings:CreateDivider()
    TabSettings:CreateSection("No Fog")

    TabSettings:CreateToggle({
        Name = "No Fog",
        CurrentValue = false,
        Flag = "NoFog",
        Callback = function(state)
            toggleNoFog(state)
            if UI then
                UI:Notify({
                    Title = "No Fog",
                    Content = state and "No Fog diaktifkan" or "No Fog dinonaktifkan",
                    Duration = 2
                })
            end
        end,
    })

    -- ================== SERVER CONTROL ==================
    TabSettings:CreateDivider()
    TabSettings:CreateSection("Server Control")

    TabSettings:CreateButton({
        Name = "Rejoin Server",
        Callback = function()
            rejoinServer()
        end,
    })

    TabSettings:CreateButton({
        Name = "Server Hop",
        Callback = function()
            serverHop()
        end,
    })

    TabSettings:CreateDivider()
    TabSettings:CreateSection("Config")
    TabSettings:CreateLabel("Pengaturan tersimpan otomatis & dimuat saat execute")

    TabSettings:CreateButton({
        Name = "Reset Config",
        Callback = function()
            local ok = pcall(function()
                if delfile and isfile and isfile(UI.ConfigPath) then
                    delfile(UI.ConfigPath)
                end
            end)
            UI:Notify({Title = "Config", Content = ok and "Config direset. Execute ulang script." or "Gagal reset config.", Duration = 3})
        end,
    })

    TabSettings:CreateDivider()
    TabSettings:CreateSection("Informasi")
    TabSettings:CreateLabel("Bypass direkomendasikan diaktifkan")

    -- ================== TAB INFO ==================
    local TabInfo = Window:CreateTab("Info", "info")

    TabInfo:CreateSection("Profil Akun")
    TabInfo:CreateLabel("Nama: " .. LocalPlayer.Name)
    TabInfo:CreateLabel("Display Name: " .. LocalPlayer.DisplayName)
    TabInfo:CreateLabel("User ID: " .. tostring(LocalPlayer.UserId))

    TabInfo:CreateDivider()

    TabInfo:CreateSection("Informasi")
    TabInfo:CreateLabel("Executor: " .. userExecutor)

    TabInfo:CreateDivider()
    TabInfo:CreateSection("Developer")
    TabInfo:CreateLabel("Developer: Putzzdev")
    TabInfo:CreateLabel("WhatsApp: 088976255131")

    TabInfo:CreateDivider()
    TabInfo:CreateParagraph({
        Title = "Terima Kasih",
        Content = "Terima kasih telah menggunakan script Drip Client, jangan lupa support developer!",
    })

    -- ================== LOAD CONFIG TERSIMPAN ==================
    task.wait(0.5)
    pcall(function() UI:LoadConfiguration() end)
end

-- ================== ESP PLAYER INIT ==================
for _, p in pairs(Players:GetPlayers()) do
    createESP(p)
    createSkeleton(p)
end

Players.PlayerAdded:Connect(function(p)
    createESP(p)
    createSkeleton(p)
    if chamsEnabled then
        task.wait(0.5)
        applyChams(p)
    end
end)

Players.PlayerRemoving:Connect(function(p)
    if ESPTable[p] then
        for _, d in pairs(ESPTable[p]) do
            pcall(function() d:Remove() end)
        end
        ESPTable[p] = nil
    end
    if SkeletonESP[p] then
        for _, ld in pairs(SkeletonESP[p]) do
            pcall(function() ld[1]:Remove() end)
        end
        SkeletonESP[p] = nil
    end
    removeChams(p)
end)

-- ================== START ==================
loadMainScript()