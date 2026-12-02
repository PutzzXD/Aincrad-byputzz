-- ══════════════════════════════════════════════════════════════════════════════
-- PoolESP Predict — Delta Executor Compatible
-- Execute langsung di Delta, tidak perlu pasang di Studio
-- ══════════════════════════════════════════════════════════════════════════════

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera           = workspace.CurrentCamera

local lp = Players.LocalPlayer

-- ── SAFE GETMOUSE (Delta safe) ────────────────────────────────────────────────
local function getMouse()
    -- Delta support lp:GetMouse() tapi kadang perlu pcall
    local ok, m = pcall(function() return lp:GetMouse() end)
    return ok and m or nil
end
local mouse = getMouse()

-- ── CONFIG ────────────────────────────────────────────────────────────────────
local CFG = {
    BALL_RADIUS      = 0.35,
    MAX_BOUNCES      = 4,
    PREDICT_LENGTH   = 55,
    LINE_THICKNESS   = 0.07,
    SHOW_GHOST       = true,
    SHOW_TARGET_LINE = true,
    TABLE_HALF_X     = 9.8,
    TABLE_HALF_Z     = 5.1,

    COLOR_CUE     = Color3.fromRGB(255, 230, 0),
    COLOR_BOUNCE1 = Color3.fromRGB(255, 140, 0),
    COLOR_BOUNCE2 = Color3.fromRGB(255, 60,  0),
    COLOR_BOUNCE3 = Color3.fromRGB(180, 0,   0),
    COLOR_GHOST   = Color3.fromRGB(100, 200, 255),
    COLOR_TARGET  = Color3.fromRGB(0,   255, 100),
    COLOR_POCKET  = Color3.fromRGB(255, 0,   180),
}

local POCKET_OFFSETS = {
    Vector3.new(-9.8, 0,  5.1),
    Vector3.new( 0,   0,  5.1),
    Vector3.new( 9.8, 0,  5.1),
    Vector3.new(-9.8, 0, -5.1),
    Vector3.new( 0,   0, -5.1),
    Vector3.new( 9.8, 0, -5.1),
}

-- ── SAFE INSTANCE CREATE (executor safe, no parent in constructor) ────────────
local function safeNew(class)
    local ok, inst = pcall(Instance.new, class)
    return ok and inst or nil
end

local function safeProp(inst, prop, val)
    if not inst then return end
    pcall(function() inst[prop] = val end)
end

-- ── TABLE ORIGIN ──────────────────────────────────────────────────────────────
local function getTableOrigin()
    local t = workspace:FindFirstChild("PoolTable")
    if t then
        local ok, pp = pcall(function() return t.PrimaryPart end)
        if ok and pp then
            local ok2, cf = pcall(function() return t:GetPrimaryPartCFrame() end)
            if ok2 and cf then return cf.Position end
        end
        -- fallback: cari part apapun di model
        local ok3, pos = pcall(function()
            return t:GetBoundingBox()
        end)
        if ok3 and pos then return pos.Position end
    end
    return Vector3.new(0, 4, 0)
end

local function getPocketPositions()
    local origin = getTableOrigin()
    local list   = {}
    for _, off in ipairs(POCKET_OFFSETS) do
        table.insert(list, Vector3.new(
            origin.X + off.X,
            origin.Y + off.Y,
            origin.Z + off.Z
        ))
    end
    return list
end

local function nearestPocket(pos)
    local pockets  = getPocketPositions()
    local best     = pockets[1]
    local bestDist = math.huge
    for _, p in ipairs(pockets) do
        local d = math.sqrt(
            (pos.X - p.X)^2 + (pos.Z - p.Z)^2
        )
        if d < bestDist then bestDist = d; best = p end
    end
    return best, bestDist
end

-- ── BALL FOLDER ───────────────────────────────────────────────────────────────
local ballFolder = nil

local function findBallFolder()
    if ballFolder and ballFolder.Parent then return ballFolder end
    -- cari dengan beberapa nama yang mungkin
    local names = {"PoolBalls","Balls","BallFolder","GameBalls"}
    for _, name in ipairs(names) do
        local f = workspace:FindFirstChild(name)
        if f then ballFolder = f; return f end
    end
    -- fallback: scan workspace untuk Part bernama Ball_0
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:IsA("Folder") or obj:IsA("Model") then
            if obj:FindFirstChild("Ball_0") then
                ballFolder = obj
                return obj
            end
        end
    end
    return nil
end

local function getBallPart(id)
    local folder = findBallFolder()
    if not folder then return nil end
    return folder:FindFirstChild("Ball_" .. id)
end

