local Selection = game:GetService("Selection")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local toolbar = plugin:CreateToolbar("Particle Converter")
local button = toolbar:CreateButton("Particle Tools", "Convert and test particles", "rbxasset://textures/explosion.png")

local mainWidget = nil
local selectedObject = nil
local currentMode = "Converter"

--#region Utility Functions

local function indexToSuffix(index: number): string
	if index == 1 then
		return ""
	else
		return string.char(96 + index)
	end
end

local function getRaycastPosition(): Vector3?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end

	local viewportSize = camera.ViewportSize
	local screenCenter = Vector2.new(viewportSize.X / 2, viewportSize.Y / 2)
	local unitRay = camera:ScreenPointToRay(screenCenter.X, screenCenter.Y)

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = {}

	local raycastResult = workspace:Raycast(unitRay.Origin, unitRay.Direction * 1000, raycastParams)

	if raycastResult then
		return raycastResult.Position + Vector3.new(0, 1, 0)
	else
		return unitRay.Origin + unitRay.Direction * 50 + Vector3.new(0, 1, 0)
	end
end

local function isInReplicatedStorage(obj: Instance): boolean
	local current = obj
	while current do
		if current == ReplicatedStorage then
			return true
		end
		current = current.Parent
	end
	return false
end

--#endregion

--#region Test Functions

local function parseName(name: string): { amount: number, delay: number }?
	local amount, delay = name:match("^Emit_(%d+)[a-z]*_Delay_([%d%.]+)$")
	if amount and delay then
		return { amount = tonumber(amount), delay = tonumber(delay) }
	end

	local amountOnly = name:match("^Emit_(%d+)[a-z]*$")
	if amountOnly then
		return { amount = tonumber(amountOnly), delay = 0 }
	end

	return nil
end

local function emitEmitter(emitter: ParticleEmitter)
	local params = parseName(emitter.Name)
	local amount = if params then params.amount else math.max(1, math.round(emitter.Rate))
	local delay = if params then params.delay else 0

	if delay > 0 then
		task.delay(delay, function()
			emitter:Emit(amount)
		end)
	else
		emitter:Emit(amount)
	end
end

local function emitAttachment(attachment: Attachment)
	local params = parseName(attachment.Name)
	for _, emitter in attachment:GetChildren() do
		if emitter:IsA("ParticleEmitter") then
			local amount = if params then params.amount else math.max(1, math.round(emitter.Rate))
			local delay = if params then params.delay else 0

			if delay > 0 then
				task.delay(delay, function()
					emitter:Emit(amount)
				end)
			else
				emitter:Emit(amount)
			end
		end
	end
end

local function testEmitAll(object: Instance)
	local targetObject = object

	if isInReplicatedStorage(object) then
		local position = getRaycastPosition()
		if not position then
			return
		end

		local clonedObject = object:Clone()

		if clonedObject:IsA("Model") then
			clonedObject:PivotTo(CFrame.new(position))
		elseif clonedObject:IsA("BasePart") then
			clonedObject.CFrame = CFrame.new(position)
		elseif clonedObject:IsA("Attachment") then
			-- Place attachment at screen center
			local tempPart = Instance.new("Part")
			tempPart.Anchored = true
			tempPart.CanCollide = false
			tempPart.Transparency = 1
			tempPart.Size = Vector3.new(1, 1, 1)
			tempPart.CFrame = CFrame.new(position)
			clonedObject.Parent = tempPart
			clonedObject = tempPart
		end

		local vfxFolder = workspace:FindFirstChild("VFX")
		if not vfxFolder then
			vfxFolder = Instance.new("Folder")
			vfxFolder.Name = "VFX"
			vfxFolder.Parent = workspace
		end

		clonedObject.Parent = vfxFolder
		targetObject = clonedObject
	end

	-- Single ParticleEmitter selected
	if targetObject:IsA("ParticleEmitter") then
		emitEmitter(targetObject)
		return
	end

	-- Single Attachment selected
	if targetObject:IsA("Attachment") then
		emitAttachment(targetObject)
		Selection:Set({ targetObject })
		return
	end

	-- BasePart or Model: traverse all descendants
	for _, child in targetObject:GetDescendants() do
		if child:IsA("Attachment") then
			emitAttachment(child)
		elseif child:IsA("ParticleEmitter") and not child.Parent:IsA("Attachment") then
			emitEmitter(child)
		end
	end

	Selection:Set({ targetObject })
end

--#endregion

--#region Theme

