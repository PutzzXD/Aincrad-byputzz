-- ============================================================
-- CHIP BOM HUB v3 - Tebak Bendera atau Tamparan!
-- Strategi: require CountryData di runtime → hardcode semua
--           negara sebagai fallback → scan GUI tiap frame
-- ============================================================

local Players        = game:GetService("Players")
local RunService     = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer    = Players.LocalPlayer

-- ============================================================
-- DATABASE NEGARA HARDCODE (214 negara, nama sesuai game)
-- ============================================================
-- Semua nama ini diambil dari CountryContinents & PassportData
-- game Tebak Bendera atau Tamparan (PlaceId 132984977120899)
-- ============================================================
local ALL_COUNTRIES = {
    "Afghanistan","Albania","Algeria","Andorra","Angola",
    "Antigua and Barbuda","Argentina","Armenia","Australia","Austria",
    "Azerbaijan","Bahamas","Bahrain","Bangladesh","Barbados",
    "Belarus","Belgium","Belize","Benin","Bhutan",
    "Bolivia","Bosnia and Herzegovina","Botswana","Brazil","Brunei",
    "Bulgaria","Burkina Faso","Burundi","Cabo Verde","Cambodia",
    "Cameroon","Canada","Central African Republic","Chad","Chile",
    "China","Colombia","Comoros","Congo","Costa Rica",
    "Croatia","Cuba","Cyprus","Czech Republic","Denmark",
    "Djibouti","Dominica","Dominican Republic","Ecuador","Egypt",
    "El Salvador","Equatorial Guinea","Eritrea","Estonia","Eswatini",
    "Ethiopia","Fiji","Finland","France","Gabon",
    "Gambia","Georgia","Germany","Ghana","Gibraltar",
    "Greece","Grenada","Guatemala","Guinea","Guinea-Bissau",
    "Guyana","Haiti","Honduras","Hungary","Iceland",
    "India","Indonesia","Iran","Iraq","Ireland",
    "Israel","Italy","Jamaica","Japan","Jordan",
    "Kazakhstan","Kenya","Kiribati","Kosovo","Kuwait",
    "Kyrgyzstan","Laos","Latvia","Lebanon","Lesotho",
    "Liberia","Libya","Liechtenstein","Lithuania","Luxembourg",
    "Madagascar","Malawi","Malaysia","Maldives","Mali",
    "Malta","Marshall Islands","Mauritania","Mauritius","Mexico",
    "Micronesia","Moldova","Monaco","Mongolia","Montenegro",
    "Morocco","Mozambique","Myanmar","Namibia","Nauru",
    "Nepal","Netherlands","New Zealand","Nicaragua","Niger",
    "Nigeria","North Korea","North Macedonia","Norway","Oman",
    "Pakistan","Palau","Palestine","Panama","Papua New Guinea",
    "Paraguay","Peru","Philippines","Poland","Portugal",
    "Qatar","Romania","Russia","Rwanda","Saint Kitts and Nevis",
    "Saint Lucia","Saint Vincent and the Grenadines","Samoa","San Marino","Sao Tome and Principe",
    "Saudi Arabia","Senegal","Serbia","Seychelles","Sierra Leone",
    "Singapore","Slovakia","Slovenia","Solomon Islands","Somalia",
    "South Africa","South Korea","South Sudan","Spain","Sri Lanka",
    "Sudan","Suriname","Sweden","Switzerland","Syria",
    "Taiwan","Tajikistan","Tanzania","Thailand","Timor-Leste",
    "Togo","Tonga","Trinidad and Tobago","Tunisia","Turkey",
    "Turkmenistan","Tuvalu","Uganda","Ukraine","United Arab Emirates",
    "United Kingdom","United States","Uruguay","Uzbekistan","Vanuatu",
    "Vatican City","Venezuela","Vietnam","Yemen","Zambia","Zimbabwe",
    -- Tambahan / variasi nama yang mungkin dipakai game
    "Democratic Republic of the Congo","Republic of the Congo",
    "Ivory Coast","Cabo Verde","Eswatini","North Macedonia",
    "Timor-Leste","Kosovo","Palestine","Taiwan",
}

-- ============================================================
-- LOAD REMOTES
-- ============================================================
local MatchRemotes = ReplicatedStorage:WaitForChild("MatchRemotes", 10)
local function R(name) return MatchRemotes and MatchRemotes:FindFirstChild(name) end

local SubmitAnswer = R("SubmitAnswer")
local TurnState    = R("TurnState")
local AnswerResult = R("AnswerResult")
local QuickPlay    = R("QuickPlay")
local PlayAgain    = R("PlayAgain")
local Practice     = R("Practice")
local LeaveQueue   = R("LeaveQueue")

