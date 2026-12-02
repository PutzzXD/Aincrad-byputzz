-- ================== LARI LEBIH CEPAT (Flee the Facility clone) ==================
-- PlaceId 117213046700212

-- ================== LOAD SERVICES ==================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Camera = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = workspace.CurrentCamera end)
local LocalPlayer = Players.LocalPlayer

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

UI.ConfigPath = "PutzzdevXIT/LariLebihCepat.json"

-- ================== STATUS PEMAIN ==================
local function charAttr(name)
    local char = LocalPlayer.Character
    local v = char and char:GetAttribute(name)
    if v == nil then v = LocalPlayer:GetAttribute(name) end
    return v
end
local function amChaser() return charAttr("FTFRole") == "Chaser" end
local function amFree()
    local s = charAttr("FTFStatus")
    return s == nil or s == "Free"
end

local function teleportTo(pos)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    root.AssemblyLinearVelocity = Vector3.zero
    root.CFrame = CFrame.new(pos + Vector3.new(0, 3.5, 0))
    return true
end

-- ================== TAHAN TOMBOL INTERAKSI (versi HP) ==================
-- Langsung menekan ProximityPrompt lewat kode, jadi tidak butuh tombol E / tombol interaksi di layar HP.
-- Tombol E (VirtualInputManager) hanya dipakai kalau tidak ada prompt di dekat target.
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local promptCache = {}
local function addPrompt(d) if d:IsA("ProximityPrompt") then promptCache[d] = true end end
task.spawn(function()
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        addPrompt(d)
        n = n + 1
        if n % 1500 == 0 then task.wait() end
    end
end)
workspace.DescendantAdded:Connect(addPrompt)
workspace.DescendantRemoving:Connect(function(d) promptCache[d] = nil end)

local function promptPos(pr)
    local par = pr.Parent
    if not par then return nil end
    if par:IsA("Attachment") then return par.WorldPosition end
    if par:IsA("BasePart") then return par.Position end
    if par:IsA("Model") then return par:GetPivot().Position end
    return nil
end

-- prompt aktif terdekat dari sebuah posisi
local function findPrompt(pos)
    local best, bestDist = nil, math.huge
    for pr in pairs(promptCache) do
        if pr.Parent and pr.Enabled then
            local pp = promptPos(pr)
            if pp then
                local d = (pp - pos).Magnitude
                if d < bestDist and d <= math.max(pr.MaxActivationDistance, 10) + 5 then
                    best, bestDist = pr, d
                end
            end
        end
    end
    return best
end

local holdingKey = false      -- sedang menahan sesuatu (prompt atau tombol E)
local keyDown = false         -- tombol E cadangan sedang ditekan
local heldPrompt = nil
local holdOwner = nil
local fireToken = 0

local function releaseAll()
    fireToken = fireToken + 1
    if heldPrompt then
        local pr = heldPrompt
        heldPrompt = nil
        pcall(function() pr:InputHoldEnd() end)
    end
    if keyDown then
        keyDown = false
        local ok = false
        if VIM then ok = pcall(function() VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game) end) end
        if not ok and keyrelease then pcall(keyrelease, 0x45) end
    end
    holdingKey = false
end

local function pressPrompt(pr)
    pcall(function() pr.RequiresLineOfSight = false end)
    -- cara 1: tahan prompt seperti jari menekan tombolnya
    if pcall(function() pr:InputHoldBegin() end) then
        heldPrompt = pr
        return true
    end
    -- cara 2: fireproximityprompt berulang
    if fireproximityprompt then
        heldPrompt = nil
        local token = fireToken
        task.spawn(function()
            while fireToken == token and pr.Parent and pr.Enabled do
                pcall(function()
                    pr.HoldDuration = 0
                    fireproximityprompt(pr)
                end)
                task.wait(0.05)
            end
        end)
        return true
    end
    return false
end

-- down=true: tahan interaksi di dekat `pos` (default: posisi pemain). down=false: lepas.
local function setHold(down, owner, pos)
    if down then
        holdOwner = owner
    else
        if holdOwner ~= nil and holdOwner ~= owner then return end
        holdOwner = nil
        if holdingKey then releaseAll() end
        return
    end

    if not pos then
        local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        pos = root.Position
    end

    local pr = findPrompt(pos)
    if pr then
        if heldPrompt == pr and pr.Enabled then
            holdingKey = true
            return
        end
        releaseAll()
        if pressPrompt(pr) then
            holdingKey = true
            return
        end
    end

    -- cadangan: tombol E
    if keyDown then return end
    local ok = false
    if VIM then ok = pcall(function() VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game) end) end
    if not ok and keypress then ok = pcall(keypress, 0x45) end
    keyDown = ok
    holdingKey = ok
