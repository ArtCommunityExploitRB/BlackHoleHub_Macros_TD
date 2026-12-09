local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:FindFirstChild("TeleportEvent")
if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "TeleportEvent"
    remote.Parent = ReplicatedStorage
end

local function getTarget()
    local map = workspace:FindFirstChild("Map")
    if not map then return nil end
    local tower = map:FindFirstChild("Tower")
    if not tower then return nil end
    local area = tower:FindFirstChild("Area")
    if not area then return nil end
    return area:FindFirstChild("Part")
end

remote.OnServerEvent:Connect(function(player)
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local part = getTarget()
    if part then
        hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0)
    else
        warn("[Teleport] Map.Tower.Area.Part не найден. Проверь Workspace.")
    end
end)