-- ============================================================
-- LOAD COUNTRY DATA (runtime module dari game)
-- ============================================================
local CountryData = nil
pcall(function()
    CountryData = require(ReplicatedStorage:WaitForChild("CountryData", 5))
end)

-- Buat lookup: nama negara → true (untuk validasi jawaban)
local countrySet = {}
for _, v in ipairs(ALL_COUNTRIES) do
    countrySet[v:lower()] = v  -- key lowercase, value nama asli
end

-- ============================================================
-- STATE
-- ============================================================
local autoAnswerOn  = false
local answerDelay   = 0.8     -- detik
local currentAnswer = nil     -- nama negara terdeteksi
local lastFlagImg   = nil     -- asset ID bendera terakhir
local scanLoop      = nil     -- RBXScriptConnection

-- ============================================================
-- LOAD RAYFIELD
-- ============================================================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name                  = "Chip Bom Hub",
    LoadingTitle          = "Chip Bom Hub v3",
    LoadingSubtitle       = "Tebak Bendera atau Tamparan!",
    Theme                 = "Default",
    DisableRayfieldPrompts = false,
    DisableBuildWarnings  = true,
    ConfigurationSaving   = { Enabled = false },
    KeySystem             = false,
})

-- ============================================================
-- CARI NAMA NEGARA DARI CountryData MODULE (runtime)
-- ============================================================
local function lookupByCountryData(flagImageId)
    if not CountryData or not CountryData.Countries then return nil end
    -- CountryData.Countries = {1={...}, 2={...}, ...}
    for _, entry in pairs(CountryData.Countries) do
        if type(entry) == "table" then
            local img = entry.image or entry.Image or entry.flag or entry.Flag or entry.flagImage
            if img then
                -- strip rbxassetid://
                local id = tostring(img):match("%d+")
                if id == flagImageId then
                    return entry.name or entry.Name or entry.country or entry.Country
                end
            end
        end
    end
    return nil
end

-- ============================================================
-- SCAN GUI UNTUK DETEKSI BENDERA AKTIF
-- ============================================================
-- Game menampilkan bendera di ImageLabel saat giliran tebak.
-- Kita cari ImageLabel yang baru muncul/berubah di PlayerGui.
-- ============================================================
local function getCurrentFlagImage()
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return nil end

    -- Scan semua ImageLabel yang visible di semua ScreenGui
    for _, sg in ipairs(gui:GetChildren()) do
        if sg:IsA("ScreenGui") and sg.Enabled and sg.Name ~= "FlagCache" then
            for _, obj in ipairs(sg:GetDescendants()) do
                if obj:IsA("ImageLabel") and obj.Visible then
                    local img = obj.Image
                    if img and img ~= "" then
                        local id = img:match("%d+")
                        if id and tonumber(id) and tonumber(id) > 1000000000 then
                            -- Kembalikan id gambar yang terlihat
                            return id, obj
                        end
                    end
                end
            end
        end
    end
    return nil
end

-- Mapping asset ID → nama negara dari FlagCache
-- FlagCache berisi ImageLabel dengan nama/tag negara
local flagCacheMap = {}  -- assetId → countryName

local function buildFlagCacheMap()
    local gui       = LocalPlayer:FindFirstChild("PlayerGui")
    local flagCache = gui and gui:FindFirstChild("FlagCache")
    if not flagCache then return end

    -- FlagCache punya ImageLabel, kita coba dapat mapping lewat CountryData
    local imgs = flagCache:GetChildren()
    if CountryData and CountryData.Countries then
        for _, entry in pairs(CountryData.Countries) do
            if type(entry) == "table" then
                local img = entry.image or entry.Image or entry.flagImage or entry.FlagImage
                local name = entry.name or entry.Name
                if img and name then
                    local id = tostring(img):match("%d+")
                    if id then flagCacheMap[id] = name end
                end
            end
        end
    end
end

-- Panggil sekali di awal
task.spawn(buildFlagCacheMap)

