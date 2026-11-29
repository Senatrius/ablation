class_name HUD extends CanvasLayer

@onready var cargo_label: Label = $CargoLabel
@onready var return_label: Label = $ReturnLabel
@onready var distance_label: Label = $DistanceLabel
@onready var alert_label: Label = $AlertLabel

func _ready() -> void:
	Session.cargo.changed.connect(_refresh)
	_refresh()
	return_label.hide()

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

static func compass(direction: Vector2) -> String:
	const NAMES: PackedStringArray = ["east", "south-east", "south", "south-west",
		"west", "north-west", "north", "north-east"]

	return NAMES[wrapi(roundi(direction.angle() / (TAU / 8.0)), 0, 8)]
