-- ══════════════════════════════════════════════════════════════════════════════
-- PoolESP v2 — Neon Line Style (referensi foto)
-- Execute langsung di Delta
-- ══════════════════════════════════════════════════════════════════════════════

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera           = workspace.CurrentCamera
local lp               = Players.LocalPlayer

-- ── SAFE HELPERS ──────────────────────────────────────────────────────────────
local function safeNew(class)
    local ok, inst = pcall(Instance.new, class)
    return ok and inst or nil
end
local function sp(inst, prop, val)
    if inst then pcall(function() inst[prop] = val end) end
end

-- ── CONFIG ────────────────────────────────────────────────────────────────────
local CFG = {
    BALL_RADIUS      = 0.35,
    MAX_BOUNCES      = 5,
    PREDICT_LENGTH   = 70,

    -- garis utama: 3 line paralel tipis (efek multi-line kayak foto)
    LINE_COUNT       = 3,       -- jumlah garis paralel
    LINE_SPREAD      = 0.055,   -- jarak antar garis paralel
    LINE_THICK       = 0.04,    -- ketebalan tiap garis
    LINE_THICK_OUTER = 0.025,   -- garis luar lebih tipis

    -- warna
    COLOR_MAIN    = Color3.fromRGB(0,   180, 255),   -- biru neon (garis tengah)
    COLOR_OUTER   = Color3.fromRGB(80,  220, 255),   -- biru muda (garis luar)
    COLOR_REFLECT = Color3.fromRGB(255, 255, 255),   -- putih (pantulan dinding)
    COLOR_TARGET  = Color3.fromRGB(0,   255, 180),   -- cyan (arah bola kena)
    COLOR_POCKET  = Color3.fromRGB(255, 255, 220),   -- putih warm (ke pocket)
    COLOR_GHOST   = Color3.fromRGB(0,   200, 255),   -- circle ghost di pantulan

    -- opacity
    TRANS_MAIN    = 0.15,
    TRANS_OUTER   = 0.45,
    TRANS_GHOST   = 0.55,
    TRANS_POCKET  = 0.30,

    TABLE_HALF_X  = 9.8,
    TABLE_HALF_Z  = 5.1,
    SHOW_GHOST    = true,
    SHOW_TARGET   = true,
    SHOW_POCKET   = true,
}

local POCKET_OFFSETS = {
    Vector3.new(-9.8,0, 5.1), Vector3.new(0,0, 5.1), Vector3.new(9.8,0, 5.1),
    Vector3.new(-9.8,0,-5.1), Vector3.new(0,0,-5.1), Vector3.new(9.8,0,-5.1),
}

-- ── TABLE ORIGIN ──────────────────────────────────────────────────────────────
local function getOrigin()
    local t = workspace:FindFirstChild("PoolTable")
    if t then
        local ok, cf = pcall(function() return t:GetPrimaryPartCFrame() end)
        if ok and cf then return cf.Position end
        local ok2, bb = pcall(function() return t:GetBoundingBox() end)
        if ok2 and bb then return bb.Position end
    end
    return Vector3.new(0,4,0)
end

local function getPockets()
    local o = getOrigin()
    local list = {}
    for _, off in ipairs(POCKET_OFFSETS) do
        table.insert(list, o + off)
    end
    return list
end

local function nearestPocket(pos)
    local best, bd = nil, math.huge
    for _, p in ipairs(getPockets()) do
        local d = math.sqrt((pos.X-p.X)^2+(pos.Z-p.Z)^2)
        if d < bd then bd=d; best=p end
    end
    return best, bd
end

-- ── BALL UTILS ────────────────────────────────────────────────────────────────
local ballFolder = nil
local function findFolder()
    if ballFolder and ballFolder.Parent then return ballFolder end
    for _, name in ipairs({"PoolBalls","Balls","BallFolder","GameBalls"}) do
        local f = workspace:FindFirstChild(name)
        if f then ballFolder=f; return f end
    end
    for _, obj in ipairs(workspace:GetChildren()) do
        if (obj:IsA("Folder") or obj:IsA("Model")) and obj:FindFirstChild("Ball_0") then
            ballFolder=obj; return obj
        end
    end
end

local function getCue()
    local f = findFolder()
    return f and f:FindFirstChild("Ball_0")
end

