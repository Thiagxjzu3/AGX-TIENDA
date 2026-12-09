-- AGX Hub VBL (Key System + KingsHub options)
-- Creator credits: thiagxjzu3
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(0.2)

local SUPABASE_URL = "https://xdwmbjahporxdwckkjke.supabase.co"
local SUPABASE_ANON = "sb_publishable_ONjU1ggvSuV8pehdlOB6hA_wFYaqFJv"
local KEY_SAVE_PATH = "AGXHub_Key.json"
-- URL del script (LuaProtect/raw) para re-ejecutar solo despues del rollback/rejoin
-- Ejemplo: "https://raw.githubusercontent.com/.../AGX_Hub_VBL.lua"
local AUTO_EXEC_URL = ""

local HttpService = game:GetService("HttpService")

local function httpRequest(opts)
    local req = syn and syn.request or http_request or request or (http and http.request)
    if req then
        local ok, res = pcall(req, opts)
        if ok and res then return res end
    end
    if (opts.Method or "GET"):upper() == "GET" then
        local ok, body = pcall(function()
            return game:HttpGet(opts.Url)
        end)
        if ok then return { StatusCode = 200, Body = body } end
    end
    return nil
end

local function saveKeyLocal(key)
    if not writefile then return end
    pcall(function()
        writefile(KEY_SAVE_PATH, HttpService:JSONEncode({ key = key, saved_at = os.time() }))
    end)
end

local function loadKeyLocal()
    if not readfile or not isfile then return nil end
    local ok, exists = pcall(function() return isfile(KEY_SAVE_PATH) end)
    if not ok or not exists then return nil end
    local ok2, data = pcall(function()
        return HttpService:JSONDecode(readfile(KEY_SAVE_PATH))
    end)
    if ok2 and type(data) == "table" and type(data.key) == "string" and data.key ~= "" then
        return data.key
    end
    return nil
end

local function clearKeyLocal()
    if not delfile then return end
    pcall(function()
        if isfile and isfile(KEY_SAVE_PATH) then delfile(KEY_SAVE_PATH) end
    end)
end

local function checkKey(key)
    if type(key) ~= "string" then
        return false, "Key invalida"
    end
    key = key:gsub("%s+", "")
    if key == "" then
        return false, "Key invalida"
    end
    if SUPABASE_URL:find("TU_PROJECT", 1, true) or SUPABASE_ANON:find("TU_ANON", 1, true) then
        return false, "Configura SUPABASE_URL y SUPABASE_ANON en el script"
    end

    local url = SUPABASE_URL:gsub("/+$", "") .. "/rest/v1/rpc/agx_validate_key_direct"
    local body = HttpService:JSONEncode({ p_key = key })
    local res = httpRequest({
        Url = url,
        Method = "POST",
        Headers = {
            ["Content-Type"] = "application/json",
            ["apikey"] = SUPABASE_ANON,
            ["Authorization"] = "Bearer " .. SUPABASE_ANON,
        },
        Body = body,
    })
    if not res or not res.Body then
        return false, "Error de conexion con Supabase"
    end
    if res.StatusCode and (res.StatusCode < 200 or res.StatusCode >= 300) then
        return false, "Error Supabase HTTP: " .. tostring(res.StatusCode)
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(res.Body)
    end)
    if not ok or type(data) ~= "table" then
        return false, "Respuesta invalida del servidor"
    end
    if data.valid == true then
        return true, tostring(data.message or "Key valida")
    end
    return false, tostring(data.message or "Key invalida")
end

local function agxNotify(text, duration)
    duration = duration or 3
    local LP = game:GetService("Players").LocalPlayer
    local pg = LP:WaitForChild("PlayerGui")
    local sg = Instance.new("ScreenGui")
    sg.Name = "AGXNotify"
    sg.ResetOnSpawn = false
    sg.Parent = pg
    local fr = Instance.new("Frame")
    fr.Size = UDim2.new(0, 280, 0, 46)
    fr.Position = UDim2.new(0.5, -140, 0.12, 0)
    fr.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
    fr.BorderSizePixel = 0
    fr.Parent = sg
    Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 10)
    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.new(1, -12, 1, 0)
    tl.Position = UDim2.new(0, 8, 0, 0)
    tl.BackgroundTransparency = 1
    tl.Text = text
    tl.TextColor3 = Color3.fromRGB(255, 255, 255)
    tl.Font = Enum.Font.GothamMedium
    tl.TextSize = 14
    tl.TextXAlignment = Enum.TextXAlignment.Left
    tl.Parent = fr
    task.delay(duration, function() sg:Destroy() end)
end

