-- AGX Hub Word Play / Nómbralos todos
-- Creator: thiagxjzu3
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(0.4)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local ScriptName = "AGX Hub WordPlay"
local AutoAnswer = false
local InstantMode = true
local DelayMs = 80
local Looping = false
local CurrentCategory = "Animals"

-- Word banks (EN + ES mixed for bilingual rounds)
local WORD_BANKS = {
    Animals = {
        "dog","cat","lion","tiger","elephant","giraffe","zebra","monkey","bear","wolf",
        "fox","rabbit","horse","cow","sheep","goat","pig","chicken","duck","bird",
        "fish","shark","whale","dolphin","snake","lizard","turtle","frog","mouse","rat",
        "hamster","deer","moose","kangaroo","koala","panda","penguin","owl","eagle","hawk",
        "parrot","crocodile","alligator","hippo","rhino","camel","llama","cheetah","leopard","jaguar",
        "perro","gato","leon","tigre","elefante","jirafa","cebra","mono","oso","lobo",
        "zorro","conejo","caballo","vaca","oveja","cabra","cerdo","pollo","pato","pajaro",
        "pez","tiburon","ballena","delfin","serpiente","lagarto","tortuga","rana","raton",
        "ciervo","canguro","koala","panda","pinguino","buho","aguila","loro","cocodrilo",
        "hipopotamo","rinoceronte","camello","guepardo","leopardo","jaguar","ardilla","mapache",
    },
    Food = {
        "pizza","burger","apple","banana","bread","rice","chicken","cheese","egg","milk",
        "pasta","sushi","taco","salad","soup","fish","steak","fries","cake","cookie",
        "pizza","hamburguesa","manzana","banana","pan","arroz","pollo","queso","huevo","leche",
        "pasta","sushi","taco","ensalada","sopa","pescado","carne","papas","pastel","galleta",
        "naranja","uva","sandia","melon","tomate","lechuga","cebolla","papa","maiz","chocolate",
    },
    Colors = {
        "red","blue","green","yellow","orange","purple","pink","black","white","brown",
        "gray","grey","cyan","magenta","gold","silver",
        "rojo","azul","verde","amarillo","naranja","morado","rosa","negro","blanco","marron",
        "gris","celeste","dorado","plateado","violeta","turquesa",
    },
    Sports = {
        "soccer","football","basketball","tennis","baseball","golf","hockey","volleyball",
        "swimming","running","boxing","rugby","cricket","skiing","skating",
        "futbol","basquet","tenis","beisbol","golf","hockey","voleibol","natacion",
        "boxeo","rugby","atletismo","ciclismo","handball","padel",
    },
    Countries = {
        "usa","canada","mexico","brazil","argentina","spain","france","italy","germany",
        "england","china","japan","india","russia","australia","chile","peru","colombia",
        "estados unidos","mexico","brasil","argentina","espana","francia","italia","alemania",
        "inglaterra","china","japon","india","rusia","australia","chile","peru","colombia",
        "uruguay","paraguay","bolivia","venezuela","portugal","holanda","suecia","noruega",
    },
    Jobs = {
        "doctor","teacher","police","firefighter","chef","pilot","nurse","engineer","artist",
        "singer","actor","farmer","driver","soldier","lawyer",
        "medico","profesor","policia","bombero","cocinero","piloto","enfermero","ingeniero",
        "artista","cantante","actor","granjero","conductor","soldado","abogado",
    },
    School = {
        "pencil","pen","book","desk","teacher","student","paper","eraser","backpack","ruler",
        "lapiz","boligrafo","libro","escritorio","profesor","estudiante","papel","goma","mochila","regla",
        "cuaderno","pizarra","tiza","examen","tarea","recreo",
    },
    Vehicles = {
        "car","bus","train","plane","boat","bike","truck","motorcycle","helicopter","taxi",
        "auto","autobus","tren","avion","barco","bicicleta","camion","moto","helicoptero","taxi",
        "ambulancia","policia","tractor","submarino","cohete",
    },
}

local function notify(msg, t)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = ScriptName,
            Text = tostring(msg),
            Duration = t or 3,
        })
    end)
end

local function normalize(s)
    s = string.lower(tostring(s or ""))
    s = s:gsub("á","a"):gsub("é","e"):gsub("í","i"):gsub("ó","o"):gsub("ú","u"):gsub("ñ","n")
    s = s:gsub("%s+", " "):gsub("^%s+",""):gsub("%s+$","")
    return s
end

local function detectCategory()
    local hints = {}
    pcall(function()
        for _, gui in ipairs(LP:WaitForChild("PlayerGui"):GetDescendants()) do
            if gui:IsA("TextLabel") or gui:IsA("TextButton") or gui:IsA("TextBox") then
                local tx = normalize(gui.Text)
                if tx:find("animal") then table.insert(hints, "Animals") end
                if tx:find("food") or tx:find("comida") or tx:find("alimento") then table.insert(hints, "Food") end
                if tx:find("color") or tx:find("colour") then table.insert(hints, "Colors") end
                if tx:find("sport") or tx:find("deporte") then table.insert(hints, "Sports") end
                if tx:find("countr") or tx:find("pais") or tx:find("países") or tx:find("paises") then table.insert(hints, "Countries") end
                if tx:find("job") or tx:find("trabajo") or tx:find("profes") then table.insert(hints, "Jobs") end
                if tx:find("school") or tx:find("escuela") or tx:find("colegio") then table.insert(hints, "School") end
                if tx:find("vehicle") or tx:find("transporte") or tx:find("auto") then table.insert(hints, "Vehicles") end
            end
        end
    end)
    if #hints > 0 then
        return hints[1]
    end
    return CurrentCategory