local function getLiveBalls()
    local list, f = {}, findFolder()
    if not f then return list end
    for id = 1, 15 do
        local p = f:FindFirstChild("Ball_"..id)
        if p then
            local ok, tr = pcall(function() return p.Transparency end)
            if ok and tr < 0.5 then
                table.insert(list, {id=id, pos=p.Position, part=p})
            end
        end
    end
    return list
end

-- ── ESP FOLDER ────────────────────────────────────────────────────────────────
local espF = workspace:FindFirstChild("_ESPv2")
if espF then espF:Destroy() end
espF = safeNew("Folder")
sp(espF,"Name","_ESPv2")
sp(espF,"Parent",workspace)

-- ── PART POOLS ────────────────────────────────────────────────────────────────
local linePools = {}   -- linePools[colorKey] = {parts...}
local ghostPool = {}

local function makePart(thick, color, trans)
    local p = safeNew("Part")
    if not p then return nil end
    pcall(function()
        p.Anchored        = true
        p.CanCollide      = false
        p.CastShadow      = false
        p.Material        = Enum.Material.Neon
        p.TopSurface      = Enum.SurfaceType.Smooth
        p.BottomSurface   = Enum.SurfaceType.Smooth
        p.Size            = Vector3.new(thick, thick, 1)
        p.Color           = color
        p.Transparency    = 1
        p.Name            = "ESPLine"
        p.Parent          = espF
    end)
    return p
end

local function makeGhostPart()
    local p = safeNew("Part")
    if not p then return nil end
    pcall(function()
        p.Shape           = Enum.PartType.Ball
        p.Size            = Vector3.new(
            CFG.BALL_RADIUS*2.2,
            CFG.BALL_RADIUS*2.2,
            CFG.BALL_RADIUS*2.2
        )
        p.Anchored        = true
        p.CanCollide      = false
        p.CastShadow      = false
        p.Material        = Enum.Material.Neon
        p.Color           = CFG.COLOR_GHOST
        p.Transparency    = 1
        p.Name            = "ESPGhost"
        p.Parent          = espF
    end)
    return p
end

local function getPooledLine(poolKey, thick, color)
    if not linePools[poolKey] then linePools[poolKey] = {} end
    local pool = linePools[poolKey]
    for _, p in ipairs(pool) do
        if p and p.Parent then
            local ok, tr = pcall(function() return p.Transparency end)
            if ok and tr >= 0.95 then
                pcall(function() p.Transparency = 0.5 end)
                return p
            end
        end
    end
    local p = makePart(thick, color, 0.5)
    if p then table.insert(pool, p) end
    return p
end

local function getGhost()
    for _, p in ipairs(ghostPool) do
        if p and p.Parent then
            local ok, tr = pcall(function() return p.Transparency end)
            if ok and tr >= 0.95 then
                pcall(function() p.Transparency = CFG.TRANS_GHOST end)
                return p
            end
        end
    end
    local p = makeGhostPart()
    if p then table.insert(ghostPool, p) end
    return p
end

local function hideAll()
    for _, pool in pairs(linePools) do
        for _, p in ipairs(pool) do
            pcall(function() p.Transparency = 1 end)
        end
    end
    for _, p in ipairs(ghostPool) do
        pcall(function() p.Transparency = 1 end)
    end
end

