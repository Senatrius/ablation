class_name ReachObjective extends Objective

const PROGRESS_STEP: int = 1

@export var position: Vector2
@export var radius: float = 64.0

var _remaining: int = -1

func _update(run: ContractRun, _delta: float) -> void:
	if not is_instance_valid(run.player):
		return

	var distance: float = run.player.global_position.distance_to(target_position(run))

	if distance <= radius:
		_finish()
		return

	var remaining: int = ceili((distance - radius) / PROGRESS_STEP) * PROGRESS_STEP

	if remaining != _remaining:
		_remaining = remaining
		progressed.emit()

func target_position(run: ContractRun) -> Vector2:
	return run.origin + position

func marker_positions(run: ContractRun) -> Array[Vector2]:
	return [target_position(run)]

func progress_text() -> String:
	if _remaining < 0:
		return ""

	return "%s away" % Format.number(_remaining)

func validate(_known_resources: Array[StringName]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if radius <= 0.0:
		problems.append("reach objective has radius %.1f; it can never complete." % radius)

	return problems
