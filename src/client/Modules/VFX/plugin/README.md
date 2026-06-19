# Particle Converter Plugin

A Roblox Studio plugin for converting ParticleEmitters to the VFX naming convention system and testing particle effects.

## Installation

### Method 1: Local Plugins Folder

1. Open Roblox Studio
2. Go to **Plugins** tab → **Plugins Folder** (opens the local plugins directory)
3. Copy `ParticleConverterPlugin.lua` into this folder
4. Restart Roblox Studio
5. The plugin appears in the toolbar as **Particle Converter**

### Method 2: Manual Path

Copy the file to:
- **Windows**: `%LOCALAPPDATA%\Roblox\Plugins\ParticleConverterPlugin.lua`
- **Mac**: `~/Documents/Roblox/Plugins/ParticleConverterPlugin.lua`

Then restart Roblox Studio.

### Method 3: Script in Studio

1. In Roblox Studio, right-click on **ServerStorage** or any folder
2. Insert → **Script**
3. Copy-paste the entire content of `ParticleConverterPlugin.lua`
4. Right-click the script → **Save as Local Plugin...**
5. Name it `ParticleConverterPlugin`
6. Restart Studio

## Features

### Converter Tab
Converts existing ParticleEmitters to the VFX naming convention.

| Option | Description |
|--------|-------------|
| **Output name** | Name for the converted Part/Model |
| **Special Model** | Preserves individual parts structure with WeldConstraints |
| **Loop Mode** | Uses `Loop` nomenclature instead of `Emit_N` |

### Tester Tab
Test particle effects directly in Studio.

| Button | Description |
|--------|-------------|
| **EMIT ALL** | Emits/enables all particles following the naming convention |

## Usage

### Converting Particles

1. Select a Part or Model with ParticleEmitters
2. Open the plugin (Particle Tools button)
3. Enter an output name
4. Check options if needed
5. Click **CONVERT**

Output: `ReplicatedStorage.Assets.ParticleConverted.[YourName]`

### Testing Particles

1. Select a converted Part/Model
2. Switch to **Tester** tab
3. Click **EMIT ALL**

If the object is in ReplicatedStorage, a clone is spawned at the camera's raycast position.

## Conversion Rules

| Source | Default Output | Loop Mode Output |
|--------|----------------|------------------|
| Rate 50 | `Emit_50` | `Loop` |
| Multiple same rate | `Emit_50`, `Emit_50b` | `Loop`, `Loopb` |
| Different rates | `Emit_50`, `Emit_100` | `Loop`, `Loopb` |

Emitters are grouped by **rate** and **position** (0.1 stud tolerance).
