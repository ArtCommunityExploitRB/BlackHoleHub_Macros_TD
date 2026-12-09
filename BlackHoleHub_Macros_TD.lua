local Players = game:GetService("Players")
local player = Players.LocalPlayer
local char = player.Character or player.CharacterAdded:Wait()
local hrp = char:WaitForChild("HumanoidRootPart")

local part = workspace.Map.Tower.Area.Part

hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0) -- +3 по Y, чтобы не заспавниться в текстуре
