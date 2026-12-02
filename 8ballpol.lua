-- ══════════════════════════════════════════════════════════════════════════════
-- FILE: StarterPlayerScripts/PoolESP_Predict.client.lua
-- Language: Lua | Runtime: Roblox LuaU | Side: Client
-- Pasang di: StarterPlayerScripts (LocalScript)
-- Butuh: script PoolPVP_1v1 sudah ada, Folder "PoolBalls" di Workspace
-- ══════════════════════════════════════════════════════════════════════════════

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local lp     = Players.LocalPlayer
local mouse  = lp:GetMouse()

-- ── CONFIG ────────────────────────────────────────────────────────────────────
local CFG = {
    BALL_RADIUS      = 0.35,
    MAX_BOUNCES      = 4,        -- max pantulan yang digambar
    LINE_THICKNESS   = 0.06,     -- ketebalan garis ESP
    PREDICT_LENGTH   = 60,       -- panjang max prediksi (studs)
    SHOW_GHOST       = true,     -- tampilkan ghost ball di titik impact
    SHOW_TARGET_LINE = true,     -- garis dari bola target ke pocket terdekat
    TABLE_HALF_X     = 9.8,
    TABLE_HALF_Z     = 5.1,

    -- warna per segmen
    COLOR_CUE        = Color3.fromRGB(255, 230, 0),    -- garis cue ball
    COLOR_BOUNCE1    = Color3.fromRGB(255, 140, 0),    -- pantulan 1
    COLOR_BOUNCE2    = Color3.fromRGB(255, 70,  0),    -- pantulan 2
    COLOR_BOUNCE3    = Color3.fromRGB(180, 0,   0),    -- pantulan 3+
    COLOR_GHOST      = Color3.fromRGB(100, 200, 255),  -- ghost ball
    COLOR_TARGET     = Color3.fromRGB(0,   255, 100),  -- garis target ball
    COLOR_POCKET     = Color3.fromRGB(255, 0,   180),  -- garis ke pocket
}

local POCKET_OFFSETS = {
    Vector3.new(-9.8, 0,  5.1),
    Vector3.new( 0,   0,  5.1),
    Vector3.new( 9.8, 0,  5.1),
    Vector3.new(-9.8, 0, -5.1),
    Vector3.new( 0,   0, -5.1),
    Vector3.new( 9.8, 0, -5.1),
}

-- ── HELPER: ambil posisi meja ─────────────────────────────────────────────────
local function getTableOrigin()
    local t = workspace:FindFirstChild("PoolTable")
    if t and t.PrimaryPart then
        return t:GetPrimaryPartCFrame().Position
    end
    return Vector3.new(0, 4, 0)
end

local function getPocketPositions()
    local origin = getTableOrigin()
    local list   = {}
    for _, off in ipairs(POCKET_OFFSETS) do
        table.insert(list, origin + off)
    end
    return list
end

local function nearestPocket(pos)
    local pockets = getPocketPositions()
    local best, bestDist = pockets[1], math.huge
    for _, p in ipairs(pockets) do
        local d = (Vector3.new(pos.X, p.Y, pos.Z) - p).Magnitude
        if d < bestDist then bestDist = d; best = p end
    end
    return best, bestDist
end

-- ── LINE POOL (reuse part biar ga lag) ───────────────────────────────────────
local lineFolder = workspace:FindFirstChild("ESPLines")
    or Instance.new("Folder", workspace)
lineFolder.Name = "ESPLines"

local linePool   = {}   -- semua part yang pernah dibuat
local activeLines = 0   -- berapa yang sedang dipakai

local function getLinePart()
    -- cari part yang sedang tidak dipakai
    for _, p in ipairs(linePool) do
        if p.Transparency >= 0.99 then
            p.Transparency = 0.25
            return p
        end
    end
    -- buat baru
    local p = Instance.new("Part")
    p.Name         = "ESPLine"
    p.Anchored     = true
    p.CanCollide   = false
    p.CastShadow   = false
    p.Material     = Enum.Material.Neon
    p.Size         = Vector3.new(CFG.LINE_THICKNESS, CFG.LINE_THICKNESS, 1)
    p.Transparency = 0.25
    p.Parent       = lineFolder
    table.insert(linePool, p)
    return p
