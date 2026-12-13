-- ============================================================
-- core.lua - services, GUI, tab bar, shared helpers
-- loaded first by main.lua (receives shared context via ...)
-- ============================================================
local UT = ...
-- ============================================
-- ULTIMATE TOOLKIT v5.4
-- Tabs: Remotes | Items | Players | Move | Entities | Visuals | Misc | Map
-- Fixes: Entity ESP + Scanning, Spectate, 30 Noclip Methods
-- Added: Minimap with walls, Click TP, Waypoints, Item Magnet
-- ============================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local PhysicsService = game:GetService("PhysicsService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local settingsEnvironment = _G
pcall(function()
	if type(getgenv) == "function" then settingsEnvironment = getgenv() end
end)
local interfaceSettings = settingsEnvironment.LuaToolkitInterfaceSettings or {}
if type(readfile) == "function" and type(isfile) == "function" then
	pcall(function()
		if isfile("LuaToolkitInterfaceSettings.json") then
			interfaceSettings = HttpService:JSONDecode(readfile("LuaToolkitInterfaceSettings.json"))
		end
	end)
end
if type(interfaceSettings) ~= "table" then interfaceSettings = {} end

local function finiteNumber(value)
	return type(value) == "number" and value == value and value > -1000000 and value < 1000000
end

local function validKeyName(name)
	if type(name) ~= "string" then return nil end
	local ok, keyCode = pcall(function() return Enum.KeyCode[name] end)
	if ok and keyCode then return keyCode.Name end
	return nil
end

interfaceSettings.OpenKey = validKeyName(interfaceSettings.OpenKey) or "RightShift"
interfaceSettings.Accent = ({Green = true, Blue = true, Orange = true})[interfaceSettings.Accent]
	and interfaceSettings.Accent or "Green"

local savedSize = interfaceSettings.WindowSize
if type(savedSize) == "table" and finiteNumber(savedSize[1]) and finiteNumber(savedSize[2]) then
	interfaceSettings.WindowSize = {
		math.clamp(math.floor(savedSize[1]), 560, 1200),
		math.clamp(math.floor(savedSize[2]), 420, 900),
	}
else
	interfaceSettings.WindowSize = nil
end

local savedPosition = interfaceSettings.WindowPosition
if type(savedPosition) == "table"
	and finiteNumber(savedPosition[1]) and finiteNumber(savedPosition[2])
	and finiteNumber(savedPosition[3]) and finiteNumber(savedPosition[4]) then
	interfaceSettings.WindowPosition = {
		math.clamp(savedPosition[1], 0, 1),
		math.clamp(savedPosition[2], -1200, 1200),
		math.clamp(savedPosition[3], 0, 1),
		math.clamp(savedPosition[4], -900, 900),
	}
else
	interfaceSettings.WindowPosition = nil
end

-- Drawing API check (MUST be at top)
local Drawing = Drawing or nil
local drawingSupported = false
if Drawing then
	local ok, _ = pcall(function()
		local d = Drawing.new("Square")
		d:Remove()
	end)
	drawingSupported = ok
end

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "UltimateToolkitV5"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 720, 0, 560)
frame.Position = UDim2.new(0.5, -360, 0.5, -280)
if type(interfaceSettings.WindowSize) == "table" then
	frame.Size = UDim2.new(0, math.clamp(interfaceSettings.WindowSize[1] or 720, 560, 1200), 0, math.clamp(interfaceSettings.WindowSize[2] or 560, 420, 900))
end
if type(interfaceSettings.WindowPosition) == "table" then
	frame.Position = UDim2.new(interfaceSettings.WindowPosition[1] or 0.5, interfaceSettings.WindowPosition[2] or -360,
		interfaceSettings.WindowPosition[3] or 0.5, interfaceSettings.WindowPosition[4] or -280)
end
frame.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.ClipsDescendants = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 370, 0, 28)
title.Text = "Ultimate Toolkit v5++"
title.TextColor3 = Color3.fromRGB(0, 255, 130)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = frame

local x = Instance.new("TextButton")
x.Size = UDim2.new(0, 28, 0, 28)
x.Position = UDim2.new(1, -30, 0, 0)
x.Name = "CloseButton"
x.Text = "X"
x.TextColor3 = Color3.fromRGB(255, 60, 60)
x.BackgroundTransparency = 1
x.Font = Enum.Font.GothamBold
x.TextSize = 14
x.Parent = frame

local minimizeButton = Instance.new("TextButton")
minimizeButton.Name = "MinimizeButton"
minimizeButton.Size = UDim2.new(0, 28, 0, 28)
minimizeButton.Position = UDim2.new(1, -62, 0, 0)
minimizeButton.Text = "-"
minimizeButton.TextColor3 = Color3.fromRGB(230, 230, 230)
minimizeButton.BackgroundTransparency = 1
minimizeButton.Font = Enum.Font.GothamBold
minimizeButton.TextSize = 18
minimizeButton.Parent = frame

