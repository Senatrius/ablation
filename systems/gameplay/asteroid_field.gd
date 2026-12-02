class_name AsteroidField extends Node2D

@export var asteroid_scene: PackedScene
@export var spawn_entries: Array[AsteroidSpawn] = []
@export var contents: Array[SectorContent] = []
@export var overlays: Array[SectorContent] = []

@export_group("Sectors")
@export var sector_size: float = 1000.0
@export var activate_margin: float = 500.0
@export var freeze_distance: float = 2000.0
@export_range(1, 1000, 1, "or_greater") var max_frozen_sectors: int = 100
@export var safe_radius: float = 200.0
@export var spawns_per_frame: int = 2

@export_group("Difficulty")
@export var tier_step: float = 2500.0
@export var start_distance: float = 0.0

@export_group("Debug")
@export var print_timings: bool = false

class Batch:
	var sector: Vector2i
	var group: int
	var placements: Array[SectorPlan.Placement] = []

class Reservation:
	var centre: Vector2
	var radius: float

var _origin: Vector2 = Vector2.ZERO
var _asteroids: Array[Asteroid] = []
var _pinned: Dictionary[Asteroid, bool] = {}
var _started: bool = false
var _player: RigidBody2D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _world_seed: int = 0
var _largest_radius: float = 0.0
var _reservations: Array[Reservation] = []
var _active: Dictionary[Vector2i, bool] = {}
var _planned: Dictionary[Vector2i, bool] = {}
var _frozen: Dictionary[Vector2i, Array] = {}
var _batches: Array[Batch] = []
var _ready_placements: Array[SectorPlan.Placement] = []

func _ready() -> void:
	_rng.randomize()
	_world_seed = _rng.randi()

	_largest_radius = largest_radius_of(spawn_entries)

	_player = get_tree().get_first_node_in_group("player") as RigidBody2D

	if is_instance_valid(_player):
		_origin = _player.global_position
		reserve(_origin, safe_radius)

	for child: Node in get_children():
		if child is Asteroid:
			_track(child)

func start() -> void:
	if _started:
		return

	_started = true

	if OS.is_debug_build():
		_validate_contents()

	_prepopulate()

func _exit_tree() -> void:
	for batch: Batch in _batches:
		WorkerThreadPool.wait_for_group_task_completion(batch.group)

	_batches.clear()


	for sector: Vector2i in _frozen.keys():
		_free_frozen(sector)

func _physics_process(_delta: float) -> void:
	if not _started or not is_instance_valid(_player):
		return

	_update_sectors()
	_freeze_orphans()
	_collect_batches()
	_place_ready()

func distance_from_start(point: Vector2) -> float:
	return start_distance + point.distance_to(_origin)

func tier_at(distance: float, rng: RandomNumberGenerator = null) -> int:
	var roller: RandomNumberGenerator = rng if rng != null else _rng
	var exact: float = distance / tier_step
	var tier: int = floori(exact)

	if roller.randf() < exact - tier:
		tier += 1

	return tier

func view_radius() -> float:
	var view: Vector2 = get_viewport_rect().size
	var camera: Camera2D = get_viewport().get_camera_2d()

	if camera != null:
		view /= camera.zoom

	return view.length() * 0.5

func pick_definition(distance: float, rng: RandomNumberGenerator) -> AsteroidDefinition:
	var entry: AsteroidSpawn = DistanceWeighted.pick(spawn_entries, distance, rng) as AsteroidSpawn

	return entry.asteroid_def if entry != null else null

func tracked_asteroids() -> Array[Asteroid]:
	return _asteroids.duplicate()

func largest_radius() -> float:
	return _largest_radius


static func largest_radius_of(entries: Array[AsteroidSpawn]) -> float:
	var result: float = 0.0

	for entry: AsteroidSpawn in entries:
		result = maxf(result, entry.asteroid_def.bounding_radius())

	return result

func origin() -> Vector2:
	return _origin

func world_seed() -> int:
	return _world_seed

func reserve(centre: Vector2, radius: float) -> void:
	var reservation: Reservation = Reservation.new()
	reservation.centre = centre
	reservation.radius = radius
	_reservations.append(reservation)