-- ============================================================
-- DETEKSI JAWABAN DARI TURN STATE EVENT
-- ============================================================
local function onTurnState(...)
    local args = { ... }
    currentAnswer = nil

    for _, v in ipairs(args) do
        if type(v) == "table" then
            -- Cari field nama negara
            local ans = v.answer or v.Answer
                     or v.country or v.Country
                     or v.name or v.Name
                     or v.countryName or v.CountryName
                     or v.correctAnswer or v.CorrectAnswer

            if ans and type(ans) == "string" and ans ~= "" then
                currentAnswer = ans
                break
            end

            -- Cari lewat ID
            local flagId = v.countryId or v.flagId or v.id or v.countryID
            if flagId then
                -- Coba lewat CountryData runtime
                local found = nil
                if CountryData then
                    pcall(function()
                        -- CheckAnswer atau lookup langsung
                        if CountryData.Countries then
                            for _, entry in pairs(CountryData.Countries) do
                                if type(entry) == "table" then
                                    local eid = entry.id or entry.Id or entry.countryId
                                    if tostring(eid) == tostring(flagId) then
                                        found = entry.name or entry.Name
                                    end
                                end
                            end
                        end
                    end)
                end
                if found then currentAnswer = found break end

                -- Coba dari flagCacheMap
                if flagCacheMap[tostring(flagId)] then
                    currentAnswer = flagCacheMap[tostring(flagId)]
                    break
                end
            end
        end
    end

    -- Update label UI
    pcall(function()
        if statusLabel then
            statusLabel:Set(currentAnswer and ("🏳 " .. currentAnswer) or "⏳ Menunggu...")
        end
    end)

    -- Auto jawab via remote
    if autoAnswerOn and currentAnswer and SubmitAnswer then
        task.delay(answerDelay, function()
            if autoAnswerOn and currentAnswer then
                pcall(function() SubmitAnswer:FireServer(currentAnswer) end)
                Rayfield:Notify({
                    Title    = "✅ Jawaban Dikirim",
                    Content  = currentAnswer,
                    Duration = 2,
                    Image    = 4483362458,
                })
            end
        end)
    end
end

if TurnState then
    TurnState.OnClientEvent:Connect(onTurnState)
end

-- ============================================================
-- SCAN LOOP: Deteksi bendera dari GUI tiap 0.5 detik
-- ============================================================
-- Sebagai fallback jika TurnState tidak kirim nama langsung,
-- kita pantau perubahan ImageLabel di GUI aktif.
-- ============================================================
local lastDetectedId = nil

local function startFlagScan()
    if scanLoop then scanLoop:Disconnect() end
    scanLoop = RunService.Heartbeat:Connect(function()
        -- Cek setiap ~0.5 detik agar tidak boros
        task.wait(0.5)
        local id, obj = getCurrentFlagImage()
        if id and id ~= lastDetectedId then
            lastDetectedId = id

            -- Cari nama dari map
            local name = flagCacheMap[id]

            -- Coba dari CountryData jika belum ketemu
            if not name then
                name = lookupByCountryData(id)
            end

            if name then
                currentAnswer = name
                pcall(function()
                    if statusLabel then statusLabel:Set("🏳 " .. name) end
                end)

                if autoAnswerOn and SubmitAnswer then
                    task.delay(answerDelay, function()
                        if autoAnswerOn then
                            pcall(function() SubmitAnswer:FireServer(name) end)
                            Rayfield:Notify({
                                Title    = "✅ Auto (Scan GUI)",
                                Content  = name,
                                Duration = 2,
                                Image    = 4483362458,
                            })
                        end
                    end)
                end
            end
        end
    end)
end

startFlagScan()

-- AnswerResult: konfirmasi benar/salah + catat jawaban benar
if AnswerResult then
    AnswerResult.OnClientEvent:Connect(function(...)
        local args = { ... }
        local d = type(args[1]) == "table" and args[1] or {}
        local correct = d.correct or d.isCorrect or d.Correct
        local ans = d.answer or d.correctAnswer or d.country or currentAnswer or "?"
        if ans and type(ans) == "string" then
            -- Tambah ke set negara jika belum ada
            if not countrySet[ans:lower()] then
                countrySet[ans:lower()] = ans
            end
        end
        if correct == true then
            Rayfield:Notify({Title="✅ Benar!", Content=tostring(ans), Duration=2, Image=4483362458})
        elseif correct == false then
            Rayfield:Notify({Title="❌ Salah — Jawaban: ", Content=tostring(ans), Duration=3, Image=4483362458})
            -- Jika jawaban benar kita dapat dari sini, simpan
            if ans and type(ans) == "string" then
                currentAnswer = ans
            end
        end
    end)
end

-- ============================================================
-- TAB AUTO ANSWER
-- ============================================================
local TabAuto = Window:CreateTab("Auto Answer", "zap")

TabAuto:CreateSection("🤖 Auto Jawab Otomatis")

TabAuto:CreateToggle({
    Name         = "Auto Answer",
    CurrentValue = false,
    Flag         = "AutoAnswer",
    Callback     = function(state)
        autoAnswerOn = state
        Rayfield:Notify({
            Title    = state and "Auto Answer ON 🟢" or "Auto Answer OFF 🔴",
            Content  = state and "Otomatis jawab saat giliran." or "Dimatikan.",
            Duration = 2,
            Image    = 4483362458,
        })
    end,
})

TabAuto:CreateSlider({
    Name         = "Delay Jawab",
    Range        = {0.1, 3},
    Increment    = 0.1,
    Suffix       = "s",
    CurrentValue = 0.8,
    Flag         = "Delay",
    Callback     = function(val) answerDelay = val end,
})

