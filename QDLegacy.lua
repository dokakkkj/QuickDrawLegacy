local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players, RunService, Camera, LocalPlayer, Mouse =
    game:GetService("Players"), game:GetService("RunService"),
    workspace.CurrentCamera, game.Players.LocalPlayer, game.Players.LocalPlayer:GetMouse()

local Window = WindUI:CreateWindow({
    Title = "SexHub",
    Icon = "zap",
    Author = "Dueslist",
    Folder = "GotHubFolder",
    Size = UDim2.fromOffset(500, 300),
    Theme = "Dark",
    Transparent = true,
    Resizable = true,
})

local SilentAimEnabled = false
local FOVRadius = 120
local CurrentTarget = nil
local target = nil
local targetPart = nil

local FOVGui = Instance.new("ScreenGui")
FOVGui.Name = "FOVCircleGui"
FOVGui.ResetOnSpawn = false
FOVGui.DisplayOrder = 9999
FOVGui.IgnoreGuiInset = true
FOVGui.Parent = game:GetService("CoreGui")

local FOVCircle = Instance.new("Frame")
FOVCircle.Name = "FOVCircle"
FOVCircle.Size = UDim2.new(0, FOVRadius * 2, 0, FOVRadius * 2)
FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.BackgroundColor3 = Color3.new(1, 1, 1)
FOVCircle.BackgroundTransparency = 1
FOVCircle.BorderSizePixel = 0
FOVCircle.Visible = true
FOVCircle.Parent = FOVGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = FOVCircle

local stroke = Instance.new("UIStroke")
stroke.Thickness = 1.5
stroke.Color = Color3.new(1, 1, 1)
stroke.Parent = FOVCircle

local Tracer = Drawing.new("Line")
Tracer.Thickness = 2
Tracer.Color = Color3.fromRGB(255, 0, 0)
Tracer.Transparency = 1
Tracer.Visible = false

-- NOVA LÓGICA DO SILENT AIM DINÂMICO COM WALL-CHECK
local CONFIG = {
    MaxDistance = 300, -- Distância máxima alterada para 300
    CharactersPath = "Characters",
    HeadDistanceLimit = 60,
    WallCheck = true,
}

local function isOnSameTeam(player)
    local localPlayer = game.Players.LocalPlayer
    
    local myTeam = localPlayer:GetAttribute("DuelsTeam")
    local theirTeam = player:GetAttribute("DuelsTeam")
    if myTeam and theirTeam and myTeam == theirTeam then
        return true
    end

    return false
end

-- Função de wall-check melhorada
local function canSeeTarget(origin, targetPosition)
    if not CONFIG.WallCheck then return true end
    
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    raycastParams.FilterDescendantsInstances = {LocalPlayer.Character, workspace:FindFirstChild(CONFIG.CharactersPath)}
    raycastParams.IgnoreWater = true
    
    local direction = (targetPosition - origin).Unit
    local distance = (targetPosition - origin).Magnitude
    
    local rayResult = workspace:Raycast(origin, direction * distance, raycastParams)
    
    if rayResult then
        local hit = rayResult.Instance
        local hitParent = hit.Parent
        while hitParent do
            if hitParent:IsA("Model") and hitParent:FindFirstChild("Humanoid") then
                return true
            end
            hitParent = hitParent.Parent
        end
        return false
    end
    
    return true
end

