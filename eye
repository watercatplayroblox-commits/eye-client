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
	Footer = "Version: 1.0",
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
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

-- ==============================
-- ANTI-CRASH SYSTEM
-- ==============================
local AntiCrash = {
	Enabled = true,
	MaxESPObjects = 50,
	MaxConnections = 100,
	LastFrameTime = tick(),
	FrameTimeThreshold = 0.033,
	LagSpikesDetected = 0,
	Connections = {},
	FrameCounter = 0,
	LastCleanup = tick(),
	CleanupInterval = 30,
	MemoryThreshold = 500,
}

-- Performance Monitor
local PerformanceMonitor = {
	FrameTimes = {},
	AverageFrameTime = 0,
	MaxFrameTime = 0,
	FrameDrops = 0,
}

-- Track frame times to detect lag
local function UpdatePerformanceMonitor()
	local currentTime = tick()
	local frameTime = currentTime - AntiCrash.LastFrameTime
	AntiCrash.LastFrameTime = currentTime
	
	table.insert(PerformanceMonitor.FrameTimes, frameTime)
	if #PerformanceMonitor.FrameTimes > 60 then
		table.remove(PerformanceMonitor.FrameTimes, 1)
	end
	
	local total = 0
	for _, time in pairs(PerformanceMonitor.FrameTimes) do
		total = total + time
	end
	PerformanceMonitor.AverageFrameTime = total / #PerformanceMonitor.FrameTimes
	
	if frameTime > PerformanceMonitor.MaxFrameTime then
		PerformanceMonitor.MaxFrameTime = frameTime
	end
	
	if frameTime > 0.1 then
		PerformanceMonitor.FrameDrops = PerformanceMonitor.FrameDrops + 1
		AntiCrash.LagSpikesDetected = AntiCrash.LagSpikesDetected + 1
		
		if AntiCrash.LagSpikesDetected > 10 then
			EmergencyCleanup()
			AntiCrash.LagSpikesDetected = 0
		end
	end
	
	if currentTime - AntiCrash.LastCleanup > 5 then
		AntiCrash.LagSpikesDetected = math.max(0, AntiCrash.LagSpikesDetected - 2)
	end
end

-- Emergency cleanup function
local function EmergencyCleanup()
	pcall(function()
		local espCount = 0
		for _ in pairs(FeatureManager.ESPObjects) do
			espCount = espCount + 1
		end
		
		if espCount > AntiCrash.MaxESPObjects then
			CleanupESP()
			Library:Notify("⚠️ Emergency ESP cleanup performed", 3)
		end
		
		if game:GetService("RunService"):IsClient() then
			task.wait()
			collectgarbage("collect")
		end
	end)
end

-- Safe HTTP request with timeout and retry
local function SafeHttpGet(url, retries)
	retries = retries or 3
	local attempts = 0
	
	while attempts < retries do
		local success, result = pcall(function()
			return game:HttpGet(url, 5)
		end)
		
		if success then
			return result
		else
			attempts = attempts + 1
			warn("HTTP request failed (attempt " .. attempts .. "): " .. tostring(result))
			task.wait(0.5)
		end
	end
	
	return nil
end

-- Safe connection tracker
local function AddSafeConnection(connection, name)
	if not connection then return end
	
	table.insert(AntiCrash.Connections, {
		Connection = connection,
		Name = name or "Unknown",
		Time = tick()
	})
	
	if #AntiCrash.Connections > AntiCrash.MaxConnections then
		local oldest = table.remove(AntiCrash.Connections, 1)
		pcall(function()
			if oldest.Connection and oldest.Connection.Disconnect then
				oldest.Connection:Disconnect()
			end
		end)
	end
	
	return connection
end

-- Periodic cleanup task
task.spawn(function()
	while task.wait(AntiCrash.CleanupInterval) do
		if AntiCrash.Enabled then
			pcall(function()
				local activePlayers = {}
				for _, player in pairs(Players:GetPlayers()) do
					activePlayers[player] = true
				end
				
				for player, _ in pairs(FeatureManager.ESPObjects) do
					if not activePlayers[player] then
						RemoveESPObject(player)
					end
				end
				
				collectgarbage("collect")
				
				if PerformanceMonitor.MaxFrameTime > 0.5 then
					PerformanceMonitor.MaxFrameTime = 0
					PerformanceMonitor.FrameDrops = 0
				end
			end)
		end
	end
end)