local updateButton = Instance.new("TextButton")
updateButton.Name = "UpdateButton"
updateButton.Size = UDim2.new(0, 54, 0, 22)
updateButton.Position = UDim2.new(1, -192, 0, 3)
updateButton.Text = "Update"
updateButton.TextColor3 = Color3.new(1, 1, 1)
updateButton.BackgroundColor3 = Color3.fromRGB(30, 100, 65)
updateButton.Font = Enum.Font.GothamBold
updateButton.TextSize = 10
updateButton.Parent = frame
Instance.new("UICorner", updateButton).CornerRadius = UDim.new(0, 4)

local expandedSize = frame.Size
local expandedPosition = frame.Position
local minimized = false
local maximized = false
minimizeButton.MouseButton1Click:Connect(function()
	if not minimized then
		expandedSize = frame.Size
		expandedPosition = frame.Position
	end
	minimized = not minimized
	frame.Size = minimized and UDim2.new(expandedSize.X.Scale, expandedSize.X.Offset, 0, 28) or expandedSize
	minimizeButton.Text = minimized and "+" or "-"
end)

local maximizeButton = Instance.new("TextButton")
maximizeButton.Name = "MaximizeButton"
maximizeButton.Size = UDim2.new(0, 28, 0, 28)
maximizeButton.Position = UDim2.new(1, -94, 0, 0)
maximizeButton.Text = "□"
maximizeButton.TextColor3 = Color3.fromRGB(230, 230, 230)
maximizeButton.BackgroundTransparency = 1
maximizeButton.Font = Enum.Font.GothamBold
maximizeButton.TextSize = 13
maximizeButton.Parent = frame
maximizeButton.MouseButton1Click:Connect(function()
	if minimized then
		minimized = false
		minimizeButton.Text = "-"
	end
	if not maximized then
		expandedSize = frame.Size
		expandedPosition = frame.Position
		frame.Size = UDim2.new(1, -24, 1, -24)
		frame.Position = UDim2.new(0, 12, 0, 12)
		maximized = true
	else
		frame.Size = expandedSize
		frame.Position = expandedPosition
		maximized = false
	end
end)

local hideButton = Instance.new("TextButton")
hideButton.Name = "HideButton"
hideButton.Size = UDim2.new(0, 36, 0, 22)
hideButton.Position = UDim2.new(1, -136, 0, 3)
hideButton.Text = "Hide"
hideButton.TextColor3 = Color3.new(1, 1, 1)
hideButton.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
hideButton.Font = Enum.Font.GothamBold
hideButton.TextSize = 9
hideButton.Parent = frame
Instance.new("UICorner", hideButton).CornerRadius = UDim.new(0, 4)

local resizeGrip = Instance.new("TextButton")
resizeGrip.Name = "ResizeGrip"
resizeGrip.Size = UDim2.new(0, 18, 0, 18)
resizeGrip.Position = UDim2.new(1, -19, 1, -19)
resizeGrip.Text = "↘"
resizeGrip.TextColor3 = Color3.fromRGB(160, 160, 170)
resizeGrip.BackgroundColor3 = Color3.fromRGB(30, 30, 34)
resizeGrip.Font = Enum.Font.GothamBold
resizeGrip.TextSize = 12
resizeGrip.ZIndex = 10
resizeGrip.Parent = frame

local resizeActive = false
local resizeStart
local resizeSize
resizeGrip.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		resizeActive = true
		resizeStart = input.Position
		resizeSize = frame.AbsoluteSize
	end
end)
local resizeInputChangedConnection = UserInputService.InputChanged:Connect(function(input)
	if resizeActive and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - resizeStart
		frame.Size = UDim2.new(0, math.clamp(resizeSize.X + delta.X, 560, 1200), 0, math.clamp(resizeSize.Y + delta.Y, 420, 900))
	end
end)
local resizeInputEndedConnection = UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		resizeActive = false
	end
end)

updateButton.MouseButton1Click:Connect(function()
	if UT.updateToolkit then
		UT.updateToolkit()
	end
end)

hideButton.MouseButton1Click:Connect(function()
	frame.Visible = false
end)

local keybindButton = Instance.new("TextButton")
keybindButton.Name = "OpenKeybindButton"
keybindButton.Size = UDim2.new(0, 42, 0, 22)
keybindButton.Position = UDim2.new(1, -340, 0, 3)
keybindButton.Text = "Key"
keybindButton.TextColor3 = Color3.new(1, 1, 1)
keybindButton.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
keybindButton.Font = Enum.Font.GothamBold
keybindButton.TextSize = 9
keybindButton.Parent = frame
Instance.new("UICorner", keybindButton).CornerRadius = UDim.new(0, 4)

local accentButton = Instance.new("TextButton")
accentButton.Name = "AccentButton"
accentButton.Size = UDim2.new(0, 44, 0, 22)
accentButton.Position = UDim2.new(1, -294, 0, 3)
accentButton.Text = "Theme"
accentButton.TextColor3 = Color3.new(1, 1, 1)
accentButton.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
accentButton.Font = Enum.Font.GothamBold
accentButton.TextSize = 9
accentButton.Parent = frame
Instance.new("UICorner", accentButton).CornerRadius = UDim.new(0, 4)

