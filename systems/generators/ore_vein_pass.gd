class_name OreVeinPass extends GenerationPass
@warning_ignore_start("integer_division")

@export var ore: MaterialDefinition
@export_range(0.0, 1.0, 0.01) var chance: float = 0.1
@export var min_tier: int = 0
@export var hosts: Array[MaterialDefinition] = []

@export_group("Shape")
@export var vein_frequency: float = 1.5
@export_range(0.01, 0.3, 0.005) var thickness: float = 0.12
@export_range(0.0, 1.0, 0.05) var coverage: float = 0.2
@export var depth_range: Vector2 = Vector2(0.05, 0.8)

func apply(generator: AsteroidGenerator, cells: PackedByteArray, size: Vector2i, rng: RandomNumberGenerator) -> PackedByteArray:
	if ore == null or generator.tier < min_tier or rng.randf() >= chance:
		return cells

	var id: int = generator.material_id(ore)
	var radius: float = minf(size.x, size.y) * 0.42

	var veins: FastNoiseLite = FastNoiseLite.new()
	veins.seed = rng.randi()
	veins.frequency = vein_frequency / radius
	veins.fractal_octaves = 2  # a little extra wiggle along each vein

	var patches: FastNoiseLite = FastNoiseLite.new()
	patches.seed = rng.randi()
	patches.frequency = 1.0 / radius
	patches.fractal_type = FastNoiseLite.FRACTAL_NONE

	var vein_values: PackedByteArray = veins.get_image(size.x, size.y, false, false, false).get_data()
	var patch_values: PackedByteArray = patches.get_image(size.x, size.y, false, false, false).get_data()
	var patch_threshold: float = 1.0 - coverage * 2.0
	var result: PackedByteArray = cells.duplicate()

	for i: int in result.size():
		var cell: int = result[i]
		if cell == 0:
			continue

		var depth: float = generator.depth[i]
		if depth < depth_range.x or depth > depth_range.y:
			continue

		if not _is_host(generator.materials[cell - 1]):
			continue

		if patch_values[i] / 127.5 - 1.0 < patch_threshold:
			continue

		if absf(vein_values[i] / 127.5 - 1.0) < thickness:
			result[i] = id

	return result


func _is_host(material: MaterialDefinition) -> bool:
	if not hosts.is_empty():
		return hosts.has(material)

	return material.effect == MaterialDefinition.Effects.NORMAL and material != ore and material.yields == &"stone"
