local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local HubGuiTarget = CoreGui:FindFirstChild("RobloxGui") and CoreGui or PlayerGui

local function InitializeAntiAFK()
    Player.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end

local BlackScreenSystem = { Instance = nil }
function BlackScreenSystem:Toggle(state)
    if state then
        if self.Instance then self.Instance:Destroy() end
        local gui = Instance.new("ScreenGui")
        gui.Name = "DiabloBlackScreen"
        gui.DisplayOrder = -1 
        gui.IgnoreGuiInset = true 
        pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
        gui.Parent = PlayerGui
        local f = Instance.new("Frame")
        f.Size = UDim2.new(2, 0, 2, 0)
        f.Position = UDim2.new(-0.5, 0, -0.5, 0)
        f.BackgroundColor3 = Color3.new(0, 0, 0)
        f.BorderSizePixel = 0
        f.Parent = gui
        self.Instance = gui
    else
        if self.Instance then self.Instance:Destroy() self.Instance = nil end
    end
end

local AntiNPCSystem = {
    Active = false,
    Connections = {},
    Tag = "diablonocollide"
}

function AntiNPCSystem:ShouldAffect(part)
    if not part:IsA("BasePart") then return false end
    local n = part.Name:lower()
    if n == "part" or n == "car" then return true end
    if part:FindFirstAncestor("NPCVehicles") then return true end
    return false
end

function AntiNPCSystem:DisableCollision(part)
    if part:GetAttribute("diablo_originalcollide") == nil then
        part:SetAttribute("diablo_originalcollide", part.CanCollide)
    end
    if part:GetAttribute("diablo_originaltransparency") == nil then
        part:SetAttribute("diablo_originaltransparency", part.Transparency)
    end
    part.CanCollide = false
    part.Transparency = 0.6
    CollectionService:AddTag(part, self.Tag)
end

function AntiNPCSystem:RestoreCollision(part)
    local c = part:GetAttribute("diablo_originalcollide")
    if c ~= nil then
        part.CanCollide = c
        part:SetAttribute("diablo_originalcollide", nil)
    end
    local t = part:GetAttribute("diablo_originaltransparency")
    if t ~= nil then
        part.Transparency = t
        part:SetAttribute("diablo_originaltransparency", nil)
    end
    CollectionService:RemoveTag(part, self.Tag)
end

function AntiNPCSystem:ApplyToFolder(folder)
    for _, obj in ipairs(folder:GetDescendants()) do
        if self:ShouldAffect(obj) then self:DisableCollision(obj) end
    end
    local c = folder.DescendantAdded:Connect(function(newObj)
        if self.Active and self:ShouldAffect(newObj) then self:DisableCollision(newObj) end
    end)
    table.insert(self.Connections, c)
end

function AntiNPCSystem:SetState(state)
    self.Active = state
    if state then
        local npc = workspace:FindFirstChild("NPCVehicles")
        if npc then self:ApplyToFolder(npc) end
        for _, v in ipairs(workspace:GetChildren()) do
            if v:IsA("Folder") and tonumber(v.Name) then self:ApplyToFolder(v) end
        end
        local wsC = workspace.ChildAdded:Connect(function(child)
            if not self.Active then return end
            if child.Name == "NPCVehicles" or (child:IsA("Folder") and tonumber(child.Name)) then
                self:ApplyToFolder(child)
            end
        end)
        table.insert(self.Connections, wsC)
    else
        for _, part in ipairs(CollectionService:GetTagged(self.Tag)) do
            self:RestoreCollision(part)
        end
        for _, c in ipairs(self.Connections) do c:Disconnect() end
        self.Connections = {}
    end
end