local THEME_COLORS = {
	Background = Color3.fromRGB(25, 26, 31),
	Border = Color3.fromRGB(53, 55, 65),
	Text = Color3.fromRGB(196, 198, 204),
	TextBright = Color3.fromRGB(255, 255, 255),
	Accent = Color3.fromRGB(0, 162, 255),
	AccentHover = Color3.fromRGB(40, 180, 255),
	Success = Color3.fromRGB(0, 200, 100),
	SuccessHover = Color3.fromRGB(0, 220, 115),
	TabInactive = Color3.fromRGB(35, 37, 42),
	TabHover = Color3.fromRGB(50, 52, 60),
}

--#endregion

--#region UI Creation

local function createMainWidget()
	local widgetInfo = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Left, false, false, 320, 200, 280, 180)

	mainWidget = plugin:CreateDockWidgetPluginGui("ParticleTools_Main", widgetInfo)
	mainWidget.Title = "Particle Tools"

	local mainFrame = Instance.new("Frame")
	mainFrame.Size = UDim2.new(1, 0, 1, 0)
	mainFrame.BackgroundColor3 = THEME_COLORS.Background
	mainFrame.BorderSizePixel = 0
	mainFrame.Parent = mainWidget

	local tabFrame = Instance.new("Frame")
	tabFrame.Size = UDim2.new(1, 0, 0, 28)
	tabFrame.Position = UDim2.new(0, 0, 0, 0)
	tabFrame.BackgroundColor3 = THEME_COLORS.Background
	tabFrame.BorderSizePixel = 0
	tabFrame.Parent = mainFrame

	local tabBorder = Instance.new("Frame")
	tabBorder.Size = UDim2.new(1, 0, 0, 1)
	tabBorder.Position = UDim2.new(0, 0, 1, -1)
	tabBorder.BackgroundColor3 = THEME_COLORS.Border
	tabBorder.BorderSizePixel = 0
	tabBorder.Parent = tabFrame

	local converterTab = Instance.new("TextButton")
	converterTab.Size = UDim2.new(0.5, -1, 1, -1)
	converterTab.Position = UDim2.new(0, 0, 0, 0)
	converterTab.Text = "Converter"
	converterTab.TextColor3 = THEME_COLORS.TextBright
	converterTab.BackgroundColor3 = THEME_COLORS.Accent
	converterTab.Font = Enum.Font.SourceSansBold
	converterTab.TextSize = 14
	converterTab.BorderSizePixel = 0
	converterTab.AutoButtonColor = false
	converterTab.Name = "ConverterTab"
	converterTab.Parent = tabFrame

	local testerTab = Instance.new("TextButton")
	testerTab.Size = UDim2.new(0.5, -1, 1, -1)
	testerTab.Position = UDim2.new(0.5, 1, 0, 0)
	testerTab.Text = "Tester"
	testerTab.TextColor3 = THEME_COLORS.Text
	testerTab.BackgroundColor3 = THEME_COLORS.TabInactive
	testerTab.Font = Enum.Font.SourceSansBold
	testerTab.TextSize = 14
	testerTab.BorderSizePixel = 0
	testerTab.AutoButtonColor = false
	testerTab.Name = "TesterTab"
	testerTab.Parent = tabFrame

	-- Converter Content
	local converterContent = Instance.new("Frame")
	converterContent.Size = UDim2.new(1, 0, 1, -28)
	converterContent.Position = UDim2.new(0, 0, 0, 28)
	converterContent.BackgroundTransparency = 1
	converterContent.Name = "ConverterContent"
	converterContent.Visible = true
	converterContent.Parent = mainFrame

	local converterPadding = Instance.new("UIPadding")
	converterPadding.PaddingLeft = UDim.new(0, 10)
	converterPadding.PaddingRight = UDim.new(0, 10)
	converterPadding.PaddingTop = UDim.new(0, 8)
	converterPadding.PaddingBottom = UDim.new(0, 8)
	converterPadding.Parent = converterContent

	local converterLayout = Instance.new("UIListLayout")
	converterLayout.SortOrder = Enum.SortOrder.LayoutOrder
	converterLayout.Padding = UDim.new(0, 6)
	converterLayout.Parent = converterContent

	local converterObjectLabel = Instance.new("TextLabel")
	converterObjectLabel.Size = UDim2.new(1, 0, 0, 20)
	converterObjectLabel.Text = "No object selected"
	converterObjectLabel.TextColor3 = THEME_COLORS.Text
	converterObjectLabel.BackgroundTransparency = 1
	converterObjectLabel.Font = Enum.Font.SourceSans
	converterObjectLabel.TextSize = 14
	converterObjectLabel.TextXAlignment = Enum.TextXAlignment.Left
	converterObjectLabel.LayoutOrder = 1
	converterObjectLabel.Name = "ConverterObjectLabel"
	converterObjectLabel.Parent = converterContent

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0, 16)
	nameLabel.Text = "Output name:"
	nameLabel.TextColor3 = THEME_COLORS.TextBright
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.SourceSans
	nameLabel.TextSize = 12
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.LayoutOrder = 2
	nameLabel.Parent = converterContent

	local nameTextBox = Instance.new("TextBox")
	nameTextBox.Size = UDim2.new(1, 0, 0, 26)
	nameTextBox.Text = ""
	nameTextBox.PlaceholderText = "Enter name..."
	nameTextBox.TextColor3 = THEME_COLORS.TextBright
	nameTextBox.BackgroundColor3 = THEME_COLORS.TabInactive
	nameTextBox.Font = Enum.Font.SourceSans
	nameTextBox.TextSize = 13
	nameTextBox.BorderSizePixel = 1
	nameTextBox.BorderColor3 = THEME_COLORS.Border
	nameTextBox.ClearTextOnFocus = false
	nameTextBox.LayoutOrder = 3
	nameTextBox.Name = "NameTextBox"
	nameTextBox.Parent = converterContent
	Instance.new("UICorner", nameTextBox).CornerRadius = UDim.new(0.1, 0)
	local nameBoxPadding = Instance.new("UIPadding")
	nameBoxPadding.PaddingLeft = UDim.new(0, 6)
	nameBoxPadding.PaddingRight = UDim.new(0, 6)
	nameBoxPadding.Parent = nameTextBox

	local converterButton = Instance.new("TextButton")
	converterButton.Size = UDim2.new(1, 0, 0, 32)
	converterButton.Text = "CONVERT"
	converterButton.TextColor3 = THEME_COLORS.TextBright
	converterButton.BackgroundColor3 = THEME_COLORS.Accent
	converterButton.Font = Enum.Font.SourceSansBold
	converterButton.TextSize = 14
	converterButton.BorderSizePixel = 0
	converterButton.AutoButtonColor = false
	converterButton.Visible = false
	converterButton.LayoutOrder = 4
	converterButton.Name = "ConverterButton"
	converterButton.Parent = converterContent
	Instance.new("UICorner", converterButton).CornerRadius = UDim.new(0.1, 0)

	-- Tester Content
	local testerContent = Instance.new("Frame")
	testerContent.Size = UDim2.new(1, 0, 1, -28)
	testerContent.Position = UDim2.new(0, 0, 0, 28)
	testerContent.BackgroundTransparency = 1
	testerContent.Name = "TesterContent"
	testerContent.Visible = false
	testerContent.Parent = mainFrame

	local testerPadding = Instance.new("UIPadding")
	testerPadding.PaddingLeft = UDim.new(0, 10)
	testerPadding.PaddingRight = UDim.new(0, 10)
	testerPadding.PaddingTop = UDim.new(0, 8)
	testerPadding.PaddingBottom = UDim.new(0, 8)
	testerPadding.Parent = testerContent

	local testerLayout = Instance.new("UIListLayout")
	testerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	testerLayout.Padding = UDim.new(0, 8)
	testerLayout.Parent = testerContent

	local testerObjectLabel = Instance.new("TextLabel")
	testerObjectLabel.Size = UDim2.new(1, 0, 0, 20)
	testerObjectLabel.Text = "No object selected"
	testerObjectLabel.TextColor3 = THEME_COLORS.Text
	testerObjectLabel.BackgroundTransparency = 1
	testerObjectLabel.Font = Enum.Font.SourceSans
	testerObjectLabel.TextSize = 14
	testerObjectLabel.TextXAlignment = Enum.TextXAlignment.Left
	testerObjectLabel.LayoutOrder = 1
	testerObjectLabel.Name = "TesterObjectLabel"
	testerObjectLabel.Parent = testerContent

	local emitAllButton = Instance.new("TextButton")
	emitAllButton.Size = UDim2.new(1, 0, 0, 32)
	emitAllButton.Text = "EMIT ALL"
	emitAllButton.TextColor3 = THEME_COLORS.TextBright
	emitAllButton.BackgroundColor3 = THEME_COLORS.Success
	emitAllButton.Font = Enum.Font.SourceSansBold
	emitAllButton.TextSize = 14
	emitAllButton.BorderSizePixel = 0
	emitAllButton.AutoButtonColor = false
	emitAllButton.Visible = false
	emitAllButton.LayoutOrder = 2
	emitAllButton.Name = "EmitAllButton"
	emitAllButton.Parent = testerContent
	Instance.new("UICorner", emitAllButton).CornerRadius = UDim.new(0.1, 0)

	local onTabChangedCallback = nil

	local function switchTab(mode)
		currentMode = mode

		if mode == "Converter" then
			converterTab.BackgroundColor3 = THEME_COLORS.Accent
			converterTab.TextColor3 = THEME_COLORS.TextBright
			testerTab.BackgroundColor3 = THEME_COLORS.TabInactive
			testerTab.TextColor3 = THEME_COLORS.Text
			converterContent.Visible = true
			testerContent.Visible = false
		else
			testerTab.BackgroundColor3 = THEME_COLORS.Accent
			testerTab.TextColor3 = THEME_COLORS.TextBright
			converterTab.BackgroundColor3 = THEME_COLORS.TabInactive
			converterTab.TextColor3 = THEME_COLORS.Text
			testerContent.Visible = true
			converterContent.Visible = false
		end

		if onTabChangedCallback then
			onTabChangedCallback(mode)
		end
	end

	local function setOnTabChanged(callback)
		onTabChangedCallback = callback
	end

	-- Tab hover: lighten when inactive, keep accent visually unchanged
	converterTab.MouseEnter:Connect(function()
		if currentMode ~= "Converter" then
			converterTab.BackgroundColor3 = THEME_COLORS.TabHover
		end
	end)
	converterTab.MouseLeave:Connect(function()
		if currentMode ~= "Converter" then
			converterTab.BackgroundColor3 = THEME_COLORS.TabInactive
		end
	end)

	testerTab.MouseEnter:Connect(function()
		if currentMode ~= "Tester" then
			testerTab.BackgroundColor3 = THEME_COLORS.TabHover
		end
	end)
	testerTab.MouseLeave:Connect(function()
		if currentMode ~= "Tester" then
			testerTab.BackgroundColor3 = THEME_COLORS.TabInactive
		end
	end)

	-- Button hover
	converterButton.MouseEnter:Connect(function()
		if converterButton.BackgroundColor3 == THEME_COLORS.Accent then
			converterButton.BackgroundColor3 = THEME_COLORS.AccentHover
		end
	end)
	converterButton.MouseLeave:Connect(function()
		if converterButton.BackgroundColor3 == THEME_COLORS.AccentHover then
			converterButton.BackgroundColor3 = THEME_COLORS.Accent
		end
	end)

	emitAllButton.MouseEnter:Connect(function()
		if emitAllButton.BackgroundColor3 == THEME_COLORS.Success then
			emitAllButton.BackgroundColor3 = THEME_COLORS.SuccessHover
		end
	end)
	emitAllButton.MouseLeave:Connect(function()
		if emitAllButton.BackgroundColor3 == THEME_COLORS.SuccessHover then
			emitAllButton.BackgroundColor3 = THEME_COLORS.Success
		end
	end)

	converterTab.MouseButton1Click:Connect(function()
		switchTab("Converter")
	end)

	testerTab.MouseButton1Click:Connect(function()
		switchTab("Tester")
	end)

	converterButton.MouseButton1Click:Connect(function()
		if not selectedObject then
			return
		end

		local partName = nameTextBox.Text
		if partName == "" then
			converterButton.Text = "NAME REQUIRED!"
			converterButton.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
			task.delay(1, function()
				converterButton.Text = "CONVERT"
				converterButton.BackgroundColor3 = THEME_COLORS.Accent
			end)
			return
		end

		converterButton.Text = "CONVERTING..."
		converterButton.BackgroundColor3 = Color3.fromRGB(255, 170, 0)

		local success, err = pcall(function()
			convertParticles(selectedObject, partName)
		end)

		if success then
			converterButton.Text = "SUCCESS!"
			converterButton.BackgroundColor3 = THEME_COLORS.Success
		else
			converterButton.Text = "ERROR!"
			converterButton.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
			warn("Conversion error:", err)
		end

		task.delay(1.2, function()
			converterButton.Text = "CONVERT"
			converterButton.BackgroundColor3 = THEME_COLORS.Accent
		end)
	end)

	emitAllButton.MouseButton1Click:Connect(function()
		if selectedObject then
			testEmitAll(selectedObject)
		end
	end)

	return {
		converterObjectLabel = converterObjectLabel,
		converterButton = converterButton,
		nameTextBox = nameTextBox,
		testerObjectLabel = testerObjectLabel,
		emitAllButton = emitAllButton,
		setOnTabChanged = setOnTabChanged,
	}
