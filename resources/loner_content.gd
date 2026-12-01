class_name LonerContent extends SectorContent

@export_group("Loners")
@export var count_min: int = 1
@export var count_max: int = 2
@export var gap: float = 40.0

func plan(sector: SectorPlan) -> void:
	var rng: RandomNumberGenerator = sector.rng
	var count: int = rng.randi_range(count_min, count_max)

	for n: int in count:
		var definition: AsteroidDefinition = sector.pick_definition(sector.bounds.get_center())

		if definition == null:
			return

		var inner: Rect2 = sector.bounds.grow(-definition.bounding_radius())
		var velocity: Vector2 = sector.random_velocity(drift_speed)

		for attempt: int in SectorPlan.PLACEMENT_ATTEMPTS:
			var point: Vector2 = Vector2(rng.randf_range(inner.position.x, inner.end.x), rng.randf_range(inner.position.y, inner.end.y))

			if sector.try_add(definition, point, gap, velocity, rotation_speed):
				break

func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if count_min < 1 or count_max < count_min:
		problems.append("loner count range %d..%d is invalid." % [count_min, count_max])

	return problems
