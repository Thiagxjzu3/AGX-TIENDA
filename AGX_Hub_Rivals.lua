-- AGX Hub Rivals / Creación de habilidades
-- Creator: thiagxjzu3
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(0.5)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

local ScriptName = "AGX Hub Rivals"

-- State
local KillAura = false
local KillAuraRange = 25
local KillAuraDelay = 0.12
local AutoAbility = false
local AbilityDelay = 0.35
local SpeedEnabled = false
local WalkSpeed = 28
local JumpEnabled = false
local JumpPower = 60
local InfiniteJump = false
local Noclip = false
local Fly = false
local FlySpeed = 60
local ESP = false
local Fullbright = false
local AntiAFK = true
local HitboxExpand = false
local HitboxSize = 8

local auraBusy = false
local abilityBusy = false
local espFolder = nil
local flyBV, flyBG = nil, nil
local noclipConn = nil
local speedConn = nil

local function notify(msg, t)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = ScriptName,
            Text = tostring(msg),
            Duration = t or 3,
        })
    end)
end

local function char()
    return LP.Character
end

local function hum()
    local c = char()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function hrp()
    local c = char()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getRemotes()
    local list = {}
    pcall(function()
        for _, r in ipairs(ReplicatedStorage:GetDescendants()) do
            if r:IsA("RemoteEvent") or r:IsA("RemoteFunction") then
                local n = string.lower(r.Name)
                if n:find("damage") or n:find("hit") or n:find("attack") or n:find("ability")
                    or n:find("skill") or n:find("combat") or n:find("punch") or n:find("swing")
                    or n:find("cast") or n:find("use") or n:find("activate") or n:find("skill") then
                    table.insert(list, r)
                end
            end
        end
    end)
    return list
end

local function fireCombat(target)
    for _, r in ipairs(getRemotes()) do
        pcall(function()
            if r:IsA("RemoteEvent") then
                r:FireServer(target)
                r:FireServer(target, 1)
                if target and target.Character then
                    r:FireServer(target.Character)
                    local th = target.Character:FindFirstChild("Humanoid")
                    if th then r:FireServer(th) end
                    local tr = target.Character:FindFirstChild("HumanoidRootPart")
                    if tr then r:FireServer(tr) end
                end
            end
        end)
    end
end

local function nearestEnemy()
    local root = hrp()
    if not root then return nil, 1e9 end
    local best, bestD = nil, KillAuraRange
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local h = plr.Character:FindFirstChildOfClass("Humanoid")
            local r = plr.Character:FindFirstChild("HumanoidRootPart")
            if h and r and h.Health > 0 then
                local d = (r.Position - root.Position).Magnitude
                if d <= bestD then
                    bestD = d
                    best = plr
                end
            end
        end
    end
    return best, bestD
end

local function runKillAura()
    if auraBusy then return end
    auraBusy = true
    task.spawn(function()
        while KillAura do
            local enemy = nearestEnemy()
            if enemy then
                fireCombat(enemy)
                -- tool activate
                pcall(function()
                    local c = char()
                    if not c then return end
                    for _, tool in ipairs(c:GetChildren()) do
                        if tool:IsA("Tool") then
                            pcall(function() tool:Activate() end)
                        end
                    end
                end)
            end
            task.wait(KillAuraDelay)
        end
        auraBusy = false
    end)
end

local function runAutoAbility()
    if abilityBusy then return end
    abilityBusy = true
    task.spawn(function()
        while AutoAbility do
            pcall(function()
                for _, r in ipairs(getRemotes()) do
                    local n = string.lower(r.Name)
                    if n:find("ability") or n:find("skill") or n:find("cast") or n:find("ultimate") then
                        if r:IsA("RemoteEvent") then
                            r:FireServer()
                            r:FireServer(1)
                            r:FireServer("1")
                        end
                    end
                end
                -- press ability keys
                local vim = game:GetService("VirtualInputManager")
                for _, key in ipairs({ Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F, Enum.KeyCode.Q }) do
                    vim:SendKeyEvent(true, key, false, game)
                    task.wait()
                    vim:SendKeyEvent(false, key, false, game)
                    task.wait(0.05)
                end
            end)
            task.wait(AbilityDelay)
        end
        abilityBusy = false
    end)
end

