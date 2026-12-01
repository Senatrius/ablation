class_name CollectObjective extends Objective

@export var resource: StringName
@export var amount_kg: float = 50.0
@export var hint_tag: StringName

var _cargo: Cargo
var _needed: int = 0
var _have: int = 0

func _begin(run: ContractRun) -> void:
	_cargo = run.cargo
	_needed = Mass.from_kg(amount_kg)

	_cargo.changed.connect(_check)

	_check()

func _end() -> void:
	if _cargo != null and _cargo.changed.is_connected(_check):
		_cargo.changed.disconnect(_check)

func marker_positions(run: ContractRun) -> Array[Vector2]:
	if hint_tag == &"":
		return []

	var result: Array[Vector2] = []

	for target: Node2D in run.targets(hint_tag):
		result.append(target.global_position)

	return result

func target_tags() -> Array[StringName]:
	if hint_tag == &"":
		return []

	return [hint_tag]

func progress_text() -> String:
	return "%s / %s" % [Mass.format(_have), Mass.format(_needed)]

func _check() -> void:
	var have: int = mini(_cargo.contents().get(resource, 0), _needed)

	if have != _have:
		_have = have
		progressed.emit()

	if _have >= _needed:
		_finish()

func validate(known_resources: Array[StringName]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if not known_resources.has(resource):
		problems.append("collect objective wants unknown resource '%s'." % resource)

	if amount_kg <= 0.0:
		problems.append("collect objective has amount %.2f kg." % amount_kg)

	return problems
