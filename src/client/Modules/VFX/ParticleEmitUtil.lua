--!strict
-- ParticleEmitUtil.lua
-- Utility for emitting particles based on "Emit_" nomenclature

local ParticleNamingParser = require(script.Parent.ParticleNamingParser)

type ParsedParams = ParticleNamingParser.ParsedParams
type AnalysisResult = ParticleNamingParser.AnalysisResult
type FilteredResult = ParticleNamingParser.FilteredResult
type AttachmentInfo = ParticleNamingParser.AttachmentInfo
type EmitterInfo = ParticleNamingParser.EmitterInfo

local ParticleEmitUtil = {}

--#region Types

export type EmitConfig = {
	autoDestroy: boolean?,
	extraDelay: number?,
}

export type AttachConfig = {
	offset: CFrame?,
	orientation: (CFrame | Vector3)?,
	motorName: string?,
	extraDelay: number?,
}

export type TransferConfig = {
	enableParticles: boolean?,
	autoCleanup: boolean?,
	cleanupDuration: number?,
}

export type TransferResult = {
	attachments: { Attachment },
	emitters: { ParticleEmitter },
}

--#endregion

--#region Private Functions

local function emitParticles(emitter: ParticleEmitter, amount: number, delay: number): ()
	if delay > 0 then
		task.delay(delay, function()
			if emitter and emitter.Parent then
				emitter:Emit(amount)
			end
		end)
	else
		emitter:Emit(amount)
	end
end

local function processEmitAttachment(attachment: Attachment, params: ParsedParams): ()
	for _, child in attachment:GetChildren() do
		if child:IsA("ParticleEmitter") then
			emitParticles(child, params.amount, params.delay)
		end
	end
end

local function processEmitEmitter(emitter: ParticleEmitter, params: ParsedParams): ()
	emitParticles(emitter, params.amount, params.delay)
end

local function getAllParts(object: BasePart | Model): { BasePart }
	local parts: { BasePart } = {}

	if object:IsA("BasePart") then
		table.insert(parts, object)
	elseif object:IsA("Model") then
		for _, child in object:GetDescendants() do
			if child:IsA("BasePart") then
				table.insert(parts, child)
			end
		end
	end

	return parts
end

local function validateObject(object: any): boolean
	if not object then
		return false
	end

	if not (object:IsA("BasePart") or object:IsA("Model")) then
		return false
	end

	return true
end

local function getOrCreateVFXFolder(): Folder
	local vfxFolder = workspace:FindFirstChild("VFX")
	if not vfxFolder then
		vfxFolder = Instance.new("Folder")
		vfxFolder.Name = "VFX"
		vfxFolder.Parent = workspace
	end
	return vfxFolder :: Folder
end

--#endregion

--#region Utility Functions

function ParticleEmitUtil.CalculateTotalDuration(object: BasePart | Model): number
	if not validateObject(object) then
		return 0
	end

	local analysis: AnalysisResult = ParticleNamingParser.AnalyzePart(object)
	local emitItems: FilteredResult = ParticleNamingParser.FilterByType(analysis, "emit")
	local maxDuration: number = 0

	for _, attachment in emitItems.attachments do
		for _, child in attachment.children do
			local emitter: ParticleEmitter = child.object
			local lifetime: NumberRange = emitter.Lifetime
			local maxLifetime: number = lifetime.Max
			local totalDuration: number = attachment.params.delay + maxLifetime
			maxDuration = math.max(maxDuration, totalDuration)
		end
	end

	for _, emitter in emitItems.emitters do
		local emitterObj: ParticleEmitter = emitter.object
		local lifetime: NumberRange = emitterObj.Lifetime
		local maxLifetime: number = lifetime.Max
		local totalDuration: number = emitter.params.delay + maxLifetime
		maxDuration = math.max(maxDuration, totalDuration)
	end

	return maxDuration
end

--#endregion

--#region Emit Functions

