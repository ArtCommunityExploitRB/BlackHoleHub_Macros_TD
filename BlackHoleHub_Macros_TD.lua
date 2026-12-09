local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:FindFirstChild("TeleportEvent")
if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "TeleportEvent"
    remote.Parent = ReplicatedStorage
end

remote.OnServerEvent:Connect(function(player)
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local map = workspace:FindFirstChild("Map")
    local towerArea = map and map:FindFirstChild("TowerArea")
    local part = towerArea and towerArea:FindFirstChild("Part")

    if part then
        hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0)
    else
        warn("[Teleport] Map.TowerArea.Part не найден")
    end
end)

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(1)

        local gui = Instance.new("ScreenGui")
        gui.Name = "TpGui"
        gui.ResetOnSpawn = false
        gui.Parent = player:WaitForChild("PlayerGui")

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 140, 0, 60)
        btn.Position = UDim2.new(0, 20, 0.5, 40)
        btn.BackgroundColor3 = Color3.fromRGB(0, 170, 90)
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.TextScaled = true
        btn.Text = "TP TO PART"
        btn.Parent = gui

        btn.MouseButton1Click:Connect(function()
            remote:FireServer()
        end)
    end)
end)
