--[[
	LightCore demo panel.

	Where this goes:
		StarterPlayer > StarterPlayerScripts
			LightCore      (ModuleScript  <- src/LightCore.lua)
			DemoPanel      (LocalScript   <- this file)

	It is ordinary client code for a place you own. Nothing here needs an
	executor, and it will not run inside someone else's experience.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LightCore = require(script.Parent:WaitForChild("LightCore"))

local player = Players.LocalPlayer

local window = LightCore.newWindow({
	Title = "LightCore",
	Subtitle = "demo panel",
	Size = UDim2.fromOffset(600, 410),
	ToggleKey = Enum.KeyCode.RightShift,
})

-- Shared state ---------------------------------------------------------------

local state = {
	sprint = false,
	walkSpeed = 16,
}

local savedConfig = nil

local function getHumanoid()
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

local function applyWalkSpeed()
	local humanoid = getHumanoid()
	if not humanoid then
		return
	end
	if state.sprint then
		humanoid.WalkSpeed = state.walkSpeed * 1.75
	else
		humanoid.WalkSpeed = state.walkSpeed
	end
end

local function findSpawnLocation()
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant:IsA("SpawnLocation") then
			return descendant
		end
	end
	return nil
end

player.CharacterAdded:Connect(function()
	task.wait(0.4)
	applyWalkSpeed()
end)

-- Player ---------------------------------------------------------------------

local playerTab = window:Tab("Player")

playerTab:Section("Movement")

playerTab:Toggle({
	Name = "Sprint",
	Default = false,
	Callback = function(enabled)
		state.sprint = enabled
		applyWalkSpeed()
	end,
})

playerTab:Slider({
	Name = "Walk speed",
	Min = 8,
	Max = 32,
	Default = 16,
	Step = 1,
	Suffix = " ws",
	Callback = function(value)
		state.walkSpeed = value
		applyWalkSpeed()
	end,
})

playerTab:Section("Character")

playerTab:Button({
	Name = "Respawn",
	Callback = function()
		local humanoid = getHumanoid()
		if humanoid then
			humanoid.Health = 0
		end
	end,
})

playerTab:Button({
	Name = "Teleport to spawn",
	Callback = function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local spawnLocation = findSpawnLocation()
		if root and spawnLocation then
			root.CFrame = spawnLocation.CFrame + Vector3.new(0, 4, 0)
			window:Notify("Teleported to spawn")
		else
			window:Notify("No SpawnLocation found")
		end
	end,
})

-- Camera ---------------------------------------------------------------------

local cameraTab = window:Tab("Camera")

cameraTab:Section("View")

cameraTab:Slider({
	Name = "Field of view",
	Min = 40,
	Max = 110,
	Default = 70,
	Step = 1,
	Callback = function(value)
		local camera = Workspace.CurrentCamera
		if camera then
			camera.FieldOfView = value
		end
	end,
})

cameraTab:Button({
	Name = "Reset field of view",
	Callback = function()
		local camera = Workspace.CurrentCamera
		if camera then
			camera.FieldOfView = 70
			window:Notify("Field of view reset to 70")
		end
	end,
})

-- Interface ------------------------------------------------------------------

local interfaceTab = window:Tab("Interface")

interfaceTab:Section("Panel")

interfaceTab:Keybind({
	Name = "Show / hide key",
	Default = Enum.KeyCode.RightShift,
	Callback = function(keyCode)
		window:SetToggleKey(keyCode)
	end,
})

interfaceTab:Dropdown({
	Name = "Preset",
	Options = { "Default", "Compact", "Wide" },
	Default = "Default",
	Callback = function(choice)
		if choice == "Compact" then
			window.WindowSize = UDim2.fromOffset(470, 330)
		elseif choice == "Wide" then
			window.WindowSize = UDim2.fromOffset(720, 420)
		else
			window.WindowSize = UDim2.fromOffset(600, 410)
		end
		window.Root.Size = window.WindowSize
	end,
})

interfaceTab:Button({
	Name = "Send test notification",
	Callback = function()
		window:Notify("Notifications are working")
	end,
})

interfaceTab:Section("Layout")

interfaceTab:Button({
	Name = "Save layout",
	Callback = function()
		savedConfig = window:SaveConfig()
		window:Notify("Layout saved for this session")
	end,
})

interfaceTab:Button({
	Name = "Restore layout",
	Callback = function()
		if savedConfig then
			window:LoadConfig(savedConfig)
			window:Notify("Layout restored")
		else
			window:Notify("Save a layout first")
		end
	end,
})

interfaceTab:Label("Press RightShift to hide or show the panel.")

window:Notify("LightCore loaded")
