class_name CollectObjective extends Objective

@export var resource: StringName
@export var amount_kg: float = 50.0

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
