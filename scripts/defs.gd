class_name CK
extends RefCounted

## Shared constants for Crypt Keeper: layout, economy, costs, unlocks.
## Every script reads these so the numbers live in exactly one place.

# Layout (portrait 720x1280).
const LANES_Y: Array[float] = [400.0, 640.0, 880.0]
const LANE_HALF := 45.0
const CRYPT_X := 600.0
const CRYPT_FRONT := Vector2(600, 640)
const NECRO_POS := Vector2(556, 640)
const SPAWN_X := -30.0
const TOP_BAR_H := 64.0
const TOOLBAR_Y := 1100.0

# Economy.
const START_SOULS := 30
const CRYPT_MAX_HP := 30
const CORPSE_FADE := 12.0
const WAVE_CLEAR_BONUS := 5
const START_SKELETONS: Array[Vector2] = [Vector2(250, 400), Vector2(250, 640), Vector2(250, 880)]

# Raise costs and unlocks (kind 0 Skeleton, 1 Zombie, 2 Archer).
# The unlock wave is the wave number the game must have REACHED:
# Skeleton is available from the start (wave 0, before wave 1),
# Zombie from wave 2, Archer from wave 3.
const RAISE_COSTS := {0: 10, 1: 20, 2: 25}
const RAISE_NAMES := ["Skeleton", "Zombie", "Archer"]
const RAISE_UNLOCK_WAVE := {0: 0, 1: 2, 2: 3}

# Upgrades.
const UPGRADE_HP_COST := 15
const UPGRADE_HP_MAX := 5
const UPGRADE_DMG_COST := 20
const UPGRADE_DMG_MAX := 3
const UPGRADE_REPAIR_COST := 15
const UPGRADE_REPAIR_AMOUNT := 10
const UPGRADE_BOLT_COST := 25
const UPGRADE_BOLT_MAX := 3

# Necromancer bolt.
const BOLT_INTERVAL := 2.0
const BOLT_RANGE := 260.0