local function getbeings()
    local folder = workspace:FindFirstChild(CONFIG.CharactersPath)
    if not folder then return nil, nil end
    local models = folder:GetChildren()
    local bestTarget = nil
    local bestPart = nil
    local bestScreenDist = FOVRadius
    local cam = workspace.CurrentCamera
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    
    local myChar = LocalPlayer.Character
    if not myChar then return nil, nil end
    
    local myPos = myChar:FindFirstChild("HumanoidRootPart")
    if not myPos then return nil, nil end
    myPos = myPos.Position
    
    local cameraPos = cam.CFrame.Position
    
    for i = 1, #models do
        local model = models[i]
        if model == myChar then continue end
        
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health <= 0 then continue end
        
        local player = game.Players:GetPlayerFromCharacter(model)
        if player and isOnSameTeam(player) then
            continue
        end
        
        local head = model:FindFirstChild("Head")
        local hrp = model:FindFirstChild("HumanoidRootPart")
        
        if not head and not hrp then continue end
        
        local targetPart = nil
        local targetPosition = nil
        
        if head then
            local distToHead = (head.Position - myPos).Magnitude
            if distToHead <= CONFIG.HeadDistanceLimit then
                targetPart = head
                targetPosition = head.Position
            elseif hrp then
                targetPart = hrp
                targetPosition = hrp.Position
            else
                targetPart = head
                targetPosition = head.Position
            end
        elseif hrp then
            targetPart = hrp
            targetPosition = hrp.Position
        else
            continue
        end
        
        -- VERIFICA A DISTÂNCIA MÁXIMA (300 studs)
        local distance = (targetPosition - myPos).Magnitude
        if distance > CONFIG.MaxDistance then 
            continue -- Ignora alvos além de 300 studs
        end
        
        -- WALL-CHECK
        if not canSeeTarget(cameraPos, targetPosition) then
            continue
        end
        
        local screenPos, onScreen = cam:WorldToViewportPoint(targetPosition)
        if not onScreen then continue end
        
        local screenDist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
        if screenDist < bestScreenDist then
            bestScreenDist = screenDist
            bestTarget = targetPart
            bestPart = targetPart
        end
    end
    return bestTarget, bestPart
end

game:GetService("RunService").RenderStepped:Connect(function()
    if SilentAimEnabled then
        local targetPart, part = getbeings()
        target = targetPart
        targetPart = part
    else
        target = nil
        targetPart = nil
    end
end)

local function startSlientAim()
    local fastcast = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("FastCastRedux"))
    local oldCAST = fastcast.Fire
    fastcast.Fire = function(self, origin, direction, velocity, behavior)
        if SilentAimEnabled and target then
            local aim = (target.Position - origin).Unit
            local speed = typeof(velocity) == "Vector3" and velocity.Magnitude or 1200
            return oldCAST(self, origin, aim, aim * speed, behavior)
        end
        return oldCAST(self, origin, direction, velocity, behavior)
    end
end

startSlientAim()

game.Players.LocalPlayer.CharacterAdded:Connect(function(c)
    if c.Parent then
        wait(2)
        startSlientAim()
    end
end)

local hue = 0

RunService.RenderStepped:Connect(function()
    FOVCircle.Visible = SilentAimEnabled
    FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
    FOVCircle.Size = UDim2.new(0, FOVRadius * 2, 0, FOVRadius * 2)

    hue = (hue + 0.005) % 1
    stroke.Color = Color3.fromHSV(hue, 1, 1)

    if SilentAimEnabled and target then
        CurrentTarget = target.Parent
        
        if target and target.Parent and target.Parent:FindFirstChild("Humanoid") and target.Parent.Humanoid.Health > 0 then
            local targetScreenPos, targetOnScreen = Camera:WorldToViewportPoint(target.Position)
            
            if targetOnScreen and targetScreenPos.Z > 0 then
                Tracer.Visible = true
                local centerScreen = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                Tracer.From = centerScreen
                Tracer.To = Vector2.new(targetScreenPos.X, targetScreenPos.Y)
                
                if target.Name == "Head" then
                    Tracer.Color = Color3.fromRGB(255, 0, 0)
                else
                    Tracer.Color = Color3.fromRGB(255, 255, 0)
                end
            else
                Tracer.Visible = false
            end
        else
            Tracer.Visible = false
            CurrentTarget = nil
        end
    else
        Tracer.Visible = false
        CurrentTarget = nil
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    Tracer.Visible = false
    CurrentTarget = nil
    target = nil
    targetPart = nil
end)

local Tab_Silent = Window:Tab({Title = "Silent Aim", Icon = "crosshair"})

Tab_Silent:Section({
    Title = "Combat:"
})

Tab_Silent:Toggle({
    Title = "Silent Aim",
    Default = false,
    Callback = function(state)
        SilentAimEnabled = state
        if not state then
            Tracer.Visible = false
            CurrentTarget = nil
            target = nil
            targetPart = nil
        end
    end
})

Tab_Silent:Toggle({
    Title = "Wall Check",
    Default = true,
    Callback = function(state)
        CONFIG.WallCheck = state
    end
})

Tab_Silent:Slider({
    Title = "FOV: ",
    Step = 1,
    Value = {
        Min = 20,
        Max = 300,
        Default = FOVRadius,
    },
    Callback = function(value)
        FOVRadius = tonumber(value) or 120
        print("FOV", FOVRadius)
    end
})

