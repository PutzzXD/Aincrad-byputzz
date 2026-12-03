-- ================== EGG FARM (Break and Steal an Egg) - Rayfield UI ==================
-- Jalankan lewat executor di dalam game.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name = "Putzzdev XIT | Egg Farm",
    LoadingTitle = "Break and Steal an Egg",
    LoadingSubtitle = "by Putzzdev",
    ConfigurationSaving = {Enabled = true, FolderName = "PutzzdevXIT", FileName = "EggFarm"},
    KeySystem = false,
})

local TabEgg = Window:CreateTab("Egg Farm", 4483362458)

local EGG = {
    Zone      = "Zone1",
    HitDelay  = 0.12,   -- jeda antar pukulan
    MaxHits   = 60,     -- batas pukulan per telur sebelum pindah target
    DepositWait = 1.2,  -- lama menunggu di base
    Debug     = true,
}
local eggGen = 0
local cachedBase

local function dbg(...)
    if EGG.Debug then print("[EggFarm]", ...) end
end

local function getRoot()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid"), c
end

local function tp(pos)
    local root = getRoot()
    if root then root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
end

-- ---------- base milik kita ----------
local function findMyBase()
    if cachedBase and cachedBase.Parent then return cachedBase end
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return nil end
    local names = {string.lower(LocalPlayer.Name), string.lower(LocalPlayer.DisplayName)}
    for _, base in ipairs(plots:GetChildren()) do
        local owner = base:GetAttribute("Owner") or base:GetAttribute("OwnerId") or base:GetAttribute("UserId")
        if owner == LocalPlayer.UserId or owner == LocalPlayer.Name then
            cachedBase = base
            return base
        end
        for _, d in ipairs(base:GetDescendants()) do
            if d:IsA("TextLabel") and d.Name == "Name" then
                local t = string.lower(d.Text)
                if t == names[1] or t == names[2] or string.find(t, names[1], 1, true) then
                    cachedBase = base
                    return base
                end
            end
        end
    end
    return nil
end

local function basePos()
    local base = findMyBase()
    if not base then return nil end
    local att = base:FindFirstChild("PlaceAnimal", true)
    if att and att:IsA("Attachment") then return att.WorldPosition end
    local sp = base:FindFirstChild("SpawnPoint")
    if sp then return sp.Position end
    return base:GetPivot().Position
end

-- ---------- telur ----------
local function eggPos(m)
    local ok, cf = pcall(function() return m:GetPivot() end)
    return ok and cf.Position or nil
end

local function nearestEgg(zoneName)
    local root = getRoot()
    if not root then return nil end
    local zones = workspace:FindFirstChild("Build") and workspace.Build:FindFirstChild("ZoneBuilds")
    local zone = zones and zones:FindFirstChild(zoneName)
    local folder = zone and zone:FindFirstChild("Eggs")
    if not folder then return nil end
    local best, bestD
    for _, m in ipairs(folder:GetDescendants()) do
        -- telur = Model bernama "1: Rainbow Egg" yang punya anak "Egg"
        if m:IsA("Model") and m:FindFirstChild("Egg") and string.find(m.Name, "Egg", 1, true) then
            local p = eggPos(m)
            if p then
                local d = (p - root.Position).Magnitude
                if not bestD or d < bestD then best, bestD = m, d end
            end
        end
    end
    return best
end

-- ---------- pickaxe ----------
local function equipPickaxe()
    local _, hum, char = getRoot()
    if not hum then return nil end
    local function isPick(t) return t:IsA("Tool") and string.find(string.lower(t.Name), "pickaxe", 1, true) end
    for _, t in ipairs(char:GetChildren()) do if isPick(t) then return t end end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if isPick(t) then hum:EquipTool(t) task.wait(0.15) return t end
        end
    end
end

-- ---------- sedang membawa hewan? ----------
-- Detail mekanik belum diketahui pasti, jadi dicek beberapa cara.
local function isCarrying()
    local _, _, char = getRoot()
    if not char then return false end
    for _, k in ipairs({"Carrying", "Carried", "CarryingAnimal", "CarriedAnimal", "HasAnimal"}) do
        if char:GetAttribute(k) or LocalPlayer:GetAttribute(k) then return true end
    end
    for _, c in ipairs(char:GetChildren()) do
        if not c:IsA("Accessory") and not c:IsA("Tool") and (c:IsA("Model") or c:IsA("BasePart")) then
            local n = string.lower(c.Name)
            if string.find(n, "carr", 1, true) or string.find(n, "animal", 1, true) or string.find(n, "pet", 1, true) then
                return true
            end
        end
    end
    return false
end

-- ---------- loop utama ----------
local function farmLoop(gen)
    while eggGen == gen do
        local root, hum = getRoot()
        if not (root and hum and hum.Health > 0) then task.wait(1) continue end

        local egg = nearestEgg(EGG.Zone)
        if not egg then
            dbg("tidak ada telur di", EGG.Zone)
            task.wait(1.5)
            continue
        end

        local ep = eggPos(egg)
        local tool = equipPickaxe()
        if not tool then dbg("Pickaxe tidak ditemukan") task.wait(1.5) continue end

        tp(ep + Vector3.new(0, 0, 4))
        task.wait(0.2)

        -- pukul sampai telur hilang / kita membawa hewan / batas pukulan
        local hits = 0
        while eggGen == gen and egg.Parent and hits < EGG.MaxHits and not isCarrying() do
            local r2 = getRoot()
            if r2 and (r2.Position - ep).Magnitude > 12 then tp(ep + Vector3.new(0, 0, 4)) end
            tool = equipPickaxe() or tool
            pcall(function() tool:Activate() end)
            hits += 1
            task.wait(EGG.HitDelay)
        end
        if eggGen ~= gen then break end
        dbg("selesai memukul:", egg.Name, "hits =", hits, "carrying =", isCarrying())

        -- setor ke base
        local bp = basePos()
        if bp then
            tp(bp)
            task.wait(EGG.DepositWait)
            dbg("setor di base")
        else
            dbg("base tidak ditemukan - cek findMyBase()")
            task.wait(1)
        end
        -- loop berikutnya otomatis TP lagi ke telur terdekat
        task.wait(0.2)
    end
end

-- ---------- UI (Rayfield) ----------
TabEgg:CreateSection("Auto Farm")

local zoneList = {}
for i = 1, 15 do zoneList[i] = "Zone" .. i end

TabEgg:CreateDropdown({
    Name = "Zona",
    Options = zoneList,
    CurrentOption = {"Zone1"},
    MultipleOptions = false,
    Flag = "EggZone",
    Callback = function(opt)
        EGG.Zone = (typeof(opt) == "table" and opt[1]) or opt
    end,
})

TabEgg:CreateSlider({
    Name = "Jeda Pukulan",
    Range = {5, 100},
    Increment = 1,
    Suffix = " x0.01s",
    CurrentValue = 12,
    Flag = "EggHitDelay",
    Callback = function(v) EGG.HitDelay = v / 100 end,
})

TabEgg:CreateToggle({
    Name = "Auto Hit + Setor ke Base",
    CurrentValue = false,
    Flag = "AutoEggFarm",
    Callback = function(state)
        eggGen += 1
        if state then
            local gen = eggGen
            task.spawn(function()
                local ok, err = pcall(farmLoop, gen)
                if not ok then warn("[EggFarm] error: " .. tostring(err)) end
            end)
        end
    end,
})

TabEgg:CreateToggle({
    Name = "Debug Log (F9)",
    CurrentValue = true,
    Flag = "EggDebug",
    Callback = function(v) EGG.Debug = v end,
})

Rayfield:LoadConfiguration()