end

--#endregion

--#region Conversion

function convertParticles(object: Instance, outputName: string)
	local clone = object:Clone()
	clone.Name = outputName

	-- Track count per rate per parent to generate unique suffixes
	local rateCountsPerParent: { [Instance]: { [number]: number } } = {}

	for _, child in clone:GetDescendants() do
		if child:IsA("Attachment") then
			local rate = 0
			local hasEmitters = false
			for _, emitter in child:GetChildren() do
				if emitter:IsA("ParticleEmitter") then
					hasEmitters = true
					rate = math.round(emitter.Rate)
					emitter.Enabled = false
				end
			end
			if hasEmitters then
				local parent = child.Parent
				if not rateCountsPerParent[parent] then
					rateCountsPerParent[parent] = {}
				end
				rateCountsPerParent[parent][rate] = (rateCountsPerParent[parent][rate] or 0) + 1
				child.Name = "Emit_" .. tostring(rate) .. indexToSuffix(rateCountsPerParent[parent][rate])
			end
		elseif child:IsA("ParticleEmitter") and not child.Parent:IsA("Attachment") then
			local rate = math.round(child.Rate)
			local parent = child.Parent
			if not rateCountsPerParent[parent] then
				rateCountsPerParent[parent] = {}
			end
			rateCountsPerParent[parent][rate] = (rateCountsPerParent[parent][rate] or 0) + 1
			child.Name = "Emit_" .. tostring(rate) .. indexToSuffix(rateCountsPerParent[parent][rate])
			child.Enabled = false
		end
	end

	local assetsFolder = ReplicatedStorage:FindFirstChild("Assets")
	if not assetsFolder then
		assetsFolder = Instance.new("Folder")
		assetsFolder.Name = "Assets"
		assetsFolder.Parent = ReplicatedStorage
	end

	local particleFolder = assetsFolder:FindFirstChild("ParticleConverted")
	if not particleFolder then
		particleFolder = Instance.new("Folder")
		particleFolder.Name = "ParticleConverted"
		particleFolder.Parent = assetsFolder
	end

	clone.Parent = particleFolder
	Selection:Set({ clone })
