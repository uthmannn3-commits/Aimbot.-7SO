-- سكريبت Silent Aim احترافي متقدم
local player = game.Players.LocalPlayer
local camera = workspace.CurrentCamera
local players = game:GetService("Players")
local runService = game:GetService("RunService")
local userInputService = game:GetService("UserInputService")

-- ============ الإعدادات المتقدمة ============
local Settings = {
    SilentAimEnabled = false,
    CircleRadius = 100,
    CircleVisibility = true,
    KillAuraEnabled = false,
    KillAuraRadius = 50,
    TargetPart = "Head",
    Prediction = true,
    PredictionMultiplier = 1.05,
    SmoothingFactor = 0.18,
    AutoKillOnHit = true,
}

local CurrentTarget = nil
local TargetCFrame = nil

-- ============ واجهة ESP ============

local ESPElements = {}

local function CreateESP(Character, PlayerName)
    if ESPElements[PlayerName] then return end
    
    local Head = Character:FindFirstChild("Head")
    if not Head then return end
    
    -- Billboard للاسم
    local NameBillboard = Instance.new("BillboardGui")
    NameBillboard.MaxDistance = 500
    NameBillboard.Size = UDim2.new(4, 0, 2, 0)
    NameBillboard.StudsOffset = Vector3.new(0, 3, 0)
    NameBillboard.Adornee = Head
    NameBillboard.Parent = Character
    
    local NameLabel = Instance.new("TextLabel")
    NameLabel.BackgroundTransparency = 0.3
    NameLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    NameLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
    NameLabel.TextScaled = true
    NameLabel.Font = Enum.Font.GothamBold
    NameLabel.Text = PlayerName
    NameLabel.Size = UDim2.new(1, 0, 1, 0)
    NameLabel.Parent = NameBillboard
    
    -- حالة صحة
    local Humanoid = Character:FindFirstChild("Humanoid")
    if Humanoid then
        local HealthBillboard = Instance.new("BillboardGui")
        HealthBillboard.MaxDistance = 500
        HealthBillboard.Size = UDim2.new(5, 0, 1, 0)
        HealthBillboard.StudsOffset = Vector3.new(0, 4.5, 0)
        HealthBillboard.Adornee = Head
        HealthBillboard.Parent = Character
        
        local HealthLabel = Instance.new("TextLabel")
        HealthLabel.BackgroundTransparency = 0.3
        HealthLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        HealthLabel.TextColor3 = Color3.fromRGB(255, 100, 0)
        HealthLabel.TextScaled = true
        HealthLabel.Font = Enum.Font.Gotham
        HealthLabel.Text = "HP: " .. math.floor(Humanoid.Health)
        HealthLabel.Size = UDim2.new(1, 0, 1, 0)
        HealthLabel.Parent = HealthBillboard
        
        Humanoid.HealthChanged:Connect(function()
            HealthLabel.Text = "HP: " .. math.floor(Humanoid.Health)
        end)
    end
    
    ESPElements[PlayerName] = NameBillboard
end

local function UpdateESP()
    for _, TargetPlayer in pairs(players:GetPlayers()) do
        if TargetPlayer ~= player and TargetPlayer.Character then
            if not ESPElements[TargetPlayer.Name] then
                CreateESP(TargetPlayer.Character, TargetPlayer.Name)
            end
        end
    end
end

-- ============ نظام الاستهداف ============

local function IsValidTarget(TargetPlayer)
    if TargetPlayer == player then return false end
    
    local Character = TargetPlayer.Character
    if not Character then return false end
    
    local Humanoid = Character:FindFirstChild("Humanoid")
    if not Humanoid or Humanoid.Health <= 0 then return false end
    
    local TargetPart = Character:FindFirstChild(Settings.TargetPart)
    if not TargetPart then return false end
    
    return true
end

local function GetScreenDistance(WorldPosition)
    local ScreenPos = camera:WorldToScreenPoint(WorldPosition)
    local CenterX = camera.ViewportSize.X / 2
    local CenterY = camera.ViewportSize.Y / 2
    
    return math.sqrt((ScreenPos.X - CenterX)^2 + (ScreenPos.Y - CenterY)^2)