-- ── DRAW HELPERS ──────────────────────────────────────────────────────────────
-- Gambar 3 garis paralel (efek multi-line seperti foto referensi)
local function drawMultiLine(from, to, mainColor, outerColor, trans, transOuter)
    local dir = to - from
    local len = dir.Magnitude
    if len < 0.05 then return end
    local dUnit = dir.Unit

    -- vektor tegak lurus horizontal
    local up    = Vector3.new(0,1,0)
    local perp  = dUnit:Cross(up)
    if perp.Magnitude < 0.01 then perp = Vector3.new(1,0,0) end
    perp = perp.Unit

    local mid = from + dir * 0.5
    local cf  = CFrame.new(mid, mid + dUnit)

    -- garis tengah (tebal, warna utama)
    local center = getPooledLine("center", CFG.LINE_THICK, mainColor)
    if center then
        pcall(function()
            center.Size        = Vector3.new(CFG.LINE_THICK, CFG.LINE_THICK, len)
            center.CFrame      = cf
            center.Color       = mainColor
            center.Transparency = trans or CFG.TRANS_MAIN
        end)
    end

    -- garis kiri (tipis, warna outer)
    local left = getPooledLine("left", CFG.LINE_THICK_OUTER, outerColor)
    if left then
        local offsetL = from + perp * CFG.LINE_SPREAD
        local midL    = offsetL + dir * 0.5
        pcall(function()
            left.Size        = Vector3.new(CFG.LINE_THICK_OUTER, CFG.LINE_THICK_OUTER, len)
            left.CFrame      = CFrame.new(midL, midL + dUnit)
            left.Color       = outerColor
            left.Transparency = transOuter or CFG.TRANS_OUTER
        end)
    end

    -- garis kanan (tipis, warna outer)
    local right = getPooledLine("right", CFG.LINE_THICK_OUTER, outerColor)
    if right then
        local offsetR = from - perp * CFG.LINE_SPREAD
        local midR    = offsetR + dir * 0.5
        pcall(function()
            right.Size        = Vector3.new(CFG.LINE_THICK_OUTER, CFG.LINE_THICK_OUTER, len)
            right.CFrame      = CFrame.new(midR, midR + dUnit)
            right.Color       = outerColor
            right.Transparency = transOuter or CFG.TRANS_OUTER
        end)
    end
end

-- Garis single (untuk target ball dan pocket)
local function drawSingleLine(from, to, color, trans, poolKey)
    local dir = to - from
    local len = dir.Magnitude
    if len < 0.05 then return end
    local mid = from + dir * 0.5
    local p   = getPooledLine(poolKey or "single_"..tostring(color), CFG.LINE_THICK, color)
    if not p then return end
    pcall(function()
        p.Size        = Vector3.new(CFG.LINE_THICK*0.8, CFG.LINE_THICK*0.8, len)
        p.CFrame      = CFrame.new(mid, mid + dir.Unit)
        p.Color       = color
        p.Transparency = trans or 0.3
    end)
end

local function placeGhostCircle(pos, radius)
    -- ghost circle = sphere transparan di titik pantulan
    local p = getGhost()
    if not p then return end
    local r = radius or CFG.BALL_RADIUS * 2.2
    pcall(function()
        p.Size        = Vector3.new(r, r, r)
        p.Position    = pos
        p.Transparency = CFG.TRANS_GHOST
        p.Color       = CFG.COLOR_GHOST
    end)
end

-- ── PHYSICS ───────────────────────────────────────────────────────────────────
local function sphereRay(ro, rd, sc, r)
    local oc   = ro - sc
    local b    = oc:Dot(rd)
    local disc = b*b - (oc:Dot(oc) - r*r)
    if disc < 0 then return nil end
    local sq = math.sqrt(disc)
    local t  = -b - sq
    if t < 0.001 then t = -b + sq end
    return t > 0.001 and t or nil
end

local function wallRay(pos, dir, origin)
    local halfX = CFG.TABLE_HALF_X - CFG.BALL_RADIUS
    local halfZ = CFG.TABLE_HALF_Z - CFG.BALL_RADIUS
    local lx    = pos.X - origin.X
    local lz    = pos.Z - origin.Z
    local hits  = {}
    if dir.X >  0.001 then table.insert(hits,{t=( halfX-lx)/dir.X, n=Vector3.new(-1,0,0)})
    elseif dir.X < -0.001 then table.insert(hits,{t=(-halfX-lx)/dir.X, n=Vector3.new(1,0,0)}) end
    if dir.Z >  0.001 then table.insert(hits,{t=( halfZ-lz)/dir.Z, n=Vector3.new(0,0,-1)})
    elseif dir.Z < -0.001 then table.insert(hits,{t=(-halfZ-lz)/dir.Z, n=Vector3.new(0,0,1)}) end
    if #hits == 0 then return nil, nil end
    table.sort(hits, function(a,b) return a.t < b.t end)
    local h = hits[1]
    return h.t > 0.001 and h.t or nil, h.n
end

