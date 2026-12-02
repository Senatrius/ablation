class_name HUD extends CanvasLayer

@onready var cargo_label: Label = $CargoLabel
@onready var return_label: Label = $ReturnLabel
@onready var distance_label: Label = $DistanceLabel
@onready var alert_label: Label = $AlertLabel
@onready var contract_label: Label = $ContractLabel
@onready var markers: MarkerLayer = $MarkerLayer
@onready var minimap: Minimap = $Minimap

var _marker_registry: MarkerRegistry = MarkerRegistry.new()
var _contract: ContractRun = null
var _contract_refresh_queued: bool = false

func _ready() -> void:
	markers.registry = _marker_registry
	minimap.registry = _marker_registry
	contract_label.hide()
	Session.cargo.changed.connect(_refresh)
	_refresh()
	return_label.hide()

func add_marker_source(source: Callable, style: MarkerStyle) -> void:
	_marker_registry.add_source(source, style)

func show_return_progress(ratio: float) -> void:
	return_label.visible = ratio > 0.0
	return_label.text = "[R]eturning to base... %d%%" % roundi(clampf(ratio, 0.0, 1.0) * 100.0)

func _refresh() -> void:
	var cargo: Cargo = Session.cargo
	var lines: PackedStringArray = PackedStringArray([
		"Cargo %s / %s" % [Mass.format(cargo.used, 100), Mass.format(cargo.capacity, 100)]])
	var contents: Dictionary[StringName, int] = cargo.contents()

	for id: StringName in contents:
		lines.append("  %s: %s" % [id, Mass.format(contents[id], 100)])

	cargo_label.text = "\n".join(lines)

func show_distance(distance: float) -> void:
	distance_label.text = "Distance: %s" % Format.number(roundi(distance))

func show_alert(text: String, seconds: float) -> void:
	alert_label.text = text
	alert_label.show()

	await get_tree().create_timer(seconds).timeout

	if alert_label.text == text:
		alert_label.hide()

func show_contract(run: ContractRun) -> void:
	_contract = run
	_contract.changed.connect(_queue_contract_refresh)

	contract_label.show()
	_refresh_contract()

# Several objectives can change in one frame; redraw the panel once, at the end of it.
func _queue_contract_refresh() -> void:
	if _contract_refresh_queued:
		return

	_contract_refresh_queued = true
	_refresh_contract.call_deferred()

func _refresh_contract() -> void:
	_contract_refresh_queued = false

	if _contract == null:
		return

	var lines: PackedStringArray = PackedStringArray([_contract.definition.display_name])

	if _contract.is_complete():
		lines.append("Complete. Hold [R] to return to base.")
		contract_label.text = "\n".join(lines)
		return

	for objective: Objective in _contract.objectives:
		if not objective.is_started():
			continue

		var line: String = "%s %s" % ["[x]" if objective.is_complete() else "[ ]", objective.instruction]
		var progress: String = objective.progress_text()

		if not objective.is_complete() and not progress.is_empty():
			line += "  (%s)" % progress

		lines.append(line)

	contract_label.text = "\n".join(lines)

static func compass(direction: Vector2) -> String:
	const NAMES: PackedStringArray = ["east", "south-east", "south", "south-west",
		"west", "north-west", "north", "north-east"]

	return NAMES[wrapi(roundi(direction.angle() / (TAU / 8.0)), 0, 8)]
