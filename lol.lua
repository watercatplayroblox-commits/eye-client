local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

local Window = Library:CreateWindow({
	Title = "Eye Client",
	Footer = "Version: 1.0 (Low Performance Mode)",
	Icon = 95816097006870,
	NotifySide = "Right",
	ShowCustomCursor = true,
})

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

-- ==============================
-- ULTRA LOW PERFORMANCE MODE
-- ==============================
local LowPerformance = {
	Enabled = true,
	ESPUpdateRate = 0.5, -- Update ESP only twice per second
	WatermarkUpdateRate = 2, -- Update watermark every 2 seconds
	MaxESPObjects = 30, -- Limit ESP objects
	CleanupInterval = 60, -- Cleanup every minute
	ThrottleInput = true, -- Throttle input processing
}

-- Feature Manager (Minimal)
local FeatureManager = {
	Connections = {},
	ESPObjects = {},
	ESPRunning = false,
	ESPConnection = nil,
	ESPUpdateTimer = 0,
	UnlockLoading = false,
	UnlockLoaded = false,
	LastFrameTime = 0,
}

-- Ultra-fast cleanup
local function RemoveESPObject(player)
	local obj = FeatureManager.ESPObjects[player]
	if obj then
		pcall(function()
			obj.Visible = false
			obj:Remove()
		end)
		FeatureManager.ESPObjects[player] = nil
	end
end

-- Minimal cleanup
local function CleanupESP()
	if FeatureManager.ESPConnection then
		pcall(function() FeatureManager.ESPConnection:Disconnect() end)
		FeatureManager.ESPConnection = nil
	end
	
	for player, _ in pairs(FeatureManager.ESPObjects) do
		RemoveESPObject(player)
	end
	FeatureManager.ESPObjects = {}
	FeatureManager.ESPRunning = false
end

-- Player cleanup
Players.PlayerRemoving:Connect(function(player)
	RemoveESPObject(player)
end)

-- ==============================
-- DRAGGABLE LABEL (Low Impact)
-- ==============================
Library:AddDraggableLabel("Eye Client | Right Shift Menu")

-- ==============================
-- TABS
-- ==============================
local Tabs = {
	Main = Window:AddTab("Main", "user"),
	Combat = Window:AddTab("Combat", "sword"),
	Visuals = Window:AddTab("Visuals", "eye"),
	["UI Settings"] = Window:AddTab("UI Settings", "settings"),
}

-- ==============================
-- MAIN TAB
-- ==============================
local MainGroupbox = Tabs.Main:AddLeftGroupbox("Main Features", "boxes")

-- Low Performance Settings
local PerfGroup = Tabs.Main:AddRightGroupbox("Performance Settings", "gauge")
PerfGroup:AddToggle("LowPerformanceMode", {
	Text = "Low Performance Mode (Recommended)",
	Tooltip = "Reduces CPU/RAM usage significantly",
	Default = true,
	Callback = function(Value)
		LowPerformance.Enabled = Value
		if Value then
			Library:Notify("Low performance mode enabled - Reduced resource usage", 3)
		else
			Library:Notify("High performance mode - May use more resources", 3)
		end
	end
})

PerfGroup:AddSlider("ESPUpdateRate", {
	Text = "ESP Update Rate (seconds)",
	Tooltip = "Lower = smoother but uses more CPU",
	Default = 0.5,
	Min = 0.2,
	Max = 2,
	Rounding = 1,
	Callback = function(Value)
		LowPerformance.ESPUpdateRate = Value
	end
})

PerfGroup:AddSlider("MaxESPObjects", {
	Text = "Max ESP Objects",
	Tooltip = "Limit number of ESP text objects",
	Default = 30,
	Min = 10,
	Max = 50,
	Rounding = 0,
	Callback = function(Value)
		LowPerformance.MaxESPObjects = Value
	end
})

