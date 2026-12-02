@abstract
class_name SectorContent extends DistanceWeighted

@export_group("Motion")
@export var asteroids: Array[AsteroidSpawn] = []
@export var max_tier: int = -1
@export var exclusive: bool = false
@export var drift_speed: float = 10.0
@export var rotation_speed: float = 0.3

@abstract
func plan(sector: SectorPlan) -> void

func validate() -> PackedStringArray:
	return PackedStringArray()