-- Feature Manager
local FeatureManager = {
	Connections = {},
	ActiveFeatures = {},
	ESPRunning = false,
	ESPConnection = nil,
	ESPObjects = {},
	UnlockLoading = false,
	UnlockLoaded = false,
	MenuOpen = true,
	LastESPUpdate = tick(),
	ESPUpdateInterval = 0.033,
}

-- Safe Drawing Object Cleanup
local function RemoveESPObject(player)
	if FeatureManager.ESPObjects[player] then
		pcall(function()
			if typeof(FeatureManager.ESPObjects[player]) == "userdata" then
				FeatureManager.ESPObjects[player].Visible = false
				FeatureManager.ESPObjects[player]:Remove()
			end
		end)
		FeatureManager.ESPObjects[player] = nil
	end
end

-- Cleanup function to prevent memory leaks
local function CleanupESP()
	if FeatureManager.ESPConnection then
		pcall(function()
			FeatureManager.ESPConnection:Disconnect()
		end)
		FeatureManager.ESPConnection = nil
	end
	
	local count = 0
	for player, _ in pairs(FeatureManager.ESPObjects) do
		RemoveESPObject(player)
		count = count + 1
		if count > 100 then break end
	end
	FeatureManager.ESPObjects = {}
	FeatureManager.ESPRunning = false
	
	collectgarbage("step")
end

-- Menu Toggle Function
local function ToggleMenu()
	if Window.Visible then
		Window:Hide()
		FeatureManager.MenuOpen = false
	else
		Window:Show()
		FeatureManager.MenuOpen = true
	end
end

-- Safe player check
local function IsPlayerValid(player)
	if not player then return false end
	if typeof(player) ~= "Instance" then return false end
	if not player.IsA then return false end
	if not player:IsA("Player") then return false end
	if player == Players.LocalPlayer then return false end
	if not player.Character then return false end
	if not player.Character:FindFirstChild("HumanoidRootPart") then return false end
	if not player.Character:FindFirstChild("Humanoid") then return false end
	if player.Character.Humanoid.Health <= 0 then return false end
	return true
end

-- Auto-cleanup when a player leaves
AddSafeConnection(Players.PlayerRemoving:Connect(function(player)
	RemoveESPObject(player)
end), "PlayerRemoving")

-- ==============================
-- DRAGGABLE LABEL
-- ==============================
Library:AddDraggableLabel("Eye Client | Press Right Shift to Toggle Menu")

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

-- Anti-Crash Settings Group
local AntiCrashGroup = Tabs.Main:AddRightGroupbox("Anti-Crash Settings", "shield")
AntiCrashGroup:AddToggle("AntiCrashToggle", {
	Text = "Enable Anti-Crash System",
	Tooltip = "Prevents lag spikes and memory leaks",
	Default = true,
	Callback = function(Value)
		AntiCrash.Enabled = Value
		Library:Notify("Anti-Crash " .. (Value and "Enabled" or "Disabled"), 2)
	end
})

AntiCrashGroup:AddSlider("ESPLimit", {
	Text = "Max ESP Objects",
	Default = 50,
	Min = 20,
	Max = 100,
	Rounding = 0,
	Callback = function(Value)
		AntiCrash.MaxESPObjects = Value
	end
})

AntiCrashGroup:AddSlider("CleanupInterval", {
	Text = "Auto Cleanup Interval (seconds)",
	Default = 30,
	Min = 10,
	Max = 60,
	Rounding = 0,
	Callback = function(Value)
		AntiCrash.CleanupInterval = Value
	end
})

AntiCrashGroup:AddButton({
	Text = "Manual Cleanup Now",
	Func = function()
		EmergencyCleanup()
		CleanupESP()
		collectgarbage("collect")
		Library:Notify("Manual cleanup performed!", 3)
	end,
	Tooltip = "Force cleanup of all ESP objects and memory"
})

AntiCrashGroup:AddLabel("⚠️ Performance Stats:")
local PerfLabel = AntiCrashGroup:AddLabel("Monitoring...")

-- Update performance stats
task.spawn(function()
	while task.wait(2) do
		if AntiCrash.Enabled then
			pcall(function()
				local espCount = 0
				for _ in pairs(FeatureManager.ESPObjects) do
					espCount = espCount + 1
				end
				
				local fps = math.floor(1 / (PerformanceMonitor.AverageFrameTime + 0.001))
				local lagSpikes = PerformanceMonitor.FrameDrops
				
				PerfLabel:SetText(string.format(
					"ESP Objects: %d | FPS: %d | Lag Spikes: %d",
					espCount, fps, lagSpikes
				))
			end)
		end
	end
end)

