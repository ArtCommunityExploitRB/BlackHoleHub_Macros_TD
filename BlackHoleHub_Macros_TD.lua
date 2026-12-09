local Players = game:GetService("Players")
local player = Players.LocalPlayer

local function findPlantPot()
    -- 1) пробуем точный путь
    local map = workspace:FindFirstChild("Map")
    local decoration = map and map:FindFirstChild("Decoration")
    local model = decoration and decoration:FindFirstChild("Model")
    local exact = model and model:FindFirstChild("Meshes/Plant Pot Rectangular")
    if exact and exact:IsA("BasePart") then
        return exact
    end

    -- 2) универсальный поиск по имени
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") and d.Name:find("Plant Pot") then
            return d
        end
    end

    return nil
end

local function teleport()
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local part = findPlantPot()
    if part then
        hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0)
        print("[Teleport] OK ->", part:GetFullName())
    else
        warn("[Teleport] Plant Pot не найден в Workspace")
    end
end

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "TpGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 200, 0, 100)
frame.Position = UDim2.new(1, -210, 1, -230)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
frame.BackgroundTransparency = 0.15
frame.BorderSizePixel = 0
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = frame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(0, 170, 90)
stroke.Thickness = 2
stroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.new(1, 1, 1)
title.TextScaled = true
title.Font = Enum.Font.GothamBold
title.Text = "TELEPORT"
title.Parent = frame

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(1, -20, 0, 55)
btn.Position = UDim2.new(0, 10, 0, 35)
btn.BackgroundColor3 = Color3.fromRGB(0, 170, 90)
btn.TextColor3 = Color3.new(1, 1, 1)
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.Text = "TP TO PLANT"
btn.BorderSizePixel = 0
btn.Parent = frame

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = btn

btn.MouseButton1Click:Connect(function()
    teleport()
end)