end

local function findAnswerBox()
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local best
    for _, o in ipairs(pg:GetDescendants()) do
        if o:IsA("TextBox") and o.Visible then
            local p = o.Parent
            if p and p:IsA("GuiObject") and p.Visible then
                best = o
            end
        end
    end
    return best
end

local function fireAnswerRemote(word)
    local ok = false
    pcall(function()
        for _, r in ipairs(ReplicatedStorage:GetDescendants()) do
            if r:IsA("RemoteEvent") or r:IsA("RemoteFunction") then
                local n = string.lower(r.Name)
                if n:find("answer") or n:find("submit") or n:find("guess") or n:find("word") or n:find("say") or n:find("chat") or n:find("send") then
                    pcall(function()
                        if r:IsA("RemoteEvent") then
                            r:FireServer(word)
                            r:FireServer(word, CurrentCategory)
                            ok = true
                        else
                            r:InvokeServer(word)
                            ok = true
                        end
                    end)
                end
            end
        end
    end)
    return ok
end

local function submitWord(word)
    word = tostring(word or ""):gsub("^%s+",""):gsub("%s+$","")
    if word == "" then return end

    local box = findAnswerBox()
    if box then
        pcall(function()
            box:CaptureFocus()
            box.Text = word
            firesignal(box.FocusLost, true)
        end)
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
            task.wait()
            vim:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
        end)
    end
    fireAnswerRemote(word)
end

local function runAutoAnswers()
    if Looping then return end
    Looping = true
    task.spawn(function()
        while AutoAnswer do
            CurrentCategory = detectCategory() or CurrentCategory
            local bank = WORD_BANKS[CurrentCategory] or WORD_BANKS.Animals
            for _, word in ipairs(bank) do
                if not AutoAnswer then break end
                submitWord(word)
                if InstantMode then
                    task.wait(0.03)
                else
                    task.wait(math.max(0.02, (DelayMs or 80) / 1000))
                end
            end
            task.wait(0.4)
        end
        Looping = false
    end)
end

-- UI Obsidian
local function safeLoad(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if not ok or type(body) ~= "string" then return nil end
    local fn = loadstring or load
    local f = fn(body)
    if not f then return nil end
    local ok2, res = pcall(f)
    if ok2 then return res end
    return nil
end

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = safeLoad(repo .. "Library.lua")
if not Library then
    warn("[AGX WordPlay] Obsidian failed")
    -- minimal fallback UI
    local sg = Instance.new("ScreenGui")
    sg.Name = "AGXWordPlay"
    sg.ResetOnSpawn = false
    sg.Parent = LP:WaitForChild("PlayerGui")
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(180, 44)
    b.Position = UDim2.new(0.05, 0, 0.2, 0)
    b.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    b.TextColor3 = Color3.new(1,1,1)
    b.Text = "Auto Answer: OFF"
    b.Parent = sg
    b.MouseButton1Click:Connect(function()
        AutoAnswer = not AutoAnswer
        b.Text = AutoAnswer and "Auto Answer: ON" or "Auto Answer: OFF"
        if AutoAnswer then runAutoAnswers() end
    end)
    notify("Fallback UI loaded", 3)
    return
end

local Window = Library:CreateWindow({
    Title = ScriptName,
    Footer = "thiagxjzu3 · Nómbralos todos",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = false,
    Size = UDim2.fromOffset(520, 400),
})

local Tabs = {
    Main = Window:AddTab("Main", "text"),
    Lists = Window:AddTab("Lists", "list"),
}
local Main = Tabs.Main:AddLeftGroupbox("Auto Answer", "zap")
local Info = Tabs.Main:AddRightGroupbox("Info", "info")
local Lists = Tabs.Lists:AddLeftGroupbox("Categories", "folder")

Main:AddToggle("AutoAnswer", {
    Text = "Auto Answer",
    Default = false,
    Callback = function(v)
        AutoAnswer = v
        if v then
            runAutoAnswers()
            notify("Auto Answer ON (" .. CurrentCategory .. ")", 3)
        else
            notify("Auto Answer OFF", 2)
        end
    end,
})

Main:AddToggle("Instant", {
    Text = "Instant spam",
    Default = true,
    Callback = function(v) InstantMode = v end,
})

Main:AddSlider("Delay", {
    Text = "Delay (ms)",
    Default = 80,
    Min = 20,
    Max = 400,
    Rounding = 0,
    Callback = function(v) DelayMs = v end,
})

Main:AddDropdown("Category", {
    Text = "Category",
    Values = { "Animals", "Food", "Colors", "Sports", "Countries", "Jobs", "School", "Vehicles" },
    Default = "Animals",
    Callback = function(v)
        if v then CurrentCategory = v end
    end,
})

Main:AddButton({
    Text = "Detect category from UI",
    Func = function()
        local c = detectCategory()
        CurrentCategory = c
        notify("Category: " .. tostring(c), 3)
    end,
})

Main:AddButton({
    Text = "Send one random word",
    Func = function()
        local bank = WORD_BANKS[CurrentCategory] or WORD_BANKS.Animals
        submitWord(bank[math.random(1, #bank)])
    end,
})

Info:AddLabel("Game: Nómbralos todos / Word Play")
Info:AddLabel("Creator: thiagxjzu3")
Info:AddLabel("Auto detects category when possible")
Info:AddLabel("If answers fail, game remotes changed")

for name, bank in pairs(WORD_BANKS) do
    Lists:AddLabel(name .. " (" .. #bank .. " words)")
end

notify(ScriptName .. " loaded", 3)
