class_name LandmarkContent extends SectorContent

@export var centrepieces: Array[AsteroidSpawn] = []

@export_group("Satellites")
@export var satellite_count_min: int = 2
@export var satellite_count_max: int = 5
@export var orbit_gap_min: float = 40.0
@export var orbit_gap_max: float = 180.0
@export var gap: float = 20.0

func plan(sector: SectorPlan) -> void:
	var rng: RandomNumberGenerator = sector.rng
	var bounds: Rect2 = sector.bounds
	var centre_def: AsteroidDefinition = sector.pick_definition(bounds.get_center(), centrepieces)

	if centre_def == null:
		return

	var centre_radius: float = centre_def.bounding_radius()
	var margin: float = minf(centre_radius + orbit_gap_max + sector.largest_radius(), bounds.size.x * 0.5)
	var velocity: Vector2 = sector.random_velocity(drift_speed)
	var centre: Vector2 = Vector2.ZERO
	var placed: bool = false

	for attempt: int in SectorPlan.PLACEMENT_ATTEMPTS:
		centre = Vector2(
			rng.randf_range(bounds.position.x + margin, bounds.end.x - margin),
			rng.randf_range(bounds.position.y + margin, bounds.end.y - margin))

		if sector.try_add(centre_def, centre, gap, velocity, rotation_speed):
			placed = true
			break

	if not placed:
		return

	var count: int = rng.randi_range(satellite_count_min, satellite_count_max)

	for n: int in count:
		var definition: AsteroidDefinition = sector.pick_definition(centre)

		if definition == null:
			return

		for attempt: int in SectorPlan.PLACEMENT_ATTEMPTS:
			var distance: float = centre_radius + definition.bounding_radius() + rng.randf_range(orbit_gap_min, orbit_gap_max)
			var point: Vector2 = centre + Vector2.from_angle(rng.randf() * TAU) * distance

			if sector.try_add(definition, point, gap, velocity, rotation_speed):
				break

func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if centrepieces.is_empty():
		problems.append("landmark has no centrepieces.")

	if satellite_count_min < 0 or satellite_count_max < satellite_count_min:
		problems.append("landmark satellite range %d..%d is invalid." % [satellite_count_min, satellite_count_max])

	if orbit_gap_max < orbit_gap_min:
		problems.append("landmark orbit gap range is invalid.")

	return problems