end

-- ================== BUTTON ==================
-- button = Attachment ber-attribute FTFObject="Button" (cadangan: Model ber-attribute FTFProgress)
local buttonCache, lastScan = {}, 0
local function scanButtons()
    lastScan = os.clock()
    local atts, models, n = {}, {}, 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        if inst:IsA("Attachment") and inst:GetAttribute("FTFObject") == "Button" then
            table.insert(atts, inst)
        elseif inst:IsA("Model") and inst:GetAttribute("FTFProgress") ~= nil then
            table.insert(models, inst)
        end
        n = n + 1
        if n % 2000 == 0 then task.wait() end
    end
    buttonCache = (#atts > 0) and atts or models
end

local function ensureButtons()
    local valid = {}
    for _, b in ipairs(buttonCache) do if b.Parent then table.insert(valid, b) end end
    buttonCache = valid
    if #buttonCache == 0 and os.clock() - lastScan > 3 then scanButtons() end
end

local function btnPos(b)
    if b:IsA("Attachment") then return b.WorldPosition end
    return b:GetPivot().Position
end

local function btnAvailable(b)
    if not b.Parent then return false end
    if b:GetAttribute("FTFDone") == true then return false end
    if b:GetAttribute("FTFActive") == false then return false end
    local prog = b:GetAttribute("FTFProgress")
    if type(prog) == "number" and prog >= 1 then return false end
    return true
end

local function nearestButton(fromPos)
    ensureButtons()
    local best, bestDist = nil, math.huge
    for _, b in ipairs(buttonCache) do
        if btnAvailable(b) then
            local d = (btnPos(b) - fromPos).Magnitude
            if d < bestDist then best, bestDist = b, d end
        end
    end
    return best
end

-- button yang paling jauh dari pemburu (utamakan yang aktif, kalau ga ada pakai yang mana saja)
local function safestButton(chaserPos)
    ensureButtons()
    local best, bestDist = nil, -1
    for _, b in ipairs(buttonCache) do
        if btnAvailable(b) then
            local d = (btnPos(b) - chaserPos).Magnitude
            if d > bestDist then best, bestDist = b, d end
        end
    end
    if best then return best end
    for _, b in ipairs(buttonCache) do
        if b.Parent then
            local d = (btnPos(b) - chaserPos).Magnitude
            if d > bestDist then best, bestDist = b, d end
        end
    end
    return best
end

-- ================== PEMBURU ==================
local ESCAPE_RANGE = 20
local escapeTarget = nil
local escapeUntil = 0

-- pemburu = karakter ber-attribute FTFRole = "Chaser"
local function chaserRoots()
    local roots, seen = {}, {}
    local function check(model, viaPlayer)
        if not model or seen[model] or model == LocalPlayer.Character then return end
        seen[model] = true
        if viaPlayer or model:GetAttribute("FTFRole") == "Chaser" then
            local r = model:FindFirstChild("HumanoidRootPart")
            if r then table.insert(roots, r) end
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            check(p.Character, p:GetAttribute("FTFRole") == "Chaser")
        end
    end
    for _, m in ipairs(workspace:GetChildren()) do
        if m:IsA("Model") then check(m, false) end
    end
    return roots
end

-- ================== PINTU KELUAR ==================
-- map Ramps: pintu geser (DoorLeft + DoorRight, attribute OpenOffset)
-- map ParkourMap5: pintu tunggal (GateDoor)
local doorBase, exitDoors = {}, {}

local function doorPos(d)
    if d:IsA("Model") then return d:GetPivot().Position end
    return d.Position
end

local function regDoor(inst)
    local isGate = inst.Name == "GateDoor" and inst:IsA("BasePart")
    local isSlider = inst:IsA("Model") and (inst:GetAttribute("OpenOffset") ~= nil or inst.Name == "DoorLeft" or inst.Name == "DoorRight")
    if not (isGate or isSlider) then return end
    local exit = inst:FindFirstAncestor("Exit")
    if not exit then return end
    doorBase[inst] = doorPos(inst)
    exitDoors[exit] = exitDoors[exit] or {}
    exitDoors[exit][inst] = true
end

task.spawn(function()
    local n = 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        regDoor(inst)
        n = n + 1
        if n % 2000 == 0 then task.wait() end
    end
end)
workspace.DescendantAdded:Connect(regDoor)

local function exitIsOpen(exit)
    local doors = exitDoors[exit]
    if not doors then return false end
    local sliders, singles, total = {}, {}, 0
    for d in pairs(doors) do
        total = total + 1
        if d.Parent then
            if d:IsA("Model") then table.insert(sliders, d) else table.insert(singles, d) end
        end
    end
    if total == 0 then return false end
    -- semua pintu sudah hilang = terbuka
    if #sliders + #singles == 0 then return true end

    -- pintu geser: dua daun pintu saling menjauh (tertutup ~0 stud, terbuka ~12 stud)
    local maxSep = 0
    for i = 1, #sliders do
        if (doorPos(sliders[i]) - doorBase[sliders[i]]).Magnitude > 2 then return true end
        for j = i + 1, #sliders do
            maxSep = math.max(maxSep, (doorPos(sliders[i]) - doorPos(sliders[j])).Magnitude)
        end
    end
    if maxSep > 6 then return true end

    -- pintu tunggal: tembus, transparan, atau bergeser
    for _, g in ipairs(singles) do
        if (not g.CanCollide) or g.Transparency >= 0.5 then return true end
        if (g.Position - doorBase[g]).Magnitude > 2 then return true end
    end
    return false
end

local function findOpenExit(fromPos)
    local best, bestDist = nil, math.huge
    for exit in pairs(exitDoors) do
        if exit.Parent and exit:IsDescendantOf(workspace) then
            if exitIsOpen(exit) then
                local part = exit:FindFirstChild("ExitPart")
                if part then
                    local d = (part.Position - fromPos).Magnitude
                    if d < bestDist then best, bestDist = part, d end
                end
            end
        else
            exitDoors[exit] = nil
        end
    end
    return best
end

local doorOpenNow = false
local rescuing = false

-- ================== MAIN UI ==================
local Window = UI:CreateWindow({
    Name = "Putzzdev XIT",
    LoadingSubtitle = "Lari Lebih Cepat",
})

local TabMain = Window:CreateTab("Main")

TabMain:CreateSection("Button")

local autoButtonGen = 0
TabMain:CreateToggle({
    Name = "Auto Button",
    CurrentValue = false,
    Flag = "AutoButton",
    Callback = function(state)
        autoButtonGen = autoButtonGen + 1
        local gen = autoButtonGen
        if not state then
            setHold(false, "btn")
            return
        end
        escapeTarget = nil
        task.spawn(function()
            local current = nil
            local lastProg, lastProgT = nil, os.clock()
            while autoButtonGen == gen do
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local hum  = char and char:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health > 0 and not amChaser() and amFree() and not doorOpenNow and not rescuing and os.clock() >= escapeUntil then
                    if escapeTarget and btnAvailable(escapeTarget) then
                        current = escapeTarget
                        escapeTarget = nil
                    end
                    if not current or not btnAvailable(current) then
                        setHold(false, "btn")
                        current = nearestButton(root.Position)
                        lastProg, lastProgT = nil, os.clock()
                    end
                    if current then
                        local bp = btnPos(current)
                        if (bp - root.Position).Magnitude > 7 then
                            setHold(false, "btn")
                            teleportTo(bp)
                            task.wait(0.05)
                            lastProg, lastProgT = nil, os.clock()
                        end
                        setHold(true, "btn", bp)

                        -- watchdog: progress macet 1.2 detik -> lepas & tekan ulang
                        local prog = current:GetAttribute("FTFProgress")
                        if type(prog) == "number" then
                            if prog ~= lastProg then
                                lastProg, lastProgT = prog, os.clock()
                            elseif os.clock() - lastProgT > 1.2 then
                                setHold(false, "btn")
                                task.wait(0.05)
                                teleportTo(bp)
                                task.wait(0.05)
                                setHold(true, "btn", bp)
                                lastProgT = os.clock()
                            end
                        end
                    else
                        setHold(false, "btn")
                    end
                else
                    setHold(false, "btn")
                end
                task.wait(0.1)
            end
            setHold(false, "btn")
        end)
    end,
})

local escapeConn = nil
TabMain:CreateToggle({
    Name = "Auto Escape",
    CurrentValue = false,
    Flag = "AutoEscape",
    Callback = function(state)
        if escapeConn then escapeConn:Disconnect() escapeConn = nil end
        if not state then return end
        local last, roots, lastRefresh = 0, {}, 0
        escapeConn = RunService.Heartbeat:Connect(function()
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root or amChaser() or not amFree() or doorOpenNow then return end
            local now = os.clock()
            if now - last < 0.4 then return end
            if now - lastRefresh > 1 then
                roots = chaserRoots()
                lastRefresh = now
            end
            local myPos = root.Position
            for _, cr in ipairs(roots) do
                if cr.Parent and (cr.Position - myPos).Magnitude <= ESCAPE_RANGE then
                    local b = safestButton(cr.Position)
                    if b then
                        escapeTarget = b
                        escapeUntil = btnAvailable(b) and 0 or now + 3
                        teleportTo(btnPos(b))
                        last = now
                    end
                    break
                end
            end
        end)
    end,
})

local doorGen = 0
TabMain:CreateToggle({
    Name = "Auto Door",
    CurrentValue = false,
    Flag = "AutoDoor",
    Callback = function(state)
        doorGen = doorGen + 1
        local gen = doorGen
        doorOpenNow = false
        if not state then return end
        task.spawn(function()
            local lastTp = 0
            while doorGen == gen do
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root and not amChaser() and amFree() then
                    local part = findOpenExit(root.Position)
                    doorOpenNow = part ~= nil
                    if part and os.clock() - lastTp > 2 and (part.Position - root.Position).Magnitude > 6 then
                        lastTp = os.clock()
                        setHold(false, "door")
                        teleportTo(part.Position)
                    end
                else
                    doorOpenNow = false
                end
                task.wait(0.2)
            end
            doorOpenNow = false
        end)
    end,
})

-- ================== TOLONG TEMAN DI POD ==================
local rescueCache, lastRescueScan = {}, 0
local function scanRescue()
    lastRescueScan = os.clock()
    local list, n = {}, 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        if inst:IsA("Attachment") and inst:GetAttribute("FTFAction") == "Rescue" then
            table.insert(list, inst)
        end
        n = n + 1
        if n % 2000 == 0 then task.wait() end
    end
    rescueCache = list
end

-- pod yang ada temannya (prompt Rescue aktif), dan pemburu tidak lagi berdiri di dekatnya
local function nearestRescue(fromPos, roots)
    local valid = {}
    for _, a in ipairs(rescueCache) do if a.Parent then table.insert(valid, a) end end
    rescueCache = valid
    if #rescueCache == 0 and os.clock() - lastRescueScan > 3 then scanRescue() end
    local best, bestDist = nil, math.huge
    for _, a in ipairs(rescueCache) do
        if a:GetAttribute("FTFActive") == true then
            local pos = a.WorldPosition
            local safe = true
            for _, cr in ipairs(roots) do
                if cr.Parent and (cr.Position - pos).Magnitude <= 15 then safe = false break end
            end
            if safe then
                local d = (pos - fromPos).Magnitude
                if d < bestDist then best, bestDist = a, d end
            end
        end
    end
    return best
end

local rescueGen = 0
TabMain:CreateToggle({
    Name = "Auto Rescue",
    CurrentValue = false,
    Flag = "AutoRescue",
    Callback = function(state)
        rescueGen = rescueGen + 1
        local gen = rescueGen
        rescuing = false
        if not state then
            setHold(false, "rescue")
            return
        end
        task.spawn(function()
            local cooldownUntil = 0
            while rescueGen == gen do
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root and not amChaser() and amFree() and not doorOpenNow and os.clock() >= cooldownUntil then
                    local roots = chaserRoots()
                    local a = nearestRescue(root.Position, roots)
                    if a then
                        rescuing = true
                        local started = os.clock()
                        setHold(false, "btn")
                        teleportTo(a.WorldPosition)
                        task.wait(0.1)
                        setHold(true, "rescue")
                        while rescueGen == gen and a.Parent and a:GetAttribute("FTFActive") == true
                            and os.clock() - started < 6 and amFree() do
                            local r2 = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                            if not r2 then break end
                            local danger = false
                            for _, cr in ipairs(chaserRoots()) do
                                if (cr.Position - r2.Position).Magnitude <= ESCAPE_RANGE then danger = true break end
                            end
                            if danger then break end
                            if (a.WorldPosition - r2.Position).Magnitude > 7 then teleportTo(a.WorldPosition) end
                            task.wait(0.15)
                        end
                        setHold(false, "rescue")
                        rescuing = false
                        cooldownUntil = os.clock() + 1.5
                    end
                end
                task.wait(0.25)
            end
            rescuing = false
            setHold(false, "rescue")
        end)
    end,
})

-- ================== RUNNER (target pengejar) ==================
local function runnerModels()
    local list, seen = {}, {}
    local function check(m)
        if not m or seen[m] or m == LocalPlayer.Character then return end
        seen[m] = true
        if m:GetAttribute("FTFRole") == "Runner" and m:FindFirstChild("HumanoidRootPart") then
            if m:GetAttribute("FTFStatus") ~= "Escaped" then table.insert(list, m) end
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then check(p.Character) end
    end
    for _, m in ipairs(workspace:GetChildren()) do
        if m:IsA("Model") then check(m) end
    end
    return list
end

local function espParent()
    local ok, h = pcall(function() return gethui and gethui() end)
    if ok and typeof(h) == "Instance" then return h end
    local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and cg then return cg end
    return LocalPlayer:WaitForChild("PlayerGui")
end
local espHolder = Instance.new("Folder")
espHolder.Name = "PutzzESP"
pcall(function() espHolder.Parent = espParent() end)

local function makeBillboard(adornee)
    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.new(0, 170, 0, 34)
    gui.StudsOffset = Vector3.new(0, 3.2, 0)
    gui.AlwaysOnTop = true
    gui.Adornee = adornee
    gui.Parent = espHolder
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.4
    label.Parent = gui
    return gui, label
end

local COLOR_FREE = Color3.fromRGB(110, 130, 255)
local COLOR_DOWN = Color3.fromRGB(150, 150, 170)
local COLOR_PROG = Color3.fromRGB(190, 120, 255)

-- ================== TAB CHASER ==================
local TabChaser = Window:CreateTab("Chaser")

local swingConn = nil
TabChaser:CreateToggle({
    Name = "Auto Swing",
    CurrentValue = false,
    Flag = "AutoSwing",
    Callback = function(state)
        if swingConn then swingConn:Disconnect() swingConn = nil end
        if not state then return end
        local last = 0
        swingConn = RunService.Heartbeat:Connect(function()
            if not amChaser() then return end
            local char = LocalPlayer.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local now = os.clock()
            if now - last < 0.3 then return end
            local target, best = nil, 12
            for _, m in ipairs(runnerModels()) do
                if (m:GetAttribute("FTFStatus") or "Free") == "Free" then
                    local r = m:FindFirstChild("HumanoidRootPart")
                    local d = r and (r.Position - root.Position).Magnitude
                    if d and d <= best then target, best = r, d end
                end
            end
            if not target then return end
            last = now
            root.CFrame = CFrame.lookAt(root.Position, Vector3.new(target.Position.X, root.Position.Y, target.Position.Z))
            local tool = char:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end
            if VIM then
                local vp = workspace.CurrentCamera.ViewportSize
                pcall(function()
                    VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, true, game, 0)
                    VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, game, 0)
                end)
            end
        end)
    end,
})