local function setSpeed(on)
    SpeedEnabled = on
    if speedConn then speedConn:Disconnect() speedConn = nil end
    if not on then
        local h = hum()
        if h then h.WalkSpeed = 16 end
        return
    end
    speedConn = RunService.Heartbeat:Connect(function()
        if not SpeedEnabled then return end
        local h = hum()
        if h and h.WalkSpeed ~= WalkSpeed then
            h.WalkSpeed = WalkSpeed
        end
        if JumpEnabled and h and h.JumpPower ~= JumpPower then
            pcall(function() h.JumpPower = JumpPower end)
            pcall(function() h.JumpHeight = JumpPower / 5 end)
        end
    end)
end

local function setNoclip(on)
    Noclip = on
    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    if not on then
        local c = char()
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
        return
    end
    noclipConn = RunService.Stepped:Connect(function()
        if not Noclip then return end
        local c = char()
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
end

local function setFly(on)
    Fly = on
    if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
    local root = hrp()
    if not on or not root then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = root
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    flyBG.P = 2500
    flyBG.Parent = root
    task.spawn(function()
        while Fly and flyBV and flyBV.Parent do
            local cam = workspace.CurrentCamera
            local dir = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0, 1, 0) end
            if dir.Magnitude > 0 then dir = dir.Unit * FlySpeed end
            flyBV.Velocity = dir
            if flyBG then flyBG.CFrame = cam.CFrame end
            RunService.RenderStepped:Wait()
        end
    end)
end

local function clearESP()
    if espFolder then pcall(function() espFolder:Destroy() end) end
    espFolder = nil
end

local function updateESP()
    if not ESP then clearESP() return end
    if not espFolder then
        espFolder = Instance.new("Folder")
        espFolder.Name = "AGX_Rivals_ESP"
        espFolder.Parent = workspace
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
            local root = plr.Character.HumanoidRootPart
            if not root:FindFirstChild("AGX_ESP") then
                local bb = Instance.new("BillboardGui")
                bb.Name = "AGX_ESP"
                bb.Size = UDim2.fromOffset(120, 30)
                bb.AlwaysOnTop = true
                bb.Adornee = root
                bb.Parent = root
                local tl = Instance.new("TextLabel")
                tl.Size = UDim2.fromScale(1, 1)
                tl.BackgroundTransparency = 1
                tl.TextColor3 = Color3.fromRGB(255, 80, 80)
                tl.TextStrokeTransparency = 0.4
                tl.Font = Enum.Font.GothamBold
                tl.TextSize = 12
                tl.Text = plr.Name
                tl.Parent = bb
                local hl = Instance.new("Highlight")
                hl.Name = "AGX_HL"
                hl.FillTransparency = 0.7
                hl.OutlineColor = Color3.fromRGB(255, 60, 60)
                hl.Parent = plr.Character
            end
        end
    end
end

local function setFullbright(on)
    Fullbright = on
    if on then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1e9
        Lighting.GlobalShadows = false
        Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
    end
end

local function expandHitboxes(on)
    HitboxExpand = on
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            for _, part in ipairs(plr.Character:GetChildren()) do
                if part:IsA("BasePart") and (part.Name == "HumanoidRootPart" or part.Name == "UpperTorso" or part.Name == "Torso" or part.Name == "Head") then
                    if on then
                        if not part:GetAttribute("AGX_OldSize") then
                            part:SetAttribute("AGX_OldSize", part.Size.X .. "," .. part.Size.Y .. "," .. part.Size.Z)
                        end
                        part.Size = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
                        part.Transparency = math.max(part.Transparency, 0.6)
                        part.CanCollide = false
                    else
                        local s = part:GetAttribute("AGX_OldSize")
                        if s then
                            local a, b, c = string.match(s, "([^,]+),([^,]+),([^,]+)")
                            if a then part.Size = Vector3.new(tonumber(a), tonumber(b), tonumber(c)) end
                        end
                    end
                end
            end
        end
    end
end

