--!strict
-- VFXManager.lua
-- Utility for managing VFX lifetime and sophisticated fade out effects

local TweenService: TweenService = game:GetService("TweenService")
local Debris: Debris = game:GetService("Debris")

local VFXManager = {}

-- Types
export type CategorizedComponents = {
	-- Geometry/Visual
	Parts: { BasePart },
	MeshParts: { MeshPart },
	UnionOperations: { UnionOperation },

	-- Particle effects
	ParticleEmitters: { ParticleEmitter },
	Beams: { Beam },
	Trails: { Trail },

	-- Legacy Roblox effects
	Fire: { Fire },
	Smoke: { Smoke },
	Sparkles: { Sparkles },

	-- Interface/Images
	ImageLabels: { ImageLabel },
	ImageButtons: { ImageButton },
	Decals: { Decal },

	-- GUI
	SurfaceGuis: { SurfaceGui },
	BillboardGuis: { BillboardGui },

	-- Audio
	Sounds: { Sound },

	-- Lighting
	PointLights: { PointLight },
	SpotLights: { SpotLight },
	SurfaceLights: { SurfaceLight },

	-- Utilities
	Attachments: { Attachment },

	-- Others
	Others: { Instance },
}

export type VFXStats = {
	[string]: number,
}

-- Category mapping for ClassName to table name
local CATEGORY_MAP: { [string]: string } = {
	Part = "Parts",
	MeshPart = "MeshParts",
	UnionOperation = "UnionOperations",
	ParticleEmitter = "ParticleEmitters",
	Beam = "Beams",
	Trail = "Trails",
	Fire = "Fire",
	Smoke = "Smoke",
	Sparkles = "Sparkles",
	ImageLabel = "ImageLabels",
	ImageButton = "ImageButtons",
	Decal = "Decals",
	SurfaceGui = "SurfaceGuis",
	BillboardGui = "BillboardGuis",
	Sound = "Sounds",
	PointLight = "PointLights",
	SpotLight = "SpotLights",
	SurfaceLight = "SurfaceLights",
	Attachment = "Attachments",
}

-- Recursively categorize a model's children
function VFXManager.CategorizeModel(model: Instance): CategorizedComponents
	local categorized: CategorizedComponents = {
		Parts = {},
		MeshParts = {},
		UnionOperations = {},
		ParticleEmitters = {},
		Beams = {},
		Trails = {},
		Fire = {},
		Smoke = {},
		Sparkles = {},
		ImageLabels = {},
		ImageButtons = {},
		Decals = {},
		SurfaceGuis = {},
		BillboardGuis = {},
		Sounds = {},
		PointLights = {},
		SpotLights = {},
		SurfaceLights = {},
		Attachments = {},
		Others = {},
	}

	local function parseChildren(parent: Instance): ()
		for _, child in parent:GetChildren() do
			local className: string = child.ClassName
			local categoryName: string? = CATEGORY_MAP[className]

			if categoryName then
				local category = (categorized :: any)[categoryName]
				if category then
					table.insert(category, child)
				end
			else
				table.insert(categorized.Others, child)
			end

			parseChildren(child)
		end
	end

	parseChildren(model)

	return categorized
end

