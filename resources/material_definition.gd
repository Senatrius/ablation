class_name MaterialDefinition extends ContentDefinition

enum Effects {NORMAL, VOLATILE, GAS}

@export var durability: float
@export var hardness: float
@export var colours: PackedColorArray
@export var yields: StringName
@export var trace_resources: Dictionary[StringName, float]
@export var speck_colour: Color = Color.TRANSPARENT
@export_range(0.0, 0.2, 0.005) var speck_chance: float = 0.0
@export var grain_size: float
@export var kg_per_cell: float
@export var effect: Effects
@export var explosion_damage: float = 4.0
@export var explosion_base_radius: float = 3.0
@export var explosion_radius: float
@export_range(0.0, 1.0, 0.05) var explosion_falloff: float = 0.5
@export var density: float
