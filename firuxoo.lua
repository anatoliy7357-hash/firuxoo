local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local ParentGui
local success, err = pcall(function()
    ParentGui = gethui and gethui() or game:GetService("CoreGui")
end)
if not ParentGui or err then
    ParentGui = LocalPlayer:WaitForChild("PlayerGui", 10)
end

local Camera = Workspace.CurrentCamera or Workspace:WaitForChild("Camera", 5)
local Mouse = LocalPlayer:GetMouse()

local Config = {
    RoleESP = true,
    PotatoMode = true,
    SilentAim = true,
    Colors = {
        Murderer = Color3.fromRGB(255, 30, 30),
        Sheriff = Color3.fromRGB(30, 100, 255),
        Innocent = Color3.fromRGB(30, 255, 30),
        DroppedGun = Color3.fromRGB(255, 215, 0)
    }
}

local isAutoShooting = false
local autoShootTarget = nil

local function GetPlayerRole(player)
    if not player or not player:IsA("Player") then return "Innocent" end
    local backpack = player:FindFirstChild("Backpack")
    local character = player.Character
    if (backpack and backpack:FindFirstChild("Knife")) or (character and character:FindFirstChild("Knife")) then
        return "Murderer"
    elseif (backpack and (backpack:FindFirstChild("Gun") or backpack:FindFirstChild("Revolver"))) or 
           (character and (character:FindFirstChild("Gun") or character:FindFirstChild("Revolver"))) then
        return "Sheriff"
    end
    return "Innocent"
end

local function GetMurderer()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and GetPlayerRole(p) == "Murderer" then
            return p
        end
    end
    return nil
end

local function HasLineOfSight(targetChar)
    local localChar = LocalPlayer.Character
    if not localChar or not targetChar then return false end
    local startPos = localChar:FindFirstChild("Head") and localChar.Head.Position or localChar.PrimaryPart.Position
    local endPos = targetChar:FindFirstChild("HumanoidRootPart") and targetChar.HumanoidRootPart.Position or targetChar.PrimaryPart.Position
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    raycastParams.FilterDescendantsInstances = {localChar, targetChar}
    local result = Workspace:Raycast(startPos, endPos - startPos, raycastParams)
    return result == nil
end

-- Оптимизация и остановка вращения монет
local function OptimizeCoin(obj)
    if not Config.PotatoMode or not obj then return end
    pcall(function()
        if obj.Name == "Coin_GoTo" or obj.Name:lower():find("coin") then
            -- Делаем монетку серой
            if obj:IsA("BasePart") or obj:IsA("MeshPart") then
                obj.Color = Color3.fromRGB(130, 130, 130)
                obj.Material = Enum.Material.SmoothPlastic
                obj.Reflectance = 0
                obj.CastShadow = false
                obj.Anchored = true -- Фиксируем в пространстве, чтобы не падала физически
                
                -- Удаляем эффекты свечения и текстуры внутри монеты
                for _, child in pairs(obj:GetChildren()) do
                    if child:IsA("Decal") or child:IsA("Texture") or child:IsA("ParticleEmitter") or child:IsA("Sparkles") then
                        child:Destroy()
                    -- Отключаем встроенные скрипты вращения монеты
                    elseif child:IsA("Script") or child:IsA("LocalScript") then
                        child.Disabled = true
                    -- Удаляем физические крутилки, если они есть
                    elseif child:IsA("BodyAngularVelocity") or child:IsA("AngularVelocity") or child:IsA("RotVelocity") then
                        child:Destroy()
                    end
                end
            end
        end
    end)
end

local function CleanInstance(obj)
    if not obj then return end
    pcall(function()
        -- Если это монета — обрабатываем отдельно
        if obj.Name == "Coin_GoTo" or obj.Name:lower():find("coin") then
            OptimizeCoin(obj)
            return
        end

        if obj:IsA("ParticleEmitter") or obj:IsA("Sparkles") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Trail") or obj:IsA("Beam") then
            obj:Destroy()
            return
        end
        if obj:IsA("BasePart") or obj:IsA("MeshPart") then
            obj.Material = Enum.Material.SmoothPlastic
            obj.Reflectance = 0 
            obj.CastShadow = false
            local sa = obj:FindFirstChildOfClass("SurfaceAppearance")
            if sa then sa:Destroy() end
        elseif obj:IsA("Texture") or obj:IsA("Decal") then
            obj:Destroy()
        elseif obj:IsA("Light") then
            obj.Enabled = false
        end
    end)