local saveButton = Instance.new("TextButton")
saveButton.Name = "SaveSettingsButton"
saveButton.Size = UDim2.new(0, 50, 0, 22)
saveButton.Position = UDim2.new(1, -242, 0, 3)
saveButton.Text = "Save"
saveButton.TextColor3 = Color3.new(1, 1, 1)
saveButton.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
saveButton.Font = Enum.Font.GothamBold
saveButton.TextSize = 9
saveButton.Parent = frame
Instance.new("UICorner", saveButton).CornerRadius = UDim.new(0, 4)

local tabColors = {
	Remotes = Color3.fromRGB(180, 30, 30),
	Items = Color3.fromRGB(0, 140, 255),
	Players = Color3.fromRGB(255, 200, 0),
	Move = Color3.fromRGB(0, 255, 100),
	Entities = Color3.fromRGB(255, 80, 0),
	Visuals = Color3.fromRGB(180, 0, 255),
	Misc = Color3.fromRGB(0, 200, 200),
	Map = Color3.fromRGB(255, 100, 255),
	Bring = Color3.fromRGB(90, 170, 100),
	Security = Color3.fromRGB(235, 165, 60),
	Physics = Color3.fromRGB(70, 190, 190),
	Teleports = Color3.fromRGB(100, 120, 255),
}

local tabList = {"Remotes", "Items", "Players", "Move", "Entities", "Visuals", "Misc", "Map", "Bring", "Security", "Physics", "Teleports"}
local tabBtns = {}
local tabFrames = {}
local currentTab = "Remotes"
local loadedTabs = {}
local categoryDropdown
local searchBox
local loadingFill
local accentColor = Color3.fromRGB(0, 220, 130)
local tabForModule = {
	["tab_remotes.lua"] = "Remotes",
	["tab_items.lua"] = "Items",
	["tab_players.lua"] = "Players",
	["tab_move.lua"] = "Move",
	["tab_entities.lua"] = "Entities",
	["tab_visuals.lua"] = "Visuals",
	["tab_misc.lua"] = "Misc",
	["tab_map.lua"] = "Map",
	["tab_bring.lua"] = "Bring",
	["tab_security.lua"] = "Security",
	["tab_physics.lua"] = "Physics",
	["tab_teleports.lua"] = "Teleports",
}

-- Low Lag Mode: scans yield across frames + capped results
-- Potato Mode: stacks on top of Low Lag Mode, tiny scans + near-only
UT.laggyPotatoMode = UT.laggyPotatoMode == true
UT.lowLagMode = UT.lowLagMode == true or UT.laggyPotatoMode
UT.potatoMode = UT.potatoMode == true or UT.laggyPotatoMode
UT.safeMode = UT.safeMode == true
UT.cancelHeavyWork = false
UT.lagDetected = false
UT.activeHeavyWork = nil
local LL_REMOTE_CAP = 250
local LL_ITEM_CAP = 250
local LL_ENTITY_CAP = 200
local function lagYield()
	if UT.lowLagMode or UT.physicsThrottleActive then RunService.Heartbeat:Wait() end
end
local function llYieldStep()
	if UT.physicsThrottleActive then return 100 end
	return UT.laggyPotatoMode and 500 or (UT.potatoMode and 250 or 1000)
end
local function llBtnStep()
	if UT.physicsThrottleActive then return 8 end
	return UT.laggyPotatoMode and 15 or (UT.potatoMode and 10 or 25)
end
local function llCap(n)
	local cap = math.huge
	if UT.lowLagMode then
		cap = UT.potatoMode and math.max(25, math.floor(n / 3)) or n
	end
	if UT.laggyPotatoMode then
		cap = math.min(cap, math.max(25, math.floor(n / 5)))
	end
	if UT.physicsThrottleActive then
		cap = math.min(cap, math.max(25, math.floor(n / 2)))
	end
	return cap
end