-- Manage VFX lifetime with fade out
function VFXManager.ManageVFXLifetime(model: Instance, duration: number): CategorizedComponents
	Debris:AddItem(model, duration + 0.1)

	local vfxComponents: CategorizedComponents = VFXManager.CategorizeModel(model)

	local fadeStartTime: number = duration * 0.75
	local fadeOutDuration: number = duration - fadeStartTime

	task.spawn(function()
		task.wait(fadeStartTime)

		local tweenInfo: TweenInfo = TweenInfo.new(fadeOutDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		-- Fade out Parts
		for _, part in vfxComponents.Parts do
			if part and part.Parent then
				local tween: Tween = TweenService:Create(part, tweenInfo, {
					Transparency = 1,
				})
				tween:Play()
			end
		end

		-- Fade out MeshParts
		for _, meshPart in vfxComponents.MeshParts do
			if meshPart and meshPart.Parent then
				local tween: Tween = TweenService:Create(meshPart, tweenInfo, {
					Transparency = 1,
				})
				tween:Play()
			end
		end

		-- Fade out UnionOperations
		for _, union in vfxComponents.UnionOperations do
			if union and union.Parent then
				local tween: Tween = TweenService:Create(union, tweenInfo, {
					Transparency = 1,
				})
				tween:Play()
			end
		end

		-- Fade out Decals
		for _, decal in vfxComponents.Decals do
			if decal and decal.Parent then
				local tween: Tween = TweenService:Create(decal, tweenInfo, {
					Transparency = 1,
				})
				tween:Play()
			end
		end

		-- Fade out ParticleEmitters
		for _, emitter in vfxComponents.ParticleEmitters do
			if emitter and emitter.Parent and emitter.Enabled then
				local tween: Tween = TweenService:Create(emitter, tweenInfo, {
					Rate = 0,
				})
				tween:Play()

				tween.Completed:Connect(function()
					if emitter and emitter.Parent then
						emitter.Enabled = false
					end
				end)
			end
		end

		-- Fade out Beams
		for _, beam in vfxComponents.Beams do
			if beam and beam.Parent and beam.Enabled then
				local success: boolean, tween: Tween? = pcall(function()
					return TweenService:Create(beam, tweenInfo, {
						Transparency = NumberSequence.new(1),
					})
				end)

				if success and tween then
					tween:Play()
				else
					beam.Enabled = false
				end
			end
		end

		-- Fade out Trails
		for _, trail in vfxComponents.Trails do
			if trail and trail.Parent and trail.Enabled then
				local success: boolean, tween: Tween? = pcall(function()
					return TweenService:Create(trail, tweenInfo, {
						Transparency = NumberSequence.new(1),
					})
				end)

				if success and tween then
					tween:Play()
				else
					trail.Enabled = false
				end
			end
		end

		-- Fade out Fire effects
		for _, fire in vfxComponents.Fire do
			if fire and fire.Parent and fire.Enabled then
				local tween: Tween = TweenService:Create(fire, tweenInfo, {
					Size = 0,
				})
				tween:Play()
			end
		end

		-- Fade out Smoke effects
		for _, smoke in vfxComponents.Smoke do
			if smoke and smoke.Parent and smoke.Enabled then
				local tween: Tween = TweenService:Create(smoke, tweenInfo, {
					Size = 0,
				})
				tween:Play()
			end
		end

		-- Fade out Sounds
		for _, sound in vfxComponents.Sounds do
			if sound and sound.Parent and sound.IsPlaying then
				local tween: Tween = TweenService:Create(sound, tweenInfo, {
					Volume = 0,
				})
				tween:Play()
			end
		end

		-- Fade out PointLights
		for _, light in vfxComponents.PointLights do
			if light and light.Parent then
				local tween: Tween = TweenService:Create(light, tweenInfo, {
					Brightness = 0,
				})
				tween:Play()
			end
		end

		-- Fade out SpotLights
		for _, light in vfxComponents.SpotLights do
			if light and light.Parent then
				local tween: Tween = TweenService:Create(light, tweenInfo, {
					Brightness = 0,
				})
				tween:Play()
			end
		end

		-- Fade out SurfaceLights
		for _, light in vfxComponents.SurfaceLights do
			if light and light.Parent then
				local tween: Tween = TweenService:Create(light, tweenInfo, {
					Brightness = 0,
				})
				tween:Play()
			end
		end
	end)

	return vfxComponents
end

-- Handle projectile impact with fast fade
function VFXManager.HandleProjectileImpact(model: Instance): number
	local vfxComponents: CategorizedComponents = VFXManager.CategorizeModel(model)

	local GEOMETRY_FADE_TIME: number = 0.2
	local maxParticleLifetime: number = 0

	local tweenInfo: TweenInfo = TweenInfo.new(GEOMETRY_FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	-- Fade Parts
	for _, part in vfxComponents.Parts do
		if part and part.Parent then
			local tween: Tween = TweenService:Create(part, tweenInfo, { Transparency = 1 })
			tween:Play()
		end
	end

	-- Fade MeshParts
	for _, meshPart in vfxComponents.MeshParts do
		if meshPart and meshPart.Parent then
			local tween: Tween = TweenService:Create(meshPart, tweenInfo, { Transparency = 1 })
			tween:Play()
		end
	end

	-- Fade UnionOperations
	for _, union in vfxComponents.UnionOperations do
		if union and union.Parent then
			local tween: Tween = TweenService:Create(union, tweenInfo, { Transparency = 1 })
			tween:Play()
		end
	end

	-- Fade Decals
	for _, decal in vfxComponents.Decals do
		if decal and decal.Parent then
			local tween: Tween = TweenService:Create(decal, tweenInfo, { Transparency = 1 })
			tween:Play()
		end
	end

	-- Stop particle emission and calculate max lifetime
	for _, emitter in vfxComponents.ParticleEmitters do
		if emitter and emitter.Parent and emitter.Enabled then
			emitter.Enabled = false
			local particleLifetime: number = emitter.Lifetime.Max
			maxParticleLifetime = math.max(maxParticleLifetime, particleLifetime)
		end
	end

	-- Stop Beams
	for _, beam in vfxComponents.Beams do
		if beam and beam.Parent and beam.Enabled then
			beam.Enabled = false
		end
	end

	-- Stop Trails
	for _, trail in vfxComponents.Trails do
		if trail and trail.Parent and trail.Enabled then
			trail.Enabled = false
			maxParticleLifetime = math.max(maxParticleLifetime, 2.0)
		end
	end

	-- Stop legacy effects
	for _, fire in vfxComponents.Fire do
		if fire and fire.Parent and fire.Enabled then
			fire.Enabled = false
		end
	end

	for _, light in vfxComponents.PointLights do
		if light and light.Parent and light.Enabled then
			light.Enabled = false
		end
	end

	local totalWaitTime: number = math.max(GEOMETRY_FADE_TIME, maxParticleLifetime)
	totalWaitTime += 0.1

	return totalWaitTime
end

-- Destroy a VFX immediately (useful for forced cleanup)
function VFXManager.DestroyVFX(model: Instance): ()
	if model and model.Parent then
		model:Destroy()
	end
end

-- Get stats about a VFX model
function VFXManager.GetVFXStats(model: Instance): VFXStats
	local components: CategorizedComponents = VFXManager.CategorizeModel(model)
	local stats: VFXStats = {}

	for category, items in components :: any do
		stats[category] = #items
	end

	return stats
end

return VFXManager
