-- ============================================================
-- tab_teleports.lua - saved checkpoints and sensor teleporting
-- ============================================================
local UT = ...
local Players = UT.Players
local CollectionService = game:GetService("CollectionService")
local player = UT.player
local notify = UT.notify
local frame = UT.tabFrames.Teleports

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 20)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Checkpoints & Sensors"
title.TextColor3 = Color3.fromRGB(130, 155, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local nameBox = Instance.new("TextBox")
nameBox.Size = UDim2.new(0, 220, 0, 24)
nameBox.Position = UDim2.new(0, 0, 0, 24)
nameBox.PlaceholderText = "Checkpoint name"
nameBox.Text = ""
nameBox.TextColor3 = Color3.new(1, 1, 1)
nameBox.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
nameBox.Font = Enum.Font.Gotham
nameBox.TextSize = 11
nameBox.Parent = frame
Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 4)

local saveButton = Instance.new("TextButton")
saveButton.Size = UDim2.new(0, 120, 0, 24)
saveButton.Position = UDim2.new(0, 228, 0, 24)
saveButton.Text = "Save Current"
saveButton.TextColor3 = Color3.new(1, 1, 1)
saveButton.BackgroundColor3 = Color3.fromRGB(45, 95, 70)
saveButton.Font = Enum.Font.GothamBold
saveButton.TextSize = 10
saveButton.Parent = frame
Instance.new("UICorner", saveButton).CornerRadius = UDim.new(0, 4)

local scanButton = Instance.new("TextButton")
scanButton.Size = UDim2.new(0, 120, 0, 24)
scanButton.Position = UDim2.new(0, 356, 0, 24)
scanButton.Text = "Scan Sensors"
scanButton.TextColor3 = Color3.new(1, 1, 1)
scanButton.BackgroundColor3 = Color3.fromRGB(70, 80, 150)
scanButton.Font = Enum.Font.GothamBold
scanButton.TextSize = 10
scanButton.Parent = frame
Instance.new("UICorner", scanButton).CornerRadius = UDim.new(0, 4)

local clearButton = Instance.new("TextButton")
clearButton.Size = UDim2.new(0, 88, 0, 24)
clearButton.Position = UDim2.new(0, 484, 0, 24)
clearButton.Text = "Clear Saved"
clearButton.TextColor3 = Color3.new(1, 1, 1)
clearButton.BackgroundColor3 = Color3.fromRGB(120, 55, 55)
clearButton.Font = Enum.Font.GothamBold
clearButton.TextSize = 10
clearButton.Parent = frame
Instance.new("UICorner", clearButton).CornerRadius = UDim.new(0, 4)

local previousButton = Instance.new("TextButton")
previousButton.Size = UDim2.new(0, 58, 0, 24)
previousButton.Position = UDim2.new(1, -122, 0, 24)
previousButton.Text = "Previous"
previousButton.TextColor3 = Color3.new(1, 1, 1)
previousButton.BackgroundColor3 = Color3.fromRGB(70, 70, 90)
previousButton.Font = Enum.Font.GothamBold
previousButton.TextSize = 9
previousButton.Parent = frame
Instance.new("UICorner", previousButton).CornerRadius = UDim.new(0, 4)

local nextButton = Instance.new("TextButton")
nextButton.Size = UDim2.new(0, 58, 0, 24)
nextButton.Position = UDim2.new(1, -58, 0, 24)
nextButton.Text = "Next"
nextButton.TextColor3 = Color3.new(1, 1, 1)
nextButton.BackgroundColor3 = Color3.fromRGB(45, 120, 85)
nextButton.Font = Enum.Font.GothamBold
nextButton.TextSize = 9
nextButton.Parent = frame
Instance.new("UICorner", nextButton).CornerRadius = UDim.new(0, 4)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 18)
status.Position = UDim2.new(0, 0, 0, 52)
status.BackgroundTransparency = 1
status.Text = "Save a position or scan for checkpoints and sensors"
status.TextColor3 = Color3.fromRGB(180, 180, 188)
status.Font = Enum.Font.Gotham
status.TextSize = 10
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = frame

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 1, -74)
scroll.Position = UDim2.new(0, 0, 0, 74)
scroll.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = frame
Instance.new("UICorner", scroll).CornerRadius = UDim.new(0, 4)

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 3)
layout.Parent = scroll