end

local function hideAllLines()
    for _, p in ipairs(linePool) do
        p.Transparency = 1
    end
end

local function drawLine(from, to, color)
    local part  = getLinePart()
    local dir   = to - from
    local len   = dir.Magnitude
    if len < 0.01 then return end
    local mid   = from + dir * 0.5
    part.Size   = Vector3.new(CFG.LINE_THICKNESS, CFG.LINE_THICKNESS, len)
    part.CFrame = CFrame.new(mid, mid + dir.Unit)
    part.Color  = color
    part.Transparency = 0.25
end

-- ── GHOST BALL POOL ───────────────────────────────────────────────────────────
local ghostFolder = workspace:FindFirstChild("ESPGhosts")
    or Instance.new("Folder", workspace)
ghostFolder.Name = "ESPGhosts"

local ghostPool = {}

local function getGhostPart()
    for _, p in ipairs(ghostPool) do
        if p.Transparency >= 0.99 then
            p.Transparency = 0.55
            return p
        end
    end
    local p = Instance.new("Part")
    p.Name         = "GhostBall"
    p.Shape        = Enum.PartType.Ball
    p.Size         = Vector3.new(CFG.BALL_RADIUS*2, CFG.BALL_RADIUS*2, CFG.BALL_RADIUS*2)
    p.Anchored     = true
    p.CanCollide   = false
    p.CastShadow   = false
    p.Material     = Enum.Material.Neon
    p.Color        = CFG.COLOR_GHOST
    p.Transparency = 0.55
    p.Parent       = ghostFolder
    table.insert(ghostPool, p)
    return p
end

local function hideAllGhosts()
    for _, p in ipairs(ghostPool) do p.Transparency = 1 end
end

local function placeGhost(pos, color)
    local p = getGhostPart()
    p.Position    = pos
    p.Color       = color or CFG.COLOR_GHOST
    p.Transparency = 0.5
end

-- ── BALL PARTS ────────────────────────────────────────────────────────────────
local ballFolder = workspace:WaitForChild("PoolBalls", 10)

local function getBallPart(id)
    if not ballFolder then return nil end
    return ballFolder:FindFirstChild("Ball_" .. id)
end

local function getLiveBalls()
    -- return semua bola selain cue (id 1–15) yang tidak pocketed
    local list = {}
    if not ballFolder then return list end
    for id = 1, 15 do
        local p = ballFolder:FindFirstChild("Ball_" .. id)
        if p and p.Transparency < 0.5 then
            table.insert(list, { id=id, pos=p.Position, part=p })
        end
    end
    return list
end

-- ── RAYCAST PREDIKSI ─────────────────────────────────────────────────────────
-- Simulasi jalur cue ball:
--   1. Cek interseksi dengan setiap bola target (sphere-ray intersection)
--   2. Kalau kena → gambar garis sampai titik impact, gambar deflect
--   3. Kalau tidak kena → cek pantulan dinding
--   4. Ulangi sampai MAX_BOUNCES atau panjang habis

local function sphereRayIntersect(rayOrigin, rayDir, sphereCenter, radius)
    -- kembalikan jarak t ke titik terdekat, atau nil kalau tidak kena
    local oc = rayOrigin - sphereCenter
    local b  = oc:Dot(rayDir)
    local c  = oc:Dot(oc) - radius * radius
    local disc = b*b - c
    if disc < 0 then return nil end
    local t = -b - math.sqrt(disc)
    if t < 0.001 then
        t = -b + math.sqrt(disc)
    end
    if t < 0.001 then return nil end
    return t
end

local function bounceColor(bounceIdx)
    if bounceIdx == 0 then return CFG.COLOR_CUE
    elseif bounceIdx == 1 then return CFG.COLOR_BOUNCE1
    elseif bounceIdx == 2 then return CFG.COLOR_BOUNCE2
    else return CFG.COLOR_BOUNCE3 end
end

