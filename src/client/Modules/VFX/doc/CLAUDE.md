# CLAUDE.md - VFX Utils

## Overview

This is a **client-side** VFX management system for Roblox games. It provides utilities for managing particle effects with a naming convention system.

**Location:** `src/client/Modules/VFX/`

## Architecture

```
src/client/Modules/VFX/
├── ParticleNamingParser.lua  -- Core parser (no dependencies)
├── ParticleEmitUtil.lua      -- Emit management (depends on Parser + VFXManager)
├── VFXManager.lua            -- Lifecycle management (no dependencies)
├── doc/
│   ├── README.md
│   └── CLAUDE.md
└── plugin/
    ├── ParticleConverterPlugin.lua
    └── README.md
```

### Dependency Graph
```
ParticleNamingParser (base)
    ↑
    └── ParticleEmitUtil ──→ VFXManager
```

## Naming Convention System

The system uses a naming convention on **Attachments** or **ParticleEmitters** to define behavior:

| Pattern | Type | Behavior |
|---------|------|----------|
| `Emit_N` | emit | Emit N particles once |
| `Emit_N_Delay_T` | emit | Emit N particles after T seconds |
| `Loop` | loop | Enable continuous emission |
| `Delay_T_Loop` | loop | Enable continuous emission after T seconds |

## Code Style

- **Strict typing**: All files use `--!strict`
- **Regions**: Functions are organized with `--#region` / `--#endregion`
- **No warnings/prints**: Silent failures, return `false`, `nil`, or `0`
- **English comments**: All documentation in English
- **Config tables**: Functions with multiple optional params use config tables

## Key Types

```lua
-- From ParticleNamingParser
type ParticleType = "emit" | "loop"
type ParsedParams = { type: ParticleType?, amount: number, delay: number }

-- From ParticleEmitUtil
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
```

## Common Patterns

### Require path (from client script)
```lua
local VFX = script.Parent.Modules.VFX
local ParticleEmitUtil = require(VFX.ParticleEmitUtil)
```

### Creating a VFX effect
```lua
local vfx = template:Clone()
vfx.CFrame = targetCFrame
ParticleEmitUtil.EmitAll(vfx)
```

### With custom config
```lua
ParticleEmitUtil.EmitAll(vfx, {
    autoDestroy = true,
    extraDelay = 3,
})
```

### Attaching VFX to character
```lua
ParticleEmitUtil.AttachEmitAndDestroy(vfx, character.HumanoidRootPart, {
    offset = CFrame.new(0, 1, 0),
    motorName = "AuraMotor",
})
```

## Important Implementation Details

1. **VFXManager - Universal cleanup tool**:
   - Works with ANY model, not just VFX (weapons, characters, props, etc.)
   - Auto-detects and fades: Parts, MeshParts, Decals, Lights, Sounds, Particles, Beams, Trails, GUI
   - Uses 75% duration for normal display, 25% for smooth fade-out
   - Adds 0.1s buffer before Debris cleanup
   ```lua
   -- Example: fade out any model smoothly
   VFXManager.ManageVFXLifetime(anyModel, 3)
   ```

2. **ParticleEmitUtil.EmitAll**:
   - Auto-creates `workspace.VFX` folder if it doesn't exist
   - Sets transparency to 1 on BasePart/PrimaryPart
   - Default config: `{ autoDestroy = true, extraDelay = 2 }`

3. **Validation**:
   - All public functions validate input with `validateObject()`
   - Accepts `BasePart` or `Model` with `PrimaryPart`

4. **Motor6D attachment**:
   - Sets `Anchored = false` and `CanCollide = false` on attached part
   - Supports CFrame or Vector3 for orientation

5. **Client-side only**:
   - All VFX logic runs on the client
   - Server should replicate VFX triggers, not the VFX themselves

## When Modifying

- Keep `--!strict` mode
- Export types that may be used externally
- Use regions for organization
- No `warn()` or `print()` calls
- Type all function parameters and returns
- Use config tables for functions with 3+ optional params
- Follow existing patterns for consistency
