local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "ClipboardGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local box = Instance.new("TextBox")
box.Size = UDim2.new(0.9, 0, 0, 60)
box.Position = UDim2.new(0.05, 0, 0, 20)
box.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
box.TextColor3 = Color3.new(1, 1, 1)
box.TextScaled = true
box.ClearTextOnFocus = false
box.Text = ""
box.Visible = false
box.Parent = gui

-- кнопка, чтобы не мучиться с клавиатурой на телефоне
local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 120, 0, 50)
btn.Position = UDim2.new(0, 20, 0.5, -25)
btn.BackgroundColor3 = Color3.fromRGB(0, 150, 255)
btn.TextColor3 = Color3.new(1, 1, 1)
btn.TextScaled = true
btn.Text = "COPY PART"
btn.Parent = gui

local function getPartUnderPlayer()
    local char = player.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }

    local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -10, 0), params)
    return hit and hit.Instance or nil
end

btn.MouseButton1Click:Connect(function()
    local part = getPartUnderPlayer()
    if not part then
        warn("Парт под игроком не найден")
        return
    end
    local text = part.Name .. " | " .. part:GetFullName()
    print(text)
    box.Text = text
    box.Visible = true

    -- выделяем весь текст, чтобы на телефоне сразу было "Копировать"
    box:CaptureFocus()
    task.wait(0.2)
    box.CursorPosition = #text + 1
    box.SelectionStart = 1
end)
