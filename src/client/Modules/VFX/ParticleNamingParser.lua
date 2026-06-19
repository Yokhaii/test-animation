--!strict
-- ParticleNamingParser.lua
-- Utility for parsing particle naming conventions

local ParticleNamingParser = {}

-- Types
export type ParticleType = "emit" | "loop"

export type ParsedParams = {
	type: ParticleType?,
	amount: number,
	delay: number,
}

export type EmitterInfo = {
	object: ParticleEmitter,
	name: string,
	params: ParsedParams,
	parentPart: BasePart,
}

export type AttachmentChildInfo = {
	object: ParticleEmitter,
	name: string,
}

export type AttachmentInfo = {
	object: Attachment,
	name: string,
	params: ParsedParams,
	children: { AttachmentChildInfo },
	parentPart: BasePart,
}

export type AnalysisResult = {
	emitters: { EmitterInfo },
	attachments: { AttachmentInfo },
	totalItems: number,
	emitCount: number,
	loopCount: number,
}

export type FilteredResult = {
	emitters: { EmitterInfo },
	attachments: { AttachmentInfo },
}

-- Parse name to extract parameters
-- Supported formats:
-- "Emit_[amount]"
-- "Emit_[amount]_Delay_[seconds]"
-- "Loop"
-- "Delay_[seconds]_Loop"
function ParticleNamingParser.Parse(name: string): ParsedParams?
	local params: ParsedParams = {
		type = nil,
		amount = 0,
		delay = 0,
	}

	-- Pattern for Delay_[number]_Loop
	local delayLoop: string? = name:match("^Delay_([%d%.]+)_Loop$")
	if delayLoop then
		params.type = "loop"
		params.delay = tonumber(delayLoop) :: number
		return params
	end

	-- Pattern for Loop only
	if name == "Loop" then
		params.type = "loop"
		params.delay = 0
		return params
	end

	-- Pattern for Emit_[number]_Delay_[number]
	local emitAmount: string?, emitDelay: string? = name:match("^Emit_(%d+)_Delay_([%d%.]+)$")
	if emitAmount and emitDelay then
		params.type = "emit"
		params.amount = tonumber(emitAmount) :: number
		params.delay = tonumber(emitDelay) :: number
		return params
	end

	-- Pattern for Emit_[number] only
	local amount: string? = name:match("^Emit_(%d+)$")
	if amount then
		params.type = "emit"
		params.amount = tonumber(amount) :: number
		params.delay = 0
		return params
	end

	return nil
end

-- Check if a name follows the naming convention
function ParticleNamingParser.IsValid(name: string): boolean
	return ParticleNamingParser.Parse(name) ~= nil
end

-- Generate a name based on parameters
function ParticleNamingParser.Generate(params: ParsedParams): string?
	if params.type == "emit" then
		if params.delay > 0 then
			return string.format("Emit_%d_Delay_%.1f", params.amount, params.delay)
		else
			return string.format("Emit_%d", params.amount)
		end
	elseif params.type == "loop" then
		if params.delay > 0 then
			return string.format("Delay_%.1f_Loop", params.delay)
		else
			return "Loop"
		end
	end

	return nil
end

-- Get all BaseParts from an object (Part or Model)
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

-- Validate object type
local function validateObject(object: any): boolean
	if not object then
		return false
	end

	if not (object:IsA("BasePart") or object:IsA("Model")) then
		return false
	end

	return true
end

-- Analyze all emitters/attachments of an object (Part or Model)
function ParticleNamingParser.AnalyzePart(object: BasePart | Model): AnalysisResult
	if not validateObject(object) then
		return {
			emitters = {},
			attachments = {},
			totalItems = 0,
			emitCount = 0,
			loopCount = 0,
		}
	end

	local parts: { BasePart } = getAllParts(object)
	local combinedAnalysis: AnalysisResult = {
		emitters = {},
		attachments = {},
		totalItems = 0,
		emitCount = 0,
		loopCount = 0,
	}

	for _, part in parts do
		local analysis: AnalysisResult = {
			emitters = {},
			attachments = {},
			totalItems = 0,
			emitCount = 0,
			loopCount = 0,
		}

		-- Analyze attachments
		for _, attachment in part:GetChildren() do
			if attachment:IsA("Attachment") then
				local params: ParsedParams? = ParticleNamingParser.Parse(attachment.Name)
				if params then
					local item: AttachmentInfo = {
						object = attachment,
						name = attachment.Name,
						params = params,
						children = {},
						parentPart = part,
					}

					-- Analyze child emitters
					for _, child in attachment:GetChildren() do
						if child:IsA("ParticleEmitter") then
							local childInfo: AttachmentChildInfo = {
								object = child,
								name = child.Name,
							}
							table.insert(item.children, childInfo)
						end
					end

					table.insert(analysis.attachments, item)
					analysis.totalItems += 1

					if params.type == "emit" then
						analysis.emitCount += 1
					elseif params.type == "loop" then
						analysis.loopCount += 1
					end
				end
			end
		end

		-- Analyze direct emitters
		for _, child in part:GetChildren() do
			if child:IsA("ParticleEmitter") then
				local params: ParsedParams? = ParticleNamingParser.Parse(child.Name)
				if params then
					local item: EmitterInfo = {
						object = child,
						name = child.Name,
						params = params,
						parentPart = part,
					}

					table.insert(analysis.emitters, item)
					analysis.totalItems += 1

					if params.type == "emit" then
						analysis.emitCount += 1
					elseif params.type == "loop" then
						analysis.loopCount += 1
					end
				end
			end
		end

		-- Combine results
		for _, attachment in analysis.attachments do
			table.insert(combinedAnalysis.attachments, attachment)
		end
		for _, emitter in analysis.emitters do
			table.insert(combinedAnalysis.emitters, emitter)
		end
		combinedAnalysis.totalItems += analysis.totalItems
		combinedAnalysis.emitCount += analysis.emitCount
		combinedAnalysis.loopCount += analysis.loopCount
	end

	return combinedAnalysis
end

-- Filter elements by type
function ParticleNamingParser.FilterByType(analysis: AnalysisResult, filterType: ParticleType): FilteredResult
	local filtered: FilteredResult = {
		emitters = {},
		attachments = {},
	}

	for _, emitter in analysis.emitters do
		if emitter.params.type == filterType then
			table.insert(filtered.emitters, emitter)
		end
	end

	for _, attachment in analysis.attachments do
		if attachment.params.type == filterType then
			table.insert(filtered.attachments, attachment)
		end
	end

	return filtered
end

return ParticleNamingParser
