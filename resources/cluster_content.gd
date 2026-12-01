class_name ClusterContent extends SectorContent

@export_group("Cluster")
@export var count_min: int = 4
@export var count_max: int = 10
@export var radius_min: float = 110.0
@export var radius_max: float = 240.0
@export var gap: float = 12.0

func plan(sector: SectorPlan) -> void:
	var rng: RandomNumberGenerator = sector.rng
	var bounds: Rect2 = sector.bounds
	var radius: float = rng.randf_range(radius_min, radius_max)
	var margin: float = minf(radius + sector.largest_radius(), bounds.size.x * 0.5)
	var centre: Vector2 = Vector2(
		rng.randf_range(bounds.position.x + margin, bounds.end.x - margin),
		rng.randf_range(bounds.position.y + margin, bounds.end.y - margin))
	var velocity: Vector2 = sector.random_velocity(drift_speed)
	var count: int = rng.randi_range(count_min, count_max)

	for n: int in count:
		var definition: AsteroidDefinition = sector.pick_definition(centre)

		if definition == null:
			return

		for attempt: int in SectorPlan.PLACEMENT_ATTEMPTS:
			var offset: Vector2 = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * radius

			if sector.try_add(definition, centre + offset, gap, velocity, rotation_speed):
				break

func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if count_min < 1 or count_max < count_min:
		problems.append("cluster count range %d..%d is invalid." % [count_min, count_max])

	if radius_min <= 0.0 or radius_max < radius_min:
		problems.append("cluster radius range %.0f..%.0f is invalid." % [radius_min, radius_max])

	return problems