local function getLiveBalls()
    local list   = {}
    local folder = findBallFolder()
    if not folder then return list end
    for id = 1, 15 do
        local ok, p = pcall(function()
            return folder:FindFirstChild("Ball_" .. id)
        end)
        if ok and p and p.Transparency < 0.5 then
            table.insert(list, {id=id, pos=p.Position, part=p})
        end
    end
    return list
end

-- ── LINE / GHOST POOL ─────────────────────────────────────────────────────────
local espFolder = workspace:FindFirstChild("_ESPFolder")
if espFolder then espFolder:Destroy() end
espFolder      = safeNew("Folder")
safeProp(espFolder, "Name",   "_ESPFolder")
safeProp(espFolder, "Parent", workspace)

local linePool  = {}
local ghostPool = {}

local function newLinePart()
    local p = safeNew("Part")
    if not p then return nil end
    -- set semua prop dulu sebelum parent (executor safe)
    pcall(function()
        p.Anchored        = true
        p.CanCollide      = false
        p.CastShadow      = false
        p.Material        = Enum.Material.Neon
        p.Size            = Vector3.new(CFG.LINE_THICKNESS, CFG.LINE_THICKNESS, 1)
        p.Transparency    = 1
        p.Name            = "ESPLine"
        p.Parent          = espFolder
    end)
    return p
end

local function newGhostPart()
    local p = safeNew("Part")
    if not p then return nil end
    pcall(function()
        p.Shape           = Enum.PartType.Ball
        p.Size            = Vector3.new(
            CFG.BALL_RADIUS*2,
            CFG.BALL_RADIUS*2,
            CFG.BALL_RADIUS*2
        )
        p.Anchored        = true
        p.CanCollide      = false
        p.CastShadow      = false
        p.Material        = Enum.Material.Neon
        p.Transparency    = 1
        p.Name            = "ESPGhost"
        p.Parent          = espFolder
    end)
    return p
end

local function getLine()
    for _, p in ipairs(linePool) do
        if p and p.Parent and p.Transparency >= 0.95 then
            pcall(function() p.Transparency = 0.25 end)
            return p
        end
    end
    local p = newLinePart()
    if p then table.insert(linePool, p) end
    return p
end

local function getGhost()
    for _, p in ipairs(ghostPool) do
        if p and p.Parent and p.Transparency >= 0.95 then
            pcall(function() p.Transparency = 0.5 end)
            return p
        end
    end
    local p = newGhostPart()
    if p then table.insert(ghostPool, p) end
    return p
end

local function hideAll()
    for _, p in ipairs(linePool)  do pcall(function() p.Transparency = 1 end) end
    for _, p in ipairs(ghostPool) do pcall(function() p.Transparency = 1 end) end
end

local function drawLine(from, to, color)
    local p = getLine()
    if not p then return end
    local dir = to - from
    local len = dir.Magnitude
    if len < 0.05 then return end
    pcall(function()
        p.Color       = color
        p.Size        = Vector3.new(CFG.LINE_THICKNESS, CFG.LINE_THICKNESS, len)
        p.CFrame      = CFrame.new(from + dir*0.5, from + dir)
        p.Transparency = 0.25
    end)
end

local function placeGhost(pos, color)
    local p = getGhost()
    if not p then return end
    pcall(function()
        p.Color       = color or CFG.COLOR_GHOST
        p.Position    = pos
        p.Transparency = 0.5
    end)
end

-- ── PHYSICS HELPERS ───────────────────────────────────────────────────────────
local function sphereRayIntersect(ro, rd, sc, r)
    local oc   = ro - sc
    local b    = oc:Dot(rd)
    local c    = oc:Dot(oc) - r*r
    local disc = b*b - c
    if disc < 0 then return nil end
    local sq = math.sqrt(disc)
    local t  = -b - sq
    if t < 0.001 then t = -b + sq end
    if t < 0.001 then return nil end
    return t
end

local function wallBounce(pos, dir, origin)
    local halfX = CFG.TABLE_HALF_X - CFG.BALL_RADIUS
    local halfZ = CFG.TABLE_HALF_Z - CFG.BALL_RADIUS
    local lx    = pos.X - origin.X
    local lz    = pos.Z - origin.Z
    local hits  = {}

    if dir.X >  0.001 then
        table.insert(hits, {t=( halfX-lx)/dir.X, n=Vector3.new(-1,0,0)})
    elseif dir.X < -0.001 then
        table.insert(hits, {t=(-halfX-lx)/dir.X, n=Vector3.new( 1,0,0)})
    end
    if dir.Z >  0.001 then
        table.insert(hits, {t=( halfZ-lz)/dir.Z, n=Vector3.new(0,0,-1)})
    elseif dir.Z < -0.001 then
        table.insert(hits, {t=(-halfZ-lz)/dir.Z, n=Vector3.new(0,0, 1)})
    end

    if #hits == 0 then return nil, nil end
    table.sort(hits, function(a,b) return a.t < b.t end)
    local h = hits[1]
    if h.t < 0.001 then return nil, nil end
    return h.t, h.n
