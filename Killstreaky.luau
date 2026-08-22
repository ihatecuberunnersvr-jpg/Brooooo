-- Killstreak Test (Phases 5, 10, 25, 50, 75 + Fixed Raw Music URLs + Auras + World Tint)

if _G.KillstreakCleanup then
    _G.KillstreakCleanup()
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local hrp = character:WaitForChild("HumanoidRootPart")
local head = character:WaitForChild("Head")
local humanoid = character:WaitForChild("Humanoid")

local kills = 0
local currentPhase = 0
local tpWalkEnabled = false
local tpWalkConnection = nil

local isPhase25Ramping = false
local activePhaseThread = nil

-- Kill sound
local killSound = Instance.new("Sound")
killSound.SoundId = "rbxassetid://132970652194118"
killSound.Volume = 1.2
killSound.Parent = workspace

-- Music
local music = Instance.new("Sound")
music.Name = "KillstreakMusic"
music.Looped = true
music.Volume = 0.75
music.Parent = workspace

-- Phase Music Configuration (Converted to raw.githubusercontent.com links)
local PHASE_MUSIC = {
    [5] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/Gyatt/main/phase5.mp3",
        file = "KS_Phase_5_Fixed.mp3"
    },
    [10] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/No/main/KS_Phase_3.mp4.mp3",
        file = "KS_Phase_3.mp3"
    },
    [25] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/No/main/KS_Phase_4.mp4.mp3",
        file = "KS_Phase_4.mp3"
    },
    [50] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/Eudududidi/main/phas50.mp3",
        file = "KS_Phase_50.mp3"
    },
    [75] = {
        url = "https://raw.githubusercontent.com/ihatecuberunnersvr-jpg/Eudududidi/main/KS_Phase_75.mp4.mp3",
        file = "KS_Phase_75.mp3"
    }
}

-- Download + cache helper
local function getMusicAsset(phase)
    local data = PHASE_MUSIC[phase]
    if not data or not data.url then return nil end

    local file = data.file
    local url = data.url

    if isfile(file) then
        local content = readfile(file)
        if not content or #content < 1000 or content:find("<!DOCTYPE html>") then
            delfile(file)
        end
    end

    if not isfile(file) then
        print("[Killstreak] Downloading music for phase", phase, "...")
        local success, result = pcall(function()
            return game:HttpGet(url)
        end)

        if success and result and #result > 1000 and not result:find("<!DOCTYPE html>") then
            writefile(file, result)
            print("[Killstreak] Successfully saved audio file:", file)
        else
            warn("[Killstreak] Failed to download valid audio binary for phase", phase)
            return nil
        end
    end

    return getcustomasset(file)
end

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "KillstreakGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel", gui)
label.Size = UDim2.new(0, 220, 0, 50)
label.Position = UDim2.new(0.5, -110, 0, 20)
label.BackgroundTransparency = 1
label.Text = "Kills: 0"
label.TextColor3 = Color3.new(1, 1, 1)
label.TextStrokeTransparency = 0
label.Font = Enum.Font.GothamBold
label.TextSize = 28

local btn = Instance.new("TextButton", gui)
btn.Size = UDim2.new(0, 220, 0, 50)
btn.Position = UDim2.new(0.5, -110, 0.8, 0)
btn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
btn.Text = "killstreak button test"
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 18
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

-- Walk Mode Toggle
local walkToggleBtn = Instance.new("TextButton", gui)
walkToggleBtn.Size = UDim2.new(0, 160, 0, 45)
walkToggleBtn.Position = UDim2.new(1, -170, 0.5, -22)
walkToggleBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
walkToggleBtn.Text = "Walk Mode: Normal"
walkToggleBtn.TextColor3 = Color3.fromRGB(100, 255, 100)
walkToggleBtn.Font = Enum.Font.GothamBold
walkToggleBtn.TextSize = 14
Instance.new("UICorner", walkToggleBtn).CornerRadius = UDim.new(0, 8)

-- Effects Cleanup Tracker
local effects = {}
local worldEffects = {}

local function clear()
    for _, v in pairs(effects) do
        if v and v.Parent then
            v:Destroy()
        end
    end
    effects = {}

    for _, v in pairs(worldEffects) do
        if v and v.Parent then
            v:Destroy()
        end
    end
    worldEffects = {}
end

local function highlight(outlineColor, fillColor)
    local h = Instance.new("Highlight")
    h.Adornee = character
    h.FillTransparency = fillColor and 0.5 or 1
    if fillColor then h.FillColor = fillColor end
    h.OutlineColor = outlineColor
    h.OutlineTransparency = 0
    h.Parent = character
    table.insert(effects, h)