end

--#endregion

--#region Selection Management

local ui = nil

local function onSelectionChanged()
	if not mainWidget or not mainWidget.Enabled or not ui then
		return
	end

	local selection = Selection:Get()

	if currentMode == "Converter" then
		if #selection == 1 then
			local obj = selection[1]
			if obj:IsA("BasePart") or obj:IsA("Model") then
				selectedObject = obj
				ui.converterObjectLabel.Text = "Selected: " .. obj.Name
				ui.converterObjectLabel.TextColor3 = THEME_COLORS.Success
				ui.converterButton.Visible = true
			else
				selectedObject = nil
				ui.converterObjectLabel.Text = "Invalid (Part/Model required)"
				ui.converterObjectLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
				ui.converterButton.Visible = false
			end
		else
			selectedObject = nil
			ui.converterObjectLabel.Text = "Select a single object"
			ui.converterObjectLabel.TextColor3 = THEME_COLORS.Text
			ui.converterButton.Visible = false
		end
	elseif currentMode == "Tester" then
		if #selection == 1 then
			local obj = selection[1]
			local isValid = obj:IsA("BasePart")
				or obj:IsA("Model")
				or obj:IsA("Attachment")
				or obj:IsA("ParticleEmitter")
			if isValid then
				selectedObject = obj
				ui.testerObjectLabel.Text = "Selected: " .. obj.Name
				ui.testerObjectLabel.TextColor3 = THEME_COLORS.Success
				ui.emitAllButton.Visible = true
			else
				selectedObject = nil
				ui.testerObjectLabel.Text = "Invalid selection"
				ui.testerObjectLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
				ui.emitAllButton.Visible = false
			end
		else
			selectedObject = nil
			ui.testerObjectLabel.Text = "Select a single object"
			ui.testerObjectLabel.TextColor3 = THEME_COLORS.Text
			ui.emitAllButton.Visible = false
		end
	end
end

--#endregion

--#region Plugin Entry

button.Click:Connect(function()
	if not mainWidget then
		ui = createMainWidget()

		ui.setOnTabChanged(function()
			onSelectionChanged()
		end)

		Selection.SelectionChanged:Connect(function()
			onSelectionChanged()
			if selectedObject and ui and ui.nameTextBox and currentMode == "Converter" then
				ui.nameTextBox.Text = selectedObject.Name .. "_Converted"
			end
		end)
	end

	mainWidget.Enabled = true
	onSelectionChanged()
	if selectedObject and ui and ui.nameTextBox then
		ui.nameTextBox.Text = selectedObject.Name .. "_Converted"
	end
end)

--#endregion
