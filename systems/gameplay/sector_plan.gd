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

var _field: AsteroidField

func _init(field: AsteroidField, sector_coords: Vector2i, sector_bounds: Rect2, plan_seed: int) -> void:
	_field = field
	coords = sector_coords
	bounds = sector_bounds
	rng.seed = plan_seed

func pick_definition(point: Vector2) -> AsteroidDefinition:
	return _field.pick_definition(_field.distance_from_start(point), rng)

func largest_radius() -> float:
	return _field.largest_radius()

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
	placement.rotation = rng.randf() * TAU
	placement.velocity = velocity
	placement.spin = rng.randf_range(-max_spin, max_spin)
	placements.append(placement)

	return true

func _new_seed() -> int:
	var value: int = rng.randi()

	return value if value != 0 else 1