UserInputService.JumpRequest:Connect(function()
    if InfiniteJump then
        local h = hum()
        if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

if AntiAFK then
    pcall(function()
        local vu = game:GetService("VirtualUser")
        LP.Idled:Connect(function()
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)
end

task.spawn(function()
    while true do
        if ESP then pcall(updateESP) end
        if HitboxExpand then pcall(expandHitboxes, true) end
        task.wait(1)
    end
end)

LP.CharacterAdded:Connect(function()
    task.wait(0.5)
    if SpeedEnabled then setSpeed(true) end
    if Noclip then setNoclip(true) end
    if Fly then setFly(true) end
end)

-- UI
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

local Library = safeLoad("https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua")
if not Library then
    notify("UI failed to load", 5)
    return
end

local Window = Library:CreateWindow({
    Title = ScriptName,
    Footer = "thiagxjzu3 · Rivals",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = false,
    Size = UDim2.fromOffset(560, 440),
})

local Tabs = {
    Combat = Window:AddTab("Combat", "sword"),
    Move = Window:AddTab("Movement", "person-standing"),
    Visual = Window:AddTab("Visuals", "eye"),
}
local CLeft = Tabs.Combat:AddLeftGroupbox("Aura", "crosshair")
local CRight = Tabs.Combat:AddRightGroupbox("Ability", "zap")
local MLeft = Tabs.Move:AddLeftGroupbox("Speed", "gauge")
local MRight = Tabs.Move:AddRightGroupbox("Fly / Noclip", "plane")
local VLeft = Tabs.Visual:AddLeftGroupbox("ESP", "eye")
local VRight = Tabs.Visual:AddRightGroupbox("World", "sun")

CLeft:AddToggle("KillAura", {
    Text = "Kill Aura",
    Default = false,
    Callback = function(v)
        KillAura = v
        if v then runKillAura() end
        notify("Kill Aura " .. (v and "ON" or "OFF"), 2)
    end,
})
CLeft:AddSlider("AuraRange", {
    Text = "Aura Range", Default = 25, Min = 5, Max = 80, Rounding = 0,
    Callback = function(v) KillAuraRange = v end,
})
CLeft:AddSlider("AuraDelay", {
    Text = "Aura Delay", Default = 0.12, Min = 0.05, Max = 0.5, Rounding = 2,
    Callback = function(v) KillAuraDelay = v end,
})
CLeft:AddToggle("Hitbox", {
    Text = "Expand Enemy Hitbox",
    Default = false,
    Callback = function(v)
        expandHitboxes(v)
        notify("Hitbox " .. (v and "ON" or "OFF"), 2)
    end,
})
CLeft:AddSlider("HitboxSize", {
    Text = "Hitbox Size", Default = 8, Min = 2, Max = 25, Rounding = 0,
    Callback = function(v)
        HitboxSize = v
        if HitboxExpand then expandHitboxes(true) end
    end,
})

CRight:AddToggle("AutoAbility", {
    Text = "Auto Ability / Skills",
    Default = false,
    Callback = function(v)
        AutoAbility = v
        if v then runAutoAbility() end
        notify("Auto Ability " .. (v and "ON" or "OFF"), 2)
    end,
})
CRight:AddSlider("AbilityDelay", {
    Text = "Ability Delay", Default = 0.35, Min = 0.1, Max = 2, Rounding = 2,
    Callback = function(v) AbilityDelay = v end,
})

MLeft:AddToggle("Speed", {
    Text = "Speed",
    Default = false,
    Callback = function(v) setSpeed(v) end,
})
MLeft:AddSlider("WalkSpeed", {
    Text = "WalkSpeed", Default = 28, Min = 16, Max = 120, Rounding = 0,
    Callback = function(v) WalkSpeed = v end,
})
MLeft:AddToggle("JumpBoost", {
    Text = "Jump Boost",
    Default = false,
    Callback = function(v) JumpEnabled = v end,
})
MLeft:AddSlider("JumpPower", {
    Text = "Jump Power", Default = 60, Min = 50, Max = 200, Rounding = 0,
    Callback = function(v) JumpPower = v end,
})
MLeft:AddToggle("InfJump", {
    Text = "Infinite Jump",
    Default = false,
    Callback = function(v) InfiniteJump = v end,
})

MRight:AddToggle("FlyToggle", {
    Text = "Fly",
    Default = false,
    Callback = function(v) setFly(v) end,
})
MRight:AddSlider("FlySpeed", {
    Text = "Fly Speed", Default = 60, Min = 20, Max = 200, Rounding = 0,
    Callback = function(v) FlySpeed = v end,
})
MRight:AddToggle("NoclipToggle", {
    Text = "Noclip",
    Default = false,
    Callback = function(v) setNoclip(v) end,
})

VLeft:AddToggle("ESPToggle", {
    Text = "Player ESP",
    Default = false,
    Callback = function(v)
        ESP = v
        if not v then clearESP() end
    end,
})
VRight:AddToggle("FullbrightToggle", {
    Text = "Fullbright",
    Default = false,
    Callback = function(v) setFullbright(v) end,
})
VRight:AddLabel("AGX Hub Rivals")
VRight:AddLabel("Creator: thiagxjzu3")
VRight:AddLabel("Game: Rivals / Skill Creation")

notify(ScriptName .. " loaded", 3)
