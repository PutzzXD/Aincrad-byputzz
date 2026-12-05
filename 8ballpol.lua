-- ================== CHIP BOM HUB v2 - Rayfield UI ==================
-- Game: Tebak Bendera atau Tamparan! (PlaceId: 132984977120899)
-- Fokus: Auto Answer + Auto Type dalam 1-2 detik

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer

-- ================== LOAD RAYFIELD ==================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name = "Chip Bom Hub",
    LoadingTitle = "Chip Bom Hub v2",
    LoadingSubtitle = "Tebak Bendera atau Tamparan!",
    Theme = "Default",
    DisableRayfieldPrompts = false,
    DisableBuildWarnings = true,
    ConfigurationSaving = { Enabled = false },
    KeySystem = false,
})

-- ================== REMOTES ==================
local MatchRemotes = ReplicatedStorage:WaitForChild("MatchRemotes", 10)
local function getRemote(name)
    return MatchRemotes and MatchRemotes:FindFirstChild(name)
end

local SubmitAnswer = getRemote("SubmitAnswer")
local AnswerResult = getRemote("AnswerResult")
local TurnState    = getRemote("TurnState")
local MatchState   = getRemote("MatchState")
local QuickPlay    = getRemote("QuickPlay")
local PlayAgain    = getRemote("PlayAgain")
local Practice     = getRemote("Practice")
local LeaveQueue   = getRemote("LeaveQueue")

-- ================== COUNTRY DATA ==================
local CountryData = nil
pcall(function()
    CountryData = require(ReplicatedStorage:WaitForChild("CountryData", 5))
end)

-- ================== STATE ==================
local autoAnswerEnabled = false
local autoTypeEnabled   = false
local answerDelay       = 1.0   -- default 1 detik
local currentAnswer     = nil
local currentFlagId     = nil
local isMyTurn          = false

-- ================== UTILITY: CARI TEXTBOX AKTIF ==================
local function findAnswerTextBox()
    -- Cari TextBox input jawaban di PlayerGui
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    if not gui then return nil end

    local function searchGui(parent)
        for _, obj in ipairs(parent:GetChildren()) do
            if obj:IsA("TextBox") and obj.Visible then
                -- Cari yang kelihatan seperti input jawaban
                local name = obj.Name:lower()
                if name:find("answer") or name:find("input") or name:find("guess")
                   or name:find("text") or name:find("jawab") or obj.PlaceholderText ~= "" then
                    return obj
                end
            end
            local found = searchGui(obj)
            if found then return found end
        end
        return nil
    end

    -- Cari semua textbox yang visible
    local function getAllTextBoxes(parent, results)
        results = results or {}
        for _, obj in ipairs(parent:GetDescendants()) do
            if obj:IsA("TextBox") and obj.Visible and obj.Active then
                table.insert(results, obj)
            end
        end
        return results
    end

    local boxes = getAllTextBoxes(gui)
    if #boxes > 0 then
        -- Ambil textbox pertama yang aktif/visible
        return boxes[1]
    end
    return nil
end

-- ================== UTILITY: AUTO TYPE ==================
local function typeAnswer(text)
    if not text or text == "" then return end

    -- Coba cara 1: langsung set Text di TextBox
    local textBox = findAnswerTextBox()
    if textBox then
        textBox:CaptureFocus()
        task.wait(0.1)
        textBox.Text = ""
        task.wait(0.05)

        -- Ketik karakter per karakter biar keliatan natural
        for i = 1, #text do
            textBox.Text = string.sub(text, 1, i)
            task.wait(0.05)
        end

        -- Tekan Enter
        task.wait(0.1)
        textBox:ReleaseFocus(true)  -- true = simulasi Enter
        return true
    end

    -- Cara 2: pakai VirtualInputManager keyboard simulation
    pcall(function()
        -- Focus dulu ke game
        for i = 1, #text do
            local char = string.sub(text, i, i)
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Unknown, false, game)
            task.wait(0.03)
        end
    end)

    return false
end

-- ================== CARI JAWABAN DARI DATA TURN ==================
local function extractAnswer(data)
    if type(data) == "string" then return data end
    if type(data) ~= "table" then return nil end

    -- Field-field yang umum dipakai game quiz Roblox
    local fields = {
        "answer", "Answer", "country", "Country",
        "name", "Name", "correctAnswer", "CorrectAnswer",
        "flag", "Flag", "countryName", "CountryName",
    }

    for _, field in ipairs(fields) do
        if data[field] and type(data[field]) == "string" and data[field] ~= "" then
            return data[field]
        end
    end

    -- Kalau ada countryId / flagId, lookup di CountryData
    local idFields = {"countryId", "flagId", "id", "countryID", "flagID"}
    for _, field in ipairs(idFields) do
        if data[field] then
            local flagId = data[field]
            currentFlagId = flagId
            if CountryData then
                local ok, result = pcall(function()
                    local entry = CountryData[flagId] or CountryData[tostring(flagId)]
                    if type(entry) == "table" then
                        return entry.name or entry.Name or entry[1] or entry.country
                    elseif type(entry) == "string" then
                        return entry
                    end
                end)
                if ok and result then return tostring(result) end
            end
            break
        end
    end

    -- Coba cari nama negara dari FlagCache di PlayerGui
    if currentFlagId then
        local gui = LocalPlayer:FindFirstChild("PlayerGui")
        local flagCache = gui and gui:FindFirstChild("FlagCache", true)
        if flagCache then
            for _, img in ipairs(flagCache:GetChildren()) do
                if img:IsA("ImageLabel") and (img.Name == tostring(currentFlagId)) then
                    -- Nama dari flagCache
                    return img.Name
                end
            end
        end
    end

    return nil