local function forEachDescendant(root, callback)
	local stack = root:GetChildren()
	local processed = 0
	local yieldEvery = UT.physicsThrottleActive and 150 or (UT.laggyPotatoMode and 300 or (UT.safeMode and 75 or (UT.potatoMode and 150 or 500)))
	while #stack > 0 do
		if UT.cancelHeavyWork then return processed, false end
		local instance = stack[#stack]
		stack[#stack] = nil
		if instance.Parent then
			callback(instance)
			for _, child in ipairs(instance:GetChildren()) do
				table.insert(stack, child)
			end
		end
		processed = processed + 1
		if processed % yieldEvery == 0 then
			RunService.Heartbeat:Wait()
		end
	end
	return processed, true
end

local function switchTab(name)
	if not loadedTabs[name] then return end
	currentTab = name
	for n, c in pairs(tabFrames) do c.Visible = (n == name) end
	for n, b in pairs(tabBtns) do b.BackgroundColor3 = (n == name) and accentColor or Color3.fromRGB(35,35,40) end
end

local tabWidth = 46
local tabStride = 48
local featureKeywords = {
	Remotes = "remote scanner network event",
	Items = "item inventory save grab search",
	Players = "player list spectate health position userid",
	Move = "movement speed walk jump fly noclip",
	Entities = "npc entity enemy esp",
	Visuals = "player highlight name distance tracer xray fog",
	Misc = "utility farm clicker magnet lag",
	Map = "map minimap interactable waypoint scan",
	Bring = "bring item range",
	Security = "audit dependencies source external",
	Physics = "latency ping fps throttle",
	Teleports = "checkpoint sensor teleport waypoint",
}
local accentPresets = {
	Green = Color3.fromRGB(0, 220, 130),
	Blue = Color3.fromRGB(60, 170, 255),
	Orange = Color3.fromRGB(255, 145, 55),
}
local accentNames = {"Green", "Blue", "Orange"}
accentColor = accentPresets[interfaceSettings.Accent] or accentPresets.Green
local function tabMatchesSearch(tabName, query)
	if query == "" then return true end
	return (tabName .. " " .. (featureKeywords[tabName] or "")):lower():find(query, 1, true) ~= nil
end

for i, name in ipairs(tabList) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, tabWidth, 0, 24)
	btn.Position = UDim2.new(0, 130 + (i - 1) * tabStride, 0, 30)
	btn.Text = name
	btn.TextColor3 = Color3.new(1,1,1)
	btn.BackgroundColor3 = (name == currentTab) and accentColor or Color3.fromRGB(35, 35, 40)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.Visible = false
	btn.Parent = frame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	tabBtns[name] = btn
	local cont = Instance.new("Frame")
	cont.Size = UDim2.new(1, -10, 1, -64)
	cont.Position = UDim2.new(0, 5, 0, 58)
	cont.BackgroundTransparency = 1
	cont.Visible = false
	cont.Parent = frame
	tabFrames[name] = cont
	btn.MouseButton1Click:Connect(function()
		switchTab(name)
	end)
end

searchBox = Instance.new("TextBox")
searchBox.Name = "FeatureSearch"
searchBox.Size = UDim2.new(0, 122, 0, 24)
searchBox.Position = UDim2.new(0, 5, 0, 30)
searchBox.PlaceholderText = "Search features..."
searchBox.Text = ""
searchBox.TextColor3 = Color3.new(1, 1, 1)
searchBox.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 10
searchBox.Parent = frame
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 4)

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local query = searchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
	local firstMatch
	for _, name in ipairs(tabList) do
		local matches = tabMatchesSearch(name, query)
		tabBtns[name].Visible = loadedTabs[name] and matches
		if matches and loadedTabs[name] and not firstMatch then firstMatch = name end
	end
	if firstMatch and query ~= "" then switchTab(firstMatch) end
end)

local accentIndex = table.find(accentNames, interfaceSettings.Accent) or 1
local function applyAccent(name)
	accentColor = accentPresets[name] or accentPresets.Green
	interfaceSettings.Accent = name
	title.TextColor3 = accentColor
	accentButton.Text = name
	for tabName, button in pairs(tabBtns) do
		button.BackgroundColor3 = tabName == currentTab and accentColor or Color3.fromRGB(35, 35, 40)
	end
	if loadingFill then loadingFill.BackgroundColor3 = accentColor end
end

accentButton.MouseButton1Click:Connect(function()
	accentIndex = accentIndex % #accentNames + 1
	applyAccent(accentNames[accentIndex])
end)
applyAccent(accentNames[accentIndex])

UT.saveInterfaceSettings = function()
	interfaceSettings.WindowSize = {frame.AbsoluteSize.X, frame.AbsoluteSize.Y}
	interfaceSettings.WindowPosition = {
		frame.Position.X.Scale, frame.Position.X.Offset,
		frame.Position.Y.Scale, frame.Position.Y.Offset,
	}
	local savedToEnvironment = pcall(function()
		settingsEnvironment.LuaToolkitInterfaceSettings = interfaceSettings
	end)
	local savedToFile = false
	if type(writefile) == "function" then
		savedToFile = pcall(function()
			writefile("LuaToolkitInterfaceSettings.json", HttpService:JSONEncode(interfaceSettings))
		end)
	end
	saveButton.Text = savedToFile and "Saved" or (savedToEnvironment and "Session only" or "Save failed")
	saveButton.TextColor3 = (savedToFile or savedToEnvironment)
		and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 120, 110)
	task.delay(1.2, function()
		if saveButton.Parent then
			saveButton.Text = "Save"
			saveButton.TextColor3 = Color3.new(1, 1, 1)
		end
	end)
end

saveButton.MouseButton1Click:Connect(UT.saveInterfaceSettings)

