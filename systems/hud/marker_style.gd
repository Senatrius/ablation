class_name MarkerStyle extends Resource

@export var color: Color = Color(1.0, 0.85, 0.3)
@export_range(2.0, 32.0, 0.5, "suffix:px") var arrow_size: float = 6.0
@export_range(0.0, 64.0, 1.0, "suffix:px") var edge_margin: float = 12.0
@export var show_distance: bool = true
@export var show_on_screen: bool = true
@export var show_off_screen: bool = false