end

-- ================== HOOK TURN STATE ==================
if TurnState then
    TurnState.OnClientEvent:Connect(function(...)
        local args = {...}
        currentAnswer = nil
        isMyTurn = false

        for _, v in ipairs(args) do
            -- Cek apakah giliran kita
            if type(v) == "table" then
                local player = v.player or v.Player or v.guesser or v.Guesser
                if player == LocalPlayer or player == LocalPlayer.Name then
                    isMyTurn = true
                end
            end

            -- Ambil jawaban
            local ans = extractAnswer(v)
            if ans and ans ~= "" then
                currentAnswer = ans
            end
        end

        -- Update label di UI
        pcall(function()
            if detectedLabel then
                if currentAnswer then
                    detectedLabel:Set("🏳 Jawaban: " .. currentAnswer)
                else
                    detectedLabel:Set("⏳ Menunggu data dari server...")
                end
            end
        end)

        -- Auto kirim jawaban
        if autoAnswerEnabled and currentAnswer and SubmitAnswer then
            task.delay(answerDelay, function()
                if autoAnswerEnabled and currentAnswer then
                    local ok, err = pcall(function()
                        SubmitAnswer:FireServer(currentAnswer)
                    end)
                    if ok then
                        Rayfield:Notify({
                            Title   = "✅ Auto Answer",
                            Content = "Jawaban: " .. currentAnswer,
                            Duration = 2,
                            Image   = 4483362458,
                        })
                    end
                end
            end)
        end

        -- Auto type ke textbox
        if autoTypeEnabled and currentAnswer then
            task.delay(answerDelay, function()
                if autoTypeEnabled and currentAnswer then
                    local typed = typeAnswer(currentAnswer)
                    if typed then
                        Rayfield:Notify({
                            Title   = "⌨️ Auto Type",
                            Content = "Ketik: " .. currentAnswer,
                            Duration = 2,
                            Image   = 4483362458,
                        })
                    end
                end
            end)
        end
    end)
end

-- Hook MatchState untuk tau kapan match mulai/selesai
if MatchState then
    MatchState.OnClientEvent:Connect(function(state, ...)
        currentAnswer = nil
        currentFlagId = nil
        pcall(function()
            if detectedLabel then
                detectedLabel:Set("🔄 Match state: " .. tostring(state))
            end
        end)
    end)
end

-- Hook AnswerResult untuk konfirmasi
if AnswerResult then
    AnswerResult.OnClientEvent:Connect(function(...)
        local args = {...}
        if type(args[1]) == "table" then
            local d = args[1]
            local correct = d.correct or d.isCorrect or d.Correct
            local ans = d.answer or d.correctAnswer or currentAnswer or "?"
            if correct then
                Rayfield:Notify({Title="✅ Benar!", Content=tostring(ans), Duration=2, Image=4483362458})
            else
                Rayfield:Notify({Title="❌ Salah", Content="Jawaban benar: "..tostring(ans), Duration=2, Image=4483362458})
            end
        end
    end)
end

-- ================== TAB MAIN (AUTO ANSWER) ==================
local TabMain = Window:CreateTab("Auto Answer", "zap")

TabMain:CreateSection("🤖 Auto Submit Jawaban")
TabMain:CreateLabel("Otomatis fire remote SubmitAnswer ke server.")

TabMain:CreateToggle({
    Name         = "Auto Answer (Remote)",
    CurrentValue = false,
    Flag         = "AutoAnswer",
    Callback     = function(state)
        autoAnswerEnabled = state
        if state then
            Rayfield:Notify({Title="Auto Answer ON", Content="Akan otomatis jawab saat giliran.", Duration=3, Image=4483362458})
        end
    end,
})

TabMain:CreateDivider()
TabMain:CreateSection("⌨️ Auto Type (Ketik di TextBox)")
TabMain:CreateLabel("Ketik jawaban otomatis ke kotak input di game.")

TabMain:CreateToggle({
    Name         = "Auto Type (TextBox)",
    CurrentValue = false,
    Flag         = "AutoType",
    Callback     = function(state)
        autoTypeEnabled = state
        if state then
            Rayfield:Notify({Title="Auto Type ON", Content="Akan otomatis ketik jawaban.", Duration=3, Image=4483362458})
        end
    end,
})

TabMain:CreateDivider()
TabMain:CreateSection("⏱️ Timing")

TabMain:CreateSlider({
    Name         = "Delay Jawab",
    Range        = {0.5, 3},
    Increment    = 0.1,
    Suffix       = " detik",
    CurrentValue = 1.0,
    Flag         = "AnswerDelay",
    Callback     = function(val)
        answerDelay = val
    end,
})