local waitingForOpenKey = false
keybindButton.Text = "Bind"
keybindButton.MouseButton1Click:Connect(function()
	waitingForOpenKey = true
	keybindButton.Text = "Press key"
end)
keybindButton.Text = interfaceSettings.OpenKey
local keybindConnection = UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if waitingForOpenKey then
		if input.KeyCode ~= Enum.KeyCode.Unknown then
			interfaceSettings.OpenKey = input.KeyCode.Name
			waitingForOpenKey = false
			keybindButton.Text = input.KeyCode.Name
		end
		return
	end
	if input.KeyCode.Name == interfaceSettings.OpenKey then
		frame.Visible = not frame.Visible
		if frame.Visible and minimized then
			minimized = false
			frame.Size = expandedSize
			minimizeButton.Text = "-"
		end
	end
end)

local loadingPanel = Instance.new("Frame")
loadingPanel.Size = UDim2.new(1, -10, 1, -64)
loadingPanel.Position = UDim2.new(0, 5, 0, 58)
loadingPanel.BackgroundColor3 = Color3.fromRGB(18, 18, 20)
loadingPanel.BorderSizePixel = 0
loadingPanel.ZIndex = 100
loadingPanel.Parent = frame

local loadingLabel = Instance.new("TextLabel")
loadingLabel.Size = UDim2.new(1, -24, 0, 36)
loadingLabel.Position = UDim2.new(0, 12, 0.5, -28)
loadingLabel.BackgroundTransparency = 1
loadingLabel.Text = "Preparing modules..."
loadingLabel.TextColor3 = Color3.fromRGB(225, 225, 225)
loadingLabel.Font = Enum.Font.GothamBold
loadingLabel.TextSize = 14
loadingLabel.ZIndex = 101
loadingLabel.Parent = loadingPanel

local loadingTrack = Instance.new("Frame")
loadingTrack.Size = UDim2.new(1, -48, 0, 8)
loadingTrack.Position = UDim2.new(0, 24, 0.5, 18)
loadingTrack.BackgroundColor3 = Color3.fromRGB(42, 42, 46)
loadingTrack.BorderSizePixel = 0
loadingTrack.ZIndex = 101
loadingTrack.Parent = loadingPanel
Instance.new("UICorner", loadingTrack).CornerRadius = UDim.new(0, 4)

loadingFill = Instance.new("Frame")
loadingFill.Size = UDim2.new(0, 0, 1, 0)
loadingFill.BackgroundColor3 = Color3.fromRGB(0, 200, 120)
loadingFill.BorderSizePixel = 0
loadingFill.ZIndex = 102
loadingFill.Parent = loadingTrack
Instance.new("UICorner", loadingFill).CornerRadius = UDim.new(0, 4)

UT.setLoadProgress = function(name, index, total)
	local tabName = tabForModule[name] or name
	loadingLabel.Text = "Loading " .. tabName .. " (" .. tostring(index) .. "/" .. tostring(total) .. ")..."
	loadingLabel.TextColor3 = Color3.fromRGB(225, 225, 225)
	loadingFill.Size = UDim2.new((index - 1) / total, 0, 1, 0)
	loadingPanel.Visible = true
end

UT.markModuleLoaded = function(name, index, total)
	local tabName = tabForModule[name]
	if tabName and tabBtns[tabName] then
		loadedTabs[tabName] = true
		local query = searchBox and searchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
		tabBtns[tabName].Visible = tabMatchesSearch(tabName, query)
		if not currentTab or not loadedTabs[currentTab] then
			currentTab = tabName
		end
		tabFrames[tabName].Visible = (tabName == currentTab)
	end
	loadingLabel.Text = "Loaded " .. (tabName or name)
	loadingFill.Size = UDim2.new(index / total, 0, 1, 0)
end

UT.failModuleLoad = function(name, err)
	loadingLabel.Text = "Failed loading " .. (tabForModule[name] or name) .. ": " .. tostring(err)
	loadingLabel.TextColor3 = Color3.fromRGB(255, 110, 100)
	loadingPanel.Visible = true
end

UT.finishModuleLoading = function()
	loadingPanel.Visible = false
	if loadedTabs[currentTab] then
		tabFrames[currentTab].Visible = true
	end
end

local function notify(t, m)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {Title = t, Text = m, Duration = 3})
	end)
end

UT.beginHeavyWork = function(label)
	if UT.lagDetected then return false end
	UT.cancelHeavyWork = false
	UT.activeHeavyWork = label or "Scan"
	UT.stopHeavyWork = function()
		UT.cancelHeavyWork = true
	end
	return true
end

UT.finishHeavyWork = function()
	UT.activeHeavyWork = nil
	UT.cancelHeavyWork = false
	UT.stopHeavyWork = nil
end

local lagFrameCount = 0
local recoveryFrameCount = 0
UT.lagWatchdogConn = RunService.Heartbeat:Connect(function(deltaTime)
	if deltaTime >= 0.4 then
		lagFrameCount = lagFrameCount + 1
		recoveryFrameCount = 0
		if lagFrameCount >= 2 and not UT.lagDetected then
			UT.lagDetected = true
			UT.cancelHeavyWork = true
			local stoppedWork = UT.activeHeavyWork or "heavy work"
			if UT.stopHeavyWork then pcall(UT.stopHeavyWork) end
			notify("Lag detected", stoppedWork .. " stopped. Wait for recovery, then rescan.")
		end
	else
		lagFrameCount = 0
		if UT.lagDetected then
			recoveryFrameCount = recoveryFrameCount + 1
			if recoveryFrameCount >= 20 then
				UT.lagDetected = false
				recoveryFrameCount = 0
			end
		end
	end
end)