local function createKeyUI(onSuccess)
    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local RunService = game:GetService("RunService")
    local LP = Players.LocalPlayer
    local PlayerGui = LP:WaitForChild("PlayerGui")

    if PlayerGui:FindFirstChild("AGXKeyGui") then
        PlayerGui.AGXKeyGui:Destroy()
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "AGXKeyGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = PlayerGui

    -- Fondo animado
    local backdrop = Instance.new("Frame")
    backdrop.Size = UDim2.fromScale(1, 1)
    backdrop.BackgroundColor3 = Color3.fromRGB(10, 8, 18)
    backdrop.BorderSizePixel = 0
    backdrop.ZIndex = 1
    backdrop.Parent = gui

    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 16, 56)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(10, 8, 18)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(6, 26, 38)),
    })
    grad.Rotation = 0
    grad.Parent = backdrop

    TweenService:Create(
        grad,
        TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true),
        { Rotation = 360 }
    ):Play()

    local blobs = {}
    local blobColors = {
        Color3.fromRGB(150, 92, 255),
        Color3.fromRGB(0, 200, 255),
        Color3.fromRGB(255, 72, 140),
    }
    for i = 1, 3 do
        local b = Instance.new("Frame")
        b.Size = UDim2.fromOffset(340 + i * 80, 340 + i * 80)
        b.AnchorPoint = Vector2.new(0.5, 0.5)
        b.Position = UDim2.fromScale(0.5, 0.5)
        b.BackgroundColor3 = blobColors[i]
        b.BackgroundTransparency = 0.87
        b.BorderSizePixel = 0
        b.ZIndex = 2
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(1, 0)
        c.Parent = b
        b.Parent = backdrop
        blobs[i] = b
    end

    local clock = 0
    local hb = RunService.Heartbeat:Connect(function(dt)
        clock += dt
        for i, b in ipairs(blobs) do
            local ang = clock * (0.32 + i * 0.16) + i * 2.2
            local rad = 0.17 + i * 0.06
            b.Position = UDim2.fromScale(
                0.5 + math.cos(ang) * rad,
                0.5 + math.sin(ang * 1.4) * rad * 1.7
            )
        end
    end)
    gui.Destroying:Connect(function()
        hb:Disconnect()
    end)

    -- Tarjeta
    local pad = 26
    local card = Instance.new("Frame")
    card.Name = "Card"
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.new(1, -32, 0, 420)
    card.BackgroundColor3 = Color3.fromRGB(17, 15, 27)
    card.BorderSizePixel = 0
    card.ZIndex = 10
    card.Parent = gui

    local cardSize = Instance.new("UISizeConstraint")
    cardSize.MaxSize = Vector2.new(524, 420)
    cardSize.MinSize = Vector2.new(280, 420)
    cardSize.Parent = card

    local cardCorner = Instance.new("UICorner")
    cardCorner.CornerRadius = UDim.new(0, 22)
    cardCorner.Parent = card

    local cardStroke = Instance.new("UIStroke")
    cardStroke.Color = Color3.fromRGB(142, 94, 255)
    cardStroke.Thickness = 1.5
    cardStroke.Transparency = 0.5
    cardStroke.Parent = card

    local cardGrad = Instance.new("UIGradient")
    cardGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(25, 21, 40)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(13, 11, 21)),
    })
    cardGrad.Rotation = 90
    cardGrad.Parent = card

    -- Cerrar
    local close = Instance.new("TextButton")
    close.Size = UDim2.fromOffset(28, 28)
    close.Position = UDim2.new(1, -18, 0, 18)
    close.AnchorPoint = Vector2.new(1, 0)
    close.BackgroundColor3 = Color3.fromRGB(30, 26, 46)
    close.BackgroundTransparency = 0.2
    close.Text = "X"
    close.TextColor3 = Color3.fromRGB(190, 185, 210)
    close.Font = Enum.Font.GothamBold
    close.TextSize = 13
    close.AutoButtonColor = false
    close.ZIndex = 20
    close.Parent = card
    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(0, 8)
    cc.Parent = close
    close.MouseButton1Click:Connect(function()
        gui:Destroy()
    end)

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(1, -pad * 2, 0, 16)
    badge.Position = UDim2.fromOffset(pad, 22)
    badge.BackgroundTransparency = 1
    badge.Text = "AGX HUB  ·  VOLLEYBALL LEGENDS"
    badge.TextColor3 = Color3.fromRGB(160, 130, 255)
    badge.Font = Enum.Font.Code
    badge.TextSize = 12
    badge.TextXAlignment = Enum.TextXAlignment.Left
    badge.ZIndex = 12
    badge.Parent = card

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -pad * 2, 0, 36)
    title.Position = UDim2.fromOffset(pad, 44)
    title.BackgroundTransparency = 1
    title.Text = "Acceso al hub"
    title.TextColor3 = Color3.fromRGB(240, 238, 255)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 30
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 12
    title.Parent = card

    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(1, -pad * 2, 0, 18)
    subtitle.Position = UDim2.fromOffset(pad, 84)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "Pega tu key abajo y pulsa verificar."
    subtitle.TextColor3 = Color3.fromRGB(138, 133, 160)
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextSize = 14
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.ZIndex = 12
    subtitle.Parent = card

    -- Campo de la key
    local boxHolder = Instance.new("Frame")
    boxHolder.Size = UDim2.new(1, -pad * 2, 0, 54)
    boxHolder.Position = UDim2.fromOffset(pad, 118)
    boxHolder.BackgroundColor3 = Color3.fromRGB(8, 7, 13)
    boxHolder.BackgroundTransparency = 0.1
    boxHolder.BorderSizePixel = 0
    boxHolder.ZIndex = 11
    boxHolder.Parent = card

    local bhCorner = Instance.new("UICorner")
    bhCorner.CornerRadius = UDim.new(0, 12)
    bhCorner.Parent = boxHolder

    local bhStroke = Instance.new("UIStroke")
    bhStroke.Color = Color3.fromRGB(70, 62, 100)
    bhStroke.Thickness = 1.5
    bhStroke.Parent = boxHolder

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -24, 1, 0)
    box.Position = UDim2.fromOffset(12, 0)
    box.BackgroundTransparency = 1
    box.Text = ""
    box.PlaceholderText = "AGX-0000000000000000000000000000000000000000000000000"
    box.PlaceholderColor3 = Color3.fromRGB(84, 80, 104)
    box.TextColor3 = Color3.fromRGB(236, 233, 255)
    box.Font = Enum.Font.Code
    box.TextSize = 16
    box.TextScaled = true
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClearTextOnFocus = false
    box.ZIndex = 12
    box.Parent = boxHolder

    local boxClamp = Instance.new("UITextSizeConstraint")
    boxClamp.MaxTextSize = 16
    boxClamp.MinTextSize = 9
    boxClamp.Parent = box

    box.Focused:Connect(function()
        TweenService:Create(bhStroke, TweenInfo.new(0.2), {
            Color = Color3.fromRGB(142, 94, 255),
            Transparency = 0.1,
        }):Play()
    end)
    box.FocusLost:Connect(function()
        TweenService:Create(bhStroke, TweenInfo.new(0.2), {
            Color = Color3.fromRGB(70, 62, 100),
            Transparency = 0,
        }):Play()
    end)

    -- Botón verificar
    local verify = Instance.new("TextButton")
    verify.Size = UDim2.new(1, -pad * 2, 0, 50)
    verify.Position = UDim2.fromOffset(pad, 186)
    verify.BackgroundColor3 = Color3.fromRGB(124, 92, 255)
    verify.BorderSizePixel = 0
    verify.AutoButtonColor = false
    verify.Text = "VERIFICAR KEY"
    verify.TextColor3 = Color3.fromRGB(255, 255, 255)
    verify.Font = Enum.Font.GothamBold
    verify.TextSize = 16
    verify.ZIndex = 12
    verify.Parent = card

    local vCorner = Instance.new("UICorner")
    vCorner.CornerRadius = UDim.new(0, 12)
    vCorner.Parent = verify

    local vStroke = Instance.new("UIStroke")
    vStroke.Color = Color3.fromRGB(180, 150, 255)
    vStroke.Thickness = 1.5
    vStroke.Transparency = 0.5
    vStroke.Parent = verify

    verify.MouseEnter:Connect(function()
        TweenService:Create(verify, TweenInfo.new(0.15), {
            BackgroundColor3 = Color3.fromRGB(146, 112, 255),
        }):Play()
        TweenService:Create(vStroke, TweenInfo.new(0.15), { Transparency = 0.15 }):Play()
    end)
    verify.MouseLeave:Connect(function()
        TweenService:Create(verify, TweenInfo.new(0.15), {
            BackgroundColor3 = Color3.fromRGB(124, 92, 255),
        }):Play()
        TweenService:Create(vStroke, TweenInfo.new(0.15), { Transparency = 0.5 }):Play()
    end)

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -pad * 2, 0, 18)
    status.Position = UDim2.fromOffset(pad, 246)
    status.BackgroundTransparency = 1
    status.Text = "Esperando key..."
    status.TextColor3 = Color3.fromRGB(132, 128, 152)
    status.Font = Enum.Font.Gotham
    status.TextSize = 13
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.ZIndex = 12
    status.Parent = card

    -- Fila de utilidades
    local function makeSmall(text, x, width)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(width, 32)
        b.Position = UDim2.fromOffset(x, 276)
        b.BackgroundColor3 = Color3.fromRGB(27, 24, 42)
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Text = text
        b.TextColor3 = Color3.fromRGB(186, 180, 208)
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 13
        b.ZIndex = 12
        b.Parent = card
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 9)
        c.Parent = b
        b.MouseEnter:Connect(function()
            TweenService:Create(b, TweenInfo.new(0.15), {
                BackgroundColor3 = Color3.fromRGB(42, 37, 64),
            }):Play()
        end)
        b.MouseLeave:Connect(function()
            TweenService:Create(b, TweenInfo.new(0.15), {
                BackgroundColor3 = Color3.fromRGB(27, 24, 42),
            }):Play()
        end)
        return b
    end

    local copyBtn = makeSmall("Copiar key", pad, 104)
    copyBtn.MouseButton1Click:Connect(function()
        if type(setclipboard) == "function" then
            setclipboard(box.Text)
            status.Text = "Key copiada."
            status.TextColor3 = Color3.fromRGB(120, 220, 255)
        end
    end)

    if type(getclipboard) == "function" then
        local pasteBtn = makeSmall("Pegar", pad + 112, 84)
        pasteBtn.MouseButton1Click:Connect(function()
            local ok, clip = pcall(getclipboard)
            if ok and type(clip) == "string" and clip ~= "" then
                box.Text = clip:gsub("%s+", "")
            end
        end)
    end

    local discordBtn = makeSmall("Discord", pad + 204, 92)
    discordBtn.MouseButton1Click:Connect(function()
        if type(setclipboard) == "function" then
            setclipboard("https://discord.gg/agxhub")
            status.Text = "Link de Discord copiado."
            status.TextColor3 = Color3.fromRGB(120, 220, 255)
        end
    end)

    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, -pad * 2, 0, 1)
    divider.Position = UDim2.fromOffset(pad, 322)
    divider.BackgroundColor3 = Color3.fromRGB(40, 36, 58)
    divider.BorderSizePixel = 0
    divider.ZIndex = 12
    divider.Parent = card

    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, -pad * 2, 0, 18)
    footer.Position = UDim2.fromOffset(pad, 334)
    footer.BackgroundTransparency = 1
    footer.Text = "AGX Hub · el acceso se guarda en este dispositivo"
    footer.TextColor3 = Color3.fromRGB(96, 92, 118)
    footer.Font = Enum.Font.Code
    footer.TextSize = 11
    footer.TextXAlignment = Enum.TextXAlignment.Left
    footer.ZIndex = 12
    footer.Parent = card

    local hint = Instance.new("TextLabel")
    hint.Size = UDim2.new(1, -pad * 2, 0, 30)
    hint.Position = UDim2.fromOffset(pad, 358)
    hint.BackgroundTransparency = 1
    hint.Text = "Consigue tu key en el Discord. Enter también verifica."
    hint.TextColor3 = Color3.fromRGB(80, 76, 100)
    hint.Font = Enum.Font.Gotham
    hint.TextSize = 12
    hint.TextWrapped = true
    hint.TextXAlignment = Enum.TextXAlignment.Left
    hint.TextYAlignment = Enum.TextYAlignment.Top
    hint.ZIndex = 12
    hint.Parent = card

    -- Animación de entrada
    local uiScale = Instance.new("UIScale")
    uiScale.Parent = card

    local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(900, 480)
    local fit = math.min(1, (vp.Y - 48) / 420, (vp.X - 40) / 524)
    fit = math.max(fit, 0.42)

    uiScale.Scale = fit * 0.76
    card.Position = UDim2.new(0.5, 0, 0.5, 70)
    card.BackgroundTransparency = 1
    cardStroke.Transparency = 1
    backdrop.BackgroundTransparency = 1

    task.wait(0.03)
    TweenService:Create(backdrop, TweenInfo.new(0.35), { BackgroundTransparency = 0 }):Play()
    TweenService:Create(uiScale, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()
    TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
    TweenService:Create(card, TweenInfo.new(0.4), { BackgroundTransparency = 0 }):Play()
    TweenService:Create(cardStroke, TweenInfo.new(0.6), { Transparency = 0.5 }):Play()

    local busy = false

    local function setStatus(text, color)
        status.Text = text
        status.TextColor3 = color
    end

    local function shake()
        task.spawn(function()
            for _, x in ipairs({ -14, 12, -9, 7, -4, 0 }) do
                TweenService:Create(card, TweenInfo.new(0.055, Enum.EasingStyle.Linear), {
                    Position = UDim2.new(0.5, x, 0.5, 0),
                }):Play()
                task.wait(0.05)
            end
        end)
    end

    local function doVerify()
        if busy then return end
        local key = box.Text:gsub("%s+", "")
        if key == "" then
            setStatus("Pega una key primero.", Color3.fromRGB(255, 176, 82))
            shake()
            return
        end

        busy = true
        verify.Text = "VERIFICANDO..."
        TweenService:Create(verify, TweenInfo.new(0.2), {
            BackgroundColor3 = Color3.fromRGB(88, 70, 148),
        }):Play()
        setStatus("Comprobando con el servidor...", Color3.fromRGB(160, 156, 190))

        task.spawn(function()
            local ok, msg = checkKey(key)
            if ok then
                saveKeyLocal(key)
                setStatus("Key válida. Entrando...", Color3.fromRGB(88, 226, 140))
                TweenService:Create(verify, TweenInfo.new(0.2), {
                    BackgroundColor3 = Color3.fromRGB(60, 190, 120),
                }):Play()
                agxNotify(msg or "Key válida", 2)
                task.wait(0.45)
                TweenService:Create(uiScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
                TweenService:Create(backdrop, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
                task.wait(0.4)
                gui:Destroy()
                onSuccess()
            else
                busy = false
                verify.Text = "VERIFICAR KEY"
                TweenService:Create(verify, TweenInfo.new(0.2), {
                    BackgroundColor3 = Color3.fromRGB(124, 92, 255),
                }):Play()
                setStatus(msg or "Key inválida.", Color3.fromRGB(255, 92, 110))
                shake()
            end
        end)
    end

    verify.MouseButton1Click:Connect(doVerify)
    box.FocusLost:Connect(function(enter)
        if enter then doVerify() end
    end)

    task.wait(0.35)
    pcall(function() box:CaptureFocus() end)
end

local function startAgxVbl()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local ScriptVersion = "5"
local ScriptName = "AGX Hub VBL"
local KingsOnlineApiUrl = "https://kingshub-api.thiagodamianff.workers.dev"
local KingsOnlineEnabled = true
local KingsOnlineCount = 0
local KingsOnlineSession = nil
local KingsOnlineLabel = nil
local lastOnlineHeartbeat = 0

local LastUpdated = "12-09-2026"

local CurrentLang = "en"
local LANG_SAVE_PATH = "AGXHubVBL_Lang.json"

local function saveLangLocal(lang)
    if not writefile then return end
    pcall(function()
        local HS = game:GetService("HttpService")
        writefile(LANG_SAVE_PATH, HS:JSONEncode({ lang = lang }))
    end)
end

local function loadLangLocal()
    if not readfile or not isfile then return nil end
    local ok, exists = pcall(function() return isfile(LANG_SAVE_PATH) end)
    if not ok or not exists then return nil end
    local ok2, data = pcall(function()
        local HS = game:GetService("HttpService")
        return HS:JSONDecode(readfile(LANG_SAVE_PATH))
    end)
    if ok2 and type(data) == "table" and (data.lang == "en" or data.lang == "es") then
        return data.lang
    end
    return nil
end

local function clearLangLocal()
    if not delfile then return end
    pcall(function()
        if isfile and isfile(LANG_SAVE_PATH) then delfile(LANG_SAVE_PATH) end
    end)
end

local Locales = {
    en = {
        tab_main = "Main",
        tab_boost = "Boost",
        tab_visuals = "Visuals",
        tab_rollback = "Rollback",
        tab_settings = "Settings",
        group_combat = "Combat",
        group_aim_serve = "Aim & Serve",
        group_jump = "Jump",
        group_spike = "Spike",
        group_effects = "Effects",
        group_perf = "Performance",
        group_cards = "Player Cards",
        group_rollback = "Data Rollback",
        group_info = "Info",
        group_actions = "Actions",
        hitbox = "Ball Hitbox",
        hitbox_size = "Hitbox Size",
        hitbox_trans = "Hitbox Transparency",
        hitbox_color = "Hitbox Color",
        directional = "Directional Hit",
        official_path = "Official Move Path",
        perfect_spike = "Perfect Spike Assist",
        max_power = "Max Power Spike (TSH)",
        max_power_tip = "Tiny movement while idle keeps spike meter full",
        silent_spike = "Silent Spike",
        silent_spike_tip = "DoMove Spike + mute anim/SFX. Grounded, camera aim. Spike / keybind.",
        silent_spike_key = "Silent Spike Key",
        lock_pico = "Lock Spike Button",
        lock_pico_tip = "Prevent dragging the on-screen Spike button",
        desync = "Desync",
        desync_tip = "Visual lag desync (no anim block). Rejoin to fully reverse.",
        anti_mod = "Anti-Moderator",
        anti_mod_tip = "Leave if a moderator joins",
        corner = "Corner Aimbot",
        corner_tip = "Corner Aimbot by RNCRAZY",
        corner_by = "Corner Aimbot by RNCRAZY",
        camera_jump = "Camera Jump",
        camera_jump_tip = "Face camera direction when jumping",
        auto_serve = "Auto Strong Serve (UI)",
        force_serve = "Force Strong Serve",
        serve_power = "Serve Boost Power",
        jump_boost = "Jump Boost",
        jump_mult = "Jump Multiplier",
        spike_boost = "Spike Boost",
        spike_charge = "Spike Charge",
        no_cd = "No Cooldown",
        no_cd_tip = "Reduce action cooldowns (pick which actions below)",
        no_cd_spike = "No CD: Spike",
        no_cd_serve = "No CD: Serve",
        no_cd_block = "No CD: Block",
        no_cd_dive = "No CD: Dive",
        no_cd_set = "No CD: Set",
        no_cd_receive = "No CD: Receive",
        no_cd_ability = "No CD: Ability",
        score_select = "Select Score Effect",
        score_toggle = "ScoreEffect Changer",
        score_test = "Test Effect NOW",
        force_score = "Force Score / Auto Point",
        force_score_tip = "Tries to force ball score on enemy side (HitGround + ball push)",
        force_score_key = "Force Score Key",
        force_score_on = "Force Score ON",
        force_score_off = "Force Score OFF",
        force_score_fired = "Force Score fired",
        card_toggle = "PlayerCard Changer",
        card_select = "Card Select",
        card_test = "Test Card NOW",
        anti_lag = "Anti-Lag",
        anti_lag_tip = "Same as Performance Mode (reduces lag)",
        predict = "Predict Aim",
        predict_tip = "Show prediction lines on enemies",
        predict_len = "Prediction Length",
        predict_color = "Predict Color",
        optimal_spot = "Optimal Spot",
        optimal_spot_tip = "Marks where to stand based on the ball",
        optimal_on = "Optimal Spot ON",
        optimal_off = "Optimal Spot OFF",
        fps = "FPS Counter",
        fps_tip = "Fixed FPS counter at the top of the screen",
        potato = "Anti-Lag / Performance",
        potato_tip = "Reduce local graphics (levels below)",
        fps_boost = "Massive FPS Boost",
        fps_boost_tip = "Grey sky, strip VFX/lights/textures for ranked maps",
        auto_spinner = "Auto Spinner",
        auto_spinner_tip = "Spin until target style is obtained",
        auto_spinner_target = "Target Style",
        auto_spinner_slot = "Style Slot",
        auto_spinner_on = "Auto Spinner ON",
        auto_spinner_off = "Auto Spinner OFF",
        auto_spinner_got = "Target style reached — no rollback",
        auto_spinner_zone = "Auto Spinner + Rollback",
        auto_spinner_rb_every = "Rollback every X spins",
        auto_spinner_rb_every_tip = "If target not hit, rollback after X spins",
        auto_spinner_use_end = "Use Rollback END",
        auto_spinner_spins = "Spins this session",
        auto_spinner_rb_now = "Rolling back (no target yet)...",
        perf_level = "Performance Level",
        perf_light = "Light",
        perf_bal = "Balanced",
        perf_max = "Maximum",
        bar_tsh = "TSH Bar Lock",
        bar_tsh_tip = "Keep Timeskip special bar full (local)",
        work_on_serves = "Work On Serves",
        work_on_serves_tip = "If off, TSH lock does not boost serves",
        auto_tilt = "Auto Tilt Switch",
        auto_tilt_tip = "Opposite direction bait then snap-back near spike",
        auto_tilt_timing = "Switch Timing (ms)",
        auto_tilt_h = "Horizontal Movement",
        auto_tilt_v = "Vertical Movement",
        auto_tilt_d = "Diagonal Support",
        hitbox_stealth = "Stealth Hitbox",
        hitbox_stealth_tip = "Less obvious hitbox (hidden name, CanQuery off)",
        bar_ronin = "Ronin Bar Lock",
        bar_ronin_tip = "Keep Samurai/Ronin special bar full (local)",
        bar_kazana = "Kazana Bar Lock",
        bar_kazana_tip = "Keep Kazana charge ready (local)",
        streamer = "Streamer Mode",
        streamer_tip = "Hide other player names",
        unlock_all = "Unlock All (Visual)",
        unlock_all_tip = "CLIENT ONLY: unlock & equip cosmetics/emotes on your screen. Others still see your real loadout. Not styles/gems/yen/spins.",
        unlock_on = "Unlock All ON - cosmetics local",
        unlock_off = "Unlock All OFF",
        last_updated = "Last Updated: ",
        creator = "Creator: thiagxjzu3",
        ui_lib = "UI Library: Obsidian",
        enjoy = "Enjoy the script!",
        rb_l1 = "Two rollbacks: Classic + END",
        rb_l2 = "Sends UpdateKeybind payload then rejoins",
        rb_l3 = "Use right after spending. ~3 spins typical",
        rb_run = "Rollback Classic",
        rb_tip = "Original KingsHub rollback payload + rejoin",
        rb_run_beta = "Rollback (END)",
        rb_tip_beta = "END: SettingsService UpdateKeybind + teleport",
        rb_l4 = "You will be teleported automatically",
        menu_bind = "Menu bind",
        online_users = "Users online",
        online_tip = "Anonymous heartbeat to your API",
        online_toggle = "Live User Counter",
        online_off = "Counter off / no API URL",
        online_err = "Online API unreachable",
        unload = "Unload Script",
        copy_discord = "Copy Discord",
        discord_ok = "Discord link copied",
        discord_fail = "Clipboard unavailable",
        welcome = "Welcome to AGX Hub VBL by thiagxjzu3. Enjoy!",
        change_lang = "Change language",
        change_lang_tip = "Open language picker again next time or now",
        loaded = " loaded | ",
        pick_title = "Choose your language",
        pick_sub = "Select language / Elige el idioma",
        pick_en = "English",
        pick_es = "Español",
        on = "ON",
        off = "OFF",
        studs = " studs",
        pico = "Spike",
        pico_locked = "Spike button locked",
        pico_unlocked = "Spike button unlocked",
        desync_on = "Desync ON - visual lag (rejoin to fully reverse)",
        desync_off = "Desync OFF (rejoin if still weird)",
        silent_on = "Silent Spike ON - DoMove Spike (Spike / key)",
        silent_off = "Silent Spike OFF",
        unloading = "Unloading",
        rb_sending = "Rollback: sending payload...",
        rb_fail = "Rollback failed",
        rb_ok = "Rollback sent. Rejoining...",
        mod_detect = "Moderator detected: ",
        mod_leave = " - leaving",
        mod_join = "Moderator joined: ",
    },
    es = {
        tab_main = "Principal",
        tab_boost = "Boost",
        tab_visuals = "Visuales",
        tab_rollback = "Rollback",
        tab_settings = "Ajustes",
        group_combat = "Combate",
        group_aim_serve = "Aim y Saque",
        group_jump = "Salto",
        group_spike = "Remate",
        group_effects = "Efectos",
        group_perf = "Rendimiento",
        group_cards = "Cartas",
        group_rollback = "Rollback de Datos",
        group_info = "Info",
        group_actions = "Acciones",
        hitbox = "Hitbox de Pelota",
        hitbox_size = "Tamaño Hitbox",
        hitbox_trans = "Transparencia Hitbox",
        hitbox_color = "Color Hitbox",
        directional = "Golpe Direccional",
        official_path = "Ruta Oficial de Movimiento",
        perfect_spike = "Asistencia Spike Perfecto",
        max_power = "Max Power Spike (TSH)",
        max_power_tip = "Movimiento mínimo en idle mantiene la barra llena",
        silent_spike = "Silent Spike",
        silent_spike_tip = "DoMove Spike + mute anim/SFX. En suelo, mira cámara. Pico / tecla.",
        silent_spike_key = "Tecla Silent Spike",
        lock_pico = "Bloquear botón Pico",
        lock_pico_tip = "Evita arrastrar el botón Pico en pantalla",
        desync = "Desync",
        desync_tip = "Desync con lag visual (sin bloquear anims). Rejoin para revertir del todo.",
        anti_mod = "Anti-Moderador",
        anti_mod_tip = "Sale si entra un moderador",
        corner = "Corner Aimbot",
        corner_tip = "Corner Aimbot by RNCRAZY",
        corner_by = "Corner Aimbot by RNCRAZY",
        camera_jump = "Camera Jump",
        camera_jump_tip = "Mira hacia la cámara al saltar",
        auto_serve = "Auto Strong Serve (UI)",
        force_serve = "Forzar Strong Serve",
        serve_power = "Potencia de Saque",
        jump_boost = "Boost de Salto",
        jump_mult = "Multiplicador de Salto",
        spike_boost = "Boost de Spike",
        spike_charge = "Carga de Spike",
        no_cd = "Sin Cooldown",
        no_cd_tip = "Reduce cooldowns (elegí qué acciones abajo)",
        no_cd_spike = "Sin CD: Spike",
        no_cd_serve = "Sin CD: Serve",
        no_cd_block = "Sin CD: Block",
        no_cd_dive = "Sin CD: Dive",
        no_cd_set = "Sin CD: Set",
        no_cd_receive = "Sin CD: Receive",
        no_cd_ability = "Sin CD: Ability",
        score_select = "Elegir Score Effect",
        score_toggle = "Cambiar ScoreEffect",
        score_test = "Probar efecto AHORA",
        force_score = "Forzar punto / Auto Point",
        force_score_tip = "Intenta forzar el punto en campo rival (HitGround + pelota)",
        force_score_key = "Tecla Force Score",
        force_score_on = "Force Score ON",
        force_score_off = "Force Score OFF",
        force_score_fired = "Force Score disparado",
        card_toggle = "Cambiar PlayerCard",
        card_select = "Elegir carta",
        card_test = "Probar carta AHORA",
        anti_lag = "Anti-Lag",
        anti_lag_tip = "Igual que Modo Rendimiento (baja lag)",
        predict = "Predict Aim",
        predict_tip = "Líneas de predicción en enemigos",
        predict_len = "Largo de Predicción",
        predict_color = "Color Predict",
        optimal_spot = "Posición Óptima",
        optimal_spot_tip = "Marca dónde pararte según la pelota",
        optimal_on = "Posición Óptima ON",
        optimal_off = "Posición Óptima OFF",
        fps = "Contador FPS",
        fps_tip = "FPS fijo arriba de la pantalla",
        potato = "Anti-Lag / Rendimiento",
        potato_tip = "Baja gráficos locales (niveles abajo)",
        fps_boost = "Boost FPS masivo",
        fps_boost_tip = "Cielo gris, saca VFX/luces/texturas para ranked",
        auto_spinner = "Auto Spinner",
        auto_spinner_tip = "Gira hasta obtener el estilo objetivo",
        auto_spinner_target = "Estilo objetivo",
        auto_spinner_slot = "Slot de estilo",
        auto_spinner_on = "Auto Spinner ON",
        auto_spinner_off = "Auto Spinner OFF",
        auto_spinner_got = "Estilo alcanzado — sin rollback",
        auto_spinner_zone = "Auto Spinner + Rollback",
        auto_spinner_rb_every = "Rollback cada X giros",
        auto_spinner_rb_every_tip = "Si no sale el objetivo, rollback tras X giros",
        auto_spinner_use_end = "Usar Rollback END",
        auto_spinner_spins = "Giros esta sesion",
        auto_spinner_rb_now = "Haciendo rollback (sin objetivo)...",
        perf_level = "Nivel de Rendimiento",
        perf_light = "Ligero",
        perf_bal = "Equilibrado",
        perf_max = "Máximo",
        bar_tsh = "Lock Barra TSH",
        bar_tsh_tip = "Mantiene la barra especial Timeskip llena (local)",
        work_on_serves = "Funciona en Serves",
        work_on_serves_tip = "Si esta apagado, el lock TSH no boostea serves",
        auto_tilt = "Auto Tilt Switch",
        auto_tilt_tip = "Direccion opuesta y snap-back cerca del spike",
        auto_tilt_timing = "Timing del switch (ms)",
        auto_tilt_h = "Movimiento horizontal",
        auto_tilt_v = "Movimiento vertical",
        auto_tilt_d = "Soporte diagonal",
        hitbox_stealth = "Hitbox stealth",
        hitbox_stealth_tip = "Hitbox menos obvia (nombre oculto, CanQuery off)",
        bar_ronin = "Lock Barra Ronin",
        bar_ronin_tip = "Mantiene la barra Samurai/Ronin llena (local)",
        bar_kazana = "Lock Barra Kazana",
        bar_kazana_tip = "Mantiene la carga Kazana lista (local)",
        streamer = "Modo Streamer",
        streamer_tip = "Oculta nombres de otros jugadores",
        unlock_all = "Desbloquear Todo (Visual)",
        unlock_all_tip = "SOLO CLIENTE: desbloquea y equipa cosméticos/emotes en TU pantalla. Los demás te ven normal. No estilos/gemas/yen/giros.",
        unlock_on = "Unlock All ON - cosméticos locales",
        unlock_off = "Unlock All OFF",
        last_updated = "Actualizado: ",
        creator = "Creador: thiagxjzu3",
        ui_lib = "UI: Obsidian",
        enjoy = "¡Disfruta el script!",
        rb_l1 = "Dos rollbacks: Clásico + END",
        rb_l2 = "Envía payload UpdateKeybind y hace rejoin",
        rb_l3 = "Usar justo después de gastar. ~3 giros típico",
        rb_run = "Rollback Clásico",
        rb_tip = "Rollback original de KingsHub + rejoin",
        rb_run_beta = "Rollback (END)",
        rb_tip_beta = "END: SettingsService UpdateKeybind + teleport",
        rb_l4 = "Serás teletransportado automáticamente",
        menu_bind = "Tecla del menú",
        online_users = "Usuarios en línea",
        online_tip = "Heartbeat anónimo a tu API",
        online_toggle = "Contador en vivo",
        online_off = "Contador off / sin URL de API",
        online_err = "API de online no responde",
        unload = "Cerrar Script",
        copy_discord = "Copiar Discord",
        discord_ok = "Link de Discord copiado",
        discord_fail = "Portapapeles no disponible",
        welcome = "Bienvenido a AGX Hub VBL by thiagxjzu3. ¡Disfruta!",
        change_lang = "Volver a elegir idioma",
        change_lang_tip = "Abre el selector de idioma ahora",
        loaded = " cargado | ",
        pick_title = "Elige tu idioma",
        pick_sub = "Select language / Elige el idioma",
        pick_en = "English",
        pick_es = "Español",
        on = "ON",
        off = "OFF",
        studs = " studs",
        pico = "Pico",
        pico_locked = "Botón Pico bloqueado",
        pico_unlocked = "Botón Pico desbloqueado",
        desync_on = "Desync ON - lag visual (rejoin para revertir del todo)",
        desync_off = "Desync OFF (rejoin si sigue raro)",
        silent_on = "Silent Spike ON - DoMove Spike (Pico / tecla)",
        silent_off = "Silent Spike OFF",
        unloading = "Descargando",
        rb_sending = "Rollback: enviando payload...",
        rb_fail = "Rollback falló",
        rb_ok = "Rollback enviado. Rejoin...",
        mod_detect = "Moderador detectado: ",
        mod_leave = " - saliendo",
        mod_join = "Moderador entró: ",
    },
}

local function L(key)
    local pack = Locales[CurrentLang] or Locales.en
    return pack[key] or Locales.en[key] or key
end





local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library, ThemeManager, SaveManager

local function safeLoad(url)
    local ok, src = pcall(function() return game:HttpGet(url) end)
    if not ok or type(src) ~= "string" or #src < 100 then return nil end
    local ok2, res = pcall(function() return loadstring(src)() end)
    if ok2 then return res end
    return nil
end

Library = safeLoad(repo .. "Library.lua")
task.wait(0.15)
if Library then
    ThemeManager = safeLoad(repo .. "addons/ThemeManager.lua")
    task.wait(0.1)
    SaveManager = safeLoad(repo .. "addons/SaveManager.lua")
end
if not Library then
    warn("[AGX Hub VBL] Failed to load UI library")
    return
end

local Options = Library.Options
local Toggles = Library.Toggles
Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true
Library.ShowCustomCursor = false
pcall(function() Library:SetNotifySide("Left") end)


local function kingsOnlineEnsureSession()
    if KingsOnlineSession then return KingsOnlineSession end
    local id = nil
    pcall(function()
        if type(generateGUID) == "function" then
            id = tostring(generateGUID()):gsub("%W", ""):sub(1, 24)
        end
    end)
    if not id or id == "" then
        id = tostring(math.random(100000, 999999)) .. tostring(os.clock()):gsub("%W", "")
        id = id:sub(1, 24)
    end
    KingsOnlineSession = id
    return id
end

local function kingsOnlineUpdateLabel()
    pcall(function()
        if KingsOnlineLabel and KingsOnlineLabel.SetText then
            local base = L("online_users")
            if not KingsOnlineApiUrl or KingsOnlineApiUrl == "" or not KingsOnlineEnabled then
                KingsOnlineLabel:SetText(base .. ": -")
            else
                KingsOnlineLabel:SetText(base .. ": " .. tostring(KingsOnlineCount))
            end
        end
    end)
end

local function kingsOnlineHeartbeat()
    if not KingsOnlineEnabled then return end
    if type(KingsOnlineApiUrl) ~= "string" or KingsOnlineApiUrl == "" then return end
    if type(game.HttpGet) ~= "function" and type(request) ~= "function" and type(http_request) ~= "function" then
        return
    end
    local id = kingsOnlineEnsureSession()
    local url = KingsOnlineApiUrl:gsub("/+$", "") .. "/heartbeat"
    local body = game:GetService("HttpService"):JSONEncode({ id = id })
    local ok, res = pcall(function()
        if type(request) == "function" then
            local r = request({
                Url = url,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = body,
            })
            return r and (r.Body or r.body)
        elseif type(http_request) == "function" then
            local r = http_request({
                Url = url,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = body,
            })
            return r and (r.Body or r.body)
        end
        return game:HttpGet(KingsOnlineApiUrl:gsub("/+$", "") .. "/count")
    end)
    if ok and type(res) == "string" and res ~= "" then
        local data = nil
        pcall(function()
            data = game:GetService("HttpService"):JSONDecode(res)
        end)
        if type(data) == "table" and tonumber(data.online) then
            KingsOnlineCount = math.floor(tonumber(data.online))
            kingsOnlineUpdateLabel()
        end
    end
end


local function notify(msg, t)
    pcall(function()
        Library:Notify({ Title = ScriptName, Description = tostring(msg), Time = t or 6 })
    end)
end

local HitboxEnabled = false
local HitboxSize = 10
local HitboxColor = Color3.fromRGB(0, 255, 0)
local HitboxTransparency = 0.95
local PerfLevel = "Balanced"
local TSHBarLockEnabled = false
local TSHWorkOnServes = true
local RoninBarLockEnabled = false
local KazanaBarLockEnabled = false
local AutoTiltEnabled = false
local AutoTiltTimingMs = 0
local AutoTiltHorizontal = true
local AutoTiltVertical = false
local AutoTiltDiagonal = false
local AutoTiltLastSnap = 0
local HitboxStealth = true
local AutoStrongServeEnabled = false
local AutoStrongServeEveryServeEnabled = false
local ServeBoostPower = 1
local ForceStrongServe = false
local DirectionalHitEnabled = false
local AimbotCornerEnabled = false
local CameraJumpEnabled = false
local MaxPowerSpikeEnabled = false
local SilentSpikeEnabled = false
local lastSilentSpike = 0
local SilentSpikeLockBtn = false
local ShowFpsCounter = true
local fpsGui = nil
local DesyncEnabled = false
local desyncConns = {}
local AntiModEnabled = false
local StreamerModeEnabled = false
local PredictAimEnabled = false
local PredictAimColor = Color3.fromRGB(255, 255, 0)
local PredictAimLength = 25
local OptimalSpotEnabled = false
local optimalSpotPart = nil
local JumpBoostEnabled = false
local JumpBoostMult = 1.35
local SpikeBoostEnabled = false
local SpikeBoostCharge = 1
local PerfectSpikeAssistEnabled = true
local NoCooldownEnabled = false
local NoCooldownActions = {
    Spike = true,
    Serve = false,
    Block = false,
    Dive = false,
    Set = false,
    Receive = false,
    Ability = false,
}
local OfficialPathEnabled = true
local ScoreEffectEnabled = false
local ForceScoreEnabled = false
local lastForceScore = 0
local PotatoModeEnabled = false
local MassiveFpsBoost = false
local AutoSpinnerEnabled = false
local AutoSpinnerTarget = ""
local AutoSpinnerSlot = 1
local AutoSpinnerBusy = false
local AutoSpinnerCount = 0
local AutoSpinnerRollbackEvery = 10
local AutoSpinnerUseEndRollback = false
local SPINNER_SAVE_PATH = "AGXHubVBL_Spinner.json"
local UnlockAllVisualEnabled = false
local unlockAllConns = {}
local ballJumpRemote, ballInteractRemote
local maxPowerPhase = 0
local PredictAimObjects = {}
local silentSpikeGui = nil
local streamerOriginalDisplay = {}
local moderatorList = {
    "ROBLOX", "Roblox", "Admin", "Moderator", "VolleyballLegends",
}

local function cacheBallRemotes()
    pcall(function()
        local services = ReplicatedStorage:FindFirstChild("Packages")
        if not services then return end
        services = services:FindFirstChild("_Index")
        if not services then return end
        services = services:FindFirstChild("sleitnick_knit@1.7.0")
        if not services then return end
        services = services:FindFirstChild("knit")
        if not services then return end
        services = services:FindFirstChild("Services")
        if not services then return end
        local bs = services:FindFirstChild("BallService")
        local rf = bs and bs:FindFirstChild("RF")
        if rf then
            ballJumpRemote = rf:FindFirstChild("Jump") or ballJumpRemote
            ballInteractRemote = rf:FindFirstChild("Interact") or ballInteractRemote
        end
    end)
end
cacheBallRemotes()
task.spawn(function()
    for _ = 1, 8 do
        if ballJumpRemote and ballInteractRemote then break end
        task.wait(1)
        cacheBallRemotes()
    end
end)

local function modifyBallHitbox()
    local size = HitboxSize
    if size <= 0 then return end
    local stealth = HitboxStealth
    local partName = stealth and "Collision" or "ExtendedHitbox"
    local visName = stealth and "Collision" or "ExtendedHitbox"
    for _, v in pairs(workspace:GetChildren()) do
        if tostring(v.Name):find("CLIENT_BALL") and v:IsA("Model") then
            local ball = v:FindFirstChild("Ball")
            if ball and ball:IsA("BasePart") then
                local hb = v:FindFirstChild(visName) or v:FindFirstChild("ExtendedHitbox") or v:FindFirstChild("Collision")
                if hb and hb:IsA("BasePart") then
                    hb.Size = Vector3.new(size, size, size)
                    hb.Color = stealth and ball.Color or HitboxColor
                    hb.Transparency = stealth and math.max(HitboxTransparency, 0.92) or HitboxTransparency
                    hb.CanCollide = false
                    hb.Massless = true
                    pcall(function() hb.CanQuery = false end)
                    pcall(function() hb.CanTouch = true end)
                    hb.CFrame = ball.CFrame
                else
                    local part = Instance.new("Part")
                    part.Name = partName
                    part.Size = Vector3.new(size, size, size)
                    part.Anchored = false
                    part.CanCollide = false
                    part.Massless = true
                    part.Material = Enum.Material.ForceField
                    part.Color = stealth and ball.Color or HitboxColor
                    part.Transparency = stealth and math.max(HitboxTransparency, 0.92) or HitboxTransparency
                    part.CastShadow = false
                    pcall(function() part.CanQuery = false end)
                    pcall(function() part.CanTouch = true end)
                    part.CFrame = ball.CFrame
                    part.Parent = v
                    local w = Instance.new("WeldConstraint")
                    w.Part0 = ball
                    w.Part1 = part
                    w.Parent = part
                end
            end
        end
    end
end

local function removeHitboxes()
    for _, v in pairs(workspace:GetChildren()) do
        if tostring(v.Name):find("CLIENT_BALL") and v:IsA("Model") then
            for _, name in ipairs({ "ExtendedHitbox", "Collision" }) do
                local hb = v:FindFirstChild(name)
                if hb then hb:Destroy() end
            end
        end
    end
end

local function getBallId(model)
    if not model then return nil end
    local name = tostring(model.Name or "")
    local id = tonumber(name:match("(%d+)"))
    if id then return id end
    for _, attr in ipairs({ "BallId", "Id", "ballId", "ID", "NetId" }) do
        local v = model:GetAttribute(attr)
        if v ~= nil then
            local n = tonumber(v)
            if n then return n end
        end
    end
    local val = model:FindFirstChild("BallId") or model:FindFirstChild("Id")
    if val and val:IsA("ValueBase") then
        return tonumber(val.Value)
    end
    return nil
end

local doMoveRemote = nil
local function cacheDoMove()
    pcall(function()
        if doMoveRemote and doMoveRemote.Parent then return end
        local packages = ReplicatedStorage:FindFirstChild("Packages")
        local index = packages and packages:FindFirstChild("_Index")
        local knitPkg = index and index:FindFirstChild("sleitnick_knit@1.7.0")
        local knit = knitPkg and knitPkg:FindFirstChild("knit")
        local services = knit and knit:FindFirstChild("Services")
        local bs = services and services:FindFirstChild("BallService")
        local re = bs and bs:FindFirstChild("RE")
        doMoveRemote = re and re:FindFirstChild("DoMove")
    end)
end

local function getFireSignal()
    local candidates = {}
    pcall(function() table.insert(candidates, firesignal) end)
    pcall(function()
        if getgenv then table.insert(candidates, getgenv().firesignal) end
    end)
    pcall(function()
        if getrenv then table.insert(candidates, getrenv().firesignal) end
    end)
    pcall(function()
        if getfenv then table.insert(candidates, getfenv().firesignal) end
    end)
    for _, fn in ipairs(candidates) do
        if type(fn) == "function" then return fn end
    end
    return nil
end

local function getNetDistance(root)
    if not root then return 20 end
    local netPos = nil
    pcall(function()
        local map = workspace:FindFirstChild("Map")
        local bco = map and map:FindFirstChild("BallCollideOnly")
        local net = bco and bco:FindFirstChild("Net")
        if net then
            netPos = net:IsA("BasePart") and net.Position or net:GetPivot().Position
        end
    end)
    if not netPos then
        netPos = Vector3.new(root.Position.X, root.Position.Y, 0)
    end
    local flat = Vector3.new(root.Position.X - netPos.X, 0, root.Position.Z - netPos.Z)
    return flat.Magnitude
end

local function getSpikeAim(root)
    local cam = workspace.CurrentCamera
    local look = (cam and cam.CFrame.LookVector) or Vector3.new(0, 0.05, -1)
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.05 then
        flat = Vector3.new(0, 0, -1)
    else
        flat = flat.Unit
    end

    local dist = getNetDistance(root)
    local t = math.clamp(dist / 35, 0, 1)
    local y = -0.12 + t * 0.34

    if root then
        local vel = root.AssemblyLinearVelocity or root.Velocity or Vector3.zero
        local speedFlat = Vector3.new(vel.X, 0, vel.Z)
        if speedFlat.Magnitude > 2 then
            local towardNet = -flat
            local approach = speedFlat.Unit:Dot(flat)
            y = y - math.clamp(approach, -1, 1) * 0.04
        end
    end

    y = math.clamp(y, -0.15, 0.28)
    look = Vector3.new(flat.X, y, flat.Z)
    if look.Magnitude > 1e-4 then look = look.Unit end
    return look, flat, dist, y
end

local function fireSpikePayload(root, model)
    cacheBallRemotes()
    cacheDoMove()
    local look, flat = getSpikeAim(root)
    local id = getBallId(model)

    local fs = getFireSignal()
    if fs and doMoveRemote then
        pcall(function() fs(doMoveRemote.OnClientEvent, "Spike", false, false, look) end)
        pcall(function() fs(doMoveRemote.OnClientEvent, "Spike", false, false) end)
    elseif doMoveRemote and type(getconnections) == "function" then
        pcall(function()
            for _, conn in ipairs(getconnections(doMoveRemote.OnClientEvent)) do
                pcall(function()
                    if conn.Fire then
                        conn:Fire("Spike", false, false, look)
                    elseif conn.Function then
                        conn.Function("Spike", false, false, look)
                    end
                end)
            end
        end)
    end

    if ballInteractRemote then
        local payload = {
            Charge = 1,
            Move = "Spike",
            Action = "Spike",
            SpecialCharge = 0,
            TiltDirection = Vector3.new(flat.X, 0.14, flat.Z),
            LookVector = look,
            Direction = look,
            MoveDirection = Vector3.new(0, 0, 0),
            ClientCanRunSpecial = false,
            From = "Client",
            Timestamp = tick(),
            CustomClient = {},
        }
        if id then payload.BallId = id end
        applyNoCooldownToPayload(payload)
        pcall(function()
            if ballInteractRemote:IsA("RemoteFunction") then
                ballInteractRemote:InvokeServer(payload)
            else
                ballInteractRemote:FireServer(payload)
            end
        end)
    end
    return true
end

local function getAimLook(root)
    local look = root.CFrame.LookVector
    local cam = workspace.CurrentCamera
    if DirectionalHitEnabled and cam then look = cam.CFrame.LookVector end
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
    return look.Unit, flat
end


local function actionHasNoCD(act)
    if not NoCooldownEnabled then return false end
    act = tostring(act or ""):lower()
    if act:find("spike") then return NoCooldownActions.Spike end
    if act:find("serve") then return NoCooldownActions.Serve end
    if act:find("block") then return NoCooldownActions.Block end
    if act:find("dive") then return NoCooldownActions.Dive end
    if act == "set" or act:find("jumpset") then return NoCooldownActions.Set end
    if act:find("receive") or act:find("bump") then return NoCooldownActions.Receive end
    if act:find("ability") or act:find("special") or act:find("ult") then return NoCooldownActions.Ability end
    return false
end

local function applyNoCooldownToPayload(data)
    if type(data) ~= "table" then return end
    local act = data.Action or data.Move or data.action or data.move
    if not actionHasNoCD(act) then return end
    data.Cooldown = 0
    data.cooldown = 0
    data.Debounce = 0
    data.debounce = false
    data.NoCooldown = true
    data.CanAct = true
    data.CanSpike = true
    data.ActionCooldown = 0
    data.Recover = 0
    data.Recovery = 0
    if data.Charge == nil then data.Charge = 1 end
end

local function runNoCooldownClear()
    if not NoCooldownEnabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    local function clearAttr(obj)
        if not obj then return end
        for name, val in pairs(obj:GetAttributes()) do
            local lower = tostring(name):lower()
            local isCd = lower:find("cooldown", 1, true) or lower:find("debounce", 1, true)
                or lower:find("_cd", 1, true) or lower:find("cd_", 1, true)
                or lower:find("recover", 1, true) or lower:find("candact", 1, true)
                or lower:find("actiondelay", 1, true) or lower:find("nextaction", 1, true)
            if isCd then
            local should = NoCooldownActions.Spike or NoCooldownActions.Serve or NoCooldownActions.Block
                or NoCooldownActions.Dive or NoCooldownActions.Set or NoCooldownActions.Receive or NoCooldownActions.Ability
            if NoCooldownActions.Spike and (lower:find("spike") or lower:find("hit")) then should = true end
            if NoCooldownActions.Serve and lower:find("serve") then should = true end
            if NoCooldownActions.Block and lower:find("block") then should = true end
            if NoCooldownActions.Dive and lower:find("dive") then should = true end
            if NoCooldownActions.Set and (lower:find("set") or lower:find("toss")) then should = true end
            if NoCooldownActions.Receive and (lower:find("receive") or lower:find("bump")) then should = true end
            if NoCooldownActions.Ability and (lower:find("ability") or lower:find("special") or lower:find("ult")) then should = true end
            if should then
                pcall(function()
                    if type(val) == "number" then obj:SetAttribute(name, 0)
                    elseif type(val) == "boolean" then obj:SetAttribute(name, false) end
                end)
            end
            end
        end
    end
    clearAttr(char)
    clearAttr(char:FindFirstChildOfClass("Humanoid"))
    for _, inst in ipairs(char:GetDescendants()) do
        if inst:IsA("NumberValue") or inst:IsA("IntValue") or inst:IsA("BoolValue") then
            local n = inst.Name:lower()
            if n:find("cooldown") or n:find("debounce") or n:find("_cd") or n:find("recover") then
                pcall(function()
                    if inst:IsA("BoolValue") then inst.Value = false
                    else inst.Value = 0 end
                end)
            end
        end
    end
    clearAttr(LocalPlayer)
end

local function fireMove(action, root, model, ball, hb)
    if not OfficialPathEnabled or not ballInteractRemote then return false end
    return pcall(function()
        local look, tilt = getAimLook(root)
        local charge = 1
        if (action == "Spike" or action == "spike") then
            if SpikeBoostEnabled then charge = math.clamp(tonumber(SpikeBoostCharge) or 1, 0, 1) end
            if PerfectSpikeAssistEnabled then charge = 1 end
        end
        local payload = {
            Action = action, Charge = charge, LookVector = look,
            TiltDirection = tilt, MoveDirection = tilt, From = "Client", SpecialCharge = 0.000001,
        }
        local id = getBallId(model)
        if id then payload.BallId = id end
        applyNoCooldownToPayload(payload)
        if ballInteractRemote:IsA("RemoteFunction") then
            ballInteractRemote:InvokeServer(payload)
        else
            ballInteractRemote:FireServer(payload)
        end
    end)
end

local function fireJump()
    cacheBallRemotes()
    pcall(function()
        if not ballJumpRemote then return end
        if ballJumpRemote:IsA("RemoteFunction") then
            ballJumpRemote:InvokeServer()
        else
            ballJumpRemote:FireServer()
        end
    end)
end

local function findBallNear(maxDist)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local best, bestD, bestModel, bestBall, bestHb = nil, maxDist or 22, nil, nil, nil
    for _, v in pairs(workspace:GetChildren()) do
        local n = tostring(v.Name or "")
        if (n:find("CLIENT_BALL") or n:find("BALL")) and v:IsA("Model") then
            local ball = v:FindFirstChildWhichIsA("BasePart")
            if ball then
                local hb = v:FindFirstChild("ExtendedHitbox")
                local aim = hb or ball
                local d = (root.Position - aim.Position).Magnitude
                if d < bestD then
                    bestD, best, bestModel, bestBall, bestHb = d, aim, v, ball, hb
                end
            end
        end
    end
    return best, bestModel, bestBall, bestHb
end

local function stopSpikeAnims(char)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then return end
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        local ok, n = pcall(function()
            local a = track.Animation
            if a then return (tostring(a.AnimationId or "") .. " " .. tostring(a.Name or "")):lower() end
            return tostring(track.Name or ""):lower()
        end)
        n = (ok and n) or ""
        if n:find("spike") or n:find("attack") or n:find("swing") or n:find("hit")
            or n:find("set") or n:find("bump") or n:find("receive") then
            pcall(function() track:Stop(0) end)
            pcall(function() track:AdjustSpeed(0) end)
        end
    end
end

local silentMute = { active = false, conns = {}, untilT = 0 }

local function silentMuteStart(duration)
    duration = duration or 0.35
    silentMute.active = true
    silentMute.untilT = os.clock() + duration
    local char = LocalPlayer.Character
    if char then
        stopSpikeAnims(char)
        local hum = char:FindFirstChildOfClass("Humanoid")
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        if animator then
            table.insert(silentMute.conns, animator.AnimationPlayed:Connect(function(track)
                if not silentMute.active or os.clock() > silentMute.untilT then return end
                pcall(function() track:Stop(0) end)
            end))
        end
    end
    pcall(function()
        for _, s in ipairs(workspace:GetDescendants()) do
            if s:IsA("Sound") and s.IsPlaying then
                local n = string.lower(s.Name)
                if n:find("spike") or n:find("hit") or n:find("swing") then
                    pcall(function() s.Volume = 0 end)
                end
            end
        end
    end)
end

local function silentMuteStop()
    silentMute.active = false
    for _, c in ipairs(silentMute.conns) do
        pcall(function() c:Disconnect() end)
    end
    silentMute.conns = {}
end

local function getDoMoveRemote()
    local ok, remote = pcall(function()
        return ReplicatedStorage.Packages._Index["sleitnick_knit@1.7.0"].knit.Services.BallService.RE.DoMove
    end)
    if ok and remote then return remote end
    return nil
end

local function doSilentSpike()
    if not SilentSpikeEnabled then return end
    local cd = 0.12
    if NoCooldownEnabled and NoCooldownActions.Spike then cd = 0.04 end
    if tick() - lastSilentSpike < cd then return end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    lastSilentSpike = tick()

    local cam = workspace.CurrentCamera
    local camLook = cam and cam.CFrame.LookVector or root.CFrame.LookVector
    local flat = Vector3.new(camLook.X, 0, camLook.Z)
    if flat.Magnitude > 0.01 then
        pcall(function()
            root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
        end)
    end

    silentMuteStart(0.45)

    local aim, model = findBallNear(32)
    if model then
        pcall(function() fireSpikePayload(root, model) end)
    else
        pcall(function()
            local look, fl = getSpikeAim(root)
            local doMove = getDoMoveRemote and getDoMoveRemote() or doMoveRemote
            if not doMove then
                pcall(cacheDoMove)
                doMove = doMoveRemote
            end
            local fs = getFireSignal and getFireSignal() or (type(firesignal) == "function" and firesignal)
            if fs and doMove then
                fs(doMove.OnClientEvent, "Spike", false, false, look)
                fs(doMove.OnClientEvent, "Spike", false, false)
            end
            if ballInteractRemote then
                local payload = {
                    Charge = 1,
                    Move = "Spike",
                    Action = "Spike",
                    SpecialCharge = 0.000001,
                    TiltDirection = Vector3.new(fl.X, 0.12, fl.Z),
                    LookVector = look,
                    Direction = look,
                    MoveDirection = Vector3.new(0, 0, 0),
                    From = "Client",
                    Timestamp = tick(),
                }
                applyNoCooldownToPayload(payload)
                if ballInteractRemote:IsA("RemoteFunction") then
                    ballInteractRemote:InvokeServer(payload)
                else
                    ballInteractRemote:FireServer(payload)
                end
            end
        end)
    end

    task.delay(0.05, function() stopSpikeAnims(LocalPlayer.Character) end)
    task.delay(0.12, function() stopSpikeAnims(LocalPlayer.Character) end)
    task.delay(0.4, function()
        silentMuteStop()
        stopSpikeAnims(LocalPlayer.Character)
    end)
end

local function onSilentSpikeKey()
    if not SilentSpikeEnabled then return end
    doSilentSpike()
end

local function destroySilentSpikeButton()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return end
    local old = pg:FindFirstChild("KingsHub_SilentSpike")
    if old then old:Destroy() end
end

local function createSilentSpikeButton()
    destroySilentSpikeButton()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "AGXHubVBL_SilentSpike"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(gui) end
    end)
    gui.Parent = pg

    local btn = Instance.new("TextButton")
    btn.Name = "Pico"
    btn.Size = UDim2.new(0, 64, 0, 64)
    btn.Position = UDim2.new(0.82, 0, 0.72, 0)
    btn.BackgroundColor3 = Color3.fromRGB(30, 32, 38)
    btn.BackgroundTransparency = 0.15
    btn.Text = L("pico")
    btn.TextColor3 = Color3.fromRGB(80, 255, 160)
    btn.TextSize = 17
    btn.Font = Enum.Font.GothamBold
    btn.AutoButtonColor = true
    btn.ZIndex = 10
    btn.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(80, 255, 160)
    stroke.Thickness = 2.5
    stroke.Transparency = 0.2
    stroke.Parent = btn

    local dragging = false
    local moved = false
    local dragStart, startPos
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = btn.Position
        end
    end)
    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            if dragging and not moved then
                doSilentSpike()
            end
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not dragging or not dragStart then return end
        if SilentSpikeLockBtn then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            if delta.Magnitude > 12 then moved = true end
            if moved then
                btn.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end
    end)
