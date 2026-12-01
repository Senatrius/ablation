class_name DistanceWeighted extends Resource

@export_range(0.0, 1.0, 0.05, "or_greater") var spawn_weight: float = 1.0

@export_group("Distance")
@export var min_distance: float = 0.0
@export var max_distance: float = 0.0
@export var fade: float = 500.0

func weight_at(distance: float) -> float:
	if distance < min_distance:
		return 0.0
	if max_distance > 0.0 and distance > max_distance:
		return 0.0

	var weight: float = spawn_weight

	if fade > 0.0:
		if min_distance > 0.0:
			weight *= clampf((distance - min_distance) / fade, 0.0, 1.0)
		if max_distance > 0.0:
			weight *= clampf((max_distance - distance) / fade, 0.0, 1.0)

	return weight

static func pick(entries: Array, distance: float, rng: RandomNumberGenerator) -> DistanceWeighted:
	var total: float = 0.0

	for entry: DistanceWeighted in entries:
		total += entry.weight_at(distance)

	if total <= 0.0:
		return null

	var roll: float = rng.randf() * total
	var last: DistanceWeighted = null

	for entry: DistanceWeighted in entries:
		var weight: float = entry.weight_at(distance)

		if weight <= 0.0:
			continue

		last = entry
		roll -= weight

		if roll <= 0.0:
			return entry

	return last