end

local function GetClosestTargetInRadius()
    local ClosestTarget = nil
    local ClosestDistance = Settings.CircleRadius
    
    for _, TargetPlayer in pairs(players:GetPlayers()) do
        if IsValidTarget(TargetPlayer) then
            local TargetPart = TargetPlayer.Character:FindFirstChild(Settings.TargetPart)
            if TargetPart then
                local Distance = GetScreenDistance(TargetPart.Position)
                if Distance < ClosestDistance then
                    ClosestTarget = TargetPlayer
                    ClosestDistance = Distance
                end
            end
        end
    end
    
    return ClosestTarget
end

local function PredictPosition(TargetPart, Velocity)
    if not TargetPart or not Velocity then return TargetPart.Position end
    
    local Distance = (TargetPart.Position - camera.CFrame.Position).Magnitude
    local TravelTime = Distance / 100
    
    return TargetPart.Position + (Velocity * TravelTime * Settings.PredictionMultiplier)
end

-- ============ نظام Silent Aim ============

local function UpdateSilentAim()
    if not Settings.SilentAimEnabled then return end
    
    CurrentTarget = GetClosestTargetInRadius()
    
    if CurrentTarget and CurrentTarget.Character then
        local TargetPart = CurrentTarget.Character:FindFirstChild(Settings.TargetPart)
        if TargetPart then
            local PredictedPos = Settings.Prediction and 
                PredictPosition(TargetPart, TargetPart.AssemblyLinearVelocity) 
                or TargetPart.Position
            
            TargetCFrame = CFrame.new(camera.CFrame.Position, PredictedPos)
            camera.CFrame = camera.CFrame:Lerp(TargetCFrame, Settings.SmoothingFactor)
        end
    end
end

-- ============ نظام Kill Aura ============

local function UpdateKillAura()
    if not Settings.KillAuraEnabled then return end
    
    for _, TargetPlayer in pairs(players:GetPlayers()) do
        if IsValidTarget(TargetPlayer) then
            local Distance = GetScreenDistance(TargetPlayer.Character.Head.Position)
            if Distance < Settings.KillAuraRadius then
                local Humanoid = TargetPlayer.Character:FindFirstChild("Humanoid")
                if Humanoid then
                    Humanoid:TakeDamage(100)
                end
            end
        end
    end
end

-- ============ رسم دائرة القتل ============

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SilentAimUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = player:WaitForChild("PlayerGui")

local KillCircle = Instance.new("Frame")
KillCircle.Name = "KillCircle"
KillCircle.Size = UDim2.new(0, Settings.CircleRadius * 2, 0, Settings.CircleRadius * 2)
KillCircle.Position = UDim2.new(0.5, -Settings.CircleRadius, 0.5, -Settings.CircleRadius)
KillCircle.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
KillCircle.BackgroundTransparency = 0.6
KillCircle.BorderColor3 = Color3.fromRGB(255, 100, 0)
KillCircle.BorderSizePixel = 3
KillCircle.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(1, 0)
Corner.Parent = KillCircle

-- ============ لوحة التحكم ============

local ControlPanel = Instance.new("Frame")
ControlPanel.Name = "ControlPanel"
ControlPanel.Size = UDim2.new(0, 280, 0, 320)
ControlPanel.Position = UDim2.new(0.01, 0, 0.05, 0)
ControlPanel.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
ControlPanel.BorderColor3 = Color3.fromRGB(0, 200, 255)
ControlPanel.BorderSizePixel = 2
ControlPanel.Parent = ScreenGui

local Title = Instance.new("TextLabel")
Title.Name = "Title"
Title.Size = UDim2.new(1, 0, 0, 40)
Title.BackgroundColor3 = Color3.fromRGB(0, 100, 150)
Title.TextColor3 = Color3.fromRGB(0, 255, 200)
Title.TextSize = 16
Title.Font = Enum.Font.GothamBold
Title.Text = "⚡ SILENT AIM PRO"
Title.BorderSizePixel = 0
Title.Parent = ControlPanel