end

local function autoStrongServe()
    local pg = LocalPlayer.PlayerGui
    local power = pg and pg:FindFirstChild("Interface") and pg.Interface:FindFirstChild("Game") and pg.Interface.Game:FindFirstChild("Power")
    if not power or not power.Visible then return end
    local arrow, extra = power:FindFirstChild("Arrow"), power:FindFirstChild("ExtraPower")
    if not arrow or not extra then return end
    local ax = arrow.AbsolutePosition.X + arrow.AbsoluteSize.X / 2
    local left, right = extra.AbsolutePosition.X, extra.AbsolutePosition.X + extra.AbsoluteSize.X
    local overlapY = arrow.AbsolutePosition.Y < extra.AbsolutePosition.Y + extra.AbsoluteSize.Y
        and arrow.AbsolutePosition.Y + arrow.AbsoluteSize.Y > extra.AbsolutePosition.Y
    if ax >= left and ax <= right and overlapY then
        local VIM = game:GetService("VirtualInputManager")
        local cy = arrow.AbsolutePosition.Y + arrow.AbsoluteSize.Y / 2
        VIM:SendMouseButtonEvent(ax, cy, 0, true, game, 1)
        task.wait(0.04)
        VIM:SendMouseButtonEvent(ax, cy, 0, false, game, 1)
    end