Tab_Silent:Slider({
    Title = "Head Distance Limit: ",
    Step = 1,
    Value = {
        Min = 30,
        Max = 150,
        Default = CONFIG.HeadDistanceLimit,
    },
    Callback = function(value)
        CONFIG.HeadDistanceLimit = tonumber(value) or 60
        print("Head Distance Limit", CONFIG.HeadDistanceLimit)
    end
})

local Tab_ESP = Window:Tab({
    Title = "ESP",
    Icon = "eye",
})

local boxESPEnabled = false
local nameESPEnabled = false
local distanceESPEnabled = false

Tab_ESP:Section({
    Title = "ESP:"
})

Tab_ESP:Toggle({
    Title = "Box ESP",
    Default = false,
    Callback = function(state)
        boxESPEnabled = state
    end
})

Tab_ESP:Toggle({
    Title = "Name ESP",
    Default = false,
    Callback = function(state)
        nameESPEnabled = state
    end
})

Tab_ESP:Toggle({
    Title = "Distance ESP",
    Default = false,
    Callback = function(state)
        distanceESPEnabled = state
    end
})

local espConnections = {}

local CHARACTER_SIZE = Vector3.new(3.0, 6.0, 2)

local function createESP(player)
    local lines = {}
    for i = 1, 12 do
        local line = Drawing.new("Line")
        line.Color = Color3.new(1, 1, 1)
        line.Thickness = 1
        line.Visible = false
        table.insert(lines, line)
    end

    local nameText = Drawing.new("Text")
    nameText.Size = 12
    nameText.Center = true
    nameText.Outline = true
    nameText.Color = Color3.new(1,1,1)
    nameText.Visible = false

    local distanceText = Drawing.new("Text")
    distanceText.Size = 10
    distanceText.Center = true
    distanceText.Outline = true
    distanceText.Color = Color3.fromRGB(255,255,255)
    distanceText.Visible = false

    local conn = RunService.RenderStepped:Connect(function()
        if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
            for _, line in pairs(lines) do line.Visible = false end
            nameText.Visible = false
            distanceText.Visible = false
            return
        end

        local hrp = player.Character.HumanoidRootPart
        local cframe = hrp.CFrame
        local halfSize = CHARACTER_SIZE / 2

        local corners = {
            cframe * Vector3.new(-halfSize.X,  halfSize.Y, -halfSize.Z),
            cframe * Vector3.new( halfSize.X,  halfSize.Y, -halfSize.Z),
            cframe * Vector3.new( halfSize.X,  halfSize.Y,  halfSize.Z),
            cframe * Vector3.new(-halfSize.X,  halfSize.Y,  halfSize.Z),
            cframe * Vector3.new(-halfSize.X, -halfSize.Y, -halfSize.Z),
            cframe * Vector3.new( halfSize.X, -halfSize.Y, -halfSize.Z),
            cframe * Vector3.new( halfSize.X, -halfSize.Y,  halfSize.Z),
            cframe * Vector3.new(-halfSize.X, -halfSize.Y,  halfSize.Z),
        }

        local screenCorners = {}
        local onScreenAll = true
        for i, corner in ipairs(corners) do
            local screenPos, onScreen = Camera:WorldToViewportPoint(corner)
            if not onScreen or screenPos.Z < 0 then
                onScreenAll = false
            end
            screenCorners[i] = Vector2.new(screenPos.X, screenPos.Y)
        end

        if not onScreenAll then
            for _, line in pairs(lines) do line.Visible = false end
            nameText.Visible = false
            distanceText.Visible = false
            return
        end

        local edges = {
            {1,2},{2,3},{3,4},{4,1},
            {5,6},{6,7},{7,8},{8,5},
            {1,5},{2,6},{3,7},{4,8} 
        }

        if boxESPEnabled then
            for i, edge in ipairs(edges) do
                local startP = screenCorners[edge[1]]
                local endP = screenCorners[edge[2]]
                local line = lines[i]
                line.From = startP
                line.To = endP
                line.Visible = true
            end
        else
            for _, line in pairs(lines) do line.Visible = false end
        end

        if nameESPEnabled and player.Character:FindFirstChild("Head") then
            local headPos, headOnScreen = Camera:WorldToViewportPoint(player.Character.Head.Position + Vector3.new(0, 0.5, 0))
            if headOnScreen then
                nameText.Text = player.Name
                nameText.Position = Vector2.new(headPos.X, headPos.Y - 16)
                nameText.Visible = true
            else
                nameText.Visible = false
            end
        else
            nameText.Visible = false
        end

        if distanceESPEnabled then
            local dist = (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))
                and (hrp.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude or 0
            local bottomPos, bottomOnScreen = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))
            if bottomOnScreen then
                distanceText.Text = string.format("%.0f Distance", dist)
                distanceText.Position = Vector2.new(bottomPos.X, bottomPos.Y + 4)
                distanceText.Visible = true
            else
                distanceText.Visible = false
            end
        else
            distanceText.Visible = false
        end
    end)

    table.insert(espConnections, conn)
