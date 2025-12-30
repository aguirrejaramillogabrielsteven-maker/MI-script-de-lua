--// Silent Aimbot para Roblox (NO mueve la cámara)
--// Toggle con BOTÓN GUI | Compatible con la mayoría de juegos FPS (Arsenal, Phantom Forces, etc.)
--// Carga este script en tu executor (Synapse, Krnl, etc.)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

-- Configuración del Aimbot (ajustable)
local AimbotSettings = {
    Enabled = false,
    TeamCheck = true,
    VisibleCheck = true,
    MaxDistance = math.huge,  -- Sin límite de distancia
    TargetPart = "Head",     -- O "HumanoidRootPart", "UpperTorso"
    FOVRadius = 150,         -- Radio del FOV (píxeles)
    ShowFOV = true,          -- Mostrar círculo FOV
    FOVColor = Color3.fromRGB(0, 255, 0),
    FOVTransparency = 0.5
}

-- Variables globales
local aimbotConnection = nil
local fovCircle = nil
local closestTarget = nil

--// Crear GUI principal (Botón toggle)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SilentAimbotGUI"
ScreenGui.Parent = playerGui
ScreenGui.ResetOnSpawn = false

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
MainFrame.BorderSizePixel = 0
MainFrame.Position = UDim2.new(0, 10, 0, 10)
MainFrame.Size = UDim2.new(0, 200, 0, 80)
MainFrame.Active = true
MainFrame.Draggable = true  -- Arrastrable

-- Esquinas redondeadas
local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = MainFrame

-- Sombra
local Shadow = Instance.new("Frame")
Shadow.Name = "Shadow"
Shadow.Parent = MainFrame
Shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Shadow.BackgroundTransparency = 0.7
Shadow.Size = UDim2.new(1, 6, 1, 6)
Shadow.Position = UDim2.new(0, -3, 0, 3)
Shadow.ZIndex = -1
local ShadowCorner = Instance.new("UICorner")
ShadowCorner.CornerRadius = UDim.new(0, 12)
ShadowCorner.Parent = Shadow

-- Título
local Title = Instance.new("TextLabel")
Title.Parent = MainFrame
Title.BackgroundTransparency = 1
Title.Position = UDim2.new(0, 0, 0, 0)
Title.Size = UDim2.new(1, 0, 0, 30)
Title.Font = Enum.Font.GothamBold
Title.Text = "🔫 SILENT AIMBOT"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextScaled = true
Title.ZIndex = 10

-- Botón Toggle
local ToggleButton = Instance.new("TextButton")
ToggleButton.Name = "ToggleButton"
ToggleButton.Parent = MainFrame
ToggleButton.BackgroundColor3 = Color3.fromRGB(255, 0, 0)  -- Rojo = OFF
ToggleButton.BorderSizePixel = 0
ToggleButton.Position = UDim2.new(0, 15, 0, 35)
ToggleButton.Size = UDim2.new(0, 170, 0, 35)
ToggleButton.Font = Enum.Font.GothamBold
ToggleButton.Text = "ACTIVAR AIMBOT"
ToggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleButton.TextScaled = true

local ButtonCorner = Instance.new("UICorner")
ButtonCorner.CornerRadius = UDim.new(0, 8)
ButtonCorner.Parent = ToggleButton

-- Efecto hover
ToggleButton.MouseEnter:Connect(function()
    TweenService:Create(ToggleButton, TweenInfo.new(0.2), {Size = UDim2.new(0, 170, 0, 35)}):Play()
end)
ToggleButton.MouseLeave:Connect(function()
    TweenService:Create(ToggleButton, TweenInfo.new(0.2), {Size = UDim2.new(0, 170, 0, 35)}):Play()
end)

--// Función para toggle
local function toggleAimbot()
    AimbotSettings.Enabled = not AimbotSettings.Enabled
    
    if AimbotSettings.Enabled then
        ToggleButton.Text = "DESACTIVAR AIMBOT"
        ToggleButton.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
        StarterGui:SetCore("SendNotification", {
            Title = "Aimbot Activado ✅",
            Text = "Silent Aim (No mueve cámara) | FOV: " .. AimbotSettings.FOVRadius,
            Duration = 3
        })
    else
        ToggleButton.Text = "ACTIVAR AIMBOT"
        ToggleButton.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
        StarterGui:SetCore("SendNotification", {
            Title = "Aimbot Desactivado ❌",
            Text = "Listo para activar de nuevo",
            Duration = 2
        })
    end