local function wallBounce(pos, dir, origin)
    -- kembalikan t, normalnya jika kena dinding
    local halfX = CFG.TABLE_HALF_X - CFG.BALL_RADIUS
    local halfZ = CFG.TABLE_HALF_Z - CFG.BALL_RADIUS
    local lp    = pos - origin

    local tList = {}

    -- dinding X+
    if dir.X > 0.001 then
        local t = (halfX - lp.X) / dir.X
        if t > 0.001 then table.insert(tList, {t=t, n=Vector3.new(-1,0,0)}) end
    elseif dir.X < -0.001 then
        local t = (-halfX - lp.X) / dir.X
        if t > 0.001 then table.insert(tList, {t=t, n=Vector3.new(1,0,0)}) end
    end

    -- dinding Z+
    if dir.Z > 0.001 then
        local t = (halfZ - lp.Z) / dir.Z
        if t > 0.001 then table.insert(tList, {t=t, n=Vector3.new(0,0,-1)}) end
    elseif dir.Z < -0.001 then
        local t = (-halfZ - lp.Z) / dir.Z
        if t > 0.001 then table.insert(tList, {t=t, n=Vector3.new(0,0,1)}) end
    end

    if #tList == 0 then return nil end
    table.sort(tList, function(a,b) return a.t < b.t end)
    return tList[1].t, tList[1].n
end

local function simulatePath(startPos, dir, liveBalls)
    -- return: array of {from, to, color}, array of ghostPositions, hitBall|nil
    local segments  = {}
    local ghosts    = {}
    local hitBall   = nil

    local pos      = Vector3.new(startPos.X, startPos.Y, startPos.Z)
    local d        = Vector3.new(dir.X, 0, dir.Z).Unit
    local remaining = CFG.PREDICT_LENGTH
    local origin   = getTableOrigin()
    origin = Vector3.new(origin.X, pos.Y, origin.Z)

    for bounce = 0, CFG.MAX_BOUNCES do
        if remaining < 0.1 then break end

        -- cek interseksi dengan semua bola
        local closestT    = math.huge
        local closestBall = nil
        for _, b in ipairs(liveBalls) do
            local bc = Vector3.new(b.pos.X, pos.Y, b.pos.Z)
            -- ghost ball intersection: radius cue + radius target = 2*BALL_RADIUS
            local t = sphereRayIntersect(pos, d, bc, CFG.BALL_RADIUS * 2)
            if t and t < closestT and t <= remaining then
                closestT    = t
                closestBall = b
            end
        end

        -- cek dinding
        local wallT, wallN = wallBounce(pos, d, origin)

        local color = bounceColor(bounce)

        if closestBall and closestT < (wallT or math.huge) then
            -- kena bola
            local impactPos = pos + d * closestT
            table.insert(segments, {from=pos, to=impactPos, color=color})

            -- ghost ball di titik impact
            if CFG.SHOW_GHOST then
                table.insert(ghosts, {pos=impactPos, color=CFG.COLOR_GHOST})
            end

            -- deflect: komponen normal dari cue ke target
            local bc    = Vector3.new(closestBall.pos.X, pos.Y, closestBall.pos.Z)
            local normal = (bc - impactPos).Unit
            -- cue deflect: d minus projection pada normal
            local proj  = d:Dot(normal)
            local newD  = (d - normal * proj)
            if newD.Magnitude > 0.01 then
                newD = newD.Unit
            else
                newD = d  -- edge case
            end

            -- target ball prediksi (garis lurus ke pocket terdekat)
            if CFG.SHOW_TARGET_LINE then
                local targetDir = normal  -- bola target meluncur ke arah normal
                local targetEnd = bc + targetDir * 12
                -- clamp ke dinding
                local tW, _ = wallBounce(bc, targetDir, origin)
                if tW and tW < 12 then
                    targetEnd = bc + targetDir * tW
                end
                table.insert(segments, {from=bc, to=targetEnd, color=CFG.COLOR_TARGET})

                -- garis ke pocket terdekat dari bola target
                local pocket, pDist = nearestPocket(bc)
                if pDist < 14 then
                    table.insert(segments, {
                        from  = bc,
                        to    = Vector3.new(pocket.X, pos.Y, pocket.Z),
                        color = CFG.COLOR_POCKET,
                    })
                end
            end

            hitBall   = closestBall
            pos       = impactPos
            d         = newD
            remaining = remaining - closestT
            -- setelah kena bola, lanjut gambar deflect cue
        elseif wallT and wallT <= remaining then
            -- kena dinding
            local wallHit = pos + d * wallT
            table.insert(segments, {from=pos, to=wallHit, color=color})
            if CFG.SHOW_GHOST then
                table.insert(ghosts, {pos=wallHit, color=bounceColor(bounce+1)})
            end
            -- refleksi
            local newD = d - wallN * (2 * d:Dot(wallN))
            pos        = wallHit
            d          = newD.Unit
            remaining  = remaining - wallT
        else
            -- tidak kena apa-apa, gambar sampai habis
            local endPos = pos + d * remaining
            table.insert(segments, {from=pos, to=endPos, color=color})
            break
        end
    end

    return segments, ghosts, hitBall