end

pcall(function()
    local originalNamecall
    local handler = function(self, ...)
        local method = getnamecallmethod()
        local n = select("#", ...)
        local args = { ... }
        if method == "InvokeServer" or method == "FireServer" then
            local name = ""
            pcall(function() name = tostring(self.Name or "") end)
            if name == "Interact" and type(args[1]) == "table" then
                local data = args[1]
                if DirectionalHitEnabled then
                    local cam = workspace.CurrentCamera
                    if cam and data.LookVector ~= nil then
                        local look = cam.CFrame.LookVector
                        local y = (type(data.LookVector) == "Vector3") and data.LookVector.Y or 0
                        local lv = Vector3.new(look.X, y, look.Z)
                        if lv.Magnitude > 0.001 then data.LookVector = lv.Unit end
                    end
                end
                local act = tostring(data.Action or "")
                if act == "Spike" or act == "spike" then
                    if SpikeBoostEnabled then data.Charge = math.clamp(tonumber(SpikeBoostCharge) or 1, 0, 1) end
                    if PerfectSpikeAssistEnabled then
                        data.Charge = 1
                        if not data.SpecialCharge or (tonumber(data.SpecialCharge) or 0) < 0.000001 then
                            data.SpecialCharge = 0.000001
                        end
                    end
                end
                applyNoCooldownToPayload(data)
            end
            if AutoStrongServeEveryServeEnabled and name == "Serve" and args[2] ~= nil then
                args[2] = ServeBoostPower
            end
        end
        return originalNamecall(self, unpack(args, 1, n))
    end
    task.defer(function()
        task.wait(1)
        pcall(function()
            if type(newcclosure) == "function" then
                originalNamecall = hookmetamethod(game, "__namecall", newcclosure(handler))
            else
                originalNamecall = hookmetamethod(game, "__namecall", handler)
            end
        end)
    end)
end)

-- CORNER AIMBOT
local cam = workspace.CurrentCamera
local courtCenter = Vector3.new(-393, -24.2, -1356.6)
local courtW, courtL = 52, 102
local netZ, floorY = -1356.6, -24.2
local CornerFOV = 250
local cornerMySide, cornerCurrent, cornerPinning = nil, nil, false
local cornerPts = { Left = Vector3.zero, Right = Vector3.zero }
local cornerLastJump, cornerWasAir = 0, false
local cornerFolder = Instance.new("Folder")
cornerFolder.Name = "CornerAimVFX"
cornerFolder.Parent = workspace

local function makeMark(name, pos)
    local p = Instance.new("Part")
    p.Name, p.Anchored, p.CanCollide = name, true, false
    p.CanQuery, p.CanTouch = false, false
    p.Material = Enum.Material.SmoothPlastic
    p.Color = Color3.fromRGB(25, 28, 30)
    p.Shape = Enum.PartType.Ball
    p.Size = Vector3.new(3, 1.6, 3)
    p.Position, p.Transparency = pos, 0.35
    p.Parent = cornerFolder
    return p
end

local function findCourt()
    local map = workspace:FindFirstChild("Map")
    local court = map and map:FindFirstChild("Court")
    if court and court:IsA("BasePart") then
        courtCenter, courtW, courtL = court.Position, court.Size.X, court.Size.Z
        netZ, floorY = court.Position.Z, court.Position.Y
    end
end
findCourt()

local function getSide()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return cornerMySide end
    local d = hrp.Position.Z - netZ
    if math.abs(d) < 6 then return cornerMySide end
    return d > 0 and 1 or -1
end

local function corners()
    local s = getSide()
    if s then cornerMySide = s end
    if not cornerMySide then
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        cornerMySide = (hrp and hrp.CFrame.LookVector.Z > 0) and -1 or 1
    end
    local enemy = -cornerMySide
    local deepZ = courtCenter.Z + enemy * (courtL / 2 - 3)
    return {
        Right = Vector3.new(courtCenter.X + (courtW / 2 - 2.5), floorY + 1, deepZ),
        Left = Vector3.new(courtCenter.X - (courtW / 2 - 2.5), floorY + 1, deepZ),
    }
end

cornerPts = corners()
local leftMark = makeMark("LeftHalf", Vector3.new(cornerPts.Left.X, floorY + 0.8, cornerPts.Left.Z))
local rightMark = makeMark("RightHalf", Vector3.new(cornerPts.Right.X, floorY + 0.8, cornerPts.Right.Z))

local function refreshMarks()
    cornerPts = corners()
    leftMark.Position = Vector3.new(cornerPts.Left.X, floorY + 0.8, cornerPts.Left.Z)
    rightMark.Position = Vector3.new(cornerPts.Right.X, floorY + 0.8, cornerPts.Right.Z)
end

local function pickCorner()
    local m = UserInputService:GetMouseLocation()
    local inset = GuiService:GetGuiInset()
    local mp = Vector2.new(m.X, m.Y - inset.Y)
    local best, bestD = nil, CornerFOV
    for name, pos in pairs(cornerPts) do
        local sp, vis = cam:WorldToViewportPoint(pos + Vector3.new(0, 2, 0))
        if vis then
            local d = (Vector2.new(sp.X, sp.Y) - mp).Magnitude
            if d < bestD then bestD, best = d, name end
        end
    end
    return best
end

local function snapTo(pos)
    if cornerPinning then return end
    cornerPinning = true
    task.spawn(function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if not hrp then cornerPinning = false return end
        local oldAuto = hum and hum.AutoRotate
        if hum then hum.AutoRotate = false end
        local start = os.clock()
        while os.clock() - start < 1.2 do
            if not AimbotCornerEnabled or not cornerPinning then break end
            hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then break end
            hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then
                local st = hum:GetState()
                if (st == Enum.HumanoidStateType.Landed or st == Enum.HumanoidStateType.Running)
                    and (hrp.Position.Y - floorY) < 4 and os.clock() - start > 0.3 then break end
            end
            local hp = hrp.Position
            hrp.CFrame = CFrame.lookAt(hp, Vector3.new(pos.X, hp.Y, pos.Z))
            task.wait()
        end
        if hum and oldAuto ~= nil then hum.AutoRotate = oldAuto end
        cornerPinning = false
    end)
end

local function doJumpAim()
    if not AimbotCornerEnabled or cornerPinning then return end
    local pick = pickCorner() or cornerCurrent
    if pick and cornerPts[pick] then
        cornerCurrent = pick
        cornerLastJump = os.clock()
        snapTo(cornerPts[pick])
    end
end

local function applyJumpBoost()
    if not JumpBoostEnabled then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    pcall(function()
        if hum.UseJumpPower then hum.JumpPower = 50 * JumpBoostMult
        else hum.JumpHeight = 7.2 * JumpBoostMult end
    end)
end

local DESYNC_ANIM_KEYWORDS = {
    "spike", "set", "bump", "receive", "attack", "hit", "swing", "dig",
}

local desyncGhost = nil
local desyncGhostParts = {}
local desyncLagBuf = {}

local function clearDesyncGhost()
    for _, p in pairs(desyncGhostParts) do
        pcall(function() p:Destroy() end)
    end
    desyncGhostParts = {}
    if desyncGhost then
        pcall(function() desyncGhost:Destroy() end)
        desyncGhost = nil
    end
    desyncLagBuf = {}
end

local function disableDesync()
    for _, c in pairs(desyncConns) do
        pcall(function() c:Disconnect() end)
    end
    desyncConns = {}
    DesyncEnabled = false
    clearDesyncGhost()
    pcall(function()
        settings().Network.IncomingReplicationLag = 0
    end)
    pcall(function()
        if sethiddenproperty then
            sethiddenproperty(LocalPlayer, "MaxSimulationRadius", 1000)
            sethiddenproperty(LocalPlayer, "SimulationRadius", 1000)
        end
    end)
end

local function enableDesync()
    if DesyncEnabled and #desyncConns > 0 then return end
    disableDesync()
    DesyncEnabled = true

    pcall(function()
        settings().Network.IncomingReplicationLag = 0.45
    end)
    pcall(function()
        if sethiddenproperty then
            sethiddenproperty(LocalPlayer, "MaxSimulationRadius", 0)
            sethiddenproperty(LocalPlayer, "SimulationRadius", 0)
        end
    end)
    pcall(function()
        if setfflag then
            pcall(function() setfflag("WorldStepMax", "30") end)
            pcall(function() setfflag("S2PhysicsSenderRate", "5") end)
        end
    end)

    local function makeGhost(char)
        clearDesyncGhost()
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local folder = Instance.new("Folder")
        folder.Name = "AGXHubVBL_DesyncGhost"
        folder.Parent = workspace
        desyncGhost = folder
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                local g = Instance.new("Part")
                g.Name = "Ghost_" .. part.Name
                g.Size = part.Size
                g.CFrame = part.CFrame
                g.Anchored = true
                g.CanCollide = false
                g.CanQuery = false
                g.CanTouch = false
                g.Material = Enum.Material.ForceField
                g.Color = Color3.fromRGB(120, 180, 255)
                g.Transparency = 0.55
                g.Parent = folder
                table.insert(desyncGhostParts, g)
            end
        end
    end

    local function updateGhost(char)
        if not DesyncEnabled or not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        table.insert(desyncLagBuf, { t = tick(), cf = root.CFrame })
        while #desyncLagBuf > 0 and tick() - desyncLagBuf[1].t > 0.35 do
            table.remove(desyncLagBuf, 1)
        end
        local targetCf = desyncLagBuf[1] and desyncLagBuf[1].cf or root.CFrame
        if #desyncGhostParts == 0 then
            makeGhost(char)
        end
        local i = 1
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                local g = desyncGhostParts[i]
                if g and g.Parent then
                    local offset = root.CFrame:ToObjectSpace(part.CFrame)
                    g.CFrame = targetCf * offset
                    g.Size = part.Size
                end
                i = i + 1
            end
        end
    end

    if LocalPlayer.Character then
        task.defer(makeGhost, LocalPlayer.Character)
    end
    table.insert(desyncConns, LocalPlayer.CharacterAdded:Connect(function(char)
        task.wait(0.2)
        if DesyncEnabled then makeGhost(char) end
    end))
    table.insert(desyncConns, RunService.Heartbeat:Connect(function()
        if not DesyncEnabled then return end
        pcall(updateGhost, LocalPlayer.Character)
        pcall(function()
            if settings().Network.IncomingReplicationLag < 0.3 then
                settings().Network.IncomingReplicationLag = 0.45
            end
        end)
    end))
end


UserInputService.JumpRequest:Connect(function()
    if AimbotCornerEnabled then return end
    if not CameraJumpEnabled then return end
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local c = workspace.CurrentCamera
    if not c then return end
    local look = c.CFrame.LookVector
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude > 0 then
        root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
    end
end)


local BarLock = {
    controller = nil,
    patched = nil,
    value = 1,
    rawCharge = 0,
}

local BAR_STYLES = {
    TSH = {
        TimeskipShoyo = true,
        TimeskipShoyo2 = true,
        TimeskipShoyo3 = true,
        TimeskipShoyo4 = true,
    },
    Ronin = {
        Samurai = true,
        Samurai2 = true,
        Ronin = true,
        Ronin2 = true,
    },
    Kazana = {
        Kazana = true,
        Kazana2 = true,
        Kazana3 = true,
    },
}

local function barLockGetController()
    if BarLock.controller then return BarLock.controller end
    local ok, resolved = pcall(function()
        local controllers = game:GetService("ReplicatedFirst"):FindFirstChild("Controllers")
        local module = controllers and controllers:FindFirstChild("SpecialController")
        if not module then return nil end
        return require(module)
    end)
    if ok and type(resolved) == "table" and resolved.ChargeSpring then
        BarLock.controller = resolved
        return resolved
    end
    return nil
end

local function barLockCurrentStyle()
    return tostring(LocalPlayer:GetAttribute("Gameplay_Style") or "")
end

local function barLockStyleEnabled(style)
    if TSHBarLockEnabled and BAR_STYLES.TSH[style] then return true end
    if RoninBarLockEnabled and (BAR_STYLES.Ronin[style] or style:find("Samurai") or style:find("Ronin")) then return true end
    if KazanaBarLockEnabled and (BAR_STYLES.Kazana[style] or style:find("Kazana")) then return true end
    if TSHBarLockEnabled and (style:find("Timeskip") or style:find("Shoyo")) then return true end
    return false
end

local function barLockAnyEnabled()
    return TSHBarLockEnabled or RoninBarLockEnabled or KazanaBarLockEnabled
end

local function isPlayerServing()
    local ok, serving = pcall(function()
        local a = LocalPlayer:GetAttribute("IsServing")
            or LocalPlayer:GetAttribute("Serving")
            or LocalPlayer:GetAttribute("Gameplay_IsServing")
        if a == true then return true end
        local char = LocalPlayer.Character
        if not char then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do
                local n = string.lower(tostring(tr.Name or ""))
                if n:find("serve", 1, true) then return true end
            end
        end
        return false
    end)
    return ok and serving == true
end

local function barLockShouldApply()
    if not barLockAnyEnabled() then return false end
    if not TSHWorkOnServes and isPlayerServing() then
        -- only skip if the only enabled lock is TSH
        if TSHBarLockEnabled and not RoninBarLockEnabled and not KazanaBarLockEnabled then
            return false
        end
    end
    return true
end


local function barLockFullValue(special)
    if special and special.Type == "ActionActivatable" then
        local meta = special.Metadata or {}
        return math.clamp(tonumber(meta.MaxActions) or 1, 1, 2)
    end
    return 1
end

local function barLockPatch(sc)
    if BarLock.patched then return true end
    local spring = sc.ChargeSpring
    if type(spring) ~= "table" then return false end
    local realGet = spring.get
    if type(realGet) ~= "function" then return false end
    rawset(spring, "get", function(self, asDependency)
        local ok, real = pcall(realGet, self, asDependency)
        if type(real) == "number" then
            BarLock.rawCharge = math.clamp(real, 0, 1)
        end
        if barLockShouldApply() and barLockStyleEnabled(barLockCurrentStyle()) then
            return math.min(BarLock.value, 1)
        end
        return ok and real or 0
    end)
    BarLock.patched = { spring = spring, get = realGet }
    return true
end

local function barLockPump()
    if not barLockAnyEnabled() then return end
    local style = barLockCurrentStyle()
    if not barLockStyleEnabled(style) then return end

    local sc = barLockGetController()
    if not sc then return end
    if not BarLock.patched and not barLockPatch(sc) then return end

    local special = nil
    pcall(function()
        if sc.Special and sc.Special.get then
            special = sc.Special:get()
        end
    end)
    if not special then
        pcall(function()
            LocalPlayer:SetAttribute("Special_CooldownTimestamp", 0)
            LocalPlayer:SetAttribute("Special_Charge", 1)
            LocalPlayer:SetAttribute("SpecialCharge", 1)
        end)
        return
    end

    BarLock.value = barLockFullValue(special)
    local kind = special.Type

    if kind == "Charge" then
        pcall(function()
            if sc.ChargeVisibility and sc.ChargeVisibility.get and sc.ChargeVisibility:get() ~= true then
                sc.ChargeVisibility:set(true)
            end
            if sc.Charge and sc.Charge.set then
                sc.Charge:set(BarLock.value)
            end
        end)
        return
    end

    if kind == "Activation" then
        pcall(function()
            if LocalPlayer:GetAttribute("Special_CooldownTimestamp") ~= 0 then
                LocalPlayer:SetAttribute("Special_CooldownTimestamp", 0)
            end
        end)
        return
    end

    if kind == "Action" or kind == "ActionActivatable" then
        local requirement = tonumber((special.Metadata or {}).Requirement) or 0
        if requirement <= 0 then requirement = 1 end
        local filled = requirement * BarLock.value
        pcall(function()
            if LocalPlayer:GetAttribute("Special_Charge") ~= filled then
                LocalPlayer:SetAttribute("Special_Charge", filled)
            end
        end)
    end
end

local function applyBarLocksTick()
    pcall(barLockPump)
end

local function patchTSHBarLock()
    local sc = barLockGetController()
    if sc then barLockPatch(sc) end
    pcall(barLockPump)
end