function ParticleEmitUtil.EmitAll(object: BasePart | Model, config: EmitConfig?): number
	if not validateObject(object) then
		return 0
	end

	local cfg: EmitConfig = config or {}
	local shouldAutoDestroy: boolean = if cfg.autoDestroy ~= nil then cfg.autoDestroy else true
	local extraDelay: number = cfg.extraDelay or 2

	object.Parent = getOrCreateVFXFolder()
	if object:IsA("BasePart") then
		object.Transparency = 1
	elseif object:IsA("Model") and object.PrimaryPart then
		object.PrimaryPart.Transparency = 1
	end

	local analysis: AnalysisResult = ParticleNamingParser.AnalyzePart(object)
	local emitItems: FilteredResult = ParticleNamingParser.FilterByType(analysis, "emit")
	local totalEmissions: number = 0

	for _, attachment in emitItems.attachments do
		processEmitAttachment(attachment.object, attachment.params)
		totalEmissions += 1
	end

	for _, emitter in emitItems.emitters do
		processEmitEmitter(emitter.object, emitter.params)
		totalEmissions += 1
	end

	if shouldAutoDestroy and totalEmissions > 0 then
		local totalDuration: number = ParticleEmitUtil.CalculateTotalDuration(object)

		if totalDuration > 0 then
			local destructionDelay: number = totalDuration + extraDelay
			local VFXManager = require(script.Parent.VFXManager)

			task.spawn(function()
				VFXManager.ManageVFXLifetime(object, destructionDelay)
			end)

			return destructionDelay
		end
	end

	return totalEmissions
end

function ParticleEmitUtil.EmitAttachment(object: BasePart | Model, attachmentName: string): boolean
	if not validateObject(object) then
		return false
	end

	local parts: { BasePart } = getAllParts(object)

	for _, part in parts do
		local attachment: Instance? = part:FindFirstChild(attachmentName)
		if attachment and attachment:IsA("Attachment") then
			local params: ParsedParams? = ParticleNamingParser.Parse(attachment.Name)
			if params and params.type == "emit" then
				processEmitAttachment(attachment, params)
				return true
			end
		end
	end

	return false
end

function ParticleEmitUtil.EmitSpecific(object: BasePart | Model, emitterName: string): boolean
	if not validateObject(object) then
		return false
	end

	local parts: { BasePart } = getAllParts(object)

	for _, part in parts do
		for _, attachment in part:GetChildren() do
			if attachment:IsA("Attachment") then
				local emitter: Instance? = attachment:FindFirstChild(emitterName)
				if emitter and emitter:IsA("ParticleEmitter") then
					local attachmentParams: ParsedParams? = ParticleNamingParser.Parse(attachment.Name)
					if attachmentParams and attachmentParams.type == "emit" then
						emitParticles(emitter, attachmentParams.amount, attachmentParams.delay)
						return true
					end
				end
			end
		end

		local emitter: Instance? = part:FindFirstChild(emitterName)
		if emitter and emitter:IsA("ParticleEmitter") then
			local params: ParsedParams? = ParticleNamingParser.Parse(emitter.Name)
			if params and params.type == "emit" then
				processEmitEmitter(emitter, params)
				return true
			end
		end
	end

	return false
end

function ParticleEmitUtil.EmitCustom(object: BasePart | Model, emitterName: string, amount: number, delay: number?): boolean
	local delayValue: number = delay or 0

	if not validateObject(object) then
		return false
	end

	local parts: { BasePart } = getAllParts(object)

	for _, part in parts do
		for _, attachment in part:GetChildren() do
			if attachment:IsA("Attachment") then
				local emitter: Instance? = attachment:FindFirstChild(emitterName)
				if emitter and emitter:IsA("ParticleEmitter") then
					emitParticles(emitter, amount, delayValue)
					return true
				end
			end
		end

		local emitter: Instance? = part:FindFirstChild(emitterName)
		if emitter and emitter:IsA("ParticleEmitter") then
			emitParticles(emitter, amount, delayValue)
			return true
		end
	end

	return false
end

--#endregion

--#region Attachment Functions

function ParticleEmitUtil.AttachWithMotor6D(
	vfxObject: BasePart | Model,
	targetPart: BasePart,
	config: AttachConfig?
): Motor6D?
	if not validateObject(vfxObject) then
		return nil
	end

	if not targetPart or not targetPart:IsA("BasePart") then
		return nil
	end

	local cfg: AttachConfig = config or {}

	local attachPart: BasePart? = nil

	if vfxObject:IsA("Model") and vfxObject.PrimaryPart then
		attachPart = vfxObject.PrimaryPart
	elseif vfxObject:IsA("BasePart") then
		attachPart = vfxObject
	else
		return nil
	end

	if not attachPart then
		return nil
	end

	local motor6D: Motor6D = Instance.new("Motor6D")
	motor6D.Name = cfg.motorName or ("VFXMotor_" .. attachPart.Name)
	motor6D.Part0 = targetPart
	motor6D.Part1 = attachPart
	motor6D.Parent = targetPart

	local finalCFrame: CFrame = cfg.offset or CFrame.new()

	if cfg.orientation then
		if typeof(cfg.orientation) == "CFrame" then
			finalCFrame = finalCFrame * cfg.orientation
		elseif typeof(cfg.orientation) == "Vector3" then
			finalCFrame = finalCFrame * CFrame.Angles(cfg.orientation.X, cfg.orientation.Y, cfg.orientation.Z)
		end
	end

	motor6D.C0 = finalCFrame
	motor6D.C1 = CFrame.new()

	attachPart.Anchored = false
	attachPart.CanCollide = false

	return motor6D
