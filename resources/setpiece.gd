class_name SetPiece extends Resource

@export var tag: StringName
@export var asteroid_def: AsteroidDefinition
@export var position: Vector2
@export var gen_seed: int = 0
@export var tier_offset: int = 0

@export_group("Motion")
@export_range(-180.0, 180.0, 1.0, "degrees") var rotation_degrees: float = 0.0
@export var velocity: Vector2 = Vector2.ZERO
@export var angular_velocity: float = 0.0

func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()

	if asteroid_def == null:
		problems.append("set piece '%s' has no asteroid_def." % tag)

	return problems