local function findNearestClientBall(root)
    if not root then return nil, 1e9 end
    local best, bestDist = nil, 1e9
    for _, v in pairs(workspace:GetChildren()) do
        if tostring(v.Name):find("CLIENT_BALL") and v:IsA("Model") then
            local ball = v:FindFirstChild("Ball")
            if ball and ball:IsA("BasePart") then
                local d = (ball.Position - root.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    best = ball
                end
            end
        end
    end
    return best, bestDist
end

local function runAutoTiltSwitch()
    if not AutoTiltEnabled then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root then return end
    local ball, dist = findNearestClientBall(root)
    if not ball or dist > 28 then return end

    local md = hum.MoveDirection
    if md.Magnitude < 0.05 then return end

    local toBall = ball.Position - root.Position
    local flatTo = Vector3.new(toBall.X, 0, toBall.Z)
    if flatTo.Magnitude < 0.05 then return end
    flatTo = flatTo.Unit
    local flatMd = Vector3.new(md.X, 0, md.Z)
    if flatMd.Magnitude < 0.05 then return end
    flatMd = flatMd.Unit

    -- approaching ball
    if flatMd:Dot(flatTo) < 0.35 then return end

    local delay = math.max(0, (tonumber(AutoTiltTimingMs) or 0) / 1000)
    local now = tick()
    if now - AutoTiltLastSnap < 0.12 then return end

    local opp = -flatMd
    local out = Vector3.zero
    if AutoTiltHorizontal then
        out = out + Vector3.new(opp.X, 0, opp.Z)
    end
    if AutoTiltVertical then
        out = out + Vector3.new(0, 0, 0) -- vertical tilt is camera-ish; use slight Y via Move
    end
    if AutoTiltDiagonal then
        out = Vector3.new(opp.X, 0, opp.Z)
    end
    if out.Magnitude < 0.05 then
        out = opp
    end
    out = out.Unit

    task.spawn(function()
        if delay > 0 then task.wait(delay) end
        if not AutoTiltEnabled then return end
        pcall(function()
            hum:Move(out, true)
        end)
        -- snap back toward ball briefly
        task.wait(0.05)
        pcall(function()
            hum:Move(flatTo, true)
        end)
        AutoTiltLastSnap = tick()
    end)
end

local function runMaxPowerSpike()
    if not MaxPowerSpikeEnabled then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local st = hum:GetState()
    if st == Enum.HumanoidStateType.Jumping or st == Enum.HumanoidStateType.Freefall then return end
    if hum.MoveDirection.Magnitude > 0.05 then return end
    maxPowerPhase = maxPowerPhase + 0.22
    hum:Move(Vector3.new(math.sin(maxPowerPhase), 0, math.cos(maxPowerPhase)), true)
end

local function isModerator(name)
    local lower = string.lower(tostring(name or ""))
    for _, m in ipairs(moderatorList) do
        if lower:find(string.lower(m), 1, true) then return true end
    end
    return false
end

local function checkForModerators()
    if not AntiModEnabled then return end
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isModerator(plr.Name) then
            notify("Moderator detected: " .. plr.Name .. " - leaving", 5)
            pcall(function() LocalPlayer:Kick("Anti-Mod: " .. plr.Name) end)
            return
        end
    end
end

Players.PlayerAdded:Connect(function(plr)
    if AntiModEnabled and isModerator(plr.Name) then
        notify("Moderator joined: " .. plr.Name, 5)
        pcall(function() LocalPlayer:Kick("Anti-Mod: " .. plr.Name) end)
    end
end)

local function hidePlayerName(p)
    if not p or p == LocalPlayer then return end
    pcall(function()
        if streamerOriginalDisplay[p] == nil then
            streamerOriginalDisplay[p] = {
                DisplayName = p.DisplayName,
                Name = p.Name,
            }
        end
    end)
    local char = p.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            if streamerOriginalDisplay[p] and streamerOriginalDisplay[p].DisplayDistanceType == nil then
                streamerOriginalDisplay[p].DisplayDistanceType = hum.DisplayDistanceType
                streamerOriginalDisplay[p].NameDisplayDistance = hum.NameDisplayDistance
                streamerOriginalDisplay[p].HealthDisplayDistance = hum.HealthDisplayDistance
            end
            hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            hum.NameDisplayDistance = 0
            hum.HealthDisplayDistance = 0
        end)
    end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BillboardGui") then
            pcall(function()
                if not streamerOriginalDisplay[d] then
                    streamerOriginalDisplay[d] = d.Enabled
                end
                d.Enabled = false
            end)
        elseif d:IsA("TextLabel") or d:IsA("TextBox") then
            local parent = d.Parent
            if parent and (parent:IsA("BillboardGui") or parent:IsA("SurfaceGui")) then
                pcall(function()
                    if streamerOriginalDisplay[d] == nil then
                        streamerOriginalDisplay[d] = d.Text
                    end
                    d.Text = ""
                end)
            end
        end
    end
end

local function restorePlayerName(p)
    if not p then return end
    local char = p.Character
    if not char then return end
    local data = streamerOriginalDisplay[p]
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and type(data) == "table" then
        pcall(function()
            if data.DisplayDistanceType ~= nil then
                hum.DisplayDistanceType = data.DisplayDistanceType
            end
            if data.NameDisplayDistance ~= nil then
                hum.NameDisplayDistance = data.NameDisplayDistance
            end
            if data.HealthDisplayDistance ~= nil then
                hum.HealthDisplayDistance = data.HealthDisplayDistance
            end
        end)
    end
    for _, d in ipairs(char:GetDescendants()) do
        if streamerOriginalDisplay[d] ~= nil then
            pcall(function()
                if d:IsA("BillboardGui") then
                    d.Enabled = streamerOriginalDisplay[d] and true or false
                elseif d:IsA("TextLabel") or d:IsA("TextBox") then
                    d.Text = tostring(streamerOriginalDisplay[d])
                end
            end)
        end
    end
end

local function applyStreamerMode()
    for _, p in pairs(Players:GetPlayers()) do
        hidePlayerName(p)
    end
end

local function disableStreamerMode()
    for _, p in pairs(Players:GetPlayers()) do
        restorePlayerName(p)
    end
    streamerOriginalDisplay = {}
end

Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function()
        if StreamerModeEnabled then
            task.defer(function() hidePlayerName(p) end)
        end
    end)
end)
for _, p in pairs(Players:GetPlayers()) do
    p.CharacterAdded:Connect(function()
        if StreamerModeEnabled then
            task.defer(function() hidePlayerName(p) end)
        end
    end)
end

local function clearPredictAim()
    for plr, obj in pairs(PredictAimObjects) do
        pcall(function()
            if obj then obj:Destroy() end
        end)
        PredictAimObjects[plr] = nil
    end
end

local function updatePredictAim()
    if not PredictAimEnabled then return end
    local len = math.max(5, PredictAimLength or 25)
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root then
                if PredictAimObjects[plr] then
                    PredictAimObjects[plr]:Destroy()
                    PredictAimObjects[plr] = nil
                end
            else
                local dir = root.CFrame.LookVector
                local start = root.Position + Vector3.new(0, 1.5, 0)
                local finish = start + dir * len
                local line = PredictAimObjects[plr]
                if not line or not line.Parent then
                    line = Instance.new("Part")
                    line.Name = "PredictAimLine"
                    line.Anchored = true
                    line.CanCollide = false
                    line.CanQuery = false
                    line.Material = Enum.Material.Neon
                    line.Color = PredictAimColor
                    line.Transparency = 0.35
                    line.Parent = workspace
                    PredictAimObjects[plr] = line
                end
                local mid = (start + finish) / 2
                local dist = (finish - start).Magnitude
                line.Size = Vector3.new(0.2, 0.2, dist)
                line.CFrame = CFrame.lookAt(mid, finish)
                line.Color = PredictAimColor
            end
        end
    end
end

Players.PlayerRemoving:Connect(function(plr)
    if PredictAimObjects[plr] then
        PredictAimObjects[plr]:Destroy()
        PredictAimObjects[plr] = nil
    end
end)


local function destroyOptimalSpot()
    if optimalSpotPart then
        pcall(function() optimalSpotPart:Destroy() end)
        optimalSpotPart = nil
    end
end

local function getBallPhysics()
    for _, v in pairs(workspace:GetChildren()) do
        local n = tostring(v.Name or "")
        if (n:find("CLIENT_BALL") or n:find("BALL")) and v:IsA("Model") then
            local ball = v:FindFirstChildWhichIsA("BasePart")
            if ball then
                return ball, ball.AssemblyLinearVelocity
            end
        end
    end
    return nil, nil
end

local function estimateLanding(ball, vel)
    local pos = ball.Position
    local groundY = pos.Y
    pcall(function()
        local map = workspace:FindFirstChild("Map")
        local court = map and map:FindFirstChild("Court")
        if court then groundY = court.Position.Y + (court.Size.Y / 2) + 0.5 end
    end)
    if not vel or vel.Magnitude < 0.5 then
        return Vector3.new(pos.X, groundY, pos.Z)
    end
    local g = workspace.Gravity
    if g < 1 then g = 196.2 end
    local y0 = pos.Y
    local vy = vel.Y
    local a = -0.5 * g
    local b = vy
    local c = y0 - groundY
    local disc = b * b - 4 * a * c
    local t = nil
    if disc >= 0 and math.abs(a) > 1e-6 then
        local s = math.sqrt(disc)
        local t1 = (-b + s) / (2 * a)
        local t2 = (-b - s) / (2 * a)
        if t1 > 0.05 and t2 > 0.05 then t = math.min(t1, t2)
        elseif t1 > 0.05 then t = t1
        elseif t2 > 0.05 then t = t2
        end
    end
    if not t or t > 4 then
        return Vector3.new(pos.X + vel.X * 0.35, groundY, pos.Z + vel.Z * 0.35)
    end
    local land = Vector3.new(pos.X + vel.X * t, groundY, pos.Z + vel.Z * t)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then
        local away = Vector3.new(land.X - root.Position.X, 0, land.Z - root.Position.Z)
        if away.Magnitude > 0.1 then
            land = land - away.Unit * 1.2
            land = Vector3.new(land.X, groundY, land.Z)
        end
    end
    return land
end

local function updateOptimalSpot()
    if not OptimalSpotEnabled then return end
    local ball, vel = getBallPhysics()
    if not ball then
        if optimalSpotPart then optimalSpotPart.Transparency = 1 end
        return
    end
    local land = estimateLanding(ball, vel)
    if not optimalSpotPart or not optimalSpotPart.Parent then
        local p = Instance.new("Part")
        p.Name = "AGXHubVBL_OptimalSpot"
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.Material = Enum.Material.Neon
        p.Color = Color3.fromRGB(80, 220, 255)
        p.Size = Vector3.new(3.2, 0.2, 3.2)
        p.Transparency = 0.35
        p.Shape = Enum.PartType.Cylinder
        p.Parent = workspace
        optimalSpotPart = p
        p.Size = Vector3.new(0.25, 3.4, 3.4)
    end
    optimalSpotPart.Transparency = 0.3
    optimalSpotPart.CFrame = CFrame.new(land) * CFrame.Angles(0, 0, math.rad(90))
end


local scoreEffect = "SupernovaScoreEffect"
local scoreEffectList = {}
local scoreEffectConns = {}
local scoreBusy, scoreScored = false, false

local playerCard = "Default"
local playerCardList = { "Default" }
local PlayerCardEnabled = false

local function buildScoreEffectList()
    scoreEffectList = {}
    local seen = {}
    local function add(n)
        n = tostring(n or "")
        if n == "" or seen[n] then return end
        seen[n] = true
        table.insert(scoreEffectList, n)
    end
    pcall(function()
        local assets = ReplicatedStorage:FindFirstChild("Assets")
        if assets then
            local se = assets:FindFirstChild("ScoreEffect") or assets:FindFirstChild("ScoreEffects")
            if se then
                for _, c in ipairs(se:GetChildren()) do
                    add(c.Name)
                end
            end
            local fx = assets:FindFirstChild("Effects")
            if fx then
                for _, n in ipairs({ "GroundHit1", "GroundHit2" }) do
                    if fx:FindFirstChild(n) then add(n) end
                end
            end
        end
        local entities = ReplicatedStorage:FindFirstChild("Content")
        entities = entities and entities:FindFirstChild("Item")
        entities = entities and entities:FindFirstChild("Entities")
        if entities then
            for _, mod in ipairs(entities:GetChildren()) do
                if mod:IsA("ModuleScript") then
                    local ok, data = pcall(require, mod)
                    if ok and type(data) == "table" then
                        local typ = tostring(data.Type or data.type or "")
                        if typ:lower():find("score") or typ == "ScoreEffect" then
                            add(mod.Name)
                        end
                    end
                end
            end
        end
    end)
    table.sort(scoreEffectList)
    if #scoreEffectList == 0 then
        add("SupernovaScoreEffect")
        add("FlameScoreEffect")
        add("2026ScoreEffect")
    end
    if not seen[scoreEffect] then
        scoreEffect = scoreEffectList[1]
    end
end

local function buildPlayerCardList()
    playerCardList = {}
    local seen = {}
    local function addName(n)
        n = tostring(n or "")
        if n == "" or seen[n] then return end
        seen[n] = true
        table.insert(playerCardList, n)
    end
    pcall(function()
        local roots = {}
        for _, n in ipairs({ "Assets", "Content", "Modules", "Shared", "ReplicatedStorage" }) do
            local r = (n == "ReplicatedStorage") and ReplicatedStorage or ReplicatedStorage:FindFirstChild(n)
            if r then table.insert(roots, r) end
        end
        local folderNames = {
            "PlayerCard", "PlayerCards", "Cards", "ProfileCard",
            "ScoreCard", "PlayerCardEntities", "Card", "BrawlerCard",
        }
        for _, root in ipairs(roots) do
            for _, folderName in ipairs(folderNames) do
                local folder = root:FindFirstChild(folderName, true)
                if folder then
                    for _, c in ipairs(folder:GetChildren()) do
                        addName(c.Name)
                    end
                end
            end
        end
        local entities = ReplicatedStorage:FindFirstChild("Content")
        entities = entities and entities:FindFirstChild("Item")
        entities = entities and entities:FindFirstChild("Entities")
        if entities then
            for i, mod in ipairs(entities:GetChildren()) do
                if mod:IsA("ModuleScript") then
                    local ok, data = pcall(require, mod)
                    if ok and type(data) == "table" then
                        local typ = tostring(data.Type or data.type or data.ItemType or "")
                        local tl = typ:lower()
                        if tl:find("playercard") or tl:find("profilecard") or typ == "Card"
                            or tl == "card" or tl:find("scorecard") then
                            addName(mod.Name)
                        end
                        local mn = mod.Name:lower()
                        if mn:find("playercard") or mn:find("brainrot") or mn:find("beller")
                            or mn:find("card") and (mn:find("202") or mn:find("gold") or mn:find("neon")) then
                            addName(mod.Name)
                        end
                    else
                        local mn = mod.Name:lower()
                        if mn:find("playercard") or mn:find("brainrot") or mn:find("beller") then
                            addName(mod.Name)
                        end
                    end
                end
                if i % 40 == 0 then task.wait() end
            end
        end
        local assets = ReplicatedStorage:FindFirstChild("Assets")
        if assets then
            for _, c in ipairs(assets:GetDescendants()) do
                if c:IsA("ModuleScript") or c:IsA("Folder") then
                    local mn = c.Name:lower()
                    if mn:find("playercard") or mn:find("brainrot") or mn:find("beller")
                        or (mn:find("card") and not mn:find("scoreeffect")) then
                        addName(c.Name)
                    end
                end
            end
        end
    end)
    table.sort(playerCardList)
    if #playerCardList == 0 then
        playerCardList = {
            "Default",
            "2026PlayerCard",
            "BasicPlayerCard",
            "BrainrotPlayerCard",
            "BellerPlayerCard",
            "GoldPlayerCard",
            "NeonPlayerCard",
        }
    end
    if not playerCard or playerCard == "" or not seen[playerCard] then
        local found = false
        for _, n in ipairs(playerCardList) do
            if n == playerCard then found = true break end
        end
        if not found then playerCard = playerCardList[1] end
    end
end

buildScoreEffectList()
buildPlayerCardList()

local function getHitGroundRemote()
    local hitGround
    pcall(function()
        hitGround = ReplicatedStorage.Packages._Index["sleitnick_knit@1.7.0"].knit.Services.BallService.RE.HitGround
    end)
    if hitGround then return hitGround end
    pcall(function()
        local packages = ReplicatedStorage:FindFirstChild("Packages")
        local index = packages and packages:FindFirstChild("_Index")
        local knitPkg = index and index:FindFirstChild("sleitnick_knit@1.7.0")
        local knit = knitPkg and knitPkg:FindFirstChild("knit")
        local services = knit and knit:FindFirstChild("Services")
        local bs = services and services:FindFirstChild("BallService")
        local re = bs and bs:FindFirstChild("RE")
        hitGround = re and re:FindFirstChild("HitGround")
    end)
    return hitGround
end

local function fireScoreEffectAt(pos)
    local hitGround = getHitGroundRemote()
    if not hitGround then return false, "no HitGround" end
    local effectName, useAlt = scoreEffect, true
    if effectName == "GroundHit1" or effectName == "GroundHit2" then
        useAlt = effectName == "GroundHit2"
        effectName = nil
    end
    local args = {
        pos,
        useAlt,
        false,
        5,
        effectName,
        workspace:FindFirstChild(LocalPlayer.Name) or LocalPlayer.Character,
        Vector3.new(0, 1, 0),
    }
    local fired = false
    if type(firesignal) == "function" then
        local ok = pcall(function()
            firesignal(hitGround.OnClientEvent, table.unpack(args))
        end)
        fired = ok
    end
    if not fired and type(getconnections) == "function" then
        pcall(function()
            for _, conn in ipairs(getconnections(hitGround.OnClientEvent)) do
                pcall(function()
                    if conn.Fire then conn:Fire(table.unpack(args))
                    elseif conn.Function then conn.Function(table.unpack(args))
                    end
                end)
            end
            fired = true
        end)
    end
    return fired
end

local function getScoreEffectTestPosition()
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local playerPos = root and root.Position or Vector3.new(0, 5, 0)

    local netPos = nil
    pcall(function()
        local map = workspace:FindFirstChild("Map")
        local bco = map and map:FindFirstChild("BallCollideOnly")
        local net = bco and bco:FindFirstChild("Net")
        if not net and map then net = map:FindFirstChild("Net", true) end
        if not net then net = workspace:FindFirstChild("Net", true) end
        if net then
            netPos = net:IsA("BasePart") and net.Position or net:GetPivot().Position
        end
    end)

    if netPos then
        local toPlayer = playerPos - netPos
        local side = Vector3.new(toPlayer.X, 0, toPlayer.Z)
        if side.Magnitude < 0.5 then
            side = Vector3.new(0, 0, 1)
        else
            side = side.Unit
        end
        local opp = netPos - side * 6
        return Vector3.new(opp.X, netPos.Y + 2.5, opp.Z)
    end

    local mirrored = Vector3.new(playerPos.X, math.max(playerPos.Y, 4), -playerPos.Z)
    if math.abs(playerPos.Z) < 2 then
        mirrored = playerPos + Vector3.new(0, 3, 12)
    end
    return mirrored
end

local function testScoreEffectNow()
    local pos = getScoreEffectTestPosition()
    local ok = fireScoreEffectAt(pos)
    if ok then
        pcall(function()
            local netish = Vector3.new(pos.X, pos.Y + 1.5, pos.Z * 0.3)
            fireScoreEffectAt(pos)
        end)
        notify(L("score_test") .. ": " .. tostring(scoreEffect), 3)
    else
        notify(L("score_test") .. " - fail (no HitGround/firesignal)", 4)
    end
end


local function getEnemyCourtScorePosition()
    return getScoreEffectTestPosition()
end

local function findClientBallModel()
    for _, v in pairs(workspace:GetChildren()) do
        if tostring(v.Name):find("CLIENT_BALL") and v:IsA("Model") then
            local ball = v:FindFirstChild("Ball")
            if ball and ball:IsA("BasePart") then
                return v, ball
            end
        end
    end
    return nil, nil
end

local function forceBallToScorePos(ball, pos)
    if not ball or not pos then return end
    pcall(function()
        ball.AssemblyLinearVelocity = Vector3.zero
        ball.AssemblyAngularVelocity = Vector3.zero
        ball.CFrame = CFrame.new(pos)
        ball.AssemblyLinearVelocity = Vector3.new(0, -80, 0)
    end)
end

local function fireBallScoreRemotes(pos, ballModel)
    local fired = false
    pcall(function()
        local packages = ReplicatedStorage:FindFirstChild("Packages")
        local index = packages and packages:FindFirstChild("_Index")
        local knitPkg = index and index:FindFirstChild("sleitnick_knit@1.7.0")
        local knit = knitPkg and knitPkg:FindFirstChild("knit")
        local services = knit and knit:FindFirstChild("Services")
        local bs = services and services:FindFirstChild("BallService")
        if not bs then return end
        local char = LocalPlayer.Character
        for _, folderName in ipairs({ "RE", "RF" }) do
            local folder = bs:FindFirstChild(folderName)
            if folder then
                for _, remote in ipairs(folder:GetChildren()) do
                    local n = string.lower(remote.Name)
                    if n:find("score") or n:find("point") or n:find("ground") or n:find("land") or n:find("hit") then
                        pcall(function()
                            if remote:IsA("RemoteEvent") then
                                remote:FireServer(pos, true, false, 5, scoreEffect, char, Vector3.new(0, 1, 0))
                                remote:FireServer(pos)
                                if ballModel then remote:FireServer(ballModel, pos) end
                                fired = true
                            elseif remote:IsA("RemoteFunction") then
                                remote:InvokeServer(pos, true, false, 5, scoreEffect, char, Vector3.new(0, 1, 0))
                                fired = true
                            end
                        end)
                    end
                end
            end
        end
    end)
    return fired
end

local function doForceScore()
    if tick() - lastForceScore < 0.35 then return end
    lastForceScore = tick()
    local pos = getEnemyCourtScorePosition()
    local model, ball = findClientBallModel()
    if ball then
        forceBallToScorePos(ball, pos)
    end
    -- same visual/client path as scoreeffects
    pcall(function() fireScoreEffectAt(pos) end)
    pcall(function() fireScoreEffectAt(pos) end)
    pcall(function() fireBallScoreRemotes(pos, model) end)
    -- HitGround direct
    pcall(function()
        local hg = getHitGroundRemote()
        if hg and hg:IsA("RemoteEvent") then
            hg:FireServer(pos, true, false, 5, scoreEffect, LocalPlayer.Character, Vector3.new(0, 1, 0))
        end
    end)
    notify(L("force_score_fired"), 2)
end