PerfGroup:AddButton({
	Text = "Cleanup Memory Now",
	Func = function()
		CleanupESP()
		collectgarbage("collect")
		Library:Notify("Memory cleaned!", 2)
	end,
})

-- Unlock All (Low impact loading)
local UnlockToggle = MainGroupbox:AddToggle("UnlockAll", {
	Text = "Unlock All",
	Tooltip = "Unlocks all game features",
	Default = false,
	Callback = function(Value)
		if Value then
			if FeatureManager.UnlockLoading then
				Library:Notify("Already loading...", 2)
				UnlockToggle:SetValue(false)
				return
			end
			
			FeatureManager.UnlockLoading = true
			Library:Notify("Loading...", 2)
			
			task.spawn(function()
				local success = pcall(function()
					local script = game:HttpGet("https://pastebin.com/raw/cm2q8rm0")
					loadstring(script)()
				end)
				
				FeatureManager.UnlockLoading = false
				
				if success then
					FeatureManager.UnlockLoaded = true
					Library:Notify("Unlocked!", 2)
				else
					UnlockToggle:SetValue(false)
					Library:Notify("Failed to load", 2)
				end
			end)
		end
	end
})

MainGroupbox:AddToggle("StatChecker", {
	Text = "Stat Checker",
	Tooltip = "Check player stats",
	Default = false,
	Callback = function(Value)
		if Value then
			pcall(function()
				_G.HiddenUsers = {"User1"}
				loadstring(game:HttpGet("https://raw.githubusercontent.com/nosniy-games/auto/refs/heads/main/stats.lua"))()
				Library:Notify("Stat Checker enabled", 2)
			end)
		else
			_G.HiddenUsers = nil
			Library:Notify("Stat Checker disabled", 2)
		end
	end
})

-- ==============================
-- COMBAT TAB (Minimal)
-- ==============================
local CombatGroupbox = Tabs.Combat:AddLeftGroupbox("Combat Features", "sword")

local AimbotToggle = CombatGroupbox:AddToggle("Aimbot", {
	Text = "Aimbot",
	Default = false,
	Callback = function(Value)
		Library:Notify("Aimbot " .. (Value and "ON" or "OFF"), 1)
	end
})

AimbotToggle:AddKeyPicker("AimbotKeybind", {
	Default = "MouseButton2",
	Text = "Aimbot Keybind",
	Mode = "Toggle",
})

CombatGroupbox:AddSlider("AimbotSmoothness", { 
	Text = "Smoothness", 
	Default = 50, 
	Min = 0, 
	Max = 100, 
	Rounding = 1,
})

CombatGroupbox:AddSlider("AimbotFOV", { 
	Text = "FOV", 
	Default = 90, 
	Min = 0, 
	Max = 360, 
	Rounding = 1,
})

local TriggerbotToggle = CombatGroupbox:AddToggle("Triggerbot", {
	Text = "Triggerbot",
	Default = false,
})

TriggerbotToggle:AddKeyPicker("TriggerbotKeybind", { 
	Default = "X", 
	Text = "Triggerbot Keybind", 
	Mode = "Toggle",
})

local SilentAimToggle = CombatGroupbox:AddToggle("SilentAim", {
	Text = "Silent Aim",
	Default = false,
})

SilentAimToggle:AddKeyPicker("SilentAimKeybind", { 
	Default = "F", 
	Text = "Silent Aim Keybind", 
	Mode = "Hold",
})

-- ==============================
-- VISUALS TAB (Optimized ESP)
-- ==============================
local VisualGroupbox = Tabs.Visuals:AddLeftGroupbox("Visual Features", "eye")