end

local function loadESP()
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            createESP(player)
        end
    end

    Players.PlayerAdded:Connect(function(player)
        player.CharacterAdded:Connect(function()
            wait(1)
            createESP(player)
        end)
    end)
end

local function clearESP()
    for _, conn in pairs(espConnections) do
        if typeof(conn) == "RBXScriptConnection" then
            conn:Disconnect()
        end
    end
    espConnections = {}
end

local Tab_FPS = Window:Tab({
    Title = "Boost FPS",
    Icon = "settings",
    Locked = false,
})

Tab_FPS:Button({
    Title= "Boost FPS",
    Callback = function()
        local Lighting = game:GetService("Lighting")
        local Terrain = workspace:FindFirstChildOfClass("Terrain")
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e10
        Lighting.Brightness = 0
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("Atmosphere") or v:IsA("Sky") or v:IsA("SunRaysEffect") or v:IsA("BloomEffect") then v:Destroy() end
        end
        for _, v in pairs(workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") then v.Enabled = false
            elseif v:IsA("Decal") then v.Transparency = 1
            elseif v:IsA("Texture") then pcall(function() v:Destroy() end)
            elseif v:IsA("MeshPart") or v:IsA("BasePart") then v.Material = Enum.Material.SmoothPlastic v.Reflectance = 0 end
        end
        if Terrain then
            Terrain.WaterWaveSize = 0 Terrain.WaterWaveSpeed = 0 Terrain.WaterReflectance = 0 Terrain.WaterTransparency = 1
        end
    end
})

loadESP()

local Tab_Players = Window:Tab({
    Title = "Players",
    Icon = "move",
})

Tab_Players:Section({
    Title = "Player:"
})

local jumpPowerEnabled = false
local desiredJumpPower = 70

Tab_Players:Toggle({
    Title = "Jump Power",
    Default = false,
    Callback = function(state)
        jumpPowerEnabled = state
        if state and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
            local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            hum.UseJumpPower = true
            hum.JumpPower = desiredJumpPower
        elseif LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
            LocalPlayer.Character:FindFirstChildOfClass("Humanoid").JumpPower = 25
        end
    end
})

Tab_Players:Slider({
    Title = "Jump Power",
    Step = 1,
    Value = {
        Min = 50,
        Max = 100,
        Default = desiredJumpPower,
    },
    Callback = function(val)
        desiredJumpPower = val
    end
})

RunService.RenderStepped:Connect(function()
    if jumpPowerEnabled and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum.JumpPower ~= desiredJumpPower then
            hum.UseJumpPower = true
            hum.JumpPower = desiredJumpPower
        end
    end
end)

local speedEnabled = false

Tab_Players:Toggle({
    Title = "Boots speed",
    Default = false,
    Callback = function(state)
        speedEnabled = state
    end
})

local UserInputService = game:GetService("UserInputService")

local walkSpeed = 9
local runSpeed = 50
local isRunning = false

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.LeftShift then
        isRunning = true
    end
end)

UserInputService.InputEnded:Connect(function(input, gameProcessed)
    if input.KeyCode == Enum.KeyCode.LeftShift then
        isRunning = false
    end
end)

RunService.RenderStepped:Connect(function(dt)
    if not speedEnabled then return end
    if not (HumanoidRootPart and Humanoid and Humanoid.MoveDirection.Magnitude > 0) then return end

    local moveDir = Humanoid.MoveDirection.Unit
    local speed = isRunning and runSpeed or walkSpeed
    local distance = speed * dt

    HumanoidRootPart.CFrame = HumanoidRootPart.CFrame + (moveDir * distance)
end)

LocalPlayer.CharacterAdded:Connect(function(char)
    Character = char
    HumanoidRootPart = char:WaitForChild("HumanoidRootPart")
    Humanoid = char:WaitForChild("Humanoid")
end)
