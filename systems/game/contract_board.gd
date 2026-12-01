class_name ContractBoard extends VBoxContainer

@export var row_width: float = 420.0

var _refresh_queued: bool = false

func _ready() -> void:
	Session.contracts_changed.connect(_queue_refresh)

	_refresh()

func _queue_refresh() -> void:
	if _refresh_queued:
		return

	_refresh_queued = true
	_refresh.call_deferred()

func _refresh() -> void:
	_refresh_queued = false

	for child: Node in get_children():
		remove_child(child)
		child.queue_free()

	var available: Array[ContractDefinition] = []
	available.assign(Session.contracts.filter(Session.is_contract_available))

	if available.is_empty():
		var empty: Label = Label.new()
		empty.text = "No contracts available right now."
		add_child(empty)
		return

	for contract: ContractDefinition in available:
		add_child(_make_row(contract))

func _make_row(contract: ContractDefinition) -> Control:
	var row: HBoxContainer = HBoxContainer.new()

	var info: Label = Label.new()
	info.custom_minimum_size.x = row_width
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s%s  (%s)" % ["Training: " if contract.tutorial else "", contract.display_name, contract.client])
	lines.append(contract.description)

	var rewards: Dictionary[StringName, int] = contract.reward_grams()

	if not rewards.is_empty():
		lines.append("Reward: %s" % Mass.format_amounts(rewards))

	info.text = "\n".join(lines)

	var accept: Button = Button.new()
	accept.text = "Accept"
	accept.custom_minimum_size.x = 80
	accept.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accept.pressed.connect(Session.start_contract.bind(contract))

	row.add_child(info)
	row.add_child(accept)

	return row
