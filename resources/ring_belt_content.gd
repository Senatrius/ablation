class_name RingBeltContent extends SectorContent

@export_group("Ring")
@export var radius: float = 3500.0
@export var width: float = 450.0
@export var spacing: float = 115.0
@export var gap: float = 16.0
@export var soft_edges: bool = true

@export_group("Openings")
@export_range(0, 16) var opening_count: int = 3
@export var opening_width: float = 300.0

@export_group("Wobble")
@export var wobble: float = 120.0
@export var wobble_waves: int = 5

func _init() -> void:
	exclusive = true

func plan(sector: SectorPlan) -> void:
	var bounds: Rect2 = sector.bounds
	var origin: Vector2 = sector.origin()
	var reach: float = width * 0.5 + wobble
	var nearest: float = sector.distance_from_start(origin.clamp(bounds.position, bounds.end))
	var farthest: float = sector.distance_from_start(_farthest_corner(bounds, origin))

	if farthest < radius - reach or nearest > radius + reach:
		return

	var ring_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	ring_rng.seed = hash([sector.world_seed(), radius, width])

	var phase: float = ring_rng.randf() * TAU
	var direction: float = 1.0 if ring_rng.randf() < 0.5 else -1.0
	var openings: PackedFloat32Array = PackedFloat32Array()
	var opening_offset: float = ring_rng.randf() * TAU

	for n: int in opening_count:
		openings.append(opening_offset + TAU * n / opening_count + ring_rng.randf_range(-0.3, 0.3))

	var rng: RandomNumberGenerator = sector.rng
	var attempts: int = int(bounds.get_area() / (spacing * spacing))

	for n: int in attempts:
		var point: Vector2 = Vector2(rng.randf_range(bounds.position.x, bounds.end.x), rng.randf_range(bounds.position.y, bounds.end.y))
		var keep_roll: float = rng.randf()
		var offset: Vector2 = point - origin
		var angle: float = offset.angle()
		var centre_line: float = radius + wobble * sin(angle * wobble_waves + phase)
		var off_centre: float = absf(sector.distance_from_start(point) - centre_line) / (width * 0.5)

		if off_centre > 1.0:
			continue

		if soft_edges and keep_roll > 1.0 - off_centre * off_centre:
			continue

		if _in_opening(angle, offset.length(), openings):
			continue

		var definition: AsteroidDefinition = sector.pick_definition(point)

		if definition == null:
			return

		var velocity: Vector2 = offset.normalized().orthogonal() * drift_speed * direction
		sector.try_add(definition, point, gap, velocity, rotation_speed)

func _in_opening(angle: float, distance: float, openings: PackedFloat32Array) -> bool:
	if distance <= 0.0:
		return false

	var half_angle: float = opening_width * 0.5 / distance

	for opening: float in openings:
		if absf(angle_difference(angle, opening)) < half_angle:
			return true

	return false

func _farthest_corner(bounds: Rect2, from: Vector2) -> Vector2:
	var corner: Vector2 = Vector2(
		bounds.position.x if absf(from.x - bounds.position.x) > absf(from.x - bounds.end.x) else bounds.end.x,
		bounds.position.y if absf(from.y - bounds.position.y) > absf(from.y - bounds.end.y) else bounds.end.y)

	return corner

func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if radius <= 0.0 or width <= 0.0:
		problems.append("ring belt needs a positive radius and width.")

	if spacing <= 0.0:
		problems.append("ring belt spacing must be positive.")

	return problems