local function forceScoreLoop()
    if not ForceScoreEnabled then
        -- allow hold key without toggle
        local held = false
        pcall(function()
            if Options and Options.ForceScoreKey and Options.ForceScoreKey.GetState then
                held = Options.ForceScoreKey:GetState()
            end
        end)
        if not held then return end
    end
    pcall(doForceScore)
end

local function tryLocalEquip(itemName)
    if not itemName or itemName == "" then return false end
    local invCtrl = nil
    pcall(function()
        local knit = require(ReplicatedStorage.Packages.Knit)
        invCtrl = knit.GetController("InventoryController")
    end)
    local ok = false
    if invCtrl then
        for _, method in ipairs({ "Equip", "equip", "SetEquipped", "EquipItem", "Select" }) do
            if type(invCtrl[method]) == "function" then
                local s = pcall(function() invCtrl[method](invCtrl, itemName) end)
                if s then ok = true end
            end
        end
        for _, key in ipairs({ "Equipped", "equipped", "Loadout", "Selected" }) do
            local slot = invCtrl[key]
            if type(slot) == "table" then
                if type(slot.set) == "function" then pcall(function() slot:set(itemName) end) ok = true end
                if type(slot.Set) == "function" then pcall(function() slot:Set(itemName) end) ok = true end
            end
        end
    end
    pcall(function()
        LocalPlayer:SetAttribute("Equipped_" .. tostring(itemName), true)
        LocalPlayer:SetAttribute("SelectedItem", itemName)
    end)
    return ok
end

local function applyPlayerCardVisual()
    pcall(function()
        LocalPlayer:SetAttribute("PlayerCard", playerCard)
        LocalPlayer:SetAttribute("SelectedPlayerCard", playerCard)
        LocalPlayer:SetAttribute("EquippedPlayerCard", playerCard)
        LocalPlayer:SetAttribute("EquippedPlayerCardId", playerCard)
        LocalPlayer:SetAttribute("Card", playerCard)
    end)
    pcall(tryLocalEquip, playerCard)
end

local function playPlayerCardPreview()
    PlayerCardEnabled = true
    applyPlayerCardVisual()

    local shown = false

    pcall(function()
        local knit = require(ReplicatedStorage.Packages.Knit)
        local inv = knit.GetController("InventoryController")
        if inv then
            for _, m in ipairs({ "Equip", "equip", "Preview", "preview", "ShowCard", "EquipPlayerCard" }) do
                if type(inv[m]) == "function" then
                    pcall(function() inv[m](inv, playerCard) end)
                    pcall(function() inv[m](inv, "PlayerCard", playerCard) end)
                    shown = true
                end
            end
        end
        local ui = knit.GetController("UIController") or knit.GetController("CardController") or knit.GetController("PlayerCardController")
        if ui then
            for _, m in ipairs({ "ShowPlayerCard", "PlayCard", "PreviewCard", "DisplayCard", "Show" }) do
                if type(ui[m]) == "function" then
                    pcall(function() ui[m](ui, playerCard) end)
                    shown = true
                end
            end
        end
    end)

    pcall(function()
        local entities = ReplicatedStorage:FindFirstChild("Content")
        entities = entities and entities:FindFirstChild("Item")
        entities = entities and entities:FindFirstChild("Entities")
        local mod = entities and entities:FindFirstChild(playerCard)
        if mod and mod:IsA("ModuleScript") then
            local ok, data = pcall(require, mod)
            if ok and type(data) == "table" then
                for _, m in ipairs({ "Play", "play", "Preview", "Run", "Activate", "Show" }) do
                    if type(data[m]) == "function" then
                        pcall(function() data[m](data, LocalPlayer) end)
                        shown = true
                    end
                end
            end
        end
    end)

    pcall(function()
        local function scan(folder, depth)
            if not folder or depth > 5 then return end
            for _, ch in ipairs(folder:GetChildren()) do
                local n = string.lower(ch.Name)
                if (n:find("card") or n:find("scoreboard") or n:find("showcase")) and (ch:IsA("RemoteEvent") or ch:IsA("BindableEvent")) then
                    pcall(function()
                        if firesignal and ch.OnClientEvent then
                            firesignal(ch.OnClientEvent, playerCard, LocalPlayer.Name)
                            shown = true
                        end
                        if ch:IsA("BindableEvent") then
                            ch:Fire(playerCard, LocalPlayer)
                            shown = true
                        end
                    end)
                end
                if ch:IsA("Folder") or ch.Name == "RE" or ch.Name == "RF" then
                    scan(ch, depth + 1)
                end
            end
        end
        local pkg = ReplicatedStorage:FindFirstChild("Packages")
        local idx = pkg and pkg:FindFirstChild("_Index")
        local knit = idx and idx:FindFirstChild("sleitnick_knit@1.7.0")
        local services = knit and knit:FindFirstChild("knit") and knit.knit:FindFirstChild("Services")
        if services then scan(services, 0) end
    end)

    pcall(function()
        local pos = getScoreEffectTestPosition()
        local hitGround = getHitGroundRemote()
        if hitGround and type(firesignal) == "function" then
            firesignal(hitGround.OnClientEvent, pos, true, false, 5, scoreEffect,
                workspace:FindFirstChild(LocalPlayer.Name) or LocalPlayer.Character,
                Vector3.new(0, 1, 0))
        end
    end)

    return shown
end

local function testPlayerCardNow()
    pcall(buildPlayerCardList)
    local ok = false
    local s, err = pcall(function()
        ok = playPlayerCardPreview() == true
    end)
    notify(L("card_test") .. ": " .. tostring(playerCard) .. (s and "" or " (partial)"), 3)
end

local function disableScoreEffect()
    for _, c in pairs(scoreEffectConns) do pcall(function() c:Disconnect() end) end
    scoreEffectConns = {}
    scoreBusy, scoreScored = false, false
end

local function enableScoreEffect()
    if #scoreEffectConns > 0 then return end
    local hitGround = getHitGroundRemote()
    if not hitGround then return end
    table.insert(scoreEffectConns, hitGround.OnClientEvent:Connect(function(...)
        for _, v in pairs({...}) do
            if tostring(v) == LocalPlayer.Name then scoreScored = true break end
        end
    end))
    local function fireFx(pos)
        if scoreBusy or not scoreScored or not ScoreEffectEnabled then return end
        scoreBusy = true
        fireScoreEffectAt(pos)
        task.wait(0.5)
        scoreBusy, scoreScored = false, false
    end
    table.insert(scoreEffectConns, workspace.ChildAdded:Connect(function(c)
        if c.Name == "HitIndicator" and c.Color == Color3.fromRGB(0, 255, 0) then
            fireFx(c.Position)
        end
    end))
end


local potatoSaved = {}
local function potatoSet(obj, prop, val)
    if not obj then return end
    local key = tostring(obj) .. "." .. prop
    if potatoSaved[key] == nil then
        local ok, v = pcall(function() return obj[prop] end)
        if ok then potatoSaved[key] = { obj = obj, prop = prop, val = v } end
    end
    pcall(function() obj[prop] = val end)
end


local unlockAllSavedInventory = nil
local unlockAllCachedExpand = nil
local unlockAllLastApply = 0
local UNLOCK_COSMETIC_TYPES = {
    Title = true,
    ScoreEffect = true,
    Ball = true,
    Jersey = true,
    PlayerCard = true,
    ProfileArt = true,
    Card = true,
    Emote = true,
    Banner = true,
    NameTag = true,
    Animation = true,
    Gesture = true,
    Dance = true,
    Effect = true,
}

local function getInventoryController()
    local ok, knit = pcall(function()
        return require(ReplicatedStorage.Packages.Knit)
    end)
    if not ok or type(knit) ~= "table" or type(knit.GetController) ~= "function" then
        return nil
    end
    local ok2, inv = pcall(function() return knit.GetController("InventoryController") end)
    if ok2 and type(inv) == "table" then return inv end
    return nil
end

local function getItemType(moduleScript)
    local ok, data = pcall(require, moduleScript)
    if ok and type(data) == "table" and data.Type then
        return tostring(data.Type), data
    end
    return nil, nil
end

local function applyUnlockAllVisual(root)
    if not root then return end
    local now = tick()
    if now - (unlockAllLastApply or 0) < 1.5 then return end
    unlockAllLastApply = now
    local targets = {}
    for _, name in ipairs({ "Inventory", "Shop", "Store", "Cosmetics", "Collection", "Items", "Menu", "HUD" }) do
        local f = root:FindFirstChild(name, true)
        if f then table.insert(targets, f) end
    end
    if #targets == 0 then table.insert(targets, root) end
    local scanned = 0
    for _, base in ipairs(targets) do
        for _, gui in ipairs(base:GetDescendants()) do
            scanned = scanned + 1
            if scanned > 400 then return end
            if gui:IsA("GuiObject") then
                local n = string.lower(tostring(gui.Name or ""))
                if n:find("lock", 1, true) or n:find("padlock", 1, true) or n:find("blocked", 1, true) then
                    if gui:IsA("ImageLabel") or gui:IsA("ImageButton") or gui:IsA("Frame") or gui:IsA("TextLabel") then
                        pcall(function() gui.Visible = false end)
                    end
                end
                if gui:IsA("TextLabel") or gui:IsA("TextButton") then
                    local t = string.lower(tostring(gui.Text or ""))
                    if t:find("locked") or t:find("bloqueado") or t:find("not owned") then
                        pcall(function() gui.Visible = false end)
                    end
                end
            end
        end
    end
end

local function injectCosmeticInventory()
    local invCtrl = getInventoryController()
    if not invCtrl or not invCtrl.Inventory then return false, "no InventoryController" end

    local okGet, current = pcall(function() return invCtrl.Inventory:get() end)
    if not okGet or type(current) ~= "table" then return false, "inventory get failed" end

    if not unlockAllSavedInventory then
        local copy = {}
        for k, v in pairs(current) do copy[k] = v end
        unlockAllSavedInventory = copy
    end

    if unlockAllCachedExpand then
        local okSet = pcall(function() invCtrl.Inventory:set(unlockAllCachedExpand) end)
        if not okSet then return false, "inventory set failed" end
        local n = 0
        for _ in pairs(unlockAllCachedExpand) do n = n + 1 end
        return true, n
    end

    local expanded = {}
    for k, v in pairs(unlockAllSavedInventory) do
        expanded[k] = v
    end

    local entities = ReplicatedStorage:FindFirstChild("Content")
    entities = entities and entities:FindFirstChild("Item")
    entities = entities and entities:FindFirstChild("Entities")
    if not entities then return false, "no Item.Entities" end

    local added = 0
    local children = entities:GetChildren()
    for i, mod in ipairs(children) do
        if mod:IsA("ModuleScript") and not expanded[mod.Name] then
            local typ = getItemType(mod)
            if typ and UNLOCK_COSMETIC_TYPES[typ] then
                expanded[mod.Name] = 1
                added = added + 1
            end
        end
        if i % 25 == 0 then
            task.wait()
        end
    end

    unlockAllCachedExpand = expanded
    local okSet = pcall(function() invCtrl.Inventory:set(expanded) end)
    if not okSet then return false, "inventory set failed" end
    return true, added
end

local function restoreCosmeticInventory()
    if not unlockAllSavedInventory then return end
    local invCtrl = getInventoryController()
    if invCtrl and invCtrl.Inventory then
        pcall(function() invCtrl.Inventory:set(unlockAllSavedInventory) end)
    end
    unlockAllSavedInventory = nil
end

local function disableUnlockAllVisual()
    for _, c in pairs(unlockAllConns) do
        pcall(function() c:Disconnect() end)
    end
    unlockAllConns = {}
    UnlockAllVisualEnabled = false
    pcall(restoreCosmeticInventory)
    pcall(function() LocalPlayer:SetAttribute("KH_UnlockAllVisual", nil) end)
end

local function enableUnlockAllVisual()
    disableUnlockAllVisual()
    UnlockAllVisualEnabled = true
    notify(L("unlock_on") .. " ...", 3)
    task.spawn(function()
        local ok, info = injectCosmeticInventory()
        if not UnlockAllVisualEnabled then return end
        if ok then
            notify(L("unlock_on") .. " (+" .. tostring(info) .. ")", 5)
        else
            notify(L("unlock_on") .. " (UI only)", 5)
        end
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            applyUnlockAllVisual(pg)
            table.insert(unlockAllConns, pg.DescendantAdded:Connect(function(child)
                if not UnlockAllVisualEnabled then return end
                local n = string.lower(tostring(child.Name or ""))
                if n:find("lock") or n:find("item") or n:find("card") then
                    task.delay(0.4, function()
                        if UnlockAllVisualEnabled then
                            local pgui = LocalPlayer:FindFirstChild("PlayerGui")
                            if pgui then applyUnlockAllVisual(pgui) end
                        end
                    end)
                end
            end))
        end
    end)
    pcall(function() LocalPlayer:SetAttribute("KH_UnlockAllVisual", true) end)
end

local function enablePotatoMode()
    for _, data in pairs(potatoSaved) do
        if type(data) == "table" and data.obj and data.prop then
            pcall(function() data.obj[data.prop] = data.val end)
        end
    end
    potatoSaved = {}

    local level = PerfLevel or "Balanced"
    local ultra = MassiveFpsBoost or level == "Ultra" or level == "Maximum"

    local function stripVfx(folder)
        if not folder then return end
        for _, d in ipairs(folder:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam")
                or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
                or d:IsA("Explosion") then
                potatoSet(d, "Enabled", false)
            elseif d:IsA("Highlight") or d:IsA("SelectionBox") or d:IsA("SelectionSphere") then
                potatoSet(d, "Enabled", false)
            elseif ultra and (d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight")) then
                potatoSet(d, "Enabled", false)
            elseif ultra and d:IsA("Decal") then
                potatoSet(d, "Transparency", 1)
            elseif ultra and d:IsA("Texture") then
                potatoSet(d, "Transparency", 1)
            end
        end
    end

    stripVfx(workspace)
    for _, plr in pairs(Players:GetPlayers()) do
        if plr.Character then stripVfx(plr.Character) end
    end

    -- always cut post FX when potato on
    potatoSet(Lighting, "GlobalShadows", false)
    potatoSet(Lighting, "EnvironmentDiffuseScale", 0)
    potatoSet(Lighting, "EnvironmentSpecularScale", 0)
    for _, c in ipairs(Lighting:GetChildren()) do
        if c:IsA("BloomEffect") or c:IsA("BlurEffect") or c:IsA("SunRaysEffect")
            or c:IsA("ColorCorrectionEffect") or c:IsA("DepthOfFieldEffect")
            or c:IsA("Atmosphere") or c:IsA("Clouds") then
            potatoSet(c, "Enabled", false)
        end
    end

    if level == "Light" and not MassiveFpsBoost then
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level05 end)
        return
    end

    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() UserSettings():GetService("UserGameSettings").SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1 end)

    -- Grey flat sky
    pcall(function()
        for _, c in ipairs(Lighting:GetChildren()) do
            if c:IsA("Sky") then
                potatoSet(c, "StarCount", 0)
                potatoSet(c, "CelestialBodiesShown", false)
                potatoSet(c, "SkyboxBk", "rbxassetid://0")
                potatoSet(c, "SkyboxDn", "rbxassetid://0")
                potatoSet(c, "SkyboxFt", "rbxassetid://0")
                potatoSet(c, "SkyboxLf", "rbxassetid://0")
                potatoSet(c, "SkyboxRt", "rbxassetid://0")
                potatoSet(c, "SkyboxUp", "rbxassetid://0")
            end
        end
        local sky = Lighting:FindFirstChild("AGX_GreySky")
        if not sky then
            sky = Instance.new("Sky")
            sky.Name = "AGX_GreySky"
            sky.Parent = Lighting
        end
        sky.CelestialBodiesShown = false
        sky.StarCount = 0
    end)
    potatoSet(Lighting, "Brightness", 1)
    potatoSet(Lighting, "ClockTime", 12)
    potatoSet(Lighting, "FogEnd", 1e9)
    pcall(function() Lighting.Technology = Enum.Technology.Compatibility end)
    pcall(function() Lighting.Ambient = Color3.fromRGB(140, 140, 140) end)
    pcall(function() Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 140) end)
    pcall(function() Lighting.ColorShift_Top = Color3.fromRGB(140, 140, 140) end)
    pcall(function() Lighting.ColorShift_Bottom = Color3.fromRGB(120, 120, 120) end)

    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        potatoSet(terrain, "Decoration", false)
        potatoSet(terrain, "WaterWaveSize", 0)
        potatoSet(terrain, "WaterWaveSpeed", 0)
        potatoSet(terrain, "WaterReflectance", 0)
        potatoSet(terrain, "WaterTransparency", 1)
    end

    if ultra or level == "Maximum" or level == "Ultra" then
        -- strip mesh detail / unnecessary map cosmetics
        pcall(function()
            for _, d in ipairs(workspace:GetDescendants()) do
                if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
                    d.Enabled = false
                elseif d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
                    -- leave player clothes
                elseif d:IsA("Accessory") and MassiveFpsBoost then
                    -- don't destroy, just hide mesh
                    for _, m in ipairs(d:GetDescendants()) do
                        if m:IsA("BasePart") then
                            m.Transparency = 1
                        end
                    end
                end
            end
        end)
        pcall(function()
            if workspace.StreamingEnabled ~= nil then
                -- leave streaming as is
            end
        end)
    end
end

local function disablePotatoMode()
    for _, data in pairs(potatoSaved) do
        if type(data) == "table" and data.obj and data.prop then
            pcall(function() data.obj[data.prop] = data.val end)
        end
    end
    potatoSaved = {}
    pcall(function()
        local sky = Lighting:FindFirstChild("AGX_GreySky")
        if sky then sky:Destroy() end
    end)
end

local function getStyleServices()
    local list = {}
    pcall(function()
        local packages = ReplicatedStorage:FindFirstChild("Packages")
        local index = packages and packages:FindFirstChild("_Index")
        local knitPkg = index and index:FindFirstChild("sleitnick_knit@1.7.0")
        local knit = knitPkg and knitPkg:FindFirstChild("knit")
        local services = knit and knit:FindFirstChild("Services")
        if not services then return end
        for _, name in ipairs({ "StyleService", "StylesService", "SpinService", "GachaService", "SummonService", "ShopService" }) do
            local s = services:FindFirstChild(name)
            if s then table.insert(list, s) end
        end
    end)
    return list
end

local function fireSpinnerOnce()
    local fired = false
    for _, svc in ipairs(getStyleServices()) do
        local re = svc:FindFirstChild("RE")
        local rf = svc:FindFirstChild("RF")
        local folder = re or rf
        if folder then
            for _, remote in ipairs(folder:GetChildren()) do
                local n = string.lower(remote.Name)
                if n:find("spin") or n:find("roll") or n:find("summon") or n:find("gacha") or n:find("style") then
                    pcall(function()
                        if remote:IsA("RemoteEvent") then
                            remote:FireServer(AutoSpinnerSlot)
                            fired = true
                        elseif remote:IsA("RemoteFunction") then
                            remote:InvokeServer(AutoSpinnerSlot)
                            fired = true
                        end
                    end)
                end
            end
        end
        for _, remote in ipairs(svc:GetDescendants()) do
            if remote:IsA("RemoteEvent") or remote:IsA("RemoteFunction") then
                local n = string.lower(remote.Name)
                if n:find("spin") or n:find("roll") then
                    pcall(function()
                        if remote:IsA("RemoteEvent") then
                            remote:FireServer(AutoSpinnerSlot)
                            fired = true
                        else
                            remote:InvokeServer(AutoSpinnerSlot)
                            fired = true
                        end
                    end)
                end
            end
        end
    end
    return fired
end

local function currentStyleName()
    return tostring(LocalPlayer:GetAttribute("Gameplay_Style") or LocalPlayer:GetAttribute("Style") or "")
end

local function styleMatchesTarget(current, target)
    if not target or target == "" then return false end
    current = string.lower(tostring(current))
    target = string.lower(tostring(target)):gsub("^%s+", ""):gsub("%s+$", "")
    if current == target then return true end
    if current:find(target, 1, true) then return true end
    return false
end

local function saveSpinnerState()
    if not writefile then return end
    pcall(function()
        local HS = game:GetService("HttpService")
        writefile(SPINNER_SAVE_PATH, HS:JSONEncode({
            enabled = AutoSpinnerEnabled,
            target = AutoSpinnerTarget,
            slot = AutoSpinnerSlot,
            every = AutoSpinnerRollbackEvery,
            useEnd = AutoSpinnerUseEndRollback,
            count = AutoSpinnerCount,
        }))
    end)
end