-- prompt milik pengejar: "Put In" (masukkan ke pod) dan prompt lain (angkat runner)
local promptCache, lastPromptScan = {}, 0
local function scanPrompts()
    lastPromptScan = os.clock()
    local list, n = {}, 0
    for _, inst in ipairs(workspace:GetDescendants()) do
        if inst:IsA("Attachment") and inst:GetAttribute("FTFRole") == "Chaser" and inst:GetAttribute("FTFAction") ~= nil then
            table.insert(list, inst)
        end
        n = n + 1
        if n % 2000 == 0 then task.wait() end
    end
    promptCache = list
end

local function nearestPrompt(fromPos, putIn)
    local valid = {}
    for _, a in ipairs(promptCache) do if a.Parent then table.insert(valid, a) end end
    promptCache = valid
    if #promptCache == 0 and os.clock() - lastPromptScan > 3 then scanPrompts() end
    local best, bestDist = nil, math.huge
    for _, a in ipairs(promptCache) do
        local isPut = (a:GetAttribute("FTFAction") == "Put In")
        if isPut == putIn and a:GetAttribute("FTFActive") ~= false then
            local d = (a.WorldPosition - fromPos).Magnitude
            if d < bestDist then best, bestDist = a, d end
        end
    end
    return best
end

local podGen = 0
TabChaser:CreateToggle({
    Name = "Auto Pod",
    CurrentValue = false,
    Flag = "AutoPod",
    Callback = function(state)
        podGen = podGen + 1
        local gen = podGen
        if not state then
            setHold(false, "pod")
            return
        end
        task.spawn(function()
            while podGen == gen do
                local char = LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root and amChaser() then
                    local a = nearestPrompt(root.Position, charAttr("FTFCarrying") == true)
                    if a then
                        if (a.WorldPosition - root.Position).Magnitude > 7 then
                            setHold(false, "pod")
                            teleportTo(a.WorldPosition)
                            task.wait(0.1)
                        end
                        setHold(true, "pod")
                    else
                        setHold(false, "pod")
                    end
                else
                    setHold(false, "pod")
                end
                task.wait(0.25)
            end
            setHold(false, "pod")
        end)
    end,
})