local toggleRegistry = {}
local toggleSetters = {}

local function makeToggle(parent, text, y, callback, size, pos)
	local btn = Instance.new("TextButton")
	btn.Size = size or UDim2.new(1, 0, 0, 26)
	btn.Position = pos or UDim2.new(0, 0, 0, y)
	btn.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	local state = {enabled = false}
	local function setToggle(on)
		state.enabled = on
		btn.Text = text .. (on and ": ON" or ": OFF")
		btn.TextColor3 = on and Color3.fromRGB(80, 255, 80) or Color3.fromRGB(255, 80, 80)
	end
	toggleSetters[btn] = setToggle
	setToggle(false)
	btn.MouseButton1Click:Connect(function()
		setToggle(not state.enabled)
		callback(state.enabled)
	end)
	toggleRegistry[btn] = {state = state, callback = callback}
	UT.addTooltip(btn, "Toggle " .. text .. " on or off.")
	return btn
end

local function setButtonToggle(btn, on)
	local setter = toggleSetters[btn]
	if setter then
		setter(on)
	end
end

local function resetAllToggles()
	for btn, entry in pairs(toggleRegistry) do
		if entry.state.enabled then
			setButtonToggle(btn, false)
			pcall(entry.callback, false)
		end
	end
end

UT.setToggleState = function(btn, enabled)
	local entry = toggleRegistry[btn]
	if not entry then return end
	entry.state.enabled = enabled == true
	setButtonToggle(btn, entry.state.enabled)
end

UT.addTooltip = function(instance, text)
	if not instance then return end
	local tooltip = instance:FindFirstChild("TooltipLabel")
	if tooltip then tooltip:Destroy() end
	local label = Instance.new("TextLabel")
	label.Name = "TooltipLabel"
	label.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	label.BorderSizePixel = 0
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.Gotham
	label.TextSize = 9
	label.Text = tostring(text)
	label.TextWrapped = true
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.new(0, 180, 0, 0)
	label.Visible = false
	label.ZIndex = 500
	label.Parent = frame
	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 6)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(100, 100, 110)
	stroke.Thickness = 1
	stroke.Parent = label
	local function refreshTip()
		if not label.Parent then return end
		local posX = instance.AbsolutePosition.X + instance.AbsoluteSize.X + 12
		local posY = instance.AbsolutePosition.Y
		local maxX = frame.AbsoluteSize.X - label.AbsoluteSize.X - 12
		local maxY = frame.AbsoluteSize.Y - label.AbsoluteSize.Y - 12
		label.Position = UDim2.new(0, math.clamp(posX, 12, math.max(12, maxX)), 0, math.clamp(posY, 12, math.max(12, maxY)))
	end
	instance.MouseEnter:Connect(function()
		refreshTip()
		label.Visible = true
	end)
	instance.MouseMoved:Connect(function()
		if label.Visible then refreshTip() end
	end)
	instance.MouseLeave:Connect(function()
		label.Visible = false
	end)
	return label
end

UT.addTooltip(searchBox, "Search by tab or feature keyword, like Move, ESP, or Map.")