end

function ParticleEmitUtil.AttachEmitAndDestroy(
	vfxObject: BasePart | Model,
	targetPart: BasePart,
	config: AttachConfig?
): number
	local cfg: AttachConfig = config or {}

	local motor6D: Motor6D? = ParticleEmitUtil.AttachWithMotor6D(vfxObject, targetPart, cfg)
	if not motor6D then
		return 0
	end

	local destructionDelay: number = ParticleEmitUtil.EmitAll(vfxObject, {
		autoDestroy = true,
		extraDelay = cfg.extraDelay,
	})

	return destructionDelay
end

--#endregion

--#region Enable/Disable Functions

function ParticleEmitUtil.EnableAll(object: BasePart | Model, enabled: boolean?): number
	if not validateObject(object) then
		return 0
	end

	local isEnabled: boolean = if enabled ~= nil then enabled else true
	local analysis: AnalysisResult = ParticleNamingParser.AnalyzePart(object)
	local emitItems: FilteredResult = ParticleNamingParser.FilterByType(analysis, "emit")
	local totalEnabled: number = 0

	for _, attachment in emitItems.attachments do
		for _, child in attachment.object:GetChildren() do
			if child:IsA("ParticleEmitter") then
				child.Enabled = isEnabled
				totalEnabled += 1
			end
		end
	end

	for _, emitter in emitItems.emitters do
		emitter.object.Enabled = isEnabled
		totalEnabled += 1
	end

	return totalEnabled
end

function ParticleEmitUtil.EnableAttachment(object: BasePart | Model, attachmentName: string, enabled: boolean?): boolean
	if not validateObject(object) then
		return false
	end

	local isEnabled: boolean = if enabled ~= nil then enabled else true
	local parts: { BasePart } = getAllParts(object)

	for _, part in parts do
		local attachment: Instance? = part:FindFirstChild(attachmentName)
		if attachment and attachment:IsA("Attachment") then
			local params: ParsedParams? = ParticleNamingParser.Parse(attachment.Name)
			if params and params.type == "emit" then
				for _, child in attachment:GetChildren() do
					if child:IsA("ParticleEmitter") then
						child.Enabled = isEnabled
					end
				end
				return true
			end
		end
	end

	return false
end

function ParticleEmitUtil.EnableSpecific(object: BasePart | Model, emitterName: string, enabled: boolean?): boolean
	if not validateObject(object) then
		return false
	end

	local isEnabled: boolean = if enabled ~= nil then enabled else true
	local parts: { BasePart } = getAllParts(object)

	for _, part in parts do
		for _, attachment in part:GetChildren() do
			if attachment:IsA("Attachment") then
				local emitter: Instance? = attachment:FindFirstChild(emitterName)
				if emitter and emitter:IsA("ParticleEmitter") then
					local attachmentParams: ParsedParams? = ParticleNamingParser.Parse(attachment.Name)
					if attachmentParams and attachmentParams.type == "emit" then
						emitter.Enabled = isEnabled
						return true
					end
				end
			end
		end

		local emitter: Instance? = part:FindFirstChild(emitterName)
		if emitter and emitter:IsA("ParticleEmitter") then
			local params: ParsedParams? = ParticleNamingParser.Parse(emitter.Name)
			if params and params.type == "emit" then
				emitter.Enabled = isEnabled
				return true
			end
		end
	end

	return false
end

--#endregion

--#region Loop Functions

function ParticleEmitUtil.LoopAll(object: BasePart | Model, duration: number?): number
	if not validateObject(object) then
		return 0
	end

	local totalEnabled: number = ParticleEmitUtil.EnableAll(object, true)

	if duration and duration > 0 then
		local VFXManager = require(script.Parent.VFXManager)

		task.spawn(function()
			VFXManager.ManageVFXLifetime(object, duration)
		end)
	end

	return totalEnabled
end

function ParticleEmitUtil.LoopAttachment(object: BasePart | Model, attachmentName: string, duration: number?): boolean
	if not ParticleEmitUtil.EnableAttachment(object, attachmentName, true) then
		return false
	end

	if duration and duration > 0 then
		local VFXManager = require(script.Parent.VFXManager)
		task.spawn(function()
			VFXManager.ManageVFXLifetime(object, duration)
		end)
	end

	return true
