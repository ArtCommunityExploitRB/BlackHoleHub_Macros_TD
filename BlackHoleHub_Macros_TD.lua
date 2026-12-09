local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local remote = ReplicatedStorage:WaitForChild("TeleportEvent")

remote.OnServerEvent:Connect(function(player, targetPart)
    -- проверка безопасности: игрок не должен присылать произвольные объекты
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local part = workspace:FindFirstChild("Map", true)
        and workspace.Map:FindFirstChild("Tower", true)
        and workspace.Map.Tower:FindFirstChild("Area", true)
        and workspace.Map.Tower.Area:FindFirstChild("Part", true)

    if part then
        hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0)
    end
end)