-- ============================================
-- REUSABLE DROPDOWN COMPONENT
-- Usage: makeDropdown(parent, label, options, default, callback, size, pos)
-- ============================================
local function makeDropdown(parent, label, options, default, callback, size, pos)
	local container = Instance.new("Frame")
	container.Size = size or UDim2.new(1, 0, 0, 22)
	container.Position = pos or UDim2.new(0, 0, 0, 0)
	container.BackgroundTransparency = 1
	container.ZIndex = 50
	container.Parent = parent

	local header = Instance.new("TextButton")
	header.Size = UDim2.new(1, 0, 0, 22)
	header.Position = UDim2.new(0, 0, 0, 0)
	header.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
	header.TextColor3 = Color3.new(1, 1, 1)
	header.Font = Enum.Font.GothamBold
	header.TextSize = 11
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.ZIndex = 51
	header.Parent = container
	Instance.new("UICorner", header).CornerRadius = UDim.new(0, 4)

	local headerPad = Instance.new("UIPadding")
	headerPad.PaddingLeft = UDim.new(0, 6)
	headerPad.Parent = header

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 16, 1, 0)
	arrow.Position = UDim2.new(1, -18, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = "v"
	arrow.TextColor3 = Color3.fromRGB(180, 180, 180)
	arrow.Font = Enum.Font.GothamBold
	arrow.TextSize = 10
	arrow.ZIndex = 52
	arrow.Parent = header

	local list = Instance.new("Frame")
	list.Size = UDim2.new(1, 0, 0, 0)
	list.Position = UDim2.new(0, 0, 0, 24)
	list.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	list.BorderSizePixel = 0
	list.Visible = false
	list.ZIndex = 53
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.Parent = container
	Instance.new("UICorner", list).CornerRadius = UDim.new(0, 4)

	local listStroke = Instance.new("UIStroke")
	listStroke.Color = Color3.fromRGB(60, 60, 70)
	listStroke.Thickness = 1
	listStroke.Parent = list

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 1)
	listLayout.Parent = list

	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 2)
	listPad.PaddingBottom = UDim.new(0, 2)
	listPad.PaddingLeft = UDim.new(0, 2)
	listPad.PaddingRight = UDim.new(0, 2)
	listPad.Parent = list

	local selected = default
	local open = false

	local function refreshHeader()
		header.Text = label .. ": " .. tostring(selected) .. "  "
	end
	refreshHeader()

	local function setOpen(state)
		open = state
		list.Visible = open
		arrow.Text = open and "^" or "v"
	end

	for _, opt in ipairs(options) do
		local optBtn = Instance.new("TextButton")
		optBtn.Size = UDim2.new(1, -4, 0, 20)
		optBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
		optBtn.TextColor3 = Color3.new(1, 1, 1)
		optBtn.Font = Enum.Font.Gotham
		optBtn.TextSize = 10
		optBtn.Text = tostring(opt)
		optBtn.ZIndex = 54
		optBtn.Parent = list
		Instance.new("UICorner", optBtn).CornerRadius = UDim.new(0, 3)
		optBtn.MouseButton1Click:Connect(function()
			selected = opt
			refreshHeader()
			setOpen(false)
			pcall(callback, opt)
		end)
	end

	header.MouseButton1Click:Connect(function()
		setOpen(not open)
	end)

	return container, function() return selected end, setOpen
end

-- ============================================
-- MAIN CATEGORY DROPDOWN (top-right of window)
-- Synced with the tab buttons - picking one updates the other
-- ============================================
local ddOk, ddErr = pcall(function()
	categoryDropdown = makeDropdown(frame, "Category", tabList, currentTab, function(name)
		switchTab(name)
	end, UDim2.new(0, 132, 0, 22), UDim2.new(1, -166, 0, 3))
end)
if categoryDropdown then categoryDropdown.Visible = false end
if not ddOk then
	notify("Dropdown Error", tostring(ddErr))
end


-- ============================================
-- SHARED ENTITY/ITEM HELPERS (used by Items, Entities, Map tabs)
-- ============================================
local function isInChar(obj)
	if not obj or not obj.Parent then return false end
	local p = obj.Parent
	if p:FindFirstChildOfClass("Humanoid") and p:FindFirstChild("HumanoidRootPart") then return true end
	return false
end

local function isPlayerModel(obj)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character == obj then return true end
	end
	return false
end

local function isPlayerRelated(obj)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and (obj:IsDescendantOf(p.Character) or obj == p.Character) then
			return true
		end
	end
	return false
end

local function getEntityPrimaryPart(model)
	if not model then return nil end
	if model:IsA("BasePart") then return model end
	local primary = model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Hitbox")
		or model:FindFirstChild("Hurtbox")
		or model:FindFirstChild("RootPart")
		or model:FindFirstChild("Root")
	if primary and primary:IsA("BasePart") then return primary end
	return model:FindFirstChildWhichIsA("BasePart")
end

-- ============================================
-- EXPORTS (tab files access these through UT)
-- ============================================
UT.Players = Players
UT.RunService = RunService
UT.UserInputService = UserInputService
UT.Lighting = Lighting
UT.TeleportService = TeleportService
UT.HttpService = HttpService
UT.TweenService = TweenService
UT.PhysicsService = PhysicsService
UT.player = player
UT.camera = camera
UT.gui = gui
UT.minimizeButton = minimizeButton
UT.updateButton = updateButton
UT.closeButton = x
UT.frame = frame
UT.tabFrames = tabFrames
UT.tabBtns = tabBtns
UT.tabList = tabList
UT.tabColors = tabColors
UT.drawingSupported = drawingSupported
UT.notify = notify
UT.makeToggle = makeToggle
UT.setButtonToggle = setButtonToggle
UT.makeDropdown = makeDropdown
UT.resetAllToggles = resetAllToggles
UT.switchTab = switchTab
UT.lagYield = lagYield
UT.llYieldStep = llYieldStep
UT.llBtnStep = llBtnStep
UT.llCap = llCap
UT.forEachDescendant = forEachDescendant
UT.isInChar = isInChar
UT.isPlayerModel = isPlayerModel
UT.isPlayerRelated = isPlayerRelated
UT.getEntityPrimaryPart = getEntityPrimaryPart