end

local function aura(color, size, rate)
    local a = Instance.new("Attachment", hrp)
    local p = Instance.new("ParticleEmitter", a)
    p.Color = ColorSequence.new(color)
    p.Size = NumberSequence.new(size, size * 0.3)
    p.Transparency = NumberSequence.new(0.15, 1)
    p.Lifetime = NumberRange.new(1.2)
    p.Rate = rate
    p.Speed = NumberRange.new(3, 6)
    p.SpreadAngle = Vector2.new(180, 180)
    p.LightEmission = 0.9
    table.insert(effects, a)
end

local function vortex(color)
    local a = Instance.new("Attachment", hrp)
    a.Position = Vector3.new(0, -2.9, 0)
    local p = Instance.new("ParticleEmitter", a)
    p.Color = ColorSequence.new(color)
    p.Size = NumberSequence.new(2, 0.2)
    p.Transparency = NumberSequence.new(0.2, 1)
    p.Lifetime = NumberRange.new(0.8)
    p.Rate = 40
    p.Speed = NumberRange.new(3, 5)
    p.RotSpeed = NumberRange.new(-180, 180)
    p.LightEmission = 1
    table.insert(effects, a)
end

local function eye(color)
    local eyeColor = color or Color3.fromRGB(255, 80, 80)
    for _, offset in ipairs({Vector3.new(0.2, 0.15, -0.55), Vector3.new(-0.2, 0.15, -0.55)}) do
        local a = Instance.new("Attachment", head)
        a.Position = offset
        local p = Instance.new("ParticleEmitter", a)
        p.Color = ColorSequence.new(eyeColor)
        p.Size = NumberSequence.new(0.3, 0.1)
        p.Transparency = NumberSequence.new(0.1, 1)
        p.Lifetime = NumberRange.new(0.5)
        p.Rate = 20
        p.LightEmission = 1
        table.insert(effects, a)
    end
end

local function lightning()
    local a = Instance.new("Attachment", hrp)
    local p = Instance.new("ParticleEmitter", a)
    p.Color = ColorSequence.new(Color3.fromRGB(100, 200, 255))
    p.Size = NumberSequence.new(0.6, 1.5)
    p.Transparency = NumberSequence.new(0.2, 1)
    p.Lifetime = NumberRange.new(0.4)
    p.Rate = 50
    p.Speed = NumberRange.new(8, 13)
    p.SpreadAngle = Vector2.new(360, 360)
    p.LightEmission = 1
    table.insert(effects, a)
end

-- World Lighting for Phase 50
local function applyPhase50Lighting()
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "Phase50RedTint"
    cc.TintColor = Color3.fromRGB(255, 60, 60)
    cc.Saturation = 0.5
    cc.Contrast = 0.2
    cc.Parent = Lighting
    table.insert(worldEffects, cc)

    local atmos = Instance.new("Atmosphere")
    atmos.Name = "Phase50Atmosphere"
    atmos.Color = Color3.fromRGB(200, 0, 0)
    atmos.Decay = Color3.fromRGB(100, 0, 0)
    atmos.Density = 0.4
    atmos.Parent = Lighting
    table.insert(worldEffects, atmos)
end

local function playMusic(phase)
    music:Stop()
    task.spawn(function()
        local asset = getMusicAsset(phase)
        if asset then
            music.SoundId = asset
            music:Play()
            print("[Killstreak] Playing phase", phase, "music")
        end
    end)
end

local function getPhase(k)
    if k >= 75 then return 75
    elseif k >= 50 then return 50
    elseif k >= 25 then return 25
    elseif k >= 10 then return 10
    elseif k >= 5 then return 5
    else return 0 end
end

local function getTargetSpeed(phase)
    if phase >= 75 then return 70
    elseif phase >= 50 then return 60
    elseif phase >= 25 then return isPhase25Ramping and 2 or 55
    elseif phase >= 10 then return 40
    elseif phase >= 5 then return 37.5
    else return 16 end
end

local function updateSpeed()
    local targetSpeed = getTargetSpeed(currentPhase)
    if not tpWalkEnabled then
        humanoid.WalkSpeed = targetSpeed
    else
        humanoid.WalkSpeed = 16
    end
end