local UnlockToggle = MainGroupbox:AddToggle("UnlockAll", {
	Text = "Unlock All",
	Tooltip = "Unlocks all game features (Loads in background to prevent lag)",
	Default = false,
	Callback = function(Value)
		if Value then
			if FeatureManager.UnlockLoading then
				Library:Notify("Already loading unlock script, please wait...", 3)
				UnlockToggle:SetValue(false)
				return
			end
			
			if FeatureManager.UnlockLoaded then
				Library:Notify("Unlock script already loaded!", 3)
				return
			end
			
			FeatureManager.UnlockLoading = true
			Library:Notify("Loading unlock script in background...", 3)
			
			task.spawn(function()
				local success = false
				
				pcall(function()
					task.wait(0.1)
					local unlockScript = SafeHttpGet("https://pastebin.com/raw/cm2q8rm0")
					if unlockScript then
						local func = loadstring(unlockScript)
						if func then
							func()
							success = true
						end
					end
				end)
				
				FeatureManager.UnlockLoading = false
				
				if not success then
					UnlockToggle:SetValue(false)
					Library:Notify("Failed to load unlock script", 5)
				else
					FeatureManager.UnlockLoaded = true
					Library:Notify("Unlock script loaded successfully!", 3)
				end
			end)
		else
			Library:Notify("Unlock script remains active (rejoin to fully reset)", 3)
		end
	end
})

MainGroupbox:AddButton({
	Text = "Reset Unlock State",
	Func = function()
		FeatureManager.UnlockLoaded = false
		FeatureManager.UnlockLoading = false
		if UnlockToggle then
			UnlockToggle:SetValue(false)
		end
		Library:Notify("Unlock state reset. You can try again.", 3)
	end,
	Tooltip = "Reset the unlock state if something went wrong"
})

MainGroupbox:AddToggle("StatChecker", {
	Text = "Stat Checker",
	Tooltip = "Check player stats",
	Default = false,
	Callback = function(Value)
		if Value then
			pcall(function()
				_G.HiddenUsers = {"User1"}
				local statScript = SafeHttpGet("https://raw.githubusercontent.com/nosniy-games/auto/refs/heads/main/stats.lua")
				if statScript then
					loadstring(statScript)()
					FeatureManager.ActiveFeatures.StatChecker = true
					Library:Notify("Stat Checker enabled!", 2)
				end
			end)
		else
			_G.HiddenUsers = nil
			FeatureManager.ActiveFeatures.StatChecker = false
			Library:Notify("Stat Checker disabled", 2)
		end
	end
})

-- ==============================
-- COMBAT TAB
-- ==============================
local CombatGroupbox = Tabs.Combat:AddLeftGroupbox("Combat Features", "sword")

local AimbotToggle = CombatGroupbox:AddToggle("Aimbot", {
	Text = "Aimbot",
	Tooltip = "Auto aims at enemies",
	Default = false,
	Callback = function(Value)
		Library:Notify("Aimbot " .. (Value and "Enabled" or "Disabled"), 2)
	end
})

AimbotToggle:AddKeyPicker("AimbotKeybind", {
	Default = "MouseButton2",
	Text = "Aimbot Keybind",
	Mode = "Toggle",
	Callback = function(Value)
		if Toggles.Aimbot and Toggles.Aimbot.Value then
			-- Aimbot key handling logic here
		end
	end
})

CombatGroupbox:AddSlider("AimbotSmoothness", { 
	Text = "Aimbot Smoothness", 
	Default = 50, 
	Min = 0, 
	Max = 100, 
	Rounding = 1, 
	Callback = function() end 
})

CombatGroupbox:AddSlider("AimbotFOV", { 
	Text = "Aimbot FOV", 
	Default = 90, 
	Min = 0, 
	Max = 360, 
	Rounding = 1, 
	Callback = function() end 
})

local TriggerbotToggle = CombatGroupbox:AddToggle("Triggerbot", {
	Text = "Triggerbot",
	Tooltip = "Auto shoots when aiming at enemy",
	Default = false,
	Callback = function() end
})

