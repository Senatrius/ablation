class_name ReachObjective extends Objective

@export var position: Vector2
@export var radius: float = 64.0

func _update(run: ContractRun, _delta: float) -> void:
	if not is_instance_valid(run.player):
		return

	if run.player.global_position.distance_squared_to(position) <= radius * radius:
		_finish()

func validate(_known_resources: Array[StringName]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if radius <= 0.0:
		problems.append("reach objective has radius %.1f; it can never complete." % radius)

	return problems