local hbOrig = {}
local hbGen = 0
local function restoreHitbox()
    for root, o in pairs(hbOrig) do
        if root.Parent then
            root.Size = o.size
            root.Transparency = o.transp
            root.CanCollide = o.collide
        end
    end
    table.clear(hbOrig)
end
TabChaser:CreateToggle({
    Name = "Hitbox",
    CurrentValue = false,
    Flag = "Hitbox",
    Callback = function(state)
        hbGen = hbGen + 1
        local gen = hbGen
        if not state then
            restoreHitbox()
            return
        end
        task.spawn(function()
            while hbGen == gen do
                if amChaser() then
                    for _, m in ipairs(runnerModels()) do
                        local r = m:FindFirstChild("HumanoidRootPart")
                        if r then
                            if not hbOrig[r] then hbOrig[r] = {size = r.Size, transp = r.Transparency, collide = r.CanCollide} end
                            r.Size = Vector3.new(12, 12, 12)
                            r.Transparency = 0.85
                            r.CanCollide = false
                        end
                    end
                end
                task.wait(0.5)
            end
            restoreHitbox()
        end)
    end,
})

TabChaser:CreateDivider()

local chaseConn = nil
TabChaser:CreateToggle({
    Name = "Teleport Runner",
    CurrentValue = false,
    Flag = "TeleportRunner",
    Callback = function(state)
        if chaseConn then chaseConn:Disconnect() chaseConn = nil end
        if not state then return end
        local acc, target = 0, nil
        chaseConn = RunService.Heartbeat:Connect(function(dt)
            acc = acc + dt
            if acc < 0.08 then return end
            acc = 0
            if not amChaser() or charAttr("FTFCarrying") == true then return end
            local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not root then return end

            -- kunci target selama masih bebas, kalau tidak pilih runner bebas terdekat
            local valid = target and target.Parent and target:GetAttribute("FTFRole") == "Runner"
                and (target:GetAttribute("FTFStatus") or "Free") == "Free" and target:FindFirstChild("HumanoidRootPart")
            if not valid then
                target = nil
                local bestDist = math.huge
                for _, m in ipairs(runnerModels()) do
                    if (m:GetAttribute("FTFStatus") or "Free") == "Free" then
                        local r = m:FindFirstChild("HumanoidRootPart")
                        local d = (r.Position - root.Position).Magnitude
                        if d < bestDist then target, bestDist = m, d end
                    end
                end
            end
            if not target then return end

            local tRoot = target:FindFirstChild("HumanoidRootPart")
            if tRoot and (tRoot.Position - root.Position).Magnitude > 5 then
                -- tepat di belakang runner, setinggi dia (tanpa melayang)
                local pos = tRoot.Position - tRoot.CFrame.LookVector * 3
                root.CFrame = CFrame.lookAt(pos, Vector3.new(tRoot.Position.X, pos.Y, tRoot.Position.Z))
            end
        end)
    end,
})