local ESPToggle = VisualGroupbox:AddToggle("ESP", {
	Text = "ESP (Low Performance)",
	Tooltip = "Optimized to use minimal CPU",
	Default = false,
	Callback = function(Value)
		if Value then
			CleanupESP()
			FeatureManager.ESPRunning = true
			FeatureManager.LastUpdate = tick()
			
			-- Ultra-optimized ESP loop
			FeatureManager.ESPConnection = RunService.Heartbeat:Connect(function(deltaTime)
				if not FeatureManager.ESPRunning then return end
				if not LowPerformance.Enabled then return end
				
				-- Throttle updates
				FeatureManager.ESPUpdateTimer = FeatureManager.ESPUpdateTimer + deltaTime
				if FeatureManager.ESPUpdateTimer < LowPerformance.ESPUpdateRate then
					return
				end
				FeatureManager.ESPUpdateTimer = 0
				
				-- Quick validation
				local camera = Workspace.CurrentCamera
				local localPlayer = Players.LocalPlayer
				if not camera or not localPlayer then return end
				
				local colors = {
					enemy = Options.ESPColor and Options.ESPColor.Value or Color3.fromRGB(255, 0, 0),
					team = Options.ESPTeamColor and Options.ESPTeamColor.Value or Color3.fromRGB(0, 255, 0),
				}
				local textSize = Options.ESPTextSize and Options.ESPTextSize.Value or 12
				
				local playerCount = 0
				for _, player in pairs(Players:GetPlayers()) do
					playerCount = playerCount + 1
					if playerCount > LowPerformance.MaxESPObjects then break end
					
					if player ~= localPlayer and player.Character then
						local rootPart = player.Character:FindFirstChild("HumanoidRootPart")
						if rootPart then
							local pos, onScreen = camera:WorldToViewportPoint(rootPart.Position)
							
							if onScreen then
								if not FeatureManager.ESPObjects[player] then
									local text = Drawing.new("Text")
									text.Center = true
									text.Outline = true
									text.Font = 2
									text.Size = textSize
									FeatureManager.ESPObjects[player] = text
								end
								
								local text = FeatureManager.ESPObjects[player]
								if text then
									text.Color = (player.Team == localPlayer.Team) and colors.team or colors.enemy
									text.Text = player.Name
									text.Position = Vector2.new(pos.X, pos.Y - 25)
									text.Visible = true
								end
							elseif FeatureManager.ESPObjects[player] then
								FeatureManager.ESPObjects[player].Visible = false
							end
						end
					end
				end
			end)
			
			Library:Notify("ESP Enabled (Low CPU Mode)", 2)
		else
			CleanupESP()
			Library:Notify("ESP Disabled", 2)
		end
	end
})

ESPToggle:AddKeyPicker("ESPKeybind", {
	Default = "E",
	Text = "ESP Keybind",
	Mode = "Toggle",
})

-- ESP Settings
local ESPSettingsGroup = Tabs.Visuals:AddLeftGroupbox("ESP Settings", "sliders")
ESPSettingsGroup:AddColorPicker("ESPColor", { 
	Default = Color3.fromRGB(255, 0, 0), 
	Title = "Enemy Color" 
})
ESPSettingsGroup:AddColorPicker("ESPTeamColor", { 
	Default = Color3.fromRGB(0, 255, 0), 
	Title = "Team Color" 
})
ESPSettingsGroup:AddSlider("ESPTextSize", { 
	Text = "Text Size", 
	Default = 12, 
	Min = 8, 
	Max = 20, 
	Rounding = 0 
})

-- ==============================
-- UI SETTINGS TAB
-- ==============================
local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu", "wrench")

MenuGroup:AddToggle("KeybindMenuOpen", {
	Default = Library.KeybindFrame.Visible,
	Text = "Open Keybind Menu",
	Callback = function(value)
		Library.KeybindFrame.Visible = value
	end,
})

MenuGroup:AddToggle("ShowCustomCursor", {
	Text = "Custom Cursor",
	Default = true,
	Callback = function(Value)
		Library.ShowCustomCursor = Value
	end,
})

MenuGroup:AddDropdown("NotificationSide", {
	Values = { "Left", "Right" },
	Default = "Right",
	Text = "Notification Side",
	Callback = function(Value)
		Library:SetNotifySide(Value)
	end,
})