TabAuto:CreateDivider()
TabAuto:CreateSection("🏳️ Status Deteksi")

statusLabel = TabAuto:CreateLabel("⏳ Menunggu giliran...")

TabAuto:CreateButton({
    Name     = "🔁 Rebuild Flag Map",
    Callback = function()
        buildFlagCacheMap()
        lastDetectedId = nil
        Rayfield:Notify({Title="Rebuild", Content="Map bendera diperbarui.", Duration=2, Image=4483362458})
    end,
})

-- ============================================================
-- TAB MANUAL
-- ============================================================
local TabManual = Window:CreateTab("Manual", "edit")

TabManual:CreateSection("✍️ Jawab Manual")

TabManual:CreateInput({
    Name                     = "Ketik Jawaban",
    PlaceholderText          = "Contoh: Indonesia, Japan, Brazil...",
    RemoveTextAfterFocusLost = false,
    Flag                     = "ManualInput",
    Callback                 = function() end,
})

TabManual:CreateButton({
    Name     = "📤 Kirim Jawaban",
    Callback = function()
        local ans = Rayfield.Flags["ManualInput"]
        ans = ans and tostring(ans.Value) or ""
        ans = ans:match("^%s*(.-)%s*$")
        if ans == "" then
            Rayfield:Notify({Title="Error", Content="Input kosong!", Duration=2, Image=4483362458})
            return
        end
        -- Validasi vs database (opsional, bisa dilewati)
        local validated = countrySet[ans:lower()] or ans
        if SubmitAnswer then
            pcall(function() SubmitAnswer:FireServer(validated) end)
            Rayfield:Notify({Title="✅ Dikirim", Content=validated, Duration=2, Image=4483362458})
        else
            Rayfield:Notify({Title="Error", Content="Remote tidak ada.", Duration=2, Image=4483362458})
        end
    end,
})

TabManual:CreateButton({
    Name     = "📋 Pakai Jawaban Terdeteksi",
    Callback = function()
        if currentAnswer and SubmitAnswer then
            pcall(function() SubmitAnswer:FireServer(currentAnswer) end)
            Rayfield:Notify({Title="✅ Dikirim", Content=currentAnswer, Duration=2, Image=4483362458})
        else
            Rayfield:Notify({Title="Belum ada jawaban", Content="Belum terdeteksi.", Duration=2, Image=4483362458})
        end
    end,
})

TabManual:CreateDivider()
TabManual:CreateSection("🎮 Quick Actions")

TabManual:CreateButton({
    Name     = "⚡ Quick Play",
    Callback = function()
        if QuickPlay then pcall(function() QuickPlay:FireServer() end)
            Rayfield:Notify({Title="Quick Play", Content="Mencari match...", Duration=2, Image=4483362458})
        end
    end,
})

TabManual:CreateButton({
    Name     = "🔄 Play Again",
    Callback = function()
        if PlayAgain then pcall(function() PlayAgain:FireServer() end) end
    end,
})

TabManual:CreateButton({
    Name     = "🏋️ Practice",
    Callback = function()
        if Practice then pcall(function() Practice:FireServer() end) end
    end,
})

TabManual:CreateButton({
    Name     = "🚪 Leave Queue",
    Callback = function()
        if LeaveQueue then pcall(function() LeaveQueue:FireServer() end) end
    end,
})

-- ============================================================
-- TAB DAFTAR NEGARA (referensi)
-- ============================================================
local TabList = Window:CreateTab("Negara", "globe")

TabList:CreateSection("📋 Database Negara (" .. #ALL_COUNTRIES .. " negara)")
TabList:CreateLabel("Referensi nama negara yang valid di game.")
TabList:CreateLabel("Pakai nama persis ini saat Manual Answer.")
TabList:CreateDivider()

-- Tampilkan per huruf (A-Z)
local grouped = {}
for _, name in ipairs(ALL_COUNTRIES) do
    local ch = name:sub(1,1):upper()
    if not grouped[ch] then grouped[ch] = {} end
    table.insert(grouped[ch], name)
end

local letters = {}
for k in pairs(grouped) do table.insert(letters, k) end
table.sort(letters)

for _, letter in ipairs(letters) do
    TabList:CreateSection(letter)
    for _, country in ipairs(grouped[letter]) do
        TabList:CreateLabel(country)
    end
end

-- ============================================================
-- NOTIF AWAL
-- ============================================================
Rayfield:Notify({
    Title    = "Chip Bom Hub v3 ✅",
    Content  = "Scan aktif. Aktifkan Auto Answer untuk mulai.",
    Duration = 4,
    Image    = 4483362458,
})