end

local function bounceColor(i)
    if i == 0 then return CFG.COLOR_CUE
    elseif i == 1 then return CFG.COLOR_BOUNCE1
    elseif i == 2 then return CFG.COLOR_BOUNCE2
    else return CFG.COLOR_BOUNCE3 end
end

local function simulatePath(startPos, dir, liveBalls)
    local segs     = {}
    local ghosts   = {}
    local pos      = Vector3.new(startPos.X, startPos.Y, startPos.Z)
    local d        = Vector3.new(dir.X, 0, dir.Z)
    if d.Magnitude < 0.001 then return segs, ghosts end
    d = d.Unit

    local origin   = getTableOrigin()
    local flatOrigin = Vector3.new(origin.X, pos.Y, origin.Z)
    local remaining  = CFG.PREDICT_LENGTH

    for bounce = 0, CFG.MAX_BOUNCES do
        if remaining < 0.1 then break end

        local closestT    = math.huge
        local closestBall = nil

        for _, b in ipairs(liveBalls) do
            local bc = Vector3.new(b.pos.X, pos.Y, b.pos.Z)
            local t  = sphereRayIntersect(pos, d, bc, CFG.BALL_RADIUS * 2)
            if t and t > 0.001 and t < closestT and t <= remaining then
                closestT    = t
                closestBall = b
            end
        end

        local wallT, wallN = wallBounce(pos, d, flatOrigin)
        local color = bounceColor(bounce)

        if closestBall and closestT < (wallT or math.huge) then
            local impact = pos + d * closestT
            table.insert(segs, {from=pos, to=impact, color=color})

            if CFG.SHOW_GHOST then
                table.insert(ghosts, {pos=impact, color=CFG.COLOR_GHOST})
            end

            local bc     = Vector3.new(closestBall.pos.X, pos.Y, closestBall.pos.Z)
            local normal = (bc - impact)
            if normal.Magnitude < 0.001 then break end
            normal = normal.Unit

            -- cue deflect
            local newD = d - normal * d:Dot(normal)
            if newD.Magnitude < 0.01 then break end
            newD = newD.Unit

            -- target ball path
            if CFG.SHOW_TARGET_LINE then
                local tEnd = bc + normal * 12
                local tW, _ = wallBounce(bc, normal, flatOrigin)
                if tW and tW < 12 then tEnd = bc + normal * tW end
                table.insert(segs, {from=bc, to=tEnd, color=CFG.COLOR_TARGET})

                local pocket, pDist = nearestPocket(bc)
                if pDist < 15 then
                    local pFlat = Vector3.new(pocket.X, pos.Y, pocket.Z)
                    table.insert(segs, {from=bc, to=pFlat, color=CFG.COLOR_POCKET})
                end
            end

            pos       = impact
            d         = newD
            remaining = remaining - closestT

        elseif wallT and wallT > 0.001 and wallT <= remaining then
            local wallHit = pos + d * wallT
            table.insert(segs, {from=pos, to=wallHit, color=color})
            if CFG.SHOW_GHOST then
                table.insert(ghosts, {pos=wallHit, color=bounceColor(bounce+1)})
            end
            local reflN = wallN
            local newD  = d - reflN * (2 * d:Dot(reflN))
            if newD.Magnitude < 0.01 then break end
            pos       = wallHit
            d         = newD.Unit
            remaining = remaining - wallT
        else
            local endPos = pos + d * remaining
            table.insert(segs, {from=pos, to=endPos, color=color})
            break
        end
    end

    return segs, ghosts
end

-- ── MOUSE POSITION FALLBACK (kalau GetMouse() fail di Delta) ─────────────────
local function getMouseHitPos()
    -- coba mouse.Hit dulu
    if mouse then
        local ok, pos = pcall(function() return mouse.Hit.Position end)
        if ok and pos then return pos end
    end
    -- fallback: raycast dari camera ke tengah layar
    local ok2, ray = pcall(function()
        local vp   = Camera.ViewportSize
        return Camera:ScreenPointToRay(vp.X/2, vp.Y/2)
    end)
    if ok2 and ray then
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {espFolder}
        local result = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
        if result then return result.Position end
        return ray.Origin + ray.Direction * 50
    end
    return Vector3.new(0,4,0)
end

-- ── GUI ───────────────────────────────────────────────────────────────────────
local sg = lp:FindFirstChild("PlayerGui")
    and lp.PlayerGui:FindFirstChild("PoolESPGui")
