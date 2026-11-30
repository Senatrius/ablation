@abstract
class_name Objective extends Resource

signal progressed
signal completed

@export_multiline var instruction: String

var _started: bool = false
var _complete: bool = false

func begin(run: ContractRun) -> void:
	if _started:
		return

	_started = true
	_begin(run)

func update(run: ContractRun, delta: float) -> void:
	if _started and not _complete:
		_update(run, delta)

func stop() -> void:
	if _started and not _complete:
		_end()

func is_started() -> bool:
	return _started

func is_complete() -> bool:
	return _complete

func progress_text() -> String:
	return ""

func validate(_known_resources: Array[StringName]) -> PackedStringArray:
	return PackedStringArray()

func target_tags() -> Array[StringName]:
	return []

## World positions the HUD should point at while this objective is active.
func marker_positions(_run: ContractRun) -> Array[Vector2]:
	return []

func _begin(_run: ContractRun) -> void:
	pass

func _update(_run: ContractRun, _delta: float) -> void:
	pass

func _end() -> void:
	pass

func _finish() -> void:
	if _complete:
		return

	_complete = true
	_end()

	progressed.emit()
	completed.emit()