-- ── SIMULATE ─────────────────────────────────────────────────────────────────
local function simulate(cuePos, dir, liveBalls)
    local segs   = {}   -- {from, to, type="cue"|"wall"|"target"|"pocket"}
    local ghosts = {}   -- {pos, radius}

    local pos     = cuePos
    local d       = Vector3.new(dir.X, 0, dir.Z)
    if d.Magnitude < 0.001 then return segs, ghosts end
    d = d.Unit

    local origin  = getOrigin()
    local flatO   = Vector3.new(origin.X, cuePos.Y, origin.Z)
    local remain  = CFG.PREDICT_LENGTH

    for bounce = 0, CFG.MAX_BOUNCES do
        if remain < 0.1 then break end

        -- cek semua bola
        local minT, hitBall = math.huge, nil
        for _, b in ipairs(liveBalls) do
            local bc = Vector3.new(b.pos.X, pos.Y, b.pos.Z)
            local t  = sphereRay(pos, d, bc, CFG.BALL_RADIUS * 2)
            if t and t < minT and t <= remain then
                minT = t; hitBall = b
            end
        end

        local wT, wN = wallRay(pos, d, flatO)

        if hitBall and minT < (wT or math.huge) then
            -- kena bola
            local impact = pos + d * minT
            table.insert(segs, {from=pos, to=impact, type="cue"})

            -- ghost circle di impact
            table.insert(ghosts, {pos=impact, radius=CFG.BALL_RADIUS*2.4})

            local bc     = Vector3.new(hitBall.pos.X, pos.Y, hitBall.pos.Z)
            local normal = (bc - impact)
            if normal.Magnitude < 0.001 then break end
            normal = normal.Unit

            -- cue deflect
            local newD = d - normal * d:Dot(normal)
            if newD.Magnitude < 0.01 then newD = d end
            newD = newD.Unit

            -- target ball path
            if CFG.SHOW_TARGET then
                local tEnd = bc + normal * 10
                local tW, _ = wallRay(bc, normal, flatO)
                if tW and tW < 10 then tEnd = bc + normal * tW end
                table.insert(segs, {from=bc, to=tEnd, type="target"})

                -- ke pocket terdekat
                if CFG.SHOW_POCKET then
                    local pocket, pDist = nearestPocket(bc)
                    if pDist < 16 then
                        local pFlat = Vector3.new(pocket.X, pos.Y, pocket.Z)
                        table.insert(segs, {from=bc, to=pFlat, type="pocket"})
                        -- ghost di pocket
                        table.insert(ghosts, {pos=pFlat, radius=CFG.BALL_RADIUS*1.6})
                    end
                end
            end

            pos    = impact
            d      = newD
            remain = remain - minT

        elseif wT and wT > 0.001 and wT <= remain then
            -- kena dinding
            local wallHit = pos + d * wT
            table.insert(segs, {from=pos, to=wallHit, type="cue"})
            -- ghost kecil di pantulan dinding
            table.insert(ghosts, {pos=wallHit, radius=CFG.BALL_RADIUS*1.2})

            local newD = d - wN * (2 * d:Dot(wN))
            if newD.Magnitude < 0.01 then break end
            pos    = wallHit
            d      = newD.Unit
            remain = remain - wT
        else
            local endPos = pos + d * remain
            table.insert(segs, {from=pos, to=endPos, type="cue"})
            break
        end
    end

    return segs, ghosts
end

-- ── MOUSE ─────────────────────────────────────────────────────────────────────
local mouse = nil
pcall(function() mouse = lp:GetMouse() end)

local function getMousePos()
    if mouse then
        local ok, pos = pcall(function() return mouse.Hit.Position end)
        if ok and pos then return pos end
    end
    local ok, ray = pcall(function()
        local vp = Camera.ViewportSize
        return Camera:ScreenPointToRay(vp.X/2, vp.Y/2)
    end)
    if ok and ray then
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = {espF}
        local res = workspace:Raycast(ray.Origin, ray.Direction * 300, rp)
        return res and res.Position or ray.Origin + ray.Direction * 50
    end
    return Vector3.new(0,4,0)
end

-- ── GUI ───────────────────────────────────────────────────────────────────────
local existGui = lp.PlayerGui:FindFirstChild("PoolESPv2")
if existGui then existGui:Destroy() end

local sg = safeNew("ScreenGui")
sp(sg, "Name",           "PoolESPv2")
sp(sg, "ResetOnSpawn",   false)
sp(sg, "IgnoreGuiInset", true)
sp(sg, "Parent",         lp.PlayerGui)

