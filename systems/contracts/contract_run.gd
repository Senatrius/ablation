class_name ContractRun extends RefCounted

signal changed
signal all_completed

var definition: ContractDefinition
var objectives: Array[Objective] = []
var player: Node2D
var cargo: Cargo
var origin: Vector2

var _targets: Dictionary[StringName, Array] = {}
var _next: int = 0
var _advancing: bool = false
var _complete: bool = false

func _init(contract: ContractDefinition, run_player: Node2D, run_cargo: Cargo, stage_origin: Vector2) -> void:
	definition = contract
	player = run_player
	cargo = run_cargo
	origin = stage_origin

	for template: Objective in contract.objectives:
		var objective: Objective = template.duplicate()

		objective.progressed.connect(changed.emit)
		objective.completed.connect(_on_objective_completed)
		objectives.append(objective)

func start() -> void:
	_advancing = true

	if not definition.sequential:
		for objective: Objective in objectives:
			objective.begin(self)

	_advancing = false
	_advance()

func update(delta: float) -> void:
	for objective: Objective in objectives:
		objective.update(self, delta)

func stop() -> void:
	for objective: Objective in objectives:
		objective.stop()

func is_complete() -> bool:
	return _complete

func active_objectives() -> Array[Objective]:
	var result: Array[Objective] = []

	for objective: Objective in objectives:
		if objective.is_started() and not objective.is_complete():
			result.append(objective)

	return result

func marker_positions() -> Array[Vector2]:
	var result: Array[Vector2] = []

	for objective: Objective in active_objectives():
		result.append_array(objective.marker_positions(self))

	return result

func register_target(tag: StringName, target: Node2D) -> void:
	if not _targets.has(tag):
		_targets[tag] = []

	var list: Array = _targets[tag]

	if list.has(target):
		return

	list.append(target)
	target.tree_exiting.connect(_forget_target.bind(tag, target), CONNECT_ONE_SHOT)

func targets(tag: StringName) -> Array[Node2D]:
	var result: Array[Node2D] = []
	result.assign(_targets.get(tag, []))

	return result

func _forget_target(tag: StringName, target: Node2D) -> void:
	var list: Array = _targets.get(tag, [])
	list.erase(target)

func _on_objective_completed() -> void:
	if _advancing:
		return

	_advance()

func _advance() -> void:
	_advancing = true

	if definition.sequential:
		while _next < objectives.size():
			var objective: Objective = objectives[_next]
			objective.begin(self)

			if not objective.is_complete():
				break

			_next += 1

	_advancing = false

	if not _complete and _all_objectives_complete():
		_complete = true
		all_completed.emit()

	changed.emit()

func _all_objectives_complete() -> bool:
	for objective: Objective in objectives:
		if not objective.is_complete():
			return false

	return true