end

function ParticleEmitUtil.LoopSpecific(object: BasePart | Model, emitterName: string, duration: number?): boolean
	if not ParticleEmitUtil.EnableSpecific(object, emitterName, true) then
		return false
	end

	if duration and duration > 0 then
		local VFXManager = require(script.Parent.VFXManager)
		task.spawn(function()
			VFXManager.ManageVFXLifetime(object, duration)
		end)
	end

	return true
end

--#endregion

--#region Simple Functions (Ignore Nomenclature)

function ParticleEmitUtil.SimpleLoopAll(object: BasePart | Model, duration: number?): number
	if not validateObject(object) then
		return 0
	end

	local parts: { BasePart } = getAllParts(object)
	local totalEnabled: number = 0

	for _, part in parts do
		for _, attachment in part:GetChildren() do
			if attachment:IsA("Attachment") then
				for _, emitter in attachment:GetChildren() do
					if emitter:IsA("ParticleEmitter") then
						emitter.Enabled = true
						totalEnabled += 1
					end
				end
			end
		end

		for _, emitter in part:GetChildren() do
			if emitter:IsA("ParticleEmitter") then
				emitter.Enabled = true
				totalEnabled += 1
			end
		end
	end

	if duration and duration > 0 then
		local VFXManager = require(script.Parent.VFXManager)
		task.spawn(function()
			VFXManager.ManageVFXLifetime(object, duration)
		end)
	end

	return totalEnabled
end

function ParticleEmitUtil.SimpleDisableAll(object: BasePart | Model): number
	if not validateObject(object) then
		return 0
	end

	local parts: { BasePart } = getAllParts(object)
	local totalDisabled: number = 0

	for _, part in parts do
		for _, attachment in part:GetChildren() do
			if attachment:IsA("Attachment") then
				for _, emitter in attachment:GetChildren() do
					if emitter:IsA("ParticleEmitter") then
						emitter.Enabled = false
						totalDisabled += 1
					end
				end
			end
		end

		for _, emitter in part:GetChildren() do
			if emitter:IsA("ParticleEmitter") then
				emitter.Enabled = false
				totalDisabled += 1
			end
		end
	end

	return totalDisabled
end

--#endregion

--#region Transfer Functions

function ParticleEmitUtil.TransferParticlesToTarget(
	source: BasePart | Model,
	target: BasePart | Model,
	config: TransferConfig?
): TransferResult?
	if not validateObject(source) then
		return nil
	end
	if not validateObject(target) then
		return nil
	end

	local cfg: TransferConfig = config or {}
	local enableParticles: boolean = cfg.enableParticles or false
	local autoCleanup: boolean = cfg.autoCleanup or false
	local cleanupDuration: number = cfg.cleanupDuration or 2

	local createdObjects: TransferResult = {
		attachments = {},
		emitters = {},
	}

	local targetPart: BasePart? = nil
	if target:IsA("BasePart") then
		targetPart = target
	elseif target:IsA("Model") and target.PrimaryPart then
		targetPart = target.PrimaryPart
	else
		return nil
	end

	if not targetPart then
		return nil
	end

	local sourceParts: { BasePart } = getAllParts(source)

	for _, sourcePart in sourceParts do
		for _, child in sourcePart:GetChildren() do
			if child:IsA("Attachment") then
				local attachmentClone: Attachment = child:Clone()
				attachmentClone.Parent = targetPart

				for _, emitter in attachmentClone:GetChildren() do
					if emitter:IsA("ParticleEmitter") then
						emitter.Enabled = enableParticles
					end
				end

				table.insert(createdObjects.attachments, attachmentClone)
			end
		end

		for _, child in sourcePart:GetChildren() do
			if child:IsA("ParticleEmitter") then
				local emitterClone: ParticleEmitter = child:Clone()
				emitterClone.Enabled = enableParticles
				emitterClone.Parent = targetPart

				table.insert(createdObjects.emitters, emitterClone)
			end
		end
	end

	if autoCleanup then
		local VFXManager = require(script.Parent.VFXManager)

		for _, attachment in createdObjects.attachments do
			task.spawn(function()
				VFXManager.ManageVFXLifetime(attachment, cleanupDuration)
			end)
		end

		for _, emitter in createdObjects.emitters do
			task.spawn(function()
				VFXManager.ManageVFXLifetime(emitter :: any, cleanupDuration)
			end)
		end
	end

	return createdObjects
end

--#endregion

return ParticleEmitUtil
