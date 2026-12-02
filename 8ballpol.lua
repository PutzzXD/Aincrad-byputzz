-- Duel 8 Bola (Latihan Melawan Komputer): ESP angka bola + garis prediksi
-- Data dari scan: bola = Workspace.PoolScene3D.Balls.Ball0..Ball15 (Ball0 = bola putih)
--                  stik  = Workspace.PoolScene3D.CueStick

local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = workspace.CurrentCamera end)

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local S = { Numbers = true, Line = true, BallR = 1.2 }  -- jarak antar bola di rack = 2.4 -> radius 1.2

-- ================== DRAWING ==================
local texts, lines = {}, {}
local function newLine(color, thick)
    local l = Drawing.new("Line")
    l.Color = color; l.Thickness = thick; l.Visible = false
    return l
end
lines.cue   = newLine(Color3.fromRGB(255, 255, 255), 2)   -- jalur bola putih
lines.obj   = newLine(Color3.fromRGB(0, 255, 0), 2)       -- arah bola yang kena
lines.after = newLine(Color3.fromRGB(255, 200, 0), 1.5)   -- arah bola putih setelah kena

local function getText(ball)
    local t = texts[ball]
    if not t then
        t = Drawing.new("Text")
        t.Size = 16; t.Center = true; t.Outline = true; t.Visible = false
        texts[ball] = t
    end
    return t
end

local function numColor(n)
    if n == 0 then return Color3.fromRGB(255, 255, 255) end
    if n == 8 then return Color3.fromRGB(170, 170, 170) end
    if n <= 7 then return Color3.fromRGB(255, 170, 0) end   -- solid
    return Color3.fromRGB(0, 220, 255)                      -- stripe
end

local function toScreen(pos)
    local v, on = Camera:WorldToViewportPoint(pos)
    return Vector2.new(v.X, v.Y), on and v.Z > 0
end

local function drawLine(l, a, b)
    local sa, oa = toScreen(a)
    local sb, ob = toScreen(b)
    if oa and ob then
        l.From, l.To, l.Visible = sa, sb, true
    else
        l.Visible = false
    end
end

-- ================== DATA GAME ==================
local function getBalls()
    local scene = workspace:FindFirstChild("PoolScene3D")
    local folder = scene and scene:FindFirstChild("Balls")
    return scene, folder
end

local function ballNumber(inst)
    return tonumber(inst.Name:match("^Ball(%d+)$"))
end

-- arah stik: dari ujung terjauh (pangkal) ke ujung terdekat bola putih (tip), diratakan ke bidang meja
local function getAimDir(scene, cuePos)
    local cue = scene:FindFirstChild("CueStick")
    if not cue then return nil end
    local near, far, nd, fd = nil, nil, math.huge, -1
    for _, p in ipairs(cue:GetDescendants()) do
        if p:IsA("BasePart") then
            local d = (p.Position - cuePos).Magnitude
            if d < nd then nd, near = d, p.Position end
            if d > fd then fd, far = d, p.Position end
        end
    end
    if not near or not far or (near - far).Magnitude < 5 then return nil end
    local dir = near - far
    dir = Vector3.new(dir.X, 0, dir.Z)
    if dir.Magnitude < 0.01 then return nil end
    return dir.Unit
end

-- bola pertama yang kena sepanjang arah d dari titik P (tabrakan lingkaran: jarak pusat = 2r)
local function firstHit(P, d, balls, r)
    local best, bestT, bestQ = nil, math.huge, nil
    for _, b in ipairs(balls:GetChildren()) do
        local n = b:IsA("BasePart") and ballNumber(b)
        if n and n ~= 0 and b.Transparency < 1 then
            local Q = Vector3.new(b.Position.X, P.Y, b.Position.Z)
            local v = Q - P
            local proj = v:Dot(d)
            if proj > 0 then
                local perp2 = v:Dot(v) - proj * proj
                local R2 = (2 * r) * (2 * r)
                if perp2 < R2 then
                    local t = proj - math.sqrt(R2 - perp2)
                    if t > 0 and t < bestT then best, bestT, bestQ = b, t, Q end
                end
            end
        end
    end
    return best, bestT, bestQ
end

-- ================== RENDER ==================
RunService.RenderStepped:Connect(function()
    local scene, balls = getBalls()
    for _, l in pairs(lines) do l.Visible = false end

    if not balls then
        for _, t in pairs(texts) do t.Visible = false end
        return
    end

    -- ESP angka
    local seen = {}
    for _, b in ipairs(balls:GetChildren()) do
        local n = b:IsA("BasePart") and ballNumber(b)
        if n then
            seen[b] = true
            local t = getText(b)
            if S.Numbers and b.Transparency < 1 then
                local sp, on = toScreen(b.Position + Vector3.new(0, S.BallR + 0.8, 0))
                if on then
                    t.Text = (n == 0) and "C" or tostring(n)
                    t.Color = numColor(n)
                    t.Position = sp
                    t.Visible = true
                else
                    t.Visible = false
                end
            else
                t.Visible = false
            end
        end
    end
    for b, t in pairs(texts) do
        if not seen[b] then t.Visible = false end
    end

    -- garis prediksi
    if S.Line then
        local cueBall = balls:FindFirstChild("Ball0")
        if cueBall and cueBall:IsA("BasePart") and cueBall.Transparency < 1 then
            local P = cueBall.Position
            local d = getAimDir(scene, P)
            if d then
                local hitBall, t, Q = firstHit(P, d, balls, S.BallR)
                if hitBall then
                    local H = P + d * t                        -- posisi bola putih saat menyentuh
                    drawLine(lines.cue, P, H)
                    local n = (Q - H)
                    n = Vector3.new(n.X, 0, n.Z).Unit          -- arah bola yang tersentuh
                    drawLine(lines.obj, Q, Q + n * 18)
                    local tang = d - n * d:Dot(n)              -- arah bola putih setelah kena
                    if tang.Magnitude > 0.05 then
                        drawLine(lines.after, H, H + tang.Unit * 8)
                    end
                else
                    drawLine(lines.cue, P, P + d * 60)         -- tidak kena bola
                end
            end
        end
    end
end)

-- ================== UI ==================
local Window = Rayfield:CreateWindow({
    Name = "Duel 8 Bola",
    LoadingTitle = "Duel 8 Bola",
    LoadingSubtitle = "ESP + Garis Prediksi",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false,
})
local Tab = Window:CreateTab("Pool", 4483362458)
Tab:CreateToggle({ Name = "ESP Angka Bola", CurrentValue = true, Callback = function(v) S.Numbers = v end })
Tab:CreateToggle({ Name = "Garis Prediksi", CurrentValue = true, Callback = function(v) S.Line = v end })
Tab:CreateSlider({ Name = "Radius bola (kalau garis meleset)", Range = { 5, 30 }, Increment = 1, CurrentValue = 12,
    Callback = function(v) S.BallR = v / 10 end })