TabChaser:CreateButton({
    Name = "Teleport Progress",
    Callback = function()
        ensureButtons()
        local best, bestProg = nil, 0
        for _, b in ipairs(buttonCache) do
            local prog = b:GetAttribute("FTFProgress")
            if btnAvailable(b) and type(prog) == "number" and prog > bestProg then best, bestProg = b, prog end
        end
        if not best or not teleportTo(btnPos(best)) then
            UI:Notify({Title = "Teleport", Content = "Tidak ada button berjalan.", Duration = 2.5})
        end
    end,
})

local afkConn = nil
TabChaser:CreateToggle({
    Name = "Anti AFK",
    CurrentValue = false,
    Flag = "AntiAFK",
    Callback = function(state)
        if afkConn then afkConn:Disconnect() afkConn = nil end
        if not state then return end
        local VU = game:GetService("VirtualUser")
        afkConn = LocalPlayer.Idled:Connect(function()
            pcall(function()
                VU:CaptureController()
                VU:ClickButton2(Vector2.new())
            end)
        end)
    end,
})

-- ================== TAB ESP ==================
local TabEsp = Window:CreateTab("ESP")

local espRunnerConn = nil
local espRunnerObjs = {}
local function clearRunnerEsp()
    for _, o in pairs(espRunnerObjs) do
        o.hl:Destroy()
        o.gui:Destroy()
    end
    table.clear(espRunnerObjs)
