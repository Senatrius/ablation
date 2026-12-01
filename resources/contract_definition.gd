class_name ContractDefinition extends ContentDefinition

@export var client: String
@export var tutorial: bool = false
@export var requires: Array[StringName] = []
@export var repeatable: bool = false
@export var sequential: bool = false
@export var objectives: Array[Objective] = []
@export var rewards_kg: Dictionary[StringName, float] = {}

@export_group("Stage")
@export_range(0, 20, 1, "or_greater") var tier: int = 0
@export var set_pieces: Array[SetPiece] = []
@export var sector_contents: Array[SectorContent] = []

func reward_grams() -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}

	for resource_id: StringName in rewards_kg:
		result[resource_id] = Mass.from_kg(rewards_kg[resource_id])

	return result

func validate(known_resources: Array[StringName], contract_ids: Array[StringName]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var prefix: String = "Contract '%s': " % id

	if id == &"":
		problems.append("A contract (%s) has no id." % resource_path)

	if objectives.is_empty():
		problems.append(prefix + "has no objectives; it completes instantly.")

	var set_piece_tags: Array[StringName] = []

	for n: int in set_pieces.size():
		if set_pieces[n] == null:
			problems.append(prefix + "set piece %d is empty." % n)
			continue

		for problem: String in set_pieces[n].validate():
			problems.append(prefix + "set piece %d: %s" % [n, problem])

		if set_pieces[n].tag != &"":
			set_piece_tags.append(set_pieces[n].tag)

	for n: int in sector_contents.size():
		if sector_contents[n] == null:
			problems.append(prefix + "sector content %d is empty." % n)
			continue

		for problem: String in sector_contents[n].validate():
			problems.append(prefix + "sector content %d: %s" % [n, problem])

	for n: int in objectives.size():
		var objective: Objective = objectives[n]

		if objective == null:
			problems.append(prefix + "objective %d is empty." % n)
			continue

		if objective.instruction.strip_edges().is_empty():
			problems.append(prefix + "objective %d has no instruction text." % n)

		for problem: String in objective.validate(known_resources):
			problems.append(prefix + "objective %d: %s" % [n, problem])

		for tag: StringName in objective.target_tags():
			if not set_piece_tags.has(tag):
				problems.append(prefix + "objective %d targets tag '%s', but no set piece has it." % [n, tag])

	if tutorial and repeatable:
		problems.append(prefix + "is a tutorial but repeatable; tutorials are one-off.")

	for required: StringName in requires:
		if required == id:
			problems.append(prefix + "requires itself.")
		elif not contract_ids.has(required):
			problems.append(prefix + "requires unknown contract '%s'." % required)

	for resource_id: StringName in rewards_kg:
		if not known_resources.has(resource_id):
			problems.append(prefix + "rewards unknown resource '%s'." % resource_id)
		elif rewards_kg[resource_id] <= 0.0:
			problems.append(prefix + "reward of '%s' is %.2f kg." % [resource_id, rewards_kg[resource_id]])

	return problems
