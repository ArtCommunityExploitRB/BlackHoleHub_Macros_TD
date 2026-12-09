local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local function getPartUnderPlayer()
    local char = player.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    -- луч вниз от HumanoidRootPart
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }

    local result = workspace:Raycast(
        hrp.Position,
        Vector3.new(0, -10, 0),
        params
    )

    if result and result.Instance then
        return result.Instance
    end
    return nil
end

local function copyToClipboard(text)
    -- setclipboard доступен только в Studio / в плагинах,
    -- в live-игре используем TextBox + Selection
    local textBox = Instance.new("TextBox")
    textBox.Text = text
    textBox.Parent = player.PlayerGui:FindFirstChildOfClass("ScreenGui") or workspace
    textBox:CaptureFocus()
    textBox:ReleaseFocus()
    textBox:Destroy()

    -- в Studio:
    if setclipboard then
        setclipboard(text)
    end
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.C then
        local part = getPartUnderPlayer()
        if part then
            local fullPath = part:GetFullName()
            local text = "Name: " .. part.Name .. "\nPath: " .. fullPath
            copyToClipboard(text)
            print(text)
        else
            warn("Парт под игроком не найден")
        end
    end
end)