end
TabEsp:CreateToggle({
    Name = "ESP Runner",
    CurrentValue = false,
    Flag = "EspRunner",
    Callback = function(state)
        if espRunnerConn then espRunnerConn:Disconnect() espRunnerConn = nil end
        clearRunnerEsp()
        if not state then return end
        local acc = 0
        espRunnerConn = RunService.Heartbeat:Connect(function(dt)
            acc = acc + dt
            if acc < 0.1 then return end
            acc = 0
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local alive = {}
            for _, m in ipairs(runnerModels()) do
                alive[m] = true
                local root = m:FindFirstChild("HumanoidRootPart")
                local o = espRunnerObjs[m]
                if not o then
                    local hl = Instance.new("Highlight")
                    hl.Adornee = m
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.75
                    hl.OutlineTransparency = 0
                    hl.Parent = espHolder
                    local gui, label = makeBillboard(root)
                    o = {hl = hl, gui = gui, label = label}
                    espRunnerObjs[m] = o
                end
                local free = (m:GetAttribute("FTFStatus") or "Free") == "Free"
                local col = free and COLOR_FREE or COLOR_DOWN
                o.hl.FillColor = col
                o.hl.OutlineColor = col
                local dist = myRoot and (root.Position - myRoot.Position).Magnitude or 0
                o.label.Text = string.format("%s  %d", m.Name, dist)
                o.label.TextColor3 = col
            end
            for m, o in pairs(espRunnerObjs) do
                if not alive[m] then
                    o.hl:Destroy()
                    o.gui:Destroy()
                    espRunnerObjs[m] = nil
                end
            end
        end)
    end,
})

