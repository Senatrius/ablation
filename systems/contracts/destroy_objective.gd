class_name DestroyObjective extends Objective

@export var target_tag: StringName
@export_range(0.0, 1.0, 0.01) var leave_share: float = 0.1

var _bodies: Array[Asteroid] = []
var _start_cells: int = 0
var _percent: int = 0

func _update(run: ContractRun, _delta: float) -> void:
	for target: Node2D in run.targets(target_tag):
		if target is Asteroid and not _bodies.has(target):
			_track(target, true)

	if _start_cells <= 0:
		return

	var remaining: int = 0

	for body: Asteroid in _bodies:
		remaining += body.solid_cell_count()

	var share: float = float(remaining) / _start_cells
	var percent: int = floori(clampf((1.0 - share) / maxf(1.0 - leave_share, 0.001), 0.0, 1.0) * 100.0)

	if percent != _percent:
		_percent = percent
		progressed.emit()

	if share <= leave_share:
		_finish()

func _end() -> void:
	for body: Asteroid in _bodies:
		if body.fragment_spawned.is_connected(_on_fragment_spawned):
			body.fragment_spawned.disconnect(_on_fragment_spawned)

	_bodies.clear()

func progress_text() -> String:
	return "%d%%" % _percent

func _track(body: Asteroid, original: bool) -> void:
	_bodies.append(body)

	if original:
		_start_cells += body.solid_cell_count()

	if not body.fragment_spawned.is_connected(_on_fragment_spawned):
		body.fragment_spawned.connect(_on_fragment_spawned)

	body.tree_exiting.connect(_untrack.bind(body), CONNECT_ONE_SHOT)

func _on_fragment_spawned(fragment: Asteroid) -> void:
	if not is_complete() and not _bodies.has(fragment):
		_track(fragment, false)

func _untrack(body: Asteroid) -> void:
	_bodies.erase(body)

# One arrow per objective: the biggest remaining piece. Pointing at every fragment would clutter the edge.
func marker_positions(_run: ContractRun) -> Array[Vector2]:
	var largest: Asteroid = null

	for body: Asteroid in _bodies:
		if largest == null or body.solid_cell_count() > largest.solid_cell_count():
			largest = body

	if largest == null:
		return []

	return [largest.global_position]

func target_tags() -> Array[StringName]:
	return [target_tag]

func validate(_known_resources: Array[StringName]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if target_tag == &"":
		problems.append("destroy objective has no target_tag.")

	return problems