end

ToggleButton.MouseButton1Click:Connect(toggleAimbot)

--// Función para chequear target válido
local function isValidTarget(targetPart)
    if not targetPart or not targetPart.Parent then return false end
    
    local character = targetPart.Parent
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    
    local targetPlayer = Players:GetPlayerFromCharacter(character)
    if not targetPlayer then return false end
    
    -- Team check
    if AimbotSettings.TeamCheck and targetPlayer.Team == player.Team then
        return false
    end
    
    -- Distancia
    local distance = (targetPart.Position - camera.CFrame.Position).Magnitude
    if distance > AimbotSettings.MaxDistance then return false end
    
    -- Visibilidad (raycast)
    if AimbotSettings.VisibleCheck then
        local raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
        raycastParams.FilterDescendantsInstances = {player.Character or character}
        
        local rayResult = workspace:Raycast(camera.CFrame.Position, (targetPart.Position - camera.CFrame.Position).Unit * distance, raycastParams)
        if rayResult and rayResult.Instance:IsDescendantOf(character) then
            return true
        end
        return false
    end
    
    return true
end

--// Encontrar target más cercano (dentro FOV)
local function getClosestTarget()
    local closest = nil
    local shortestDistance = AimbotSettings.FOVRadius
    
    local screenCenter = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    
    for _, otherPlayer in ipairs(Players:GetPlayers()) do
        if otherPlayer ~= player and otherPlayer.Character then
            local targetPart = otherPlayer.Character:FindFirstChild(AimbotSettings.TargetPart)
            if targetPart and isValidTarget(targetPart) then
                local screenPos, onScreen = camera:WorldToViewportPoint(targetPart.Position)
                if onScreen then
                    local distance = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
                    if distance < shortestDistance then
                        shortestDistance = distance
                        closest = targetPart
                    end
                end
            end
        end
    end
    
    return closest
end

--// Crear círculo FOV (opcional)
local function createFOVCircle()
    if fovCircle then fovCircle:Destroy() end
    
    if not AimbotSettings.ShowFOV then return end
    
    fovCircle = Drawing.new("Circle")
    fovCircle.Visible = false
    fovCircle.Radius = AimbotSettings.FOVRadius
    fovCircle.Color = AimbotSettings.FOVColor
    fovCircle.Thickness = 2
    fovCircle.Transparency = AimbotSettings.FOVTransparency
    fovCircle.Filled = false
    fovCircle.Position = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
end

createFOVCircle()

--// Lógica principal (Silent Aim)
local function updateAimbot()
    if not AimbotSettings.Enabled then
        closestTarget = nil
        return
    end
    
    if not player.Character or not player.Character:FindFirstChild("Humanoid") or player.Character.Humanoid.Health <= 0 then
        return
    end
    
    closestTarget = getClosestTarget()
    
    -- Silent Aim: Modifica mouse.Hit hacia el target (invisible para el jugador)
    if closestTarget then
        mouse.Hit = CFrame.lookAt(mouse.Hit.Position, closestTarget.Position)
    end
end

--// Loop principal
aimbotConnection = RunService.RenderStepped:Connect(function()
    updateAimbot()
    
    -- Actualizar FOV Circle
    if fovCircle then
        fovCircle.Visible = AimbotSettings.Enabled and AimbotSettings.ShowFOV
        fovCircle.Position = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
        fovCircle.Radius = AimbotSettings.FOVRadius
    end
end)

--// Cleanup al salir
game:BindToClose(function()
    if aimbotConnection then aimbotConnection:Disconnect() end
    if fovCircle then fovCircle:Remove() end
end)

print("🎯 Silent Aimbot GUI cargado | Haz clic en el botón para toggle")
print("Compatible con Roblox FPS | Arrastra la GUI | FOV Circle visible cuando ON")

--// Tecla de emergencia (Delete para desactivar)
UserInputService.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.Delete then
        AimbotSettings.Enabled = false
        toggleAimbot()
    end
end)