local AutoFarmSystem = { Active = false, Initialized = false, Speed = 650, Height = 1000 }
function AutoFarmSystem:SetState(state)
    self.Active = state
    if state then
        task.spawn(function()
            while self.Active do
                for _, v in pairs(workspace:GetChildren()) do
                    if (v.ClassName == "Model" and v:FindFirstChild("Container")) or v.Name == "PortCraneOversized" then
                        v:Destroy()
                    end
                end
                task.wait(1)
            end
        end)
        task.spawn(function()
            while self.Active do
                local char = Player.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local seat = hum and hum.SeatPart
                local car = seat and seat.Parent
                if not car or not car.PrimaryPart then task.wait(0.5) continue end
                if not self.Initialized then
                    if workspace:FindFirstChild("Workspace") and workspace.Workspace:FindFirstChild("Buildings") then 
                        workspace.Workspace.Buildings:Destroy() 
                    end
                    self.Initialized = true
                end
                local p1 = Vector3.new(-7594.54, self.Height, 5130.95)
                local p2 = Vector3.new(-6205.3, self.Height, 8219.85)
                local dir = (p2 - p1).Unit
                local tA = p1 - (dir * 40000)
                local tB = p2 + (dir * 40000)
                local function RacingGoTo(targetPos)
                    local ct = Vector3.new(targetPos.X, self.Height, targetPos.Z)
                    while self.Active and (car.PrimaryPart.Position - ct).Magnitude > 50 do
                        RunService.Heartbeat:Wait()
                        local currentPos = car.PrimaryPart.Position
                        car:PivotTo(CFrame.lookAt(Vector3.new(currentPos.X, self.Height, currentPos.Z), ct))
                        car.PrimaryPart.Velocity = car.PrimaryPart.CFrame.LookVector * self.Speed
                        car.PrimaryPart.RotVelocity = Vector3.zero
                    end
                end
                RacingGoTo(tB)
                RacingGoTo(tA)
            end
            local char = Player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local seat = hum and hum.SeatPart
            local car = seat and seat.Parent
            if car and car.PrimaryPart then car.PrimaryPart.Velocity = Vector3.zero end
        end)
    end
end

if PlayerGui:FindFirstChild("FunctionGuide") then
    PlayerGui:FindFirstChild("FunctionGuide"):Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FunctionGuide"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 9999999
screenGui.Parent = PlayerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 500, 0, 550)
mainFrame.Position = UDim2.new(0.5, -250, 0.5, -275)
mainFrame.BackgroundColor3 = Color3.fromRGB(245, 230, 200)
mainFrame.BorderColor3 = Color3.fromRGB(180, 140, 100)
mainFrame.BorderSizePixel = 3
mainFrame.ZIndex = 2
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 20)

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0, 45, 0, 45)
minimizeBtn.Position = UDim2.new(1, -95, 0, 10)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(255, 193, 7)
minimizeBtn.Text = "━"
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.TextSize = 28
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.ZIndex = 10
minimizeBtn.Parent = mainFrame
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(1, 0)
local minStroke = Instance.new("UIStroke", minimizeBtn)
minStroke.Color = Color3.fromRGB(200, 150, 0)
minStroke.Thickness = 2
minStroke.Transparency = 0.3

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 45, 0, 45)
closeBtn.Position = UDim2.new(1, -45, 0, 10)
closeBtn.BackgroundColor3 = Color3.fromRGB(244, 67, 54)
closeBtn.Text = "✕"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 28
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.ZIndex = 10
closeBtn.Parent = mainFrame
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(1, 0)
local closeStroke = Instance.new("UIStroke", closeBtn)
closeStroke.Color = Color3.fromRGB(200, 30, 30)
closeStroke.Thickness = 2
closeStroke.Transparency = 0.3

local miniButton = Instance.new("TextButton")
miniButton.Size = UDim2.new(0, 80, 0, 80)
miniButton.Position = UDim2.new(0.5, -40, 0.8, -40)
miniButton.BackgroundColor3 = Color3.fromRGB(255, 200, 100)
miniButton.Text = "MENU"
miniButton.Font = Enum.Font.GothamBold
miniButton.TextSize = 20
miniButton.TextColor3 = Color3.fromRGB(80, 50, 30)
miniButton.Visible = false
miniButton.ZIndex = 10
Instance.new("UICorner", miniButton).CornerRadius = UDim.new(1, 0)
miniButton.Parent = screenGui

local header = Instance.new("TextLabel")
header.Size = UDim2.new(0, 400, 0, 70)
header.Position = UDim2.new(0.5, -200, 0, 20)
header.BackgroundColor3 = Color3.fromRGB(255, 220, 150)
header.Text = "แจกโปรให้เด็กๆ"
header.Font = Enum.Font.GothamBold
header.TextSize = 36
header.TextColor3 = Color3.fromRGB(100, 60, 30)
header.ZIndex = 3
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 15)