UT.safeTeleportTo = function(destination)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return false, "Character is not ready" end
	local position = typeof(destination) == "CFrame" and destination.Position or destination
	if typeof(position) ~= "Vector3" then return false, "Invalid destination" end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character}
	params.IgnoreWater = true
	params.RespectCanCollide = true
	local hit = workspace:Raycast(position + Vector3.new(0, 8, 0), Vector3.new(0, -56, 0), params)
	if not hit or hit.Position.Y < position.Y - 24 then
		return false, "No nearby floor; teleport canceled"
	end
	local safePosition = Vector3.new(position.X, hit.Position.Y + 3, position.Z)
	local yaw = math.rad(root.Orientation.Y)
	character:PivotTo(CFrame.new(safePosition) * CFrame.Angles(0, yaw, 0))
	return true
end

UT.cleanupCore = function()
	if keybindConnection then keybindConnection:Disconnect() end
	if resizeInputChangedConnection then resizeInputChangedConnection:Disconnect() end
	if resizeInputEndedConnection then resizeInputEndedConnection:Disconnect() end
	if UT.lagWatchdogConn then UT.lagWatchdogConn:Disconnect() end
end
-- ============================================
-- SHARED ENTITY/ITEM HELPERS (used by Items, Entities, Map tabs)
-- ============================================
local function isInChar(obj)
	if not obj or not obj.Parent then return false end
	local p = obj.Parent
	if p:FindFirstChildOfClass("Humanoid") and p:FindFirstChild("HumanoidRootPart") then return true end
	return false
end

local function isPlayerModel(obj)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character == obj then return true end
	end
	return false
end

local function isPlayerRelated(obj)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and (obj:IsDescendantOf(p.Character) or obj == p.Character) then
			return true
		end
	end
	return false
end

local function getEntityPrimaryPart(model)
	if not model then return nil end
	if model:IsA("BasePart") then return model end
	local primary = model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Hitbox")
		or model:FindFirstChild("Hurtbox")
		or model:FindFirstChild("RootPart")
		or model:FindFirstChild("Root")
	if primary and primary:IsA("BasePart") then return primary end
	return model:FindFirstChildWhichIsA("BasePart")
end

-- ============================================
-- EXPORTS (tab files access these through UT)
-- ============================================
UT.Players = Players
UT.RunService = RunService
UT.UserInputService = UserInputService
UT.Lighting = Lighting
UT.TeleportService = TeleportService
UT.HttpService = HttpService
UT.TweenService = TweenService
UT.PhysicsService = PhysicsService
UT.player = player
UT.camera = camera
UT.gui = gui
UT.minimizeButton = minimizeButton
UT.updateButton = updateButton
UT.closeButton = x
UT.frame = frame
UT.tabFrames = tabFrames
UT.tabBtns = tabBtns
UT.tabList = tabList
UT.tabColors = tabColors
UT.drawingSupported = drawingSupported
UT.notify = notify
UT.makeToggle = makeToggle
UT.setButtonToggle = setButtonToggle
UT.makeDropdown = makeDropdown
UT.resetAllToggles = resetAllToggles
UT.switchTab = switchTab
UT.lagYield = lagYield
UT.llYieldStep = llYieldStep
UT.llBtnStep = llBtnStep
UT.llCap = llCap
UT.isInChar = isInChar
UT.isPlayerModel = isPlayerModel
UT.isPlayerRelated = isPlayerRelated
UT.getEntityPrimaryPart = getEntityPrimaryPart

local function isPlayerModel(obj)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character == obj then return true end
	end
	return false
end

local function isPlayerRelated(obj)
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and (obj:IsDescendantOf(p.Character) or obj == p.Character) then
			return true
		end
	end
	return false
end

local function getEntityPrimaryPart(model)
	if not model then return nil end
	if model:IsA("BasePart") then return model end
	local primary = model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Hitbox")
		or model:FindFirstChild("Hurtbox")
		or model:FindFirstChild("RootPart")
		or model:FindFirstChild("Root")
	if primary and primary:IsA("BasePart") then return primary end
	return model:FindFirstChildWhichIsA("BasePart")
end

-- ============================================
-- EXPORTS (tab files access these through UT)
-- ============================================
UT.Players = Players
UT.RunService = RunService
UT.UserInputService = UserInputService
UT.Lighting = Lighting
UT.TeleportService = TeleportService
UT.HttpService = HttpService
UT.TweenService = TweenService
UT.PhysicsService = PhysicsService
UT.player = player
UT.camera = camera
UT.gui = gui
UT.minimizeButton = minimizeButton
UT.updateButton = updateButton
UT.closeButton = x
UT.frame = frame
UT.tabFrames = tabFrames
UT.tabBtns = tabBtns
UT.tabList = tabList
UT.tabColors = tabColors
UT.drawingSupported = drawingSupported
UT.notify = notify
UT.makeToggle = makeToggle
UT.setButtonToggle = setButtonToggle
UT.makeDropdown = makeDropdown
UT.resetAllToggles = resetAllToggles
UT.switchTab = switchTab
UT.lagYield = lagYield
UT.llYieldStep = llYieldStep
UT.llBtnStep = llBtnStep
UT.llCap = llCap
UT.isInChar = isInChar
UT.isPlayerModel = isPlayerModel
UT.isPlayerRelated = isPlayerRelated
UT.getEntityPrimaryPart = getEntityPrimaryPart
