extends Node2D

@export var return_hold_time: float = 3.0
@export var death_delay: float = 1.5
@export var contract_done_alert_time: float = 4.0
@export var set_piece_clearance: float = 60.0

@export_group("Markers")
@export var objective_marker: MarkerStyle
@export var comet_marker: MarkerStyle

@export_group("Minimap")
@export var map_asteroid_color: Color = Color(0.7, 0.72, 0.78)
@export var map_comet_color: Color = Color(0.4, 0.95, 1.0)

@onready var _player: Player = $Player
@onready var _hud: HUD = $HUD
@onready var _field: AsteroidField = $AsteroidField
@onready var comet_spawner: CometSpawner = $CometSpawner

var _return_progress: float = 0.0
var _ending: bool = false
var _current_contract: ContractRun = null

func _ready() -> void:
	_player.destroyed.connect(_on_player_destroyed)

	comet_spawner.comet_incoming.connect(func(from_direction: Vector2, seconds: float) -> void: _hud.show_alert("Comet incoming from the %s" % HUD.compass(from_direction), seconds))
	_hud.add_marker_source(comet_spawner.marker_positions, comet_marker)
	_hud.minimap.follow(_player)
	_hud.minimap.add_body_source(_field.tracked_asteroids, map_asteroid_color)
	_hud.minimap.add_body_source(comet_spawner.bodies, map_comet_color)

	if Session.current_contract == null:
		_field.start()
		return

	var origin: Vector2 = _player.global_position
	_current_contract = ContractRun.new(Session.current_contract, _player, Session.cargo, origin)
	_field.start_distance = Session.current_contract.tier * _field.tier_step


	if not Session.current_contract.sector_contents.is_empty():
		_field.contents = Session.current_contract.sector_contents

	_spawn_set_pieces(Session.current_contract, origin)
	_field.start()

	_current_contract.all_completed.connect(_on_contract_completed)
	_hud.show_contract(_current_contract)
	_hud.add_marker_source(_current_contract.marker_positions, objective_marker)

	_current_contract.start()

func _physics_process(delta: float) -> void:
	if _current_contract != null and not _ending:
		_current_contract.update(delta)

func _exit_tree() -> void:
	if _current_contract != null:
		_current_contract.stop()

func _process(delta: float) -> void:
	if _ending:
		return

	if Input.is_action_pressed(&"return_to_base"):
		_return_progress += delta / return_hold_time
	else:
		_return_progress = 0.0

	_hud.show_return_progress(_return_progress)
	_hud.show_distance(_field.distance_from_start(_player.global_position))

	if _return_progress >= 1.0:
		_ending = true
		Session.end_run(true, _contract_done())

func _spawn_set_pieces(contract: ContractDefinition, origin: Vector2) -> void:
	var pieces: Array[SetPiece] = contract.set_pieces

	if pieces.is_empty():
		return

	var seeds: Array[int] = []
	var tiers: Array[int] = []

	for piece: SetPiece in pieces:
		seeds.append(piece.gen_seed if piece.gen_seed != 0 else randi() | 1)
		tiers.append(maxi(contract.tier + piece.tier_offset, 0))

	var blueprints: Array[AsteroidBlueprint] = []
	blueprints.resize(pieces.size())

	var group: int = WorkerThreadPool.add_group_task(func(n: int) -> void:
		blueprints[n] = AsteroidBlueprint.generate(pieces[n].asteroid_def, seeds[n], false, tiers[n]), pieces.size())
	WorkerThreadPool.wait_for_group_task_completion(group)

	for n: int in pieces.size():
		var piece: SetPiece = pieces[n]
		var asteroid: Asteroid = _field.place(blueprints[n], origin + piece.position, deg_to_rad(piece.rotation_degrees), piece.velocity, piece.angular_velocity)

		_field.pin(asteroid)
		_field.reserve(origin + piece.position, piece.asteroid_def.bounding_radius() + set_piece_clearance)

		if piece.tag != &"":
			_current_contract.register_target(piece.tag, asteroid)

func _contract_done() -> bool:
	return _current_contract != null and _current_contract.is_complete()

func _on_player_destroyed() -> void:
	if _ending:
		return

	_ending = true
	_hud.show_return_progress(0.0)
	await get_tree().create_timer(death_delay).timeout
	Session.end_run(false, _contract_done())

func _on_contract_completed() -> void:
	_hud.show_alert("Contract complete. Hold [R] to return to base.", contract_done_alert_time)