func is_reserved(point: Vector2, radius: float) -> bool:
	for reservation: Reservation in _reservations:
		if reservation.centre.distance_to(point) < reservation.radius + radius:
			return true

	return false

func place(bp: AsteroidBlueprint, world_position: Vector2, start_rotation: float, velocity: Vector2, spin: float) -> Asteroid:
	var asteroid: Asteroid = asteroid_scene.instantiate() as Asteroid
	asteroid.blueprint = bp
	asteroid.asteroid_def = bp.asteroid_def
	asteroid.position = to_local(world_position)
	asteroid.rotation = start_rotation
	asteroid.linear_velocity = velocity
	asteroid.angular_velocity = spin
	add_child(asteroid)

	_track(asteroid)

	return asteroid

func pin(asteroid: Asteroid) -> void:
	if _pinned.has(asteroid):
		return

	_pinned[asteroid] = true

	if not asteroid.fragment_spawned.is_connected(pin):
		asteroid.fragment_spawned.connect(pin)

	asteroid.tree_exiting.connect(_unpin.bind(asteroid), CONNECT_ONE_SHOT)

func _unpin(asteroid: Asteroid) -> void:
	_pinned.erase(asteroid)

func _prepopulate() -> void:
	if not is_instance_valid(_player):
		return

	var placements: Array[SectorPlan.Placement] = []

	for sector: Vector2i in _sectors_near(_player.global_position, _activate_radius()):
		_active[sector] = true
		_planned[sector] = true
		placements.append_array(_plan_sector(sector))

	if placements.is_empty():
		return

	var group: int = WorkerThreadPool.add_group_task(_build_placement.bind(placements), placements.size())
	WorkerThreadPool.wait_for_group_task_completion(group)

	for placement: SectorPlan.Placement in placements:
		_place_planned(placement)

func _plan_sector(sector: Vector2i) -> Array[SectorPlan.Placement]:
	var plan: SectorPlan = SectorPlan.new(self, sector, _sector_rect(sector), hash([_world_seed, sector.x, sector.y]))
	var claimed: bool = false

	for overlay: SectorContent in overlays:
		var before: int = plan.placements.size()
		plan.content = overlay
		overlay.plan(plan)

		if overlay.exclusive and plan.placements.size() > before:
			claimed = true

	if claimed:
		return plan.placements

	var content: SectorContent = DistanceWeighted.pick(contents, distance_from_start(plan.bounds.get_center()), plan.rng) as SectorContent

	if content != null:
		plan.content = content
		content.plan(plan)

	return plan.placements

func _update_sectors() -> void:
	var here: Vector2 = _player.global_position

	for sector: Vector2i in _sectors_near(here, _activate_radius()):
		if not _active.has(sector):
			_activate(sector)

	var freeze_at: float = maxf(freeze_distance, _activate_radius() + sector_size * 0.5)

	for sector: Vector2i in _active.keys():
		if _distance_to_sector(here, sector) > freeze_at:
			_active.erase(sector)

func _activate(sector: Vector2i) -> void:
	_active[sector] = true

	_thaw(sector)

	if _planned.has(sector):
		return

	_planned[sector] = true

	var placements: Array[SectorPlan.Placement] = _plan_sector(sector)

	if placements.is_empty():
		return

	var batch: Batch = Batch.new()
	batch.sector = sector
	batch.placements = placements
	batch.group = WorkerThreadPool.add_group_task(_build_placement.bind(placements), placements.size())
	_batches.append(batch)

func _build_placement(index: int, placements: Array[SectorPlan.Placement]) -> void:
	var placement: SectorPlan.Placement = placements[index]
	placement.blueprint = AsteroidBlueprint.generate(placement.definition, placement.gen_seed, false, placement.tier)

func _collect_batches() -> void:
	for n: int in range(_batches.size() - 1, -1, -1):
		var batch: Batch = _batches[n]

		if not WorkerThreadPool.is_group_task_completed(batch.group):
			continue

		WorkerThreadPool.wait_for_group_task_completion(batch.group)
		_batches.remove_at(n)

		if print_timings:
			for placement: SectorPlan.Placement in batch.placements:
				print("%s: %.1f ms %s" % [placement.definition.id, placement.blueprint.total_ms(), placement.blueprint.timings])

		_ready_placements.append_array(batch.placements)