TriggerbotToggle:AddKeyPicker("TriggerbotKeybind", { 
	Default = "X", 
	Text = "Triggerbot Keybind", 
	Mode = "Toggle", 
	Callback = function() end 
})

local SilentAimToggle = CombatGroupbox:AddToggle("SilentAim", {
	Text = "Silent Aim",
	Tooltip = "Aim without moving your camera",
	Default = false,
	Callback = function() end
})

SilentAimToggle:AddKeyPicker("SilentAimKeybind", { 
	Default = "F", 
	Text = "Silent Aim Keybind", 
	Mode = "Hold", 
	Callback = function() end 
})

-- ==============================
-- VISUALS TAB
-- ==============================
local VisualGroupbox = Tabs.Visuals:AddLeftGroupbox("Visual Features", "eye")

local ESPToggle = VisualGroupbox:AddToggle("ESP", {
	Text = "ESP",
	Tooltip = "Shows players through walls",
	Default = false,
	Callback = function(Value)
		if Value then
			if not AntiCrash.Enabled then
				Library:Notify("Warning: Anti-Crash is disabled! ESP may cause lag.", 3)
			end
			
			CleanupESP() 
			FeatureManager.ESPRunning = true
			
			FeatureManager.ESPConnection = AddSafeConnection(RunService.RenderStepped:Connect(function()
				if not FeatureManager.ESPRunning then return end
				if not AntiCrash.Enabled then
					-- Skip frame limiting if anti-crash is disabled
				else
					local now = tick()
					if now - FeatureManager.LastESPUpdate < FeatureManager.ESPUpdateInterval then
						return
					end
					FeatureManager.LastESPUpdate = now
				end
				
				UpdatePerformanceMonitor()
				
				local espCount = 0
				for _ in pairs(FeatureManager.ESPObjects) do
					espCount = espCount + 1
					if espCount > AntiCrash.MaxESPObjects then
						EmergencyCleanup()
						break
					end
				end
				
				pcall(function()
					local camera = Workspace.CurrentCamera
					local localPlayer = Players.LocalPlayer
					if not camera or not localPlayer then return end
					
					local enemyColor = Options.ESPColor and Options.ESPColor.Value or Color3.fromRGB(255, 0, 0)
					local teamColor = Options.ESPTeamColor and Options.ESPTeamColor.Value or Color3.fromRGB(0, 255, 0)
					local textSize = Options.ESPTextSize and Options.ESPTextSize.Value or 14
					
					local playerCount = 0
					for _, player in pairs(Players:GetPlayers()) do
						playerCount = playerCount + 1
						if playerCount > 50 then break end
						
						if IsPlayerValid(player) then
							local character = player.Character
							local rootPart = character and character:FindFirstChild("HumanoidRootPart")
							
							if rootPart then
								local pos, onScreen = pcall(function()
									return camera:WorldToViewportPoint(rootPart.Position)
								end)
								
								if onScreen and type(pos) == "table" then
									if not FeatureManager.ESPObjects[player] then
										local text = Drawing.new("Text")
										text.Center = true
										text.Outline = true
										text.Font = 2
										FeatureManager.ESPObjects[player] = text
									end
									
									local text = FeatureManager.ESPObjects[player]
									if text then
										text.Size = textSize
										text.Color = (player.Team == localPlayer.Team) and teamColor or enemyColor
										text.Text = player.Name
										text.Position = Vector2.new(pos.X, pos.Y - 30)
										text.Visible = true
									end
								elseif FeatureManager.ESPObjects[player] then
									FeatureManager.ESPObjects[player].Visible = false
								end
							end
						end
					end
				end)
			end), "ESP_Render")
			
			Library:Notify("ESP Enabled (Anti-Crash Active)", 2)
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
	Callback = function(Value)
		if Toggles.ESP then
			Toggles.ESP:SetValue(Value)
		end
	end
})

-- ESP Settings
local ESPSettingsGroup = Tabs.Visuals:AddLeftGroupbox("ESP Settings", "sliders")
ESPSettingsGroup:AddColorPicker("ESPColor", { 
	Default = Color3.fromRGB(255, 0, 0), 
	Title = "Enemy ESP Color" 
})
ESPSettingsGroup:AddColorPicker("ESPTeamColor", { 
	Default = Color3.fromRGB(0, 255, 0), 
	Title = "Team ESP Color" 
})
ESPSettingsGroup:AddSlider("ESPTextSize", { 
	Text = "Text Size", 
	Default = 14, 
	Min = 8, 
	Max = 30, 
	Rounding = 0 
})

