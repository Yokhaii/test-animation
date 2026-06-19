# VFX Utils

A client-side VFX management system for Roblox, providing utilities for particle emission, looping effects, and lifecycle management.

**Location:** `src/client/Modules/VFX/`

## Modules

| Module | Description |
|--------|-------------|
| `VFXManager` | Manages VFX lifetime with automatic fade out and cleanup |
| `ParticleEmitUtil` | Handles one-shot particle emissions (`Emit_` nomenclature) |
| `ParticleNamingParser` | Parses particle naming conventions |

## Naming Convention

### Emit (One-shot)
| Name | Behavior |
|------|----------|
| `Emit_50` | Emit 50 particles immediately |
| `Emit_100_Delay_1` | Emit 100 particles after 1 second |

### Loop (Continuous)
| Name | Behavior |
|------|----------|
| `Loop` | Enable loop immediately |
| `Delay_0.5_Loop` | Enable loop after 0.5 seconds |

## Quick Start

### Require Path
```lua
-- From a client script
local VFX = script.Parent.Modules.VFX
local ParticleEmitUtil = require(VFX.ParticleEmitUtil)
local VFXManager = require(VFX.VFXManager)
```

### One-shot Emission
```lua
local ParticleEmitUtil = require(VFX.ParticleEmitUtil)

local vfx = ReplicatedStorage.Assets.VFX.Explosion:Clone()
vfx.CFrame = targetCFrame

-- Simple (autoDestroy = true, extraDelay = 2)
ParticleEmitUtil.EmitAll(vfx)

-- With config
ParticleEmitUtil.EmitAll(vfx, {
    autoDestroy = true,
    extraDelay = 3,
})
```

### Attach to Character
```lua
local ParticleEmitUtil = require(VFX.ParticleEmitUtil)

local vfx = ReplicatedStorage.Assets.VFX.Aura:Clone()

-- Simple
ParticleEmitUtil.AttachEmitAndDestroy(vfx, character.HumanoidRootPart)

-- With config
ParticleEmitUtil.AttachEmitAndDestroy(vfx, character.HumanoidRootPart, {
    offset = CFrame.new(0, 1, 0),
    orientation = CFrame.Angles(0, math.rad(90), 0),
    motorName = "AuraMotor",
    extraDelay = 2,
})
```

## API Reference

### ParticleEmitUtil

#### Emit Functions
| Function | Returns | Description |
|----------|---------|-------------|
| `EmitAll(object, config?)` | `number` | Emit all particles |
| `EmitAttachment(object, attachmentName)` | `boolean` | Emit specific attachment |
| `EmitSpecific(object, emitterName)` | `boolean` | Emit specific emitter |
| `EmitCustom(object, emitterName, amount, delay?)` | `boolean` | Emit with custom params |

#### Attachment Functions
| Function | Returns | Description |
|----------|---------|-------------|
| `AttachWithMotor6D(vfx, target, config?)` | `Motor6D?` | Attach VFX with Motor6D |
| `AttachEmitAndDestroy(vfx, target, config?)` | `number` | Attach, emit, and auto-destroy |

#### Enable/Disable Functions
| Function | Returns | Description |
|----------|---------|-------------|
| `EnableAll(object, enabled?)` | `number` | Enable/disable all Emit_ particles |
| `EnableAttachment(object, attachmentName, enabled?)` | `boolean` | Enable/disable specific attachment |
| `EnableSpecific(object, emitterName, enabled?)` | `boolean` | Enable/disable specific emitter |

#### Loop Functions
| Function | Returns | Description |
|----------|---------|-------------|
| `LoopAll(object, duration?)` | `number` | Enable all with optional auto-cleanup |
| `LoopAttachment(object, attachmentName, duration?)` | `boolean` | Loop specific attachment |
| `LoopSpecific(object, emitterName, duration?)` | `boolean` | Loop specific emitter |

#### Simple Functions (Ignore Nomenclature)
| Function | Returns | Description |
|----------|---------|-------------|
| `SimpleLoopAll(object, duration?)` | `number` | Enable ALL particles |
| `SimpleDisableAll(object)` | `number` | Disable ALL particles |

#### Transfer Functions
| Function | Returns | Description |
|----------|---------|-------------|
| `TransferParticlesToTarget(source, target, config?)` | `TransferResult?` | Copy particles to another object |

### VFXManager

**Universal cleanup tool** - Works with ANY model, not just VFX. Pass any Instance and it will smoothly fade out and destroy all visual/audio components.

#### Supported Components (auto-detected)
| Category | Types |
|----------|-------|
| Geometry | `Part`, `MeshPart`, `UnionOperation` |
| Particles | `ParticleEmitter`, `Beam`, `Trail` |
| Images | `Decal`, `ImageLabel`, `ImageButton` |
| GUI | `SurfaceGui`, `BillboardGui` |
| Lights | `PointLight`, `SpotLight`, `SurfaceLight` |
| Audio | `Sound` |
| Legacy | `Fire`, `Smoke`, `Sparkles` |

#### Functions
| Function | Returns | Description |
|----------|---------|-------------|
| `ManageVFXLifetime(model, duration)` | `CategorizedComponents` | Smooth fade-out (75% visible, 25% fade) then destroy |
| `HandleProjectileImpact(model)` | `number` | Fast 0.2s fade for impacts |
| `CategorizeModel(model)` | `CategorizedComponents` | Get all components by category |
| `DestroyVFX(model)` | `void` | Immediate destruction |
| `GetVFXStats(model)` | `VFXStats` | Get component counts |

#### Example: Cleanup any model
```lua
local VFXManager = require(VFX.VFXManager)

-- Works with ANY model - weapons, characters, props, etc.
local sword = workspace.Sword:Clone()
sword.Parent = workspace

-- After 3 seconds: smooth fade out all parts, lights, sounds, particles...
VFXManager.ManageVFXLifetime(sword, 3)

-- Or instant cleanup
VFXManager.DestroyVFX(sword)
```

### ParticleNamingParser

| Function | Returns | Description |
|----------|---------|-------------|
| `Parse(name)` | `ParsedParams?` | Parse naming convention |
| `IsValid(name)` | `boolean` | Check if name is valid |
| `Generate(params)` | `string?` | Generate name from params |
| `AnalyzePart(object)` | `AnalysisResult` | Analyze all particles in object |
| `FilterByType(analysis, type)` | `FilteredResult` | Filter by "emit" or "loop" |

## Types

```lua
type EmitConfig = {
    autoDestroy: boolean?,  -- default: true
    extraDelay: number?,    -- default: 2
}

type AttachConfig = {
    offset: CFrame?,
    orientation: (CFrame | Vector3)?,
    motorName: string?,
    extraDelay: number?,
}

type TransferConfig = {
    enableParticles: boolean?,
    autoCleanup: boolean?,
    cleanupDuration: number?,
}

type TransferResult = {
    attachments: { Attachment },
    emitters: { ParticleEmitter },
}
```

## Best Practices

1. **Always disable particles in ReplicatedStorage** - Delays won't work otherwise
2. **Use nomenclature on Attachments** - Not on individual ParticleEmitters
3. **Parent to workspace.VFX** - `EmitAll` does this automatically (creates folder if needed)
4. **Set PrimaryPart on Models** - Required for Model-based VFX
5. **Use autoDestroy** - Prevents memory leaks from orphaned VFX
6. **Client-side only** - This module runs on the client