local function loadSpinnerState()
    if not readfile or not isfile then return end
    pcall(function()
        if not isfile(SPINNER_SAVE_PATH) then return end
        local HS = game:GetService("HttpService")
        local data = HS:JSONDecode(readfile(SPINNER_SAVE_PATH))
        if type(data) ~= "table" then return end
        if type(data.target) == "string" then AutoSpinnerTarget = data.target end
        if tonumber(data.slot) then AutoSpinnerSlot = math.clamp(math.floor(data.slot), 1, 5) end
        if tonumber(data.every) then AutoSpinnerRollbackEvery = math.clamp(math.floor(data.every), 1, 50) end
        if data.useEnd ~= nil then AutoSpinnerUseEndRollback = data.useEnd and true or false end
        if tonumber(data.count) then AutoSpinnerCount = math.max(0, math.floor(data.count)) end
        if data.enabled then AutoSpinnerEnabled = true end
    end)
end

local function runAutoSpinner()
    if not AutoSpinnerEnabled then return end
    if AutoSpinnerBusy then return end
    local target = AutoSpinnerTarget
    if type(target) ~= "string" or target == "" then
        notify(L("auto_spinner_target") .. "?", 3)
        return
    end

    if styleMatchesTarget(currentStyleName(), target) then
        AutoSpinnerEnabled = false
        AutoSpinnerCount = 0
        AutoSpinnerBusy = false
        saveSpinnerState()
        notify(L("auto_spinner_got") .. ": " .. target, 6)
        return
    end

    AutoSpinnerBusy = true
    task.spawn(function()
        notify(L("auto_spinner_on") .. " → " .. tostring(target), 4)
        while AutoSpinnerEnabled do
            target = AutoSpinnerTarget
            if type(target) ~= "string" or target == "" then
                break
            end

            if styleMatchesTarget(currentStyleName(), target) then
                AutoSpinnerEnabled = false
                AutoSpinnerCount = 0
                saveSpinnerState()
                notify(L("auto_spinner_got") .. ": " .. target, 6)
                break
            end

            pcall(fireSpinnerOnce)
            AutoSpinnerCount = (tonumber(AutoSpinnerCount) or 0) + 1
            saveSpinnerState()

            task.wait(0.25)

            if styleMatchesTarget(currentStyleName(), target) then
                AutoSpinnerEnabled = false
                AutoSpinnerCount = 0
                saveSpinnerState()
                notify(L("auto_spinner_got") .. ": " .. target, 6)
                break
            end

            local every = math.max(1, math.floor(tonumber(AutoSpinnerRollbackEvery) or 10))
            if AutoSpinnerCount > 0 and AutoSpinnerCount % every == 0 then
                -- keep ENABLED so after rejoin + script exec it continues until style
                AutoSpinnerEnabled = true
                saveSpinnerState()
                notify(L("auto_spinner_rb_now") .. " (" .. tostring(AutoSpinnerCount) .. ")", 4)
                task.wait(0.15)
                if AutoSpinnerUseEndRollback then
                    pcall(doDataRollbackBeta)
                else
                    pcall(doDataRollbackClassic)
                end
                -- teleport kills script; next run resumes via loadSpinnerState
                break
            end

            task.wait(0.2)
        end
        AutoSpinnerBusy = false
    end)
end


local function queueScriptAutoExec()
    -- Keep auto-spinner enabled across rejoin
    pcall(saveSpinnerState)

    local payload = nil
    if type(AUTO_EXEC_URL) == "string" and AUTO_EXEC_URL ~= "" then
        payload = 'loadstring(game:HttpGet("' .. AUTO_EXEC_URL .. '"))()'
    else
        -- fallback: re-run from getgenv cache if user stored it
        pcall(function()
            if getgenv and getgenv().AGX_VBL_SOURCE then
                payload = getgenv().AGX_VBL_SOURCE
            end
        end)
    end

    if type(payload) ~= "string" or payload == "" then
        return false
    end

    local queued = false
    pcall(function()
        if type(queue_on_teleport) == "function" then
            queue_on_teleport(payload)
            queued = true
        end
    end)
    pcall(function()
        if syn and type(syn.queue_on_teleport) == "function" then
            syn.queue_on_teleport(payload)
            queued = true
        end
    end)
    pcall(function()
        if fluxus and type(fluxus.queue_on_teleport) == "function" then
            fluxus.queue_on_teleport(payload)
            queued = true
        end
    end)
    pcall(function()
        if queueonteleport then
            queueonteleport(payload)
            queued = true
        end
    end)
    pcall(function()
        if getgenv then
            getgenv().AGX_VBL_AUTO_SPINNER = true
        end
    end)
    return queued
end

local function doDataRollbackClassic()
    notify(L("rb_sending"), 4)
    local ok = pcall(function()
        local rf = ReplicatedStorage.Packages._Index["sleitnick_knit@1.7.0"].knit.Services.SettingsService.RF
        rf.UpdateKeybind:InvokeServer("MouseButton1", true, ("Spike" .. string.char(143)))
    end)
    if not ok then notify(L("rb_fail"), 5) return end
    notify(L("rb_ok"), 4)
    task.wait(0.35)
    pcall(queueScriptAutoExec)
    pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
end

local function doDataRollbackBeta()
    notify(L("rb_sending"), 4)
    local ok = pcall(function()
        local packages = ReplicatedStorage:WaitForChild("Packages", 5)
        local index = packages:WaitForChild("_Index", 5)
        local knitPkg = index:WaitForChild("sleitnick_knit@1.7.0", 5)
        local knit = knitPkg:WaitForChild("knit", 5)
        local services = knit:WaitForChild("Services", 5)
        local settings = services:WaitForChild("SettingsService", 5)
        local rfFolder = settings:WaitForChild("RF", 5)
        local update = rfFolder:WaitForChild("UpdateKeybind", 5)

        local zwsp = utf8.char(0x200B)
        local payloads = {
            { "MouseButton1", true, ("Spike" .. string.char(143)) },
            { "MouseButton1", true, "Spike" .. zwsp .. string.char(143) },
            { "MouseButton1", true, "Spike" },
        }
        for _, args in ipairs(payloads) do
            pcall(function()
                if update:IsA("RemoteFunction") then
                    update:InvokeServer(args[1], args[2], args[3])
                else
                    update:FireServer(args[1], args[2], args[3])
                end
            end)
            task.wait(0.05)
        end
    end)
    if not ok then
        notify(L("rb_fail"), 5)
        return
    end
    notify(L("rb_ok"), 4)
    task.wait(0.4)
    pcall(queueScriptAutoExec)
    local teleported = pcall(function()
        TeleportService:Teleport(game.PlaceId)
    end)
    if not teleported then
        pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
    end
end



local tickCount = 0
local cornerMarksDimmed = false
local GREEN = Color3.fromRGB(0, 255, 170)
local DARK = Color3.fromRGB(25, 28, 30)

RunService.Heartbeat:Connect(function()
    tickCount = tickCount + 1

    if MaxPowerSpikeEnabled then
        pcall(runMaxPowerSpike)
    end
    if AutoTiltEnabled and tickCount % 3 == 0 then
        pcall(runAutoTiltSwitch)
    end
    if (PotatoModeEnabled or MassiveFpsBoost) and tickCount % 120 == 0 then
        pcall(enablePotatoMode)
    end
    if AutoSpinnerEnabled and not AutoSpinnerBusy and tickCount % 15 == 0 then
        pcall(runAutoSpinner)
    end
    if (TSHBarLockEnabled or RoninBarLockEnabled or KazanaBarLockEnabled) and tickCount % 6 == 0 then
        pcall(applyBarLocksTick)
    end

    if HitboxEnabled and tickCount % 4 == 0 then
        pcall(modifyBallHitbox)
    end

    if AutoStrongServeEnabled and tickCount % 3 == 0 then
        pcall(autoStrongServe)
    end

    -- Predict aim every 5 frames
    if PredictAimEnabled and tickCount % 5 == 0 then
        pcall(updatePredictAim)
    end
    if OptimalSpotEnabled and tickCount % 3 == 0 then
        pcall(updateOptimalSpot)
    end
    -- NoCooldown UI removed


    -- Rare tasks
    if tickCount % 15 == 0 then
        if JumpBoostEnabled then pcall(applyJumpBoost) end
        -- desync: visual lag only (no anim strip)
    end
    if StreamerModeEnabled and tickCount % 45 == 0 then
        pcall(applyStreamerMode)
    end
    if UnlockAllVisualEnabled and tickCount % 300 == 0 then
        -- only light UI pass; inventory already injected once
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then pcall(applyUnlockAllVisual, pg) end
    end
    -- live users heartbeat ~ every 15s (Heartbeat ~60fps → 900 ticks)
    if KingsOnlineEnabled and KingsOnlineApiUrl ~= "" and tickCount % 900 == 0 then
        task.spawn(kingsOnlineHeartbeat)
    end
    if AntiModEnabled and tickCount % 60 == 0 then
        pcall(checkForModerators)
    end

    -- Corner aimbot (only when enabled)
    if AimbotCornerEnabled then
        cornerMarksDimmed = false
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            if tickCount % 12 == 0 then
                local map = workspace:FindFirstChild("Map")
                local court = map and map:FindFirstChild("Court")
                if court and (court.Position - courtCenter).Magnitude > 20 then
                    findCourt()
                    cornerMySide = nil
                    refreshMarks()
                end
                local s = getSide()
                if s and s ~= cornerMySide then
                    cornerMySide = s
                    refreshMarks()
                end
            end
            if not cornerPinning and tickCount % 2 == 0 then
                local pick = pickCorner()
                if pick then cornerCurrent = pick end
                leftMark.Color = (pick == "Left") and GREEN or DARK
                rightMark.Color = (pick == "Right") and GREEN or DARK
                leftMark.Transparency = (pick == "Left") and 0.15 or 0.35
                rightMark.Transparency = (pick == "Right") and 0.15 or 0.35
            end
            local air = hrp.AssemblyLinearVelocity.Y > 8
            if not cornerWasAir and air and os.clock() - cornerLastJump > 0.5 then
                doJumpAim()
            end
            cornerWasAir = air
        end
    elseif not cornerMarksDimmed then
        leftMark.Color = DARK
        rightMark.Color = DARK
        leftMark.Transparency = 0.35
        rightMark.Transparency = 0.35
        cornerWasAir = false
        cornerMarksDimmed = true
    end
end)

LocalPlayer.CharacterAdded:Connect(function(char)
    cornerMySide, cornerCurrent, cornerPinning = nil, nil, false
    local hum = char:WaitForChild("Humanoid", 5)
    if hum then
        hum.Jumping:Connect(function(active)
            if active and AimbotCornerEnabled and os.clock() - cornerLastJump > 0.5 then
                task.wait(); doJumpAim()
            end
        end)
    end
end)


-- FPS COUNTER (fixed top, not movable)
local function destroyFpsCounter()
    if fpsGui then
        pcall(function() fpsGui:Destroy() end)
        fpsGui = nil
    end
end

local function createFpsCounter()
    destroyFpsCounter()
    local pg = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
    if not pg then return end
    local gui = Instance.new("ScreenGui")
    gui.Name = "KingsHub_FPS"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 200
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function()
        if gethui then gui.Parent = gethui() else gui.Parent = pg end
    end)
    if not gui.Parent then gui.Parent = pg end
    fpsGui = gui

    local label = Instance.new("TextLabel")
    label.Name = "FpsLabel"
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 8)
    label.Size = UDim2.fromOffset(120, 28)
    label.BackgroundColor3 = Color3.fromRGB(12, 14, 18)
    label.BackgroundTransparency = 0.25
    label.BorderSizePixel = 0
    label.Text = "FPS: --"
    label.TextColor3 = Color3.fromRGB(120, 255, 160)
    label.TextSize = 16
    label.Font = Enum.Font.GothamBold
    label.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = label

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(60, 200, 120)
    stroke.Thickness = 1
    stroke.Transparency = 0.4
    stroke.Parent = label

    label.Size = UDim2.fromOffset(340, 28)
    label.Text = ScriptName .. " | --:--:-- | FPS: --"

    task.spawn(function()
        local frames = 0
        local last = tick()
        local conn
        conn = RunService.RenderStepped:Connect(function()
            if not fpsGui or not fpsGui.Parent then
                if conn then conn:Disconnect() end
                return
            end
            frames = frames + 1
            local now = tick()
            if now - last >= 0.5 then
                local fps = math.floor(frames / (now - last) + 0.5)
                frames = 0
                last = now
                if label and label.Parent then
                    -- Real local time of the device executing the script
                    local clock = os.date("%H:%M:%S")
                    local pingMs = 0
                    pcall(function()
                        if LocalPlayer.GetNetworkPing then
                            pingMs = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5)
                        end
                    end)
                    if pingMs <= 0 then
                        pcall(function()
                            local st = game:GetService("Stats")
                            local item = st.Network.ServerStatsItem["Data Ping"]
                            if item then
                                pingMs = math.floor(item:GetValue())
                            end
                        end)
                    end
                    label.Text = ScriptName .. " | " .. clock .. " | " .. tostring(fps) .. " FPS | " .. tostring(pingMs) .. " ms"
                    if fps >= 50 then
                        label.TextColor3 = Color3.fromRGB(120, 255, 160)
                    elseif fps >= 30 then
                        label.TextColor3 = Color3.fromRGB(255, 220, 80)
                    else
                        label.TextColor3 = Color3.fromRGB(255, 100, 100)
                    end
                end
            end
        end)
    end)
end

-- UI