end

local function ApplyPotatoToCharacter(char)
    if not Config.PotatoMode or not char then return end
    pcall(function()
        for _, obj in pairs(char:GetDescendants()) do
            if obj:IsA("Accessory") or obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") or obj:IsA("CharacterMesh") or obj:IsA("Decal") then
                obj:Destroy()
            elseif obj:IsA("BasePart") then
                obj.Material = Enum.Material.SmoothPlastic
                obj.Reflectance = 0
                obj.CastShadow = false
                local sa = obj:FindFirstChildOfClass("SurfaceAppearance")
                if sa then sa:Destroy() end
            end
        end
        local animate = char:FindFirstChild("Animate")
        if animate then animate:Destroy() end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            local animator = hum:FindFirstChildOfClass("Animator")
            if animator then animator:Destroy() end
            for _, track in pairs(hum:GetPlayingAnimationTracks()) do 
                track:Stop() 
            end
            hum.AnimationPlayed:Connect(function(track)
                track:Stop()
            end)
        end
    end)
end

local function ApplyGlobalPotato()
    if not Config.PotatoMode then return end
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01
        Workspace.Terrain.Decoration = false
        Workspace.Terrain.WaterWaveSize = 0
        Workspace.Terrain.WaterWaveSpeed = 0
        Workspace.Terrain.WaterDetailLevel = Enum.WaterDetailLevel.Low
    end)
    pcall(function()
        Lighting.GlobalShadows = false
        -- Убираем только тяжелые эффекты постобработки, НЕ трогая оригинальное небо (Skybox)
        local function clearEffects(parent)
            if not parent then return end
            for _, obj in pairs(parent:GetChildren()) do
                pcall(function()
                    if obj:IsA("ColorCorrectionEffect") or obj:IsA("BloomEffect") or 
                       obj:IsA("BlurEffect") or obj:IsA("SunRaysEffect") or obj:IsA("DepthOfFieldEffect") then
                        obj:Destroy()
                    end
                end)
            end
        end
        clearEffects(Lighting)
        clearEffects(Camera)
    end)
    -- Очищаем карту и настраиваем монеты
    for _, obj in pairs(Workspace:GetDescendants()) do
        CleanInstance(obj)
    end
end

Workspace.DescendantAdded:Connect(function(obj)
    if Config.PotatoMode then
        task.defer(CleanInstance, obj)
    end
end)

local function ApplyGunESP(obj)
    if not obj then return end
    pcall(function()
        if (obj:IsA("Tool") or obj:IsA("Model")) and (obj.Name == "Gun" or obj.Name == "Revolver" or obj.Name == "GunDrop") then
            if obj.Parent == Workspace then
                local highlight = obj:FindFirstChild("Gun_ESP")
                if not highlight then
                    highlight = Instance.new("Highlight")
                    highlight.Name = "Gun_ESP"
                    highlight.FillColor = Config.Colors.DroppedGun
                    highlight.FillTransparency = 0.2
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.OutlineTransparency = 0
                    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    highlight.Parent = obj
                end
                local billboard = obj:FindFirstChild("Gun_TextESP")
                if not billboard then
                    billboard = Instance.new("BillboardGui")
                    billboard.Name = "Gun_TextESP"
                    billboard.Size = UDim2.new(0, 120, 0, 30)
                    billboard.AlwaysOnTop = true
                    billboard.Adornee = obj:FindFirstChildOfClass("BasePart") or obj
                    billboard.Parent = obj
                    local textLabel = Instance.new("TextLabel")
                    textLabel.Size = UDim2.new(1, 0, 1, 0)
                    textLabel.BackgroundTransparency = 1
                    textLabel.Text = "★ GUN ★"
                    textLabel.TextColor3 = Config.Colors.DroppedGun
                    textLabel.TextSize = 16
                    textLabel.Font = Enum.Font.SourceSansBold
                    textLabel.Parent = billboard
                end
                local connection
                connection = obj.AncestryChanged:Connect(function(_, parent)
                    if parent ~= Workspace then
                        if highlight then highlight:Destroy() end
                        if billboard then billboard:Destroy() end
                        if connection then connection:Disconnect() end
                    end
                end)
            end
        end
    end)
end

Workspace.ChildAdded:Connect(function(child)
    task.defer(ApplyGunESP, child)
end)

