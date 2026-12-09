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