TabMain:CreateDivider()
TabMain:CreateSection("🏳️ Status Real-Time")

-- Label jawaban terdeteksi (definisi global supaya bisa diupdate)
detectedLabel = TabMain:CreateLabel("⏳ Menunggu giliran...")

TabMain:CreateButton({
    Name     = "🔄 Cek Jawaban Sekarang",
    Callback = function()
        if currentAnswer then
            Rayfield:Notify({Title="Jawaban Aktif", Content=currentAnswer, Duration=4, Image=4483362458})
        else
            Rayfield:Notify({Title="Belum ada jawaban", Content="Belum terdeteksi dari server.", Duration=3, Image=4483362458})
        end
    end,
})

-- ================== TAB MANUAL ==================
local TabManual = Window:CreateTab("Manual", "edit")

TabManual:CreateSection("✍️ Jawab Manual")
TabManual:CreateLabel("Gunakan ini kalau auto tidak detect jawaban.")

TabManual:CreateInput({
    Name                     = "Jawaban",
    PlaceholderText          = "Nama negara (English)...",
    RemoveTextAfterFocusLost = false,
    Flag                     = "ManualAnswer",
    Callback                 = function() end,
})

TabManual:CreateButton({
    Name     = "📤 Kirim via Remote",
    Callback = function()
        local ans = Rayfield.Flags["ManualAnswer"] and tostring(Rayfield.Flags["ManualAnswer"].Value) or ""
        ans = ans:match("^%s*(.-)%s*$")  -- trim
        if ans == "" then
            Rayfield:Notify({Title="Error", Content="Jawaban kosong!", Duration=2, Image=4483362458})
            return
        end
        if SubmitAnswer then
            pcall(function() SubmitAnswer:FireServer(ans) end)
            Rayfield:Notify({Title="✅ Dikirim", Content=ans, Duration=3, Image=4483362458})
        else
            Rayfield:Notify({Title="Error", Content="Remote SubmitAnswer tidak ketemu.", Duration=3, Image=4483362458})
        end
    end,
})

TabManual:CreateButton({
    Name     = "⌨️ Ketik via TextBox",
    Callback = function()
        local ans = Rayfield.Flags["ManualAnswer"] and tostring(Rayfield.Flags["ManualAnswer"].Value) or ""
        ans = ans:match("^%s*(.-)%s*$")
        if ans == "" then
            Rayfield:Notify({Title="Error", Content="Jawaban kosong!", Duration=2, Image=4483362458})
            return
        end
        local ok = typeAnswer(ans)
        if ok then
            Rayfield:Notify({Title="✅ Diketik", Content=ans, Duration=3, Image=4483362458})
        else
            Rayfield:Notify({Title="⚠️ TextBox tidak ketemu", Content="Coba Kirim via Remote.", Duration=3, Image=4483362458})
        end
    end,
})

TabManual:CreateDivider()
TabManual:CreateSection("🎮 Quick Actions")

TabManual:CreateButton({
    Name     = "Quick Play",
    Callback = function()
        if QuickPlay then pcall(function() QuickPlay:FireServer() end)
            Rayfield:Notify({Title="Quick Play", Content="Mencari match...", Duration=2, Image=4483362458})
        end
    end,
})

TabManual:CreateButton({
    Name     = "Play Again",
    Callback = function()
        if PlayAgain then pcall(function() PlayAgain:FireServer() end)
            Rayfield:Notify({Title="Play Again", Content="Request dikirim.", Duration=2, Image=4483362458})
        end
    end,
})

TabManual:CreateButton({
    Name     = "Practice Mode",
    Callback = function()
        if Practice then pcall(function() Practice:FireServer() end)
            Rayfield:Notify({Title="Practice", Content="Masuk practice mode.", Duration=2, Image=4483362458})
        end
    end,
})

-- ================== TAB INFO ==================
local TabInfo = Window:CreateTab("Info", "info")

TabInfo:CreateSection("Chip Bom Hub v2")
TabInfo:CreateLabel("Game: Tebak Bendera atau Tamparan!")
TabInfo:CreateDivider()
TabInfo:CreateSection("Cara Pakai")
TabInfo:CreateLabel("1. Aktifkan Auto Answer (Remote) = paling andal.")
TabInfo:CreateLabel("2. Atau aktifkan Auto Type = ketik di textbox game.")
TabInfo:CreateLabel("3. Delay 1 detik = cukup wajar, tidak keliatan bot.")
TabInfo:CreateLabel("4. Kalau auto tidak detect, pakai tab Manual.")
TabInfo:CreateDivider()
TabInfo:CreateSection("Tips")
TabInfo:CreateLabel("Pakai Auto Answer + Auto Type bersamaan = dobel aman.")
TabInfo:CreateLabel("Set delay 0.5-1.5 detik agar tidak terlalu obvious.")

Rayfield:Notify({
    Title   = "Chip Bom Hub v2",
    Content = "Script loaded! Auto Answer siap digunakan.",
    Duration = 4,
    Image   = 4483362458,
})