local function CreateESPForPlayer(player)
    if player == LocalPlayer then return end
    local function SetupCharacter(char)
        if not Config.RoleESP then return end
        local highlight = char:FindFirstChild("Delta_MM2_ESP")
        if not highlight then
            highlight = Instance.new("Highlight")
            highlight.Name = "Delta_MM2_ESP"
            highlight.FillTransparency = 1 
            highlight.OutlineTransparency = 0 
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.Parent = char
        end
        local function updateColor()
            if not highlight or not highlight.Parent then return end
            local role = GetPlayerRole(player)
            highlight.OutlineColor = Config.Colors[role]
        end
        updateColor()
        local backpack = player:WaitForChild("Backpack", 3)
        local c1, c2
        if backpack then
            c1 = backpack.ChildAdded:Connect(updateColor)
        end
        c2 = char.ChildAdded:Connect(updateColor)
        char.Destroying:Connect(function()
            if c1 then c1:Disconnect() end
            if c2 then c2:Disconnect() end
        end)
    end
    if player.Character then SetupCharacter(player.Character) end
    player.CharacterAdded:Connect(SetupCharacter)
end

pcall(function()
    if hookmetamethod and newcclosure then
        local oldIndex
        oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
            if self == Mouse and isAutoShooting and autoShootTarget then
                if key == "Hit" then
                    return autoShootTarget.CFrame
                elseif key == "Target" then
                    return autoShootTarget
                end
            end
            return oldIndex(self, key)
        end))
    end
end)

local function ShootMurderer()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum then return end
    local gun = char:FindFirstChild("Gun") or char:FindFirstChild("Revolver")
    if not gun then
        local bpGun = LocalPlayer.Backpack:FindFirstChild("Gun") or LocalPlayer.Backpack:FindFirstChild("Revolver")
        if bpGun then
            hum:EquipTool(bpGun)
            gun = bpGun
        end
    end
    if gun then
        local murderer = GetMurderer()
        if murderer and murderer.Character and murderer.Character:FindFirstChild("HumanoidRootPart") then
            if HasLineOfSight(murderer.Character) then
                autoShootTarget = murderer.Character.HumanoidRootPart
                isAutoShooting = true
                gun:Activate()
                task.defer(function()
                    isAutoShooting = false
                    autoShootTarget = nil
                end)
            end
        end
    end
end

for _, p in pairs(Players:GetPlayers()) do 
    CreateESPForPlayer(p) 
end
Players.PlayerAdded:Connect(CreateESPForPlayer)

local function SetupPlayer(player)
    player.CharacterAdded:Connect(function(char)
        task.defer(function()
            if Config.PotatoMode then
                ApplyPotatoToCharacter(char)
            end
        end)
    end)
    if player.Character then
        ApplyPotatoToCharacter(player.Character)
    end
end

for _, p in pairs(Players:GetPlayers()) do
    SetupPlayer(p)
end
Players.PlayerAdded:Connect(SetupPlayer)

for _, child in pairs(Workspace:GetChildren()) do
    ApplyGunESP(child)
end

local function MakeElementDraggable(gui)
    local dragging = false
    local dragInput
    local dragStart
    local startPos
    local function update(input)
        local delta = input.Position - dragStart
        gui.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
    gui.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = gui.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    gui.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            update(input)
        end
    end)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "Delta_MM2_Menu_v10"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = ParentGui

local MobileShootBtn = Instance.new("TextButton")
MobileShootBtn.Name = "Delta_Shoot_Btn"
MobileShootBtn.Size = UDim2.new(0, 120, 0, 120) 
MobileShootBtn.Position = UDim2.new(0.75, 0, 0.35, 0)
MobileShootBtn.BackgroundTransparency = 0.5 
MobileShootBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
MobileShootBtn.Text = "" 
MobileShootBtn.Visible = Config.SilentAim
MobileShootBtn.Parent = ScreenGui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 60)
btnCorner.Parent = MobileShootBtn

local btnStroke = Instance.new("UIStroke")
btnStroke.Thickness = 2.5
btnStroke.Color = Color3.fromRGB(255, 255, 255)
btnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
btnStroke.Parent = MobileShootBtn

local CrosshairContainer = Instance.new("Frame")
CrosshairContainer.Size = UDim2.new(0, 80, 0, 80)
CrosshairContainer.Position = UDim2.new(0.5, 0, 0.5, 0)
CrosshairContainer.AnchorPoint = Vector2.new(0.5, 0.5)
CrosshairContainer.BackgroundTransparency = 1
CrosshairContainer.Parent = MobileShootBtn