local statusLbl = safeNew("TextLabel")
if statusLbl and sg then
    pcall(function()
        statusLbl.Size               = UDim2.new(0,190,0,30)
        statusLbl.Position           = UDim2.new(1,-198,0,58)
        statusLbl.BackgroundColor3   = Color3.fromRGB(5,5,15)
        statusLbl.BackgroundTransparency = 0.1
        statusLbl.BorderSizePixel    = 0
        statusLbl.Text               = "🔮 ESP: ON  [T]"
        statusLbl.TextColor3         = Color3.fromRGB(0,230,255)
        statusLbl.TextScaled         = true
        statusLbl.Font               = Enum.Font.GothamBold
        statusLbl.Parent             = sg
        Instance.new("UICorner", statusLbl).CornerRadius = UDim.new(0,8)
    end)
end

local legendLbl = safeNew("TextLabel")
if legendLbl and sg then
    pcall(function()
        legendLbl.Size               = UDim2.new(0,190,0,80)
        legendLbl.Position           = UDim2.new(1,-198,0,94)
        legendLbl.BackgroundColor3   = Color3.fromRGB(5,5,15)
        legendLbl.BackgroundTransparency = 0.15
        legendLbl.BorderSizePixel    = 0
        legendLbl.Text               = "🔵 Jalur cue (3 garis)\n🟢 Arah bola\n⚪ Ke pocket\n⭕ Ghost pantulan"
        legendLbl.TextColor3         = Color3.fromRGB(200,220,255)
        legendLbl.TextScaled         = true
        legendLbl.Font               = Enum.Font.Gotham
        legendLbl.TextXAlignment     = Enum.TextXAlignment.Left
        legendLbl.Parent             = sg
        Instance.new("UICorner", legendLbl).CornerRadius = UDim.new(0,8)
        Instance.new("UIPadding", legendLbl).PaddingLeft = UDim.new(0,6)
    end)
end

-- ── TOGGLE ────────────────────────────────────────────────────────────────────
local espOn = true
pcall(function()
    UserInputService.InputBegan:Connect(function(inp, gpe)
        if gpe then return end
        if inp.KeyCode == Enum.KeyCode.T then
            espOn = not espOn
            if not espOn then hideAll() end
            if statusLbl then
                pcall(function()
                    statusLbl.Text      = espOn and "🔮 ESP: ON  [T]" or "🔮 ESP: OFF [T]"
                    statusLbl.TextColor3= espOn
                        and Color3.fromRGB(0,230,255)
                        or  Color3.fromRGB(200,60,60)
                end)
            end
        end
    end)
end)

-- ── MAIN LOOP ─────────────────────────────────────────────────────────────────
local conn
conn = RunService.Heartbeat:Connect(function()
    if not lp or not lp.Parent then conn:Disconnect(); hideAll(); return end

    hideAll()
    if not espOn then return end

    local cuePart = getCue()
    if not cuePart or not cuePart.Parent then return end

    local ok, cuePos = pcall(function() return cuePart.Position end)
    if not ok then return end

    local ok2, tr = pcall(function() return cuePart.Transparency end)
    if ok2 and tr > 0.5 then return end

    local mPos = getMousePos()
    local dir  = Vector3.new(mPos.X - cuePos.X, 0, mPos.Z - cuePos.Z)
    if dir.Magnitude < 0.1 then return end
    dir = dir.Unit

    local liveBalls = getLiveBalls()
    local segs, ghosts = simulate(cuePos, dir, liveBalls)

    local y = cuePos.Y

    for _, seg in ipairs(segs) do
        local from = Vector3.new(seg.from.X, y, seg.from.Z)
        local to   = Vector3.new(seg.to.X,   y, seg.to.Z)

        if seg.type == "cue" then
            drawMultiLine(from, to,
                CFG.COLOR_MAIN,
                CFG.COLOR_OUTER,
                CFG.TRANS_MAIN,
                CFG.TRANS_OUTER
            )
        elseif seg.type == "target" then
            if CFG.SHOW_TARGET then
                drawSingleLine(from, to, CFG.COLOR_TARGET, 0.25, "target")
            end
        elseif seg.type == "pocket" then
            if CFG.SHOW_POCKET then
                drawSingleLine(from, to, CFG.COLOR_POCKET, 0.30, "pocket")
            end
        end
    end

    for _, g in ipairs(ghosts) do
        placeGhostCircle(Vector3.new(g.pos.X, y, g.pos.Z), g.radius)
    end
end)

warn("[PoolESP v2] Loaded — T untuk toggle | 3-line neon style aktif")
