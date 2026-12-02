class_name SectorPlan extends RefCounted

const PLACEMENT_ATTEMPTS: int = 12

class Placement:
	var sector: Vector2i
	var position: Vector2
	var radius: float
	var definition: AsteroidDefinition
	var gen_seed: int
	var tier: int
	var rotation: float
	var velocity: Vector2
	var spin: float
	var blueprint: AsteroidBlueprint

var coords: Vector2i
var bounds: Rect2
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var placements: Array[Placement] = []
var content: SectorContent

var _field: AsteroidField

func _init(field: AsteroidField, sector_coords: Vector2i, sector_bounds: Rect2, plan_seed: int) -> void:
	_field = field
	coords = sector_coords
	bounds = sector_bounds
	rng.seed = plan_seed

func pick_definition(point: Vector2, entries: Array[AsteroidSpawn] = []) -> AsteroidDefinition:
	var source: Array[AsteroidSpawn] = entries

	if source.is_empty() and content != null:
		source = content.asteroids

	var distance: float = _field.distance_from_start(point)

	if source.is_empty():
		return _field.pick_definition(distance, rng)

	var entry: AsteroidSpawn = DistanceWeighted.pick(source, distance, rng) as AsteroidSpawn

	return entry.asteroid_def if entry != null else null

func largest_radius() -> float:
	if content == null or content.asteroids.is_empty():
		return _field.largest_radius()

	return AsteroidField.largest_radius_of(content.asteroids)

func distance_from_start(point: Vector2) -> float:
	return _field.distance_from_start(point)

func origin() -> Vector2:
	return _field.origin()

func world_seed() -> int:
	return _field.world_seed()

func random_velocity(max_speed: float) -> Vector2:
	return Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, max_speed)

func try_add(definition: AsteroidDefinition, point: Vector2, gap: float, velocity: Vector2, max_spin: float) -> bool:
	var radius: float = definition.bounding_radius()

	if _field.is_reserved(point, radius):
		return false

	for other: Placement in placements:
		if other.position.distance_to(point) < other.radius + radius + gap:
			return false

	var placement: Placement = Placement.new()
	placement.sector = coords
	placement.position = point
	placement.radius = radius
	placement.definition = definition
	placement.gen_seed = _new_seed()
	placement.tier = _field.tier_at(_field.distance_from_start(point), rng)

	if content != null and content.max_tier >= 0:
		placement.tier = mini(placement.tier, content.max_tier)

	placement.rotation = rng.randf() * TAU
	placement.velocity = velocity
	placement.spin = rng.randf_range(-max_spin, max_spin)
	placements.append(placement)

	return true

func _new_seed() -> int:
	var value: int = rng.randi()

	return value if value != 0 else 1