MenuGroup:AddDropdown("DPIDropdown", {
	Values = { "100%" },
	Default = "100%",
	Text = "DPI Scale (Fixed for Performance)",
	Callback = function(Value)
		Value = Value:gsub("%%", "")
		local DPI = tonumber(Value)
		Library:SetDPIScale(DPI)
	end,
})

MenuGroup:AddDivider()

-- Menu Status
MenuGroup:AddLabel("Menu Status:")
local MenuStatusLabel = MenuGroup:AddLabel("OPEN ✅")

local function UpdateMenuStatusLabel()
	if Window.Visible then
		MenuStatusLabel:SetText("OPEN ✅")
	else
		MenuStatusLabel:SetText("CLOSED ❌")
	end
end

local originalShow = Window.Show
local originalHide = Window.Hide

Window.Show = function(self)
	originalShow(self)
	UpdateMenuStatusLabel()
end

Window.Hide = function(self)
	originalHide(self)
	UpdateMenuStatusLabel()
end
UpdateMenuStatusLabel()

MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind")
	:AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })

MenuGroup:AddButton("Stop All Features", function()
	if Toggles.ESP and Toggles.ESP.Value then Toggles.ESP:SetValue(false) end
	if Toggles.Aimbot and Toggles.Aimbot.Value then Toggles.Aimbot:SetValue(false) end
	if Toggles.StatChecker and Toggles.StatChecker.Value then Toggles.StatChecker:SetValue(false) end
	if Toggles.UnlockAll and Toggles.UnlockAll.Value then Toggles.UnlockAll:SetValue(false) end
	CleanupESP()
	collectgarbage("collect")
	Library:Notify("All features stopped!", 2)
end)

MenuGroup:AddButton("Unload Script", function()
	Library:Unload()
end)

Library.ToggleKeybind = Options.MenuKeybind

-- ==============================
-- RIGHT SHIFT KEYBIND (Optimized)
-- ==============================
local lastToggle = 0
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	
	if input.KeyCode == Enum.KeyCode.RightShift then
		local now = tick()
		if now - lastToggle > 0.2 then -- Debounce
			lastToggle = now
			ToggleMenu()
		end
	end
end)

local function ToggleMenu()
	if Window.Visible then
		Window:Hide()
	else
		Window:Show()
	end
end

-- ==============================
-- WATERMARK (Ultra Low Frequency)
-- ==============================
Library:SetWatermarkVisibility(true)

local FPS = 60
local frameCount = 0
local lastTime = tick()

task.spawn(function()
	while task.wait(2) do -- Update every 2 seconds only
		local now = tick()
		local delta = now - lastTime
		if delta > 0 then
			FPS = math.floor(frameCount / delta)
		end
		frameCount = 0
		lastTime = now
		
		local ping = 0
		pcall(function()
			ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
		end)
		
		Library:SetWatermark(string.format("Eye Client | %s FPS | %sms", FPS, ping))
	end
end)

-- Count frames
RunService.RenderStepped:Connect(function()
	frameCount = frameCount + 1
end)

-- ==============================
-- ADDONS & CONFIG
-- ==============================
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("EyeClient")
SaveManager:SetFolder("EyeClient/Configs")
SaveManager:BuildConfigSection(Tabs["UI Settings"])
ThemeManager:ApplyToTab(Tabs["UI Settings"])
SaveManager:LoadAutoloadConfig()

-- ==============================
-- CLEANUP
-- ==============================
Library:OnUnload(function()
	CleanupESP()
	for _, conn in pairs(FeatureManager.Connections) do
		pcall(function() if conn and conn.Disconnect then conn:Disconnect() end end)
	end
	collectgarbage("collect")
	print("Eye Client Unloaded!")
end)

-- ==============================
-- STARTUP
-- ==============================
Library:Notify("Eye Client - Low Performance Mode", 3)
Library:Notify("Press RIGHT SHIFT for menu", 2)
print("Eye Client loaded - Optimized for low performance!")
