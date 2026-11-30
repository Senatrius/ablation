class_name CometSpawner extends Node

signal comet_incoming(from_direction: Vector2, seconds: float)
signal comet_arrived(comet: Asteroid)

@export var asteroid_scene: PackedScene
@export var comet_def: AsteroidDefinition
@export var field: AsteroidField

@export_group("Timing")
@export var comets_per_minute: float = 0.4
@export var min_distance: float = 3000.0
@export var warning_time: float = 6.0

@export_group("Path")
@export var speed_range: Vector2 = Vector2(110.0, 160.0)
@export var max_miss_distance: float = 150.0
@export var spawn_margin: float = 200.0
@export var despawn_distance: float = 2000.0

var _player: RigidBody2D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _clock: float = 0.0

var _incoming: bool = false
var _incoming_from: Vector2 = Vector2.ZERO
var _arrival_time: float = 0.0
var _blueprint: AsteroidBlueprint
var _task: int = -1

var _bodies: Array[Asteroid] = []

func _ready() -> void:
	_rng.randomize()
	_player = get_tree().get_first_node_in_group(&"player") as RigidBody2D

func _exit_tree() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		return

	_clock += delta
	_despawn_far()

	if _task != -1 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

	if _incoming:
		if _clock >= _arrival_time and _blueprint != null:
			_launch()
		return

	if not _bodies.is_empty():
		return
	if field.distance_from_start(_player.global_position) < min_distance:
		return

	if _rng.randf() < comets_per_minute * delta / 60.0:
		_announce()

## The incoming direction during the warning, then the largest piece while it's still approaching.
func marker_positions() -> Array[Vector2]:
	if not is_instance_valid(_player):
		return []

	var ship: Vector2 = _player.global_position

	if _incoming:
		return [ship + _incoming_from * (field.view_radius() + spawn_margin)]

	var largest: Asteroid = null

	for body: Asteroid in _bodies:
		var approaching: bool = body.linear_velocity.dot(ship - body.global_position) > 0.0

		if approaching and (largest == null or body.solid_cell_count() > largest.solid_cell_count()):
			largest = body

	if largest == null:
		return []

	return [largest.global_position]

func _announce() -> void:
	_incoming = true
	_incoming_from = Vector2.from_angle(_rng.randf() * TAU)
	_arrival_time = _clock + warning_time

	var tier: int = field.tier_at(field.distance_from_start(_player.global_position))
	var comet_seed: int = _rng.randi() | 1  # never 0, which means "random" to an asteroid
	_task = WorkerThreadPool.add_task(_build_in_background.bind(comet_seed, tier))

	comet_incoming.emit(_incoming_from, warning_time)

func _build_in_background(comet_seed: int, tier: int) -> void:
	var bp: AsteroidBlueprint = AsteroidBlueprint.generate(comet_def, comet_seed, false, tier)
	_receive_blueprint.call_deferred(bp)

func _receive_blueprint(bp: AsteroidBlueprint) -> void:
	_blueprint = bp

func _launch() -> void:
	var bp: AsteroidBlueprint = _blueprint
	_blueprint = null
	_incoming = false

	var radius: float = maxf(bp.size.x, bp.size.y) * 0.5
	var ship: Vector2 = _player.global_position
	var start: Vector2 = ship + _incoming_from * (field.view_radius() + spawn_margin + radius)
	var aim: Vector2 = ship + _incoming_from.orthogonal() * _rng.randf_range(-max_miss_distance, max_miss_distance)
	var velocity: Vector2 = (aim - start).normalized() * _rng.randf_range(speed_range.x, speed_range.y)

	var comet: Asteroid = asteroid_scene.instantiate() as Asteroid
	comet.blueprint = bp
	comet.asteroid_def = bp.asteroid_def
	comet.position = field.to_local(start)
	comet.rotation = velocity.angle()
	comet.linear_velocity = velocity
	comet.angular_velocity = 0.0
	comet.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	comet.linear_damp = 0.0

	field.add_child(comet)
	_track(comet)
	comet_arrived.emit(comet)

func _despawn_far() -> void:
	for n: int in range(_bodies.size() - 1, -1, -1):
		var body: Asteroid = _bodies[n]
		var offset: Vector2 = body.global_position - _player.global_position

		if offset.length() > despawn_distance and body.linear_velocity.dot(offset) > 0.0:
			body.queue_free()

func _track(body: Asteroid) -> void:
	if _bodies.has(body):
		return
	_bodies.append(body)

	if not body.fragment_spawned.is_connected(_track):
		body.fragment_spawned.connect(_track)
	body.tree_exiting.connect(_untrack.bind(body))

func _untrack(body: Asteroid) -> void:
	_bodies.erase(body)