end

-- ── MAIN LOOP ─────────────────────────────────────────────────────────────────
local espEnabled = true

-- Toggle ESP dengan T
UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe then return end
    if inp.KeyCode == Enum.KeyCode.T then
        espEnabled = not espEnabled
        if not espEnabled then
            hideAllLines()
            hideAllGhosts()
        end
    end
end)

-- GUI kecil indikator
local sg = Instance.new("ScreenGui")
sg.Name = "PoolESPGui"; sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true; sg.Parent = lp.PlayerGui

local indicator = Instance.new("TextLabel", sg)
indicator.Size               = UDim2.new(0, 160, 0, 28)
indicator.Position           = UDim2.new(1,-168, 0, 60)
indicator.BackgroundColor3   = Color3.fromRGB(10,10,18)
indicator.BackgroundTransparency = 0.15
indicator.BorderSizePixel    = 0
indicator.Text               = "🔮 ESP: ON  [T]"
indicator.TextColor3         = Color3.fromRGB(100, 255, 160)
indicator.TextScaled         = true
indicator.Font               = Enum.Font.GothamBold
Instance.new("UICorner", indicator).CornerRadius = UDim.new(0,8)

-- info legend
local legend = Instance.new("TextLabel", sg)
legend.Size               = UDim2.new(0,160,0,80)
legend.Position           = UDim2.new(1,-168,0,94)
legend.BackgroundColor3   = Color3.fromRGB(10,10,18)
legend.BackgroundTransparency = 0.2
legend.BorderSizePixel    = 0
legend.Text               = "🟡 Jalur cue\n🟠 Pantulan\n🟢 Arah bola\n🟣 Ke pocket"
legend.TextColor3         = Color3.fromRGB(220,220,220)
legend.TextScaled         = true
legend.Font               = Enum.Font.Gotham
legend.TextXAlignment     = Enum.TextXAlignment.Left
Instance.new("UICorner", legend).CornerRadius = UDim.new(0,8)
local lpad = Instance.new("UIPadding", legend)
lpad.PaddingLeft = UDim.new(0,6)

RunService.RenderStepped:Connect(function()
    hideAllLines()
    hideAllGhosts()

    indicator.Text      = espEnabled and "🔮 ESP: ON  [T]" or "🔮 ESP: OFF [T]"
    indicator.TextColor3= espEnabled
        and Color3.fromRGB(100,255,160)
        or  Color3.fromRGB(180,60,60)

    if not espEnabled then return end

    local cuePart = getBallPart(0)
    if not cuePart or cuePart.Transparency > 0.5 then return end

    local cuePos   = cuePart.Position
    local mousePos = mouse.Hit.Position
    local dir      = Vector3.new(mousePos.X - cuePos.X, 0, mousePos.Z - cuePos.Z)
    if dir.Magnitude < 0.1 then return end
    dir = dir.Unit

    local liveBalls = getLiveBalls()
    local segments, ghosts, _ = simulatePath(cuePos, dir, liveBalls)

    for _, seg in ipairs(segments) do
        local from = Vector3.new(seg.from.X, cuePos.Y, seg.from.Z)
        local to   = Vector3.new(seg.to.X,   cuePos.Y, seg.to.Z)
        drawLine(from, to, seg.color)
    end

    for _, g in ipairs(ghosts) do
        local gpos = Vector3.new(g.pos.X, cuePos.Y, g.pos.Z)
        placeGhost(gpos, g.color)
    end
end)

warn("=== PoolESP Predict LOADED | T = toggle ===")