local function buildUI()
    task.wait(0.05)
    local Window = Library:CreateWindow({
        Title = ScriptName,
        Center = true,
        AutoShow = true,
        Resizable = true,
        ShowCustomCursor = false,
        UnlockMouseWhileOpen = true,
        NotifySide = "Left",
        TabPadding = 8,
        MenuFadeTime = 0.15,
    })

    local Tabs = {
        Main = Window:AddTab(L("tab_main"), "activity"),
        Boost = Window:AddTab(L("tab_boost"), "zap"),
        Visuals = Window:AddTab(L("tab_visuals"), "eye"),
        Rollback = Window:AddTab(L("tab_rollback"), "rotate-ccw"),
        Settings = Window:AddTab(L("tab_settings"), "settings"),
    }

    local MainLeft = Tabs.Main:AddLeftGroupbox(L("group_combat"), "sword")
    local MainRight = Tabs.Main:AddRightGroupbox(L("group_aim_serve"), "target")
    local BoostLeft = Tabs.Boost:AddLeftGroupbox(L("group_jump"), "arrow-up")
    local BoostRight = Tabs.Boost:AddRightGroupbox(L("group_spike"), "zap")
    local VisLeft = Tabs.Visuals:AddLeftGroupbox(L("group_effects"), "sparkles")
    local VisCards = Tabs.Visuals:AddRightGroupbox(L("group_cards"), "id-card")
    local VisRight = Tabs.Visuals:AddRightGroupbox(L("group_perf"), "gauge")
    local RollbackBox = Tabs.Rollback:AddLeftGroupbox(L("group_rollback"), "rotate-ccw")
    local SpinnerBox = Tabs.Rollback:AddRightGroupbox(L("auto_spinner_zone"), "refresh-cw")
    local SettingsLeft = Tabs.Settings:AddLeftGroupbox(L("group_info"), "info")
    local SettingsRight = Tabs.Settings:AddRightGroupbox(L("group_actions"), "settings")

    pcall(function()
        RollbackBox:AddLabel(L("rb_l1"))
        RollbackBox:AddLabel(L("rb_l2"))
        RollbackBox:AddLabel(L("rb_l3"))
        RollbackBox:AddDivider()
        RollbackBox:AddButton({
            Text = L("rb_run"),
            Func = function()
                pcall(doDataRollbackClassic)
            end,
            Tooltip = L("rb_tip"),
        })
        RollbackBox:AddButton({
            Text = L("rb_run_beta"),
            Func = function()
                pcall(doDataRollbackBeta)
            end,
            Tooltip = L("rb_tip_beta"),
        })
        RollbackBox:AddLabel(L("rb_l4"))
    end)

    pcall(function()
        loadSpinnerState()
        SpinnerBox:AddToggle("AutoSpinnerToggle", {
            Text = L("auto_spinner"), Default = AutoSpinnerEnabled, Tooltip = L("auto_spinner_tip"),
            Callback = function(v)
                AutoSpinnerEnabled = v
                saveSpinnerState()
                if v then
                    pcall(runAutoSpinner)
                    notify(L("auto_spinner_on"), 3)
                else
                    notify(L("auto_spinner_off"), 3)
                end
            end,
        })
        SpinnerBox:AddInput("AutoSpinnerTargetInput", {
            Default = AutoSpinnerTarget or "",
            Numeric = false,
            Finished = true,
            Text = L("auto_spinner_target"),
            Placeholder = "e.g. TimeskipShoyo",
            Callback = function(v)
                AutoSpinnerTarget = tostring(v or "")
                saveSpinnerState()
            end,
        })
        SpinnerBox:AddSlider("AutoSpinnerSlot", {
            Text = L("auto_spinner_slot"), Default = AutoSpinnerSlot or 1, Min = 1, Max = 5, Rounding = 0,
            Callback = function(v)
                AutoSpinnerSlot = math.clamp(math.floor(v), 1, 5)
                saveSpinnerState()
            end,
        })
        SpinnerBox:AddSlider("AutoSpinnerRbEvery", {
            Text = L("auto_spinner_rb_every"), Default = AutoSpinnerRollbackEvery or 10, Min = 1, Max = 50, Rounding = 0,
            Tooltip = L("auto_spinner_rb_every_tip"),
            Callback = function(v)
                AutoSpinnerRollbackEvery = math.clamp(math.floor(v), 1, 50)
                saveSpinnerState()
            end,
        })
        SpinnerBox:AddToggle("AutoSpinnerUseEnd", {
            Text = L("auto_spinner_use_end"), Default = AutoSpinnerUseEndRollback,
            Callback = function(v)
                AutoSpinnerUseEndRollback = v
                saveSpinnerState()
            end,
        })
        SpinnerBox:AddLabel(L("auto_spinner_spins") .. ": " .. tostring(AutoSpinnerCount))
        if AutoSpinnerEnabled and AutoSpinnerTarget ~= "" then
            task.defer(function()
                task.wait(1.2)
                -- auto-run until target style; resumes after rejoin
                if AutoSpinnerEnabled and not styleMatchesTarget(currentStyleName(), AutoSpinnerTarget) then
                    pcall(runAutoSpinner)
                elseif AutoSpinnerEnabled and styleMatchesTarget(currentStyleName(), AutoSpinnerTarget) then
                    AutoSpinnerEnabled = false
                    AutoSpinnerCount = 0
                    saveSpinnerState()
                    notify(L("auto_spinner_got") .. ": " .. AutoSpinnerTarget, 6)
                end
            end)
        end
    end)

    pcall(function()
        SettingsLeft:AddLabel(ScriptName .. " v" .. ScriptVersion)
        SettingsLeft:AddLabel(L("last_updated") .. tostring(LastUpdated))
        SettingsLeft:AddDivider()
        SettingsLeft:AddLabel(L("creator"))
        SettingsLeft:AddLabel(L("ui_lib"))
        SettingsLeft:AddLabel(L("enjoy"))
    end)

    pcall(function()
        SettingsRight:AddLabel(L("menu_bind")):AddKeyPicker("MenuKeybind", {
            Default = "RightShift",
            NoUI = true,
            Text = L("menu_bind"),
        })
        SettingsRight:AddDivider()
        SettingsRight:AddToggle("OnlineCounterToggle", {
            Text = L("online_toggle"),
            Default = true,
            Tooltip = L("online_tip"),
            Callback = function(v)
                KingsOnlineEnabled = v
                if v and KingsOnlineApiUrl ~= "" then
                    task.spawn(kingsOnlineHeartbeat)
                else
                    kingsOnlineUpdateLabel()
                end
            end,
        })
        KingsOnlineLabel = SettingsRight:AddLabel(L("online_users") .. ": -")
        SettingsRight:AddButton({
            Text = L("copy_discord"),
            Func = function()
                local ok = pcall(function()
                    if type(setclipboard) == "function" then
                        setclipboard("https://discord.gg/EQM2KZZKTC")
                    elseif type(toclipboard) == "function" then
                        toclipboard("https://discord.gg/EQM2KZZKTC")
                    else
                        error("no clipboard")
                    end
                end)
                notify(ok and L("discord_ok") or L("discord_fail"), 3)
            end,
            Tooltip = "https://discord.gg/EQM2KZZKTC",
        })
        SettingsRight:AddButton({
            Text = L("change_lang"),
            Func = function()
                clearLangLocal()
                pcall(function()
                    if Library and Library.Unload then Library:Unload() end
                end)
                showLanguagePicker()
            end,
            Tooltip = L("change_lang_tip"),
        })

        SettingsRight:AddButton({
            Text = L("unload"),
            Func = function()
                notify(L("unloading"), 3)
                HitboxEnabled = false
                AimbotCornerEnabled = false
                MaxPowerSpikeEnabled = false
                SilentSpikeEnabled = false
                PredictAimEnabled = false
                StreamerModeEnabled = false
                ScoreEffectEnabled = false
                PotatoModeEnabled = false
                AntiModEnabled = false
                pcall(disableDesync)
                pcall(disableScoreEffect)
                pcall(disablePotatoMode)
                pcall(disableStreamerMode)
                pcall(disableUnlockAllVisual)
                pcall(clearPredictAim)
                pcall(destroyOptimalSpot)
                pcall(removeHitboxes)
                pcall(destroySilentSpikeButton)
                pcall(destroyFpsCounter)
                if cornerFolder then pcall(function() cornerFolder:Destroy() end) end
                pcall(function() Library:Unload() end)
            end,
        })
    end)

    pcall(function()
        MainLeft:AddToggle("HitboxToggle", {
            Text = L("hitbox"), Default = false,
            Callback = function(v)
                HitboxEnabled = v
                if not v then removeHitboxes() end
                notify(v and (L("hitbox") .. " " .. L("on")) or (L("hitbox") .. " " .. L("off")), 4)
            end,
        })
        MainLeft:AddSlider("HitboxSize", {
            Text = L("hitbox_size"), Default = 10, Min = 0, Max = 50, Rounding = 0, Suffix = L("studs"),
            Callback = function(v) HitboxSize = v end,
        })
        MainLeft:AddSlider("HitboxTrans", {
            Text = L("hitbox_trans"), Default = 95, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
            Callback = function(v) HitboxTransparency = math.clamp(tonumber(v) or 80, 0, 100) / 100 end,
        })
        MainLeft:AddLabel(L("hitbox_color")):AddColorPicker("HitboxColor", {
            Default = HitboxColor, Callback = function(v) HitboxColor = v end,
        })
        MainLeft:AddToggle("HitboxStealthToggle", {
            Text = L("hitbox_stealth"), Default = true, Tooltip = L("hitbox_stealth_tip"),
            Callback = function(v)
                HitboxStealth = v
                if HitboxEnabled then pcall(modifyBallHitbox) end
            end,
        })
        MainLeft:AddDivider()
        MainLeft:AddToggle("TSHBarLockToggle", {
            Text = L("bar_tsh"), Default = false, Tooltip = L("bar_tsh_tip"),
            Callback = function(v)
                TSHBarLockEnabled = v
                if v then pcall(patchTSHBarLock) end
                notify(L("bar_tsh") .. " " .. (v and L("on") or L("off")), 4)
            end,
        })
        MainLeft:AddToggle("TSHWorkOnServesToggle", {
            Text = L("work_on_serves"), Default = true, Tooltip = L("work_on_serves_tip"),
            Callback = function(v) TSHWorkOnServes = v end,
        })
        MainLeft:AddToggle("RoninBarLockToggle", {
            Text = L("bar_ronin"), Default = false, Tooltip = L("bar_ronin_tip"),
            Callback = function(v)
                RoninBarLockEnabled = v
                if v then pcall(patchTSHBarLock) end
                notify(L("bar_ronin") .. " " .. (v and L("on") or L("off")), 4)
            end,
        })
        MainLeft:AddToggle("KazanaBarLockToggle", {
            Text = L("bar_kazana"), Default = false, Tooltip = L("bar_kazana_tip"),
            Callback = function(v)
                KazanaBarLockEnabled = v
                if v then pcall(patchTSHBarLock) end
                notify(L("bar_kazana") .. " " .. (v and L("on") or L("off")), 4)
            end,
        })
        MainLeft:AddDivider()
        MainLeft:AddToggle("DirectionalHitToggle", {
            Text = L("directional"), Default = false,
            Callback = function(v) DirectionalHitEnabled = v end,
        })
        MainLeft:AddToggle("OfficialPathToggle", {
            Text = L("official_path"), Default = true,
            Callback = function(v) OfficialPathEnabled = v end,
        })
        MainLeft:AddToggle("PerfectSpikeToggle", {
            Text = L("perfect_spike"), Default = true,
            Callback = function(v) PerfectSpikeAssistEnabled = v end,
        })
        MainLeft:AddToggle("MaxPowerSpikeToggle", {
            Text = L("max_power"), Default = false, Tooltip = L("max_power_tip"),
            Callback = function(v)
                MaxPowerSpikeEnabled = v
                notify(v and (L("max_power") .. " " .. L("on")) or (L("max_power") .. " " .. L("off")), 4)
            end,
        }):AddKeyPicker("MaxPowerSpikeKey", {
            Default = "T", SyncToggleState = true, Mode = "Toggle", Text = L("max_power"),
        })
        MainLeft:AddToggle("SilentSpikeToggle", {
            Text = L("silent_spike"), Default = false, Tooltip = L("silent_spike_tip"),
            Callback = function(v)
                SilentSpikeEnabled = v
                if v then createSilentSpikeButton() else destroySilentSpikeButton() end
                notify(v and L("silent_on") or L("silent_off"), 4)
            end,
        }):AddKeyPicker("SilentSpikeKey", {
            Default = "C", Mode = "Hold", Text = L("silent_spike_key"),
        })

        MainLeft:AddToggle("AutoTiltToggle", {
            Text = L("auto_tilt"), Default = false, Tooltip = L("auto_tilt_tip"),
            Callback = function(v)
                AutoTiltEnabled = v
                notify(L("auto_tilt") .. " " .. (v and L("on") or L("off")), 4)
            end,
        })
        MainLeft:AddSlider("AutoTiltTiming", {
            Text = L("auto_tilt_timing"), Default = 0, Min = 0, Max = 250, Rounding = 0, Suffix = "ms",
            Callback = function(v) AutoTiltTimingMs = v end,
        })
        MainLeft:AddToggle("AutoTiltH", {
            Text = L("auto_tilt_h"), Default = true,
            Callback = function(v) AutoTiltHorizontal = v end,
        })
        MainLeft:AddToggle("AutoTiltV", {
            Text = L("auto_tilt_v"), Default = false,
            Callback = function(v) AutoTiltVertical = v end,
        })
        MainLeft:AddToggle("AutoTiltD", {
            Text = L("auto_tilt_d"), Default = false,
            Callback = function(v) AutoTiltDiagonal = v end,
        })

        MainLeft:AddToggle("LockPicoToggle", {
            Text = L("lock_pico"), Default = false, Tooltip = L("lock_pico_tip"),
            Callback = function(v)
                SilentSpikeLockBtn = v
                notify(v and L("pico_locked") or L("pico_unlocked"), 3)
            end,
        })
        MainLeft:AddToggle("DesyncToggle", {
            Text = L("desync"), Default = false, Tooltip = L("desync_tip"),
            Callback = function(v)
                if v then enableDesync() else disableDesync() end
                notify(v and L("desync_on") or L("desync_off"), 4)
            end,
        })
        MainLeft:AddToggle("AntiModToggle", {
            Text = L("anti_mod"), Default = false, Tooltip = L("anti_mod_tip"),
            Callback = function(v)
                AntiModEnabled = v
                if v then checkForModerators() end
                notify(v and (L("anti_mod") .. " " .. L("on")) or (L("anti_mod") .. " " .. L("off")), 4)
            end,
        })
    end)

    pcall(function()
        MainRight:AddToggle("CornerAimbotToggle", {
            Text = L("corner"), Default = false, Tooltip = L("corner_tip"),
            Callback = function(v)
                AimbotCornerEnabled = v
                notify(v and (L("corner") .. " " .. L("on")) or (L("corner") .. " " .. L("off")), 4)
            end,
        }):AddKeyPicker("CornerAimbotKey", {
            Default = "Z", SyncToggleState = true, Mode = "Toggle", Text = L("corner"),
        })
        MainRight:AddLabel(L("corner_by"))
        MainRight:AddToggle("CameraJumpToggle", {
            Text = L("camera_jump"), Default = false, Tooltip = L("camera_jump_tip"),
            Callback = function(v) CameraJumpEnabled = v end,
        })
        MainRight:AddToggle("AutoStrongServeUI", {
            Text = L("auto_serve"), Default = false,
            Callback = function(v) AutoStrongServeEveryServeEnabled = v end,
        })
        MainRight:AddToggle("AutoStrongServeForce", {
            Text = L("force_serve"), Default = false,
            Callback = function(v) ForceStrongServe = v end,
        })
        MainRight:AddSlider("ServeBoostPower", {
            Text = L("serve_power"), Default = 1, Min = 0, Max = 1, Rounding = 2,
            Callback = function(v) ServeBoostPower = v end,
        })
    end)

    pcall(function()
        BoostLeft:AddToggle("JumpBoostToggle", {
            Text = L("jump_boost"), Default = false,
            Callback = function(v) JumpBoostEnabled = v end,
        })
        BoostLeft:AddSlider("JumpBoostMult", {
            Text = L("jump_mult"), Default = 1.35, Min = 1, Max = 2, Rounding = 2, Suffix = "x",
            Callback = function(v) JumpBoostMult = v end,
        })
        BoostRight:AddToggle("SpikeBoostToggle", {
            Text = L("spike_boost"), Default = false,
            Callback = function(v) SpikeBoostEnabled = v end,
        })
        BoostRight:AddSlider("SpikeCharge", {
            Text = L("spike_charge"), Default = 1, Min = 0.5, Max = 1, Rounding = 2,
            Callback = function(v) SpikeBoostCharge = v end,
        })
    end)

    pcall(function()
        pcall(buildScoreEffectList)
        VisLeft:AddToggle("ScoreEffectToggle", {
            Text = L("score_toggle"), Default = false,
            Callback = function(v)
                ScoreEffectEnabled = v
                if v then enableScoreEffect() else disableScoreEffect() end
            end,
        })
        VisLeft:AddDropdown("ScoreEffectSelect", {
            Text = L("score_select"),
            Values = (#scoreEffectList > 0 and scoreEffectList) or { "SupernovaScoreEffect" },
            Default = scoreEffect or scoreEffectList[1] or "SupernovaScoreEffect",
            Callback = function(v)
                if type(v) == "string" and v ~= "" then scoreEffect = v end
            end,
        })
        VisLeft:AddButton({
            Text = L("score_test"),
            Func = function()
                pcall(buildScoreEffectList)
                pcall(testScoreEffectNow)
            end,
        })
        VisLeft:AddDivider()
        VisLeft:AddToggle("ForceScoreToggle", {
            Text = L("force_score"), Default = false, Tooltip = L("force_score_tip"),
            Callback = function(v)
                ForceScoreEnabled = v
                notify(v and L("force_score_on") or L("force_score_off"), 3)
            end,
        }):AddKeyPicker("ForceScoreKey", {
            Default = "G", Mode = "Hold", Text = L("force_score_key"),
        })

        VisLeft:AddToggle("PredictAimToggle", {
            Text = L("predict"), Default = false, Tooltip = L("predict_tip"),
            Callback = function(v)
                PredictAimEnabled = v
                if not v then clearPredictAim() end
            end,
        })
        VisLeft:AddSlider("PredictAimLength", {
            Text = L("predict_len"), Default = 25, Min = 5, Max = 50, Rounding = 0, Suffix = L("studs"),
            Callback = function(v) PredictAimLength = v end,
        })
        VisLeft:AddLabel(L("predict_color")):AddColorPicker("PredictAimColor", {
            Default = PredictAimColor, Callback = function(v) PredictAimColor = v end,
        })
        VisLeft:AddToggle("OptimalSpotToggle", {
            Text = L("optimal_spot"), Default = false, Tooltip = L("optimal_spot_tip"),
            Callback = function(v)
                OptimalSpotEnabled = v
                if not v then destroyOptimalSpot() end
            end,
        })
    end)

    pcall(function()
        pcall(buildPlayerCardList)
        pcall(buildPlayerCardList)
        local cardValues = playerCardList
        if type(cardValues) ~= "table" or #cardValues < 3 then
            local extra = {
                "Default", "2026PlayerCard", "BasicPlayerCard",
                "BrainrotPlayerCard", "BellerPlayerCard", "GoldPlayerCard",
                "NeonPlayerCard", "DiamondPlayerCard", "RainbowPlayerCard",
            }
            local seen = {}
            local merged = {}
            for _, n in ipairs(cardValues or {}) do
                if not seen[n] then seen[n] = true table.insert(merged, n) end
            end
            for _, n in ipairs(extra) do
                if not seen[n] then seen[n] = true table.insert(merged, n) end
            end
            table.sort(merged)
            cardValues = merged
            playerCardList = merged
        end
        VisCards:AddToggle("PlayerCardToggle", {
            Text = L("card_toggle"), Default = false,
            Callback = function(v)
                PlayerCardEnabled = v
                if v then pcall(applyPlayerCardVisual) end
            end,
        })
        VisCards:AddDropdown("PlayerCardSelect", {
            Text = L("card_select"),
            Values = cardValues,
            Default = cardValues[1],
            Callback = function(v)
                if type(v) == "string" and v ~= "" then
                    playerCard = v
                    pcall(applyPlayerCardVisual)
                    notify(tostring(v), 2)
                end
            end,
        })
        VisCards:AddButton({
            Text = L("card_test"),
            Func = function()
                pcall(buildPlayerCardList)
                pcall(testPlayerCardNow)
            end,
        })
    end)

    pcall(function()
        VisRight:AddToggle("FpsCounterToggle", {
            Text = L("fps"), Default = true, Tooltip = L("fps_tip"),
            Callback = function(v)
                ShowFpsCounter = v
                if v then createFpsCounter() else destroyFpsCounter() end
            end,
        })
        VisRight:AddToggle("MassiveFpsToggle", {
            Text = L("fps_boost"), Default = false, Tooltip = L("fps_boost_tip"),
            Callback = function(v)
                MassiveFpsBoost = v
                if v then
                    PotatoModeEnabled = true
                    PerfLevel = "Ultra"
                    pcall(enablePotatoMode)
                elseif not PotatoModeEnabled then
                    pcall(disablePotatoMode)
                else
                    pcall(enablePotatoMode)
                end
            end,
        })
        VisRight:AddToggle("PotatoModeToggle", {
            Text = L("potato"), Default = false, Tooltip = L("potato_tip"),
            Callback = function(v)
                PotatoModeEnabled = v
                if v then pcall(enablePotatoMode) else pcall(disablePotatoMode) end
            end,
        })
        VisRight:AddDropdown("PerfLevelDrop", {
            Text = L("perf_level"),
            Values = { "Light", "Balanced", "Maximum", "Ultra" },
            Default = PerfLevel or "Balanced",
            Callback = function(v)
                if v then PerfLevel = v end
                if PotatoModeEnabled then pcall(enablePotatoMode) end
            end,
        })



        VisRight:AddToggle("StreamerModeToggle", {
            Text = L("streamer"), Default = false, Tooltip = L("streamer_tip"),
            Callback = function(v)
                StreamerModeEnabled = v
                if v then applyStreamerMode() else disableStreamerMode() end
            end,
        })
        VisRight:AddToggle("UnlockAllVisualToggle", {
            Text = L("unlock_all"), Default = false, Tooltip = L("unlock_all_tip"),
            Callback = function(v)
                if v then enableUnlockAllVisual() else disableUnlockAllVisual() end
            end,
        })
    end)

    Library.ToggleKeybind = Options.MenuKeybind

    task.defer(function()
        pcall(function()
            if ThemeManager then
                ThemeManager:SetLibrary(Library)
                ThemeManager:SetFolder("KingsHub")
                ThemeManager:ApplyToTab(Tabs.Settings)
            end
        end)
        pcall(function()
            if SaveManager then
                SaveManager:SetLibrary(Library)
                SaveManager:SetFolder("KingsHub")
                SaveManager:IgnoreThemeSettings()
                SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
                SaveManager:BuildConfigSection(Tabs.Settings)
                task.wait(0.2)
                SaveManager:LoadAutoloadConfig()
            end
        end)
    end)

    task.spawn(function()
        while true do
            local waitTime = SilentSpikeEnabled and 0.08 or 0.35
            task.wait(waitTime)
            pcall(function()
                if Options.CornerAimbotKey and Toggles.CornerAimbotToggle then
                    local s = Options.CornerAimbotKey:GetState()
                    if s ~= AimbotCornerEnabled then
                        AimbotCornerEnabled = s
                        Toggles.CornerAimbotToggle:SetValue(s)
                    end
                end
                if Options.MaxPowerSpikeKey and Toggles.MaxPowerSpikeToggle then
                    local s = Options.MaxPowerSpikeKey:GetState()
                    if s ~= MaxPowerSpikeEnabled then
                        MaxPowerSpikeEnabled = s
                        Toggles.MaxPowerSpikeToggle:SetValue(s)
                    end
                end
                if SilentSpikeEnabled and Options.SilentSpikeKey and Options.SilentSpikeKey:GetState() then
                    doSilentSpike()
                end
            end)
        end
    end)

    if ShowFpsCounter then pcall(createFpsCounter) end
    notify(L("welcome"), 8)
    notify(ScriptName .. " v" .. ScriptVersion .. L("loaded") .. tostring(LastUpdated), 5)
end

local function showLanguagePicker()
    local pg = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 8)
    if not pg then
        CurrentLang = "en"
        buildUI()
        return
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "AGXHubVBL_LangPick"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 500
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function()
        if gethui then gui.Parent = gethui() else gui.Parent = pg end
    end)
    if not gui.Parent then gui.Parent = pg end

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bg.BackgroundTransparency = 0.35
    bg.BorderSizePixel = 0
    bg.Parent = gui

    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    card.Size = UDim2.fromOffset(320, 220)
    card.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
    card.BorderSizePixel = 0
    card.Parent = bg
    local cardCorner = Instance.new("UICorner")
    cardCorner.CornerRadius = UDim.new(0, 14)
    cardCorner.Parent = card
    local cardStroke = Instance.new("UIStroke")
    cardStroke.Color = Color3.fromRGB(80, 255, 160)
    cardStroke.Thickness = 1.5
    cardStroke.Transparency = 0.35
    cardStroke.Parent = card

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -20, 0, 36)
    title.Position = UDim2.fromOffset(10, 18)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 22
    title.TextColor3 = Color3.fromRGB(240, 245, 240)
    title.Text = "AGX Hub VBL"
    title.Parent = card

    local sub = Instance.new("TextLabel")
    sub.BackgroundTransparency = 1
    sub.Size = UDim2.new(1, -20, 0, 24)
    sub.Position = UDim2.fromOffset(10, 54)
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 14
    sub.TextColor3 = Color3.fromRGB(180, 190, 185)
    sub.Text = "Select language / Elige el idioma"
    sub.Parent = card

    local function makeBtn(text, y, color, lang)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -40, 0, 42)
        b.Position = UDim2.fromOffset(20, y)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamBold
        b.TextSize = 16
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.Text = text
        b.AutoButtonColor = true
        b.Parent = card
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 10)
        c.Parent = b
        b.MouseButton1Click:Connect(function()
            CurrentLang = lang
            saveLangLocal(lang)
            pcall(function() gui:Destroy() end)
            buildUI()
        end)
        return b
    end

    makeBtn("English", 100, Color3.fromRGB(40, 90, 200), "en")
    makeBtn("Español", 152, Color3.fromRGB(30, 140, 90), "es")
end

do
    pcall(loadSpinnerState)
    local savedLang = loadLangLocal()
    if savedLang then
        CurrentLang = savedLang
        buildUI()
    else
        showLanguagePicker()
    end
    -- keep auto spinner running until target style appears
    task.defer(function()
        task.wait(2)
        if AutoSpinnerEnabled and type(AutoSpinnerTarget) == "string" and AutoSpinnerTarget ~= "" then
            if styleMatchesTarget(currentStyleName(), AutoSpinnerTarget) then
                AutoSpinnerEnabled = false
                AutoSpinnerCount = 0
                pcall(saveSpinnerState)
                pcall(function() notify(L("auto_spinner_got") .. ": " .. AutoSpinnerTarget, 6) end)
            else
                pcall(runAutoSpinner)
            end
        end
    end)
end

task.defer(function()
    task.wait(2)
    if KingsOnlineEnabled and type(KingsOnlineApiUrl) == "string" and KingsOnlineApiUrl ~= "" then
        pcall(kingsOnlineHeartbeat)
    end
end)


end -- startAgxVbl

task.spawn(function()
    local saved = loadKeyLocal()
    if saved then
        local ok, msg = checkKey(saved)
        if ok then
            agxNotify(msg or "Key valida", 2)
            startAgxVbl()
            return
        else
            clearKeyLocal()
        end
    end
    createKeyUI(function()
        startAgxVbl()
    end)
end)
