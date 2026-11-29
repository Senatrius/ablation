extends Node2D

@export var return_hold_time: float = 3.0
@export var death_delay: float = 1.5

@onready var _player: Player = $Player
@onready var _hud: HUD = $HUD
@onready var comet_spawner: CometSpawner = $CometSpawner

var _return_progress: float = 0.0
var _ending: bool = false
var _current_contract: ContractRun = null

func _ready() -> void:
	_player.destroyed.connect(_on_player_destroyed)

	comet_spawner.comet_incoming.connect(func(from_direction: Vector2, seconds: float) -> void: _hud.show_alert("Comet incoming from the %s" % HUD.compass(from_direction), seconds))

	if Session.current_contract != null:
		_current_contract = ContractRun.new(Session.current_contract, _player, Session.cargo)
		_current_contract.changed.connect(_on_contract_changed)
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
	_hud.show_distance($AsteroidField.distance_from_start(_player.global_position))

	if _return_progress >= 1.0:
		_ending = true
		Session.end_run(true, _current_contract != null and _current_contract.is_complete())

func _on_player_destroyed() -> void:
	if _ending:
		return

	_ending = true
	_hud.show_return_progress(0.0)
	await get_tree().create_timer(death_delay).timeout
	Session.end_run(false, _current_contract != null and _current_contract.is_complete())

func _on_contract_changed() -> void:
	if _current_contract.is_complete():
		print("Contract complete. Return to base.")
		return

	for objective: Objective in _current_contract.active_objectives():
		print(objective.instruction, "  ", objective.progress_text())