if sg then sg:Destroy() end

local ok_sg, newSg = pcall(function()
    local s = Instance.new("ScreenGui")
    s.Name           = "PoolESPGui"
    s.ResetOnSpawn   = false
    s.IgnoreGuiInset = true
    s.Parent         = lp.PlayerGui
    return s
end)

if ok_sg and newSg then
    pcall(function()
        local indicator = Instance.new("TextLabel")
        indicator.Name               = "ESPStatus"
        indicator.Size               = UDim2.new(0,180,0,30)
        indicator.Position           = UDim2.new(1,-188,0,60)
        indicator.BackgroundColor3   = Color3.fromRGB(8,8,16)
        indicator.BackgroundTransparency = 0.1
        indicator.BorderSizePixel    = 0
        indicator.Text               = "🔮 ESP Predict: ON  [T]"
        indicator.TextColor3         = Color3.fromRGB(100,255,160)
        indicator.TextScaled         = true
        indicator.Font               = Enum.Font.GothamBold
        indicator.Parent             = newSg
        Instance.new("UICorner", indicator).CornerRadius = UDim.new(0,8)

        local legend = Instance.new("TextLabel")
        legend.Size               = UDim2.new(0,180,0,88)
        legend.Position           = UDim2.new(1,-188,0,96)
        legend.BackgroundColor3   = Color3.fromRGB(8,8,16)
        legend.BackgroundTransparency = 0.15
        legend.BorderSizePixel    = 0
        legend.Text               = "🟡 Jalur cue\n🟠 Pantulan 1\n🔴 Pantulan 2+\n🟢 Arah bola\n🟣 Ke pocket"
        legend.TextColor3         = Color3.fromRGB(210,210,210)
        legend.TextScaled         = true
        legend.Font               = Enum.Font.Gotham
        legend.TextXAlignment     = Enum.TextXAlignment.Left
        legend.Parent             = newSg
        Instance.new("UICorner", legend).CornerRadius = UDim.new(0,8)
        Instance.new("UIPadding", legend).PaddingLeft = UDim.new(0,6)
    end)
end

-- ── TOGGLE ────────────────────────────────────────────────────────────────────
local espEnabled = true

pcall(function()
    UserInputService.InputBegan:Connect(function(inp, gpe)
        if gpe then return end
        if inp.KeyCode == Enum.KeyCode.T then
            espEnabled = not espEnabled
            if not espEnabled then hideAll() end
            -- update label
            if ok_sg and newSg then
                local lbl = newSg:FindFirstChild("ESPStatus")
                if lbl then
                    lbl.Text      = espEnabled
                        and "🔮 ESP Predict: ON  [T]"
                        or  "🔮 ESP Predict: OFF [T]"
                    lbl.TextColor3 = espEnabled
                        and Color3.fromRGB(100,255,160)
                        or  Color3.fromRGB(200,60,60)
                end
            end
        end
    end)
end)

-- ── MAIN LOOP ─────────────────────────────────────────────────────────────────
-- Pakai Heartbeat bukan RenderStepped (lebih reliable di executor)
local conn
conn = RunService.Heartbeat:Connect(function()
    -- safety: kalau player leave, disconnect
    if not lp or not lp.Parent then
        conn:Disconnect()
        hideAll()
        return
    end

    hideAll()
    if not espEnabled then return end

    -- ambil cue ball
    local cuePart = getBallPart(0)
    if not cuePart or not cuePart.Parent then return end

    local ok_cue, cuePos = pcall(function() return cuePart.Position end)
    if not ok_cue then return end

    -- cek transparency (kalau pocketed)
    local ok_tr, tr = pcall(function() return cuePart.Transparency end)
    if ok_tr and tr > 0.5 then return end

    -- arah tembak dari mouse
    local mousePos = getMouseHitPos()
    local dir = Vector3.new(
        mousePos.X - cuePos.X,
        0,
        mousePos.Z - cuePos.Z
    )
    if dir.Magnitude < 0.1 then return end
    dir = dir.Unit

    local liveBalls = getLiveBalls()
    local segs, ghosts = simulatePath(cuePos, dir, liveBalls)

    local y = cuePos.Y
    for _, seg in ipairs(segs) do
        local from = Vector3.new(seg.from.X, y, seg.from.Z)
        local to   = Vector3.new(seg.to.X,   y, seg.to.Z)
        drawLine(from, to, seg.color)
    end

    for _, g in ipairs(ghosts) do
        placeGhost(Vector3.new(g.pos.X, y, g.pos.Z), g.color)
    end
end)

warn("[PoolESP] Loaded — T untuk toggle ON/OFF")