local Crosshair_V1 = Instance.new("Frame")
Crosshair_V1.Size = UDim2.new(0, 3, 0, 15)
Crosshair_V1.Position = UDim2.new(0.5, -1.5, 0.5, -22)
Crosshair_V1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Crosshair_V1.BorderSizePixel = 0
Crosshair_V1.Parent = CrosshairContainer

local Crosshair_V2 = Instance.new("Frame")
Crosshair_V2.Size = UDim2.new(0, 3, 0, 15)
Crosshair_V2.Position = UDim2.new(0.5, -1.5, 0.5, 7)
Crosshair_V2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Crosshair_V2.BorderSizePixel = 0
Crosshair_V2.Parent = CrosshairContainer

local Crosshair_H1 = Instance.new("Frame")
Crosshair_H1.Size = UDim2.new(0, 15, 0, 3)
Crosshair_H1.Position = UDim2.new(0.5, -22, 0.5, -1.5)
Crosshair_H1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Crosshair_H1.BorderSizePixel = 0
Crosshair_H1.Parent = CrosshairContainer

local Crosshair_H2 = Instance.new("Frame")
Crosshair_H2.Size = UDim2.new(0, 15, 0, 3)
Crosshair_H2.Position = UDim2.new(0.5, 7, 0.5, -1.5)
Crosshair_H2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Crosshair_H2.BorderSizePixel = 0
Crosshair_H2.Parent = CrosshairContainer

-- Увеличенная скорость вращения прицела (было 500, стало 900) для плавности и скорости
RunService.RenderStepped:Connect(function(dt)
    if CrosshairContainer then
        CrosshairContainer.Rotation = (CrosshairContainer.Rotation + 900 * dt) % 360
    end
end)

local ShootText = Instance.new("TextLabel")
ShootText.Size = UDim2.new(1, 0, 0, 25)
ShootText.Position = UDim2.new(0, 0, 0.75, 0)
ShootText.BackgroundTransparency = 1
ShootText.Text = "SHOOT"
ShootText.TextColor3 = Color3.fromRGB(255, 255, 255)
ShootText.Font = Enum.Font.SourceSansBold
ShootText.TextSize = 14
ShootText.Parent = MobileShootBtn

MakeElementDraggable(MobileShootBtn)

MobileShootBtn.MouseButton1Click:Connect(function()
    btnStroke.Color = Color3.fromRGB(255, 0, 0)
    ShootMurderer()
    task.wait(0.05)
    btnStroke.Color = Color3.fromRGB(255, 255, 255)
end)

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 220, 0, 180) 
MainFrame.Position = UDim2.new(0.05, 0, 0.3, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = MainFrame

MakeElementDraggable(MainFrame)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 40)
Title.BackgroundTransparency = 1
Title.Text = "MM2 DELTA v10.0"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 15
Title.Font = Enum.Font.SourceSansBold
Title.Parent = MainFrame

local buttonCount = 0
local function CreateToggle(name, prop, onClick)
    buttonCount = buttonCount + 1
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.9, 0, 0, 32)
    btn.Position = UDim2.new(0.05, 0, 0, 15 + (buttonCount * 38))
    btn.BackgroundColor3 = Config[prop] and Color3.fromRGB(200, 0, 0) or Color3.fromRGB(50, 50, 50)
    btn.Text = name .. ": " .. (Config[prop] and "ВКЛ" or "ВЫКЛ")
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.SourceSansBold
    btn.TextSize = 13
    btn.Parent = MainFrame
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btn
    btn.MouseButton1Click:Connect(function()
        Config[prop] = not Config[prop]
        btn.BackgroundColor3 = Config[prop] and Color3.fromRGB(200, 0, 0) or Color3.fromRGB(60, 60, 60)
        btn.Text = name .. ": " .. (Config[prop] and "ВКЛ" or "ВЫКЛ")
        if onClick then onClick() end
    end)
end

CreateToggle("Обводка Ролей (ESP)", "RoleESP", function()
    for _, p in pairs(Players:GetPlayers()) do
        if p.Character then
            local hl = p.Character:FindFirstChild("Delta_MM2_ESP")
            if hl then hl.Enabled = Config.RoleESP end
        end
    end
end)

CreateToggle("Аим Шерифа (Кнопка)", "SilentAim", function()
    MobileShootBtn.Visible = Config.SilentAim
end)

CreateToggle("Сброс Графики (FPS)", "PotatoMode", function()
    if Config.PotatoMode then
        ApplyGlobalPotato()
        for _, p in pairs(Players:GetPlayers()) do