if tpWalkConnection then tpWalkConnection:Disconnect() end
tpWalkConnection = RunService.Heartbeat:Connect(function(dt)
    if tpWalkEnabled and humanoid and humanoid.Parent and hrp and hrp.Parent then
        local moveDir = humanoid.MoveDirection
        if moveDir.Magnitude > 0 then
            local targetSpeed = getTargetSpeed(currentPhase)
            local tpSpeed = targetSpeed - humanoid.WalkSpeed
            if tpSpeed > 0 then
                hrp.CFrame = hrp.CFrame + (moveDir * tpSpeed * dt)
            end
        end
    end
end)

walkToggleBtn.MouseButton1Click:Connect(function()
    tpWalkEnabled = not tpWalkEnabled
    if tpWalkEnabled then
        walkToggleBtn.Text = "Walk Mode: TP Walk"
        walkToggleBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
    else
        walkToggleBtn.Text = "Walk Mode: Normal"
        walkToggleBtn.TextColor3 = Color3.fromRGB(100, 255, 100)
    end
    updateSpeed()
end)

local function apply(phase)
    clear()
    
    if activePhaseThread then
        task.cancel(activePhaseThread)
        activePhaseThread = nil
    end

    if phase >= 75 then
        isPhase25Ramping = false
        updateSpeed()
        highlight(Color3.fromRGB(255, 0, 0), nil)
        aura(Color3.fromRGB(170, 0, 255), 5.0, 110)
        aura(Color3.fromRGB(110, 0, 220), 3.5, 75)
        vortex(Color3.fromRGB(150, 0, 255))
        eye(Color3.fromRGB(200, 0, 255))
        playMusic(75)

    elseif phase >= 50 then
        isPhase25Ramping = false
        updateSpeed()
        applyPhase50Lighting()
        highlight(Color3.fromRGB(255, 0, 0), Color3.fromRGB(150, 0, 0))
        aura(Color3.fromRGB(255, 0, 0), 5.5, 120)
        aura(Color3.fromRGB(180, 0, 0), 3.8, 80)
        vortex(Color3.fromRGB(255, 20, 20))
        eye(Color3.fromRGB(255, 0, 0))
        playMusic(50)

    elseif phase >= 25 then
        isPhase25Ramping = true
        updateSpeed()
        
        highlight(Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 100, 255))
        aura(Color3.fromRGB(0, 160, 255), 4.5, 90)
        aura(Color3.fromRGB(100, 200, 255), 3, 50)
        lightning()
        eye(Color3.fromRGB(0, 200, 255))
        playMusic(25)

        activePhaseThread = task.delay(4, function()
            isPhase25Ramping = false
            updateSpeed()
        end)
    elseif phase >= 10 then
        isPhase25Ramping = false
        updateSpeed()
        highlight(Color3.fromRGB(255, 0, 0), Color3.fromRGB(0, 0, 0))
        aura(Color3.fromRGB(255, 40, 40), 4.6, 100)
        aura(Color3.fromRGB(160, 0, 0), 3.2, 55)
        vortex(Color3.fromRGB(255, 50, 50))
        eye(Color3.fromRGB(255, 0, 0))
        playMusic(10)
    elseif phase >= 5 then
        isPhase25Ramping = false
        updateSpeed()
        highlight(Color3.fromRGB(255, 0, 0), Color3.fromRGB(50, 0, 0))
        aura(Color3.fromRGB(220, 45, 45), 3.7, 70)
        playMusic(5)
    else
        isPhase25Ramping = false
        updateSpeed()
        music:Stop()
    end
end

btn.MouseButton1Click:Connect(function()
    kills += 1
    label.Text = "Kills: " .. kills
    killSound:Play()

    local newPhase = getPhase(kills)
    if newPhase ~= currentPhase then
        currentPhase = newPhase
        apply(currentPhase)
    end
end)

player.CharacterAdded:Connect(function(c)
    character = c
    hrp = c:WaitForChild("HumanoidRootPart")
    head = c:WaitForChild("Head")
    humanoid = c:WaitForChild("Humanoid")

    clear()
    music:Stop()
    gui:Destroy()
    if activePhaseThread then task.cancel(activePhaseThread) end
    if tpWalkConnection then tpWalkConnection:Disconnect() end
end)

_G.KillstreakCleanup = function()
    clear()
    if activePhaseThread then task.cancel(activePhaseThread) end
    if music then music:Destroy() end
    if killSound then killSound:Destroy() end
    if gui then gui:Destroy() end
    if tpWalkConnection then tpWalkConnection:Disconnect() end
end

print("Killstreak script loaded: Music links attached for Phase 50 and Phase 75.")