-- دالة إنشاء أزرار التفعيل
local function CreateToggleButton(YPosition, Label, Callback)
    local Button = Instance.new("TextButton")
    Button.Name = Label .. "Toggle"
    Button.Size = UDim2.new(0.9, 0, 0, 50)
    Button.Position = UDim2.new(0.05, 0, 0, YPosition)
    Button.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
    Button.BorderColor3 = Color3.fromRGB(100, 100, 150)
    Button.BorderSizePixel = 2
    Button.TextColor3 = Color3.fromRGB(255, 255, 255)
    Button.TextSize = 13
    Button.Font = Enum.Font.GothamBold
    Button.Text = Label .. " ❌"
    Button.Parent = ControlPanel
    
    local IsActive = false
    Button.MouseButton1Click:Connect(function()
        IsActive = not IsActive
        Button.Text = Label .. (IsActive and " ✅" or " ❌")
        Button.BackgroundColor3 = IsActive and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(50, 50, 70)
        Callback(IsActive)
    end)
end

CreateToggleButton(45, "Silent Aim", function(Active)
    Settings.SilentAimEnabled = Active
end)

CreateToggleButton(105, "Kill Aura", function(Active)
    Settings.KillAuraEnabled = Active
end)

CreateToggleButton(165, "ESP", function(Active)
    -- تفعيل/إيقاف ESP
end)

CreateToggleButton(225, "Prediction", function(Active)
    Settings.Prediction = Active
end)

-- عرض الهدف الحالي
local TargetDisplay = Instance.new("TextLabel")
TargetDisplay.Name = "TargetDisplay"
TargetDisplay.Size = UDim2.new(0.9, 0, 0, 45)
TargetDisplay.Position = UDim2.new(0.05, 0, 0, 285)
TargetDisplay.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
TargetDisplay.BorderColor3 = Color3.fromRGB(0, 255, 100)
TargetDisplay.BorderSizePixel = 2
TargetDisplay.TextColor3 = Color3.fromRGB(0, 255, 100)
TargetDisplay.TextSize = 11
TargetDisplay.Font = Enum.Font.GothamBold
TargetDisplay.TextWrapped = true
TargetDisplay.Text = "🎯 الهدف: بحث..."
TargetDisplay.Parent = ControlPanel

-- ============ حلقة التحديث الرئيسية ============

runService.RenderStepped:Connect(function()
    UpdateESP()
    UpdateSilentAim()
    UpdateKillAura()
    
    -- تحديث موضع الدائرة
    KillCircle.Position = UDim2.new(0.5, -Settings.CircleRadius, 0.5, -Settings.CircleRadius)
    KillCircle.Size = UDim2.new(0, Settings.CircleRadius * 2, 0, Settings.CircleRadius * 2)
    
    -- تحديث عرض الهدف
    if CurrentTarget and CurrentTarget.Character then
        TargetDisplay.Text = "🎯 الهدف: " .. CurrentTarget.Name
        TargetDisplay.TextColor3 = Color3.fromRGB(0, 255, 0)
        KillCircle.BorderColor3 = Color3.fromRGB(0, 255, 0)
        KillCircle.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
        KillCircle.BackgroundTransparency = 0.4
    else
        TargetDisplay.Text = "🎯 الهدف: لا يوجد"
        TargetDisplay.TextColor3 = Color3.fromRGB(255, 100, 0)
        KillCircle.BorderColor3 = Color3.fromRGB(255, 100, 0)
        KillCircle.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
        KillCircle.BackgroundTransparency = 0.6
    end
end)

-- تنظيف عند خروج اللاعب
players.PlayerRemoving:Connect(function(LeavingPlayer)
    if ESPElements[LeavingPlayer.Name] then
        ESPElements[LeavingPlayer.Name]:Destroy()
        ESPElements[LeavingPlayer.Name] = nil
    end
end)

print("✓ سكريبت Silent Aim احترافي فعال!")