local function createCircleButton(name, position, labelText, callback)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Size = UDim2.new(0, 110, 0, 110)
    btn.Position = position
    btn.BackgroundColor3 = Color3.fromRGB(158, 158, 158)
    btn.Text = ""
    btn.ZIndex = 3
    btn.Parent = mainFrame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0, 110, 0, 35)
    label.Position = UDim2.new(0, 0, 1, 5)
    label.BackgroundColor3 = Color3.fromRGB(220, 200, 170)
    label.Text = labelText
    label.Font = Enum.Font.GothamBold
    label.TextSize = 16
    label.TextColor3 = Color3.fromRGB(80, 50, 30)
    label.ZIndex = 4
    label.Parent = btn
    Instance.new("UICorner", label).CornerRadius = UDim.new(0, 10)
    
    local statusLabel = Instance.new("TextLabel")
    statusLabel.Size = UDim2.new(0, 110, 0, 20)
    statusLabel.Position = UDim2.new(0, 0, 1, 42)
    statusLabel.BackgroundTransparency = 1
    statusLabel.Text = "OFF"
    statusLabel.Font = Enum.Font.GothamBold
    statusLabel.TextSize = 14
    statusLabel.TextColor3 = Color3.fromRGB(244, 67, 54)
    statusLabel.ZIndex = 4
    statusLabel.Parent = btn
    
    local state = false
    btn.MouseButton1Click:Connect(function()
        state = not state
        callback(state)
        TweenService:Create(btn, TweenInfo.new(0.3), {BackgroundColor3 = state and Color3.fromRGB(76, 175, 80) or Color3.fromRGB(158, 158, 158)}):Play()
        TweenService:Create(statusLabel, TweenInfo.new(0.3), {TextColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(244, 67, 54)}):Play()
        statusLabel.Text = state and "ON" or "OFF"
    end)
    
    btn.MouseEnter:Connect(function() TweenService:Create(btn, TweenInfo.new(0.2), {Size = UDim2.new(0, 115, 0, 115)}):Play() end)
    btn.MouseLeave:Connect(function() TweenService:Create(btn, TweenInfo.new(0.2), {Size = UDim2.new(0, 110, 0, 110)}):Play() end)
    return btn
end

createCircleButton("AutoFarm", UDim2.new(0, 40, 0, 110), "Auto Farm", function(v) AutoFarmSystem:SetState(v) end)
createCircleButton("AntiNpc", UDim2.new(0, 195, 0, 110), "Anti Npc", function(v) AntiNPCSystem:SetState(v) end)
createCircleButton("FpsBoost", UDim2.new(0, 350, 0, 110), "Fps Boost", function(v) BlackScreenSystem:Toggle(v) end)

local function createInfoCard(position, text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0, 140, 0, 130)
    l.Position = position
    l.BackgroundTransparency = 1
    l.Text = text
    l.Font = Enum.Font.Gotham
    l.TextSize = 20
    l.TextColor3 = Color3.fromRGB(60, 40, 20)
    l.TextWrapped = true
    l.Parent = mainFrame
end

createInfoCard(UDim2.new(0, 30, 0, 300), "1. Spawn a car and get in to drive it\nเสกรถแล้วขั้นไปขับ")
createInfoCard(UDim2.new(0, 180, 0, 300), "2. Turn on the Auto Farm function\nกดเปิด Auto Farm")
createInfoCard(UDim2.new(0, 330, 0, 300), "3. Enjoy getting rich easily\nนอนอ้วนรอรับตังค์อิ่มๆ")

local function makeDraggable(obj)
    local dragging, dragInput, mousePos, framePos
    obj.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true mousePos = input.Position framePos = obj.Position
            input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    obj.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - mousePos
            obj.Position = UDim2.new(framePos.X.Scale, framePos.X.Offset + delta.X, framePos.Y.Scale, framePos.Y.Offset + delta.Y)
        end
    end)
end
makeDraggable(mainFrame)
makeDraggable(miniButton)

minimizeBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
    miniButton.Visible = true
end)

miniButton.MouseButton1Click:Connect(function()
    miniButton.Visible = false
    mainFrame.Visible = true
end)

closeBtn.MouseButton1Click:Connect(function()
    screenGui:Destroy()
end)

InitializeAntiAFK()
