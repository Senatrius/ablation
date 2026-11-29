class_name ContractDefinition extends ContentDefinition

@export var client: String

@export var requires: Array[StringName] = []
@export var repeatable: bool = false
@export var sequential: bool = false
@export var objectives: Array[Objective] = []
@export var rewards_kg: Dictionary[StringName, float] = {}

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

	for n: int in objectives.size():
		if objectives[n] == null:
			problems.append(prefix + "objective %d is empty." % n)
			continue

		for problem: String in objectives[n].validate(known_resources):
			problems.append(prefix + "objective %d: %s" % [n, problem])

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