local savedCheckpoints = {}
local rows = {}
local currentStageIndex = 1

local function getStageNumber(entry)
	if entry.stageNumber then return entry.stageNumber end
	local text = entry.name:lower()
	local number = text:match("stage%s*[_%-]?%s*(%d+)")
		or text:match("checkpoint%s*[_%-]?%s*(%d+)")
		or text:match("check%s*[_%-]?%s*(%d+)")
		or text:match("level%s*[_%-]?%s*(%d+)")
		or text:match("^(%d+)")
	return tonumber(number)
end

local function sortStages()
	table.sort(savedCheckpoints, function(a, b)
		local aStage = getStageNumber(a)
		local bStage = getStageNumber(b)
		if aStage and bStage and aStage ~= bStage then return aStage < bStage end
		if aStage and not bStage then return true end
		if bStage and not aStage then return false end
		local aDistance = math.huge
		local bDistance = math.huge
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			aDistance = (a.cframe.Position - root.Position).Magnitude
			bDistance = (b.cframe.Position - root.Position).Magnitude
		end
		if aDistance ~= bDistance then return aDistance < bDistance end
		return a.name:lower() < b.name:lower()
	end)
end

local function refreshRows()
	for _, row in ipairs(rows) do
		if row and row.Parent then row:Destroy() end
	end
	rows = {}

	for index, entry in ipairs(savedCheckpoints) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 36)
		row.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
		row.BorderSizePixel = 0
		row.Parent = scroll
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -238, 1, 0)
		label.Position = UDim2.new(0, 8, 0, 0)
		label.BackgroundTransparency = 1
		label.Text = string.format("%d. %s", index, entry.name)
		label.TextColor3 = Color3.fromRGB(225, 225, 232)
		label.Font = Enum.Font.Gotham
		label.TextSize = 10
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = row

		local tpButton = Instance.new("TextButton")
		tpButton.Size = UDim2.new(0, 90, 0, 24)
		tpButton.Position = UDim2.new(1, -98, 0.5, -12)
		tpButton.Text = "Teleport"
		tpButton.TextColor3 = Color3.new(1, 1, 1)
		tpButton.BackgroundColor3 = Color3.fromRGB(45, 120, 85)
		tpButton.Font = Enum.Font.GothamBold
		tpButton.TextSize = 9
		tpButton.Parent = row
		Instance.new("UICorner", tpButton).CornerRadius = UDim.new(0, 4)

		tpButton.MouseButton1Click:Connect(function()
			local ok, reason = UT.safeTeleportTo(entry.cframe)
			notify("Teleport", ok and ("Teleported to " .. entry.name) or reason)
			if getStageNumber(entry) then currentStageIndex = getStageNumber(entry) or currentStageIndex end
		end)

		local deleteButton = Instance.new("TextButton")
		deleteButton.Size = UDim2.new(0, 56, 0, 24)
		deleteButton.Position = UDim2.new(1, -174, 0.5, -12)
		deleteButton.Text = "Delete"
		deleteButton.TextColor3 = Color3.new(1, 1, 1)
		deleteButton.BackgroundColor3 = Color3.fromRGB(120, 55, 55)
		deleteButton.Font = Enum.Font.GothamBold
		deleteButton.TextSize = 9
		deleteButton.Parent = row
		Instance.new("UICorner", deleteButton).CornerRadius = UDim.new(0, 4)

		deleteButton.MouseButton1Click:Connect(function()
			table.remove(savedCheckpoints, index)
			refreshRows()
		end)

		table.insert(rows, row)
	end

	status.Text = #savedCheckpoints == 0
		and "No checkpoints or sensors saved"
		or (#savedCheckpoints .. " checkpoint(s) available")
end

local function saveCheckpoint(name, cframe, stageNumber)
	local cleanName = tostring(name):gsub("^%s+", ""):gsub("%s+$", "")
	if cleanName == "" then cleanName = "Checkpoint " .. (#savedCheckpoints + 1) end
	table.insert(savedCheckpoints, {name = cleanName, cframe = cframe, stageNumber = stageNumber})
	refreshRows()
end

saveButton.MouseButton1Click:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		notify("Checkpoint", "Character is not ready")
		return
	end
	saveCheckpoint(nameBox.Text, root.CFrame)
	nameBox.Text = ""
	notify("Checkpoint", "Current position saved")
end)

clearButton.MouseButton1Click:Connect(function()
	savedCheckpoints = {}
	refreshRows()
	notify("Checkpoint", "Saved checkpoints cleared")
end)

local function hasCheckpointName(instance)
	if not instance then return false end
	local lowerName = instance.Name:lower()
	local keywords = {"checkpoint", "check point", "stage", "level", "sensor", "teleporter", "portal", "spawn", "finish", "goal"}
	for _, keyword in ipairs(keywords) do
		if lowerName:find(keyword, 1, true) then return true end
	end
	for _, tag in ipairs(CollectionService:GetTags(instance)) do
		local lowerTag = tag:lower()
		if lowerTag:find("checkpoint", 1, true)
			or lowerTag:find("sensor", 1, true)
			or lowerTag:find("teleport", 1, true)
			or lowerTag:find("portal", 1, true) then
			return true
		end
	end
	return false
end

local function getInstanceStageNumber(instance)
	local current = instance
	while current and current ~= workspace do
		for _, text in ipairs({current.Name}) do
			local number = text:lower():match("stage%s*[_%-]?%s*(%d+)")
				or text:lower():match("checkpoint%s*[_%-]?%s*(%d+)")
				or text:lower():match("level%s*[_%-]?%s*(%d+)")
				or text:lower():match("^(%d+)")
			if number then return tonumber(number) end
		end
		current = current.Parent
	end
	return nil
end

local function findNearestStageIndex()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or #savedCheckpoints == 0 then return nil end
	local nearestIndex
	local nearestDistance = math.huge
	for index, entry in ipairs(savedCheckpoints) do
		local distance = (entry.cframe.Position - root.Position).Magnitude
		if distance < nearestDistance then
			nearestDistance = distance
			nearestIndex = index
		end
	end
	return nearestIndex
end

local function teleportToStage(offset)
	if #savedCheckpoints == 0 then
		notify("Teleport", "Scan for stages or save a checkpoint first")
		return
	end
	sortStages()
	local nearestIndex = findNearestStageIndex()
	local targetIndex = nearestIndex and nearestIndex + offset or (offset > 0 and 1 or #savedCheckpoints)
	targetIndex = math.clamp(targetIndex, 1, #savedCheckpoints)
	local entry = savedCheckpoints[targetIndex]
	local ok, reason = UT.safeTeleportTo(entry.cframe)
	notify("Teleport", ok and ("Teleported to " .. entry.name) or reason)
	local stageNumber = getStageNumber(entry)
	if stageNumber then currentStageIndex = stageNumber end
end

previousButton.MouseButton1Click:Connect(function()
	teleportToStage(-1)
end)

nextButton.MouseButton1Click:Connect(function()
	teleportToStage(1)
end)

scanButton.MouseButton1Click:Connect(function()
	status.Text = "Scanning for checkpoints and sensors..."
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local found = {}
	local seen = {}

	for _, instance in ipairs(workspace:GetDescendants()) do
		if UT.cancelHeavyWork then break end
		local candidate = instance
		if instance:IsA("ProximityPrompt") or instance:IsA("ClickDetector") then
			candidate = instance.Parent
		end
		if candidate and not seen[candidate] and hasCheckpointName(candidate) then
			local primary = UT.getEntityPrimaryPart(candidate)
			if primary and primary:IsA("BasePart") then
				if not root or (primary.Position - root.Position).Magnitude <= 1000 then
					seen[candidate] = true
					table.insert(found, {
						name = candidate.Name,
						cframe = primary.CFrame,
						stageNumber = getInstanceStageNumber(candidate),
					})
				end
			end
		end
	end

	if #found == 0 then
		status.Text = "No checkpoints or sensors found nearby"
		notify("Teleport", "No checkpoints or sensors found")
		return
	end

	for _, entry in ipairs(found) do
		local duplicate = false
		for _, existing in ipairs(savedCheckpoints) do
			if existing.name == entry.name and existing.cframe.Position == entry.cframe.Position then
				duplicate = true
				break
			end
		end
		if not duplicate then saveCheckpoint(entry.name, entry.cframe, entry.stageNumber) end
	end
	sortStages()
	refreshRows()

	status.Text = #found .. " sensor(s) found; saved checkpoints refreshed"
	notify("Teleport", "Found " .. #found .. " checkpoints or sensors")
end)

refreshRows()