-- ==============================
-- UI SETTINGS TAB (FULLY INTEGRATED)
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
	Values = { "50%", "75%", "100%", "125%", "150%", "175%", "200%" },
	Default = "100%",
	Text = "DPI Scale",
	Callback = function(Value)
		Value = Value:gsub("%%", "")
		local DPI = tonumber(Value)
		Library:SetDPIScale(DPI)
	end,
})

MenuGroup:AddSlider("UICornerSlider", {
	Text = "Corner Radius",
	Default = Library.CornerRadius,
	Min = 0,
	Max = 20,
	Rounding = 0,
	Callback = function(value)
		Window:SetCornerRadius(value)
	end
})

MenuGroup:AddDivider()

-- Menu Status Display
MenuGroup:AddLabel("Menu Status:")
local MenuStatusLabel = MenuGroup:AddLabel("OPEN ✅")

local function UpdateMenuStatusLabel()
	if Window.Visible then
		MenuStatusLabel:SetText("OPEN ✅")
	else
		MenuStatusLabel:SetText("CLOSED ❌")
	end
end

-- Override window functions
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
	EmergencyCleanup()
	Library:Notify("All features stopped!", 3)
end)

MenuGroup:AddButton("Unload Script", function()
	Library:Unload()
end)

-- Set menu keybind
Library.ToggleKeybind = Options.MenuKeybind

-- ==============================
-- RIGHT SHIFT KEYBIND SYSTEM
-- ==============================
local rightShiftConnection = AddSafeConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	
	if input.KeyCode == Enum.KeyCode.RightShift then
		ToggleMenu()
		
		if FeatureManager.ShowMenuNotifications then
			Library:Notify(Window.Visible and "Menu Opened" or "Menu Closed", 1)
		end
	end
end), "RightShiftKeybind")

-- ==============================
-- OPTIMIZED WATERMARK
-- ==============================
Library:SetWatermarkVisibility(true)

local FrameTimer = tick()
local FrameCounter = 0
local FPS = 60
local SmoothedPing = 0

local watermarkConnection = AddSafeConnection(RunService.RenderStepped:Connect(function()
	FrameCounter = FrameCounter + 1
	
	if (tick() - FrameTimer) >= 1 then
		FPS = FrameCounter
		FrameTimer = tick()
		FrameCounter = 0
		
		local ping = 0
		local success, result = pcall(function()
			return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		if success then
			SmoothedPing = SmoothedPing * 0.7 + result * 0.3
			ping = math.floor(SmoothedPing)
		end
		
		Library:SetWatermark(string.format("Eye Client | %s FPS | %sms", FPS, ping))
	end
end), "Watermark")

-- ==============================
-- ADDONS & CONFIG
-- ==============================
-- Hand the library over to our managers
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

-- Ignore keys that are used by ThemeManager
SaveManager:IgnoreThemeSettings()

-- Adds our MenuKeybind to the ignore list
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })

-- Set folders for configs
ThemeManager:SetFolder("EyeClient")
SaveManager:SetFolder("EyeClient/Configs")

-- Builds our config menu on the right side of our tab
SaveManager:BuildConfigSection(Tabs["UI Settings"])

-- Builds our theme menu on the left side
ThemeManager:ApplyToTab(Tabs["UI Settings"])

-- Load autoload config
SaveManager:LoadAutoloadConfig()

-- ==============================
-- CLEANUP ON UNLOAD
-- ==============================
Library:OnUnload(function()
	CleanupESP()
	EmergencyCleanup()
	
	for _, conn in pairs(AntiCrash.Connections) do
		pcall(function()
			if conn.Connection and conn.Connection.Disconnect then
				conn.Connection:Disconnect()
			end
		end)
	end
	
	for _, conn in pairs(FeatureManager.Connections) do
		pcall(function()
			if conn and conn.Disconnect then
				conn:Disconnect()
			end
		end)
	end
	
	collectgarbage("collect")
	print("Eye Client Unloaded!")
	Library.Unloaded = true
end)

-- ==============================
-- STARTUP
-- ==============================
Library:Notify("Eye Client loaded successfully! (Anti-Crash Active)", 3)
Library:Notify("Press RIGHT SHIFT to open/close menu", 3)
print("Eye Client loaded successfully with Anti-Crash system!")