local espBtnConn = nil
local espBtnObjs = {}
local function clearButtonEsp()
    for _, o in pairs(espBtnObjs) do o.gui:Destroy() end
    table.clear(espBtnObjs)
end
TabEsp:CreateToggle({
    Name = "ESP Button",
    CurrentValue = false,
    Flag = "EspButton",
    Callback = function(state)
        if espBtnConn then espBtnConn:Disconnect() espBtnConn = nil end
        clearButtonEsp()
        if not state then return end
        local acc = 0
        espBtnConn = RunService.Heartbeat:Connect(function(dt)
            acc = acc + dt
            if acc < 0.2 then return end
            acc = 0
            ensureButtons()
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local alive = {}
            for _, b in ipairs(buttonCache) do
                if b.Parent then
                    alive[b] = true
                    local o = espBtnObjs[b]
                    if not o then
                        local adornee = b
                        if b:IsA("Model") then adornee = b:FindFirstChildWhichIsA("BasePart", true) end
                        if adornee then
                            local gui, label = makeBillboard(adornee)
                            o = {gui = gui, label = label}
                            espBtnObjs[b] = o
                        end
                    end
                    if o then
                        local prog = b:GetAttribute("FTFProgress")
                        local pct = math.floor((type(prog) == "number" and prog or 0) * 100 + 0.5)
                        local avail = btnAvailable(b)
                        local dist = myRoot and (btnPos(b) - myRoot.Position).Magnitude or 0
                        o.label.Text = string.format("%d%%  %d", pct, dist)
                        o.label.TextColor3 = (not avail and COLOR_DOWN) or (pct > 0 and COLOR_PROG) or COLOR_FREE
                    end
                end
            end
            for b, o in pairs(espBtnObjs) do
                if not alive[b] then
                    o.gui:Destroy()
                    espBtnObjs[b] = nil
                end
            end
        end)
    end,
})

pcall(function() UI:LoadConfiguration() end)