func _place_ready() -> void:
	var placed: int = 0

	while placed < spawns_per_frame and not _ready_placements.is_empty():
		var placement: SectorPlan.Placement = _ready_placements.pop_front()

		if _place_planned(placement):
			placed += 1

func _place_planned(placement: SectorPlan.Placement) -> bool:
	if not _is_clear(placement.position, placement.radius):
		return false

	place(placement.blueprint, placement.position, placement.rotation, placement.velocity, placement.spin)

	return true

func _freeze_orphans() -> void:
	for n: int in range(_asteroids.size() - 1, -1, -1):
		var asteroid: Asteroid = _asteroids[n]

		if _pinned.has(asteroid) or asteroid.is_queued_for_deletion():
			continue

		var sector: Vector2i = _sector_of(asteroid.global_position)

		if not _active.has(sector):
			_freeze(asteroid, sector)

func _freeze(asteroid: Asteroid, sector: Vector2i) -> void:
	remove_child(asteroid)

	var stored: Array = _frozen.get(sector, [])
	_frozen.erase(sector)
	stored.append(asteroid)
	_frozen[sector] = stored

	while _frozen.size() > max_frozen_sectors:
		var oldest: Vector2i = _frozen.keys()[0]
		_free_frozen(oldest)
		_planned.erase(oldest)

func _thaw(sector: Vector2i) -> void:
	if not _frozen.has(sector):
		return

	for entry: Variant in _frozen[sector]:
		if is_instance_valid(entry):
			var asteroid: Asteroid = entry
			add_child(asteroid)
			_track(asteroid)

	_frozen.erase(sector)

func _free_frozen(sector: Vector2i) -> void:
	for entry: Variant in _frozen[sector]:
		if is_instance_valid(entry):
			(entry as Asteroid).free()

	_frozen.erase(sector)

func _is_clear(point: Vector2, radius: float) -> bool:
	for asteroid: Asteroid in _asteroids:
		var other_radius: float = maxf(asteroid.size.x, asteroid.size.y) * 0.5

		if asteroid.global_position.distance_to(point) < radius + other_radius:
			return false

	return true

func _activate_radius() -> float:
	return view_radius() + activate_margin

func _sectors_near(point: Vector2, radius: float) -> Array[Vector2i]:
	var low: Vector2i = _sector_of(point - Vector2.ONE * radius)
	var high: Vector2i = _sector_of(point + Vector2.ONE * radius)
	var result: Array[Vector2i] = []

	for x: int in range(low.x, high.x + 1):
		for y: int in range(low.y, high.y + 1):
			var sector: Vector2i = Vector2i(x, y)

			if _distance_to_sector(point, sector) <= radius:
				result.append(sector)

	return result

func _sector_of(point: Vector2) -> Vector2i:
	return Vector2i((point / sector_size).floor())

func _sector_rect(sector: Vector2i) -> Rect2:
	return Rect2(Vector2(sector) * sector_size, Vector2.ONE * sector_size)

func _distance_to_sector(point: Vector2, sector: Vector2i) -> float:
	var rect: Rect2 = _sector_rect(sector)

	return point.distance_to(point.clamp(rect.position, rect.end))

func _validate_contents() -> void:
	if contents.is_empty():
		push_warning("AsteroidField has no sector contents; the field will be empty.")

		_validate_list(contents, "sector content")
	_validate_list(overlays, "overlay")

func _validate_list(list: Array[SectorContent], label: String) -> void:
	for n: int in list.size():
		if list[n] == null:
			push_error("AsteroidField: %s %d is empty." % [label, n])
			continue

		for problem: String in list[n].validate():
			push_error("AsteroidField: %s %d: %s" % [label, n, problem])

func _track(asteroid: Asteroid) -> void:
	if _asteroids.has(asteroid):
		return

	_asteroids.append(asteroid)

	if not asteroid.fragment_spawned.is_connected(_track):
		asteroid.fragment_spawned.connect(_track)

	asteroid.tree_exiting.connect(_untrack.bind(asteroid), CONNECT_ONE_SHOT)

func _untrack(asteroid: Asteroid) -> void:
	_asteroids.erase(asteroid)
