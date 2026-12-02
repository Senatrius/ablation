class_name Minimap extends Control

@export var view_range: float = 500.0
@export var grid_spacing: float = 250.0
@export_range(0.0, 16.0, 0.5, "suffix:px") var edge_padding: float = 4.0
@export_range(1.0, 8.0, 0.5, "suffix:px") var marker_size: float = 3.0
@export_range(0.5, 4.0, 0.5, "suffix:px") var min_dot_radius: float = 1.0

@export_group("Colours")
@export var background_color: Color = Color(0.02, 0.05, 0.1, 0.75)
@export var grid_color: Color = Color(0.35, 0.55, 0.75, 0.2)
@export var border_color: Color = Color(0.45, 0.65, 0.85, 0.7)
@export var player_color: Color = Color(1.0, 1.0, 1.0)

var registry: MarkerRegistry

var _target: Node2D
var _body_sources: Array[Callable] = []
var _body_colors: Array[Color] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func follow(target: Node2D) -> void:
	_target = target

func add_body_source(source: Callable, color: Color) -> void:
	if _body_sources.has(source):
		return

	_body_sources.append(source)
	_body_colors.append(color)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(rect, background_color)

	if is_instance_valid(_target) and view_range > 0.0:
		var centre: Vector2 = _target.global_position
		var scale_factor: float = minf(size.x, size.y) * 0.5 / view_range

		_draw_grid(centre, scale_factor)
		_draw_bodies(rect, centre, scale_factor)
		_draw_player(rect.get_center(), _target.global_transform.x.normalized())
		_draw_markers(rect, centre, scale_factor)

	draw_rect(rect, border_color, false, 1.0)

func _to_map(world_position: Vector2, centre: Vector2, scale_factor: float) -> Vector2:
	return size * 0.5 + (world_position - centre) * scale_factor

func _draw_grid(centre: Vector2, scale_factor: float) -> void:
	if grid_spacing <= 0.0:
		return

	var half_world: Vector2 = size * 0.5 / scale_factor
	var x: float = ceilf((centre.x - half_world.x) / grid_spacing) * grid_spacing

	while x <= centre.x + half_world.x:
		var map_x: float = (x - centre.x) * scale_factor + size.x * 0.5
		draw_line(Vector2(map_x, 0.0), Vector2(map_x, size.y), grid_color)
		x += grid_spacing

	var y: float = ceilf((centre.y - half_world.y) / grid_spacing) * grid_spacing

	while y <= centre.y + half_world.y:
		var map_y: float = (y - centre.y) * scale_factor + size.y * 0.5
		draw_line(Vector2(0.0, map_y), Vector2(size.x, map_y), grid_color)
		y += grid_spacing

func _draw_bodies(rect: Rect2, centre: Vector2, scale_factor: float) -> void:
	for n: int in range(_body_sources.size() - 1, -1, -1):
		if not _body_sources[n].is_valid():
			_body_sources.remove_at(n)
			_body_colors.remove_at(n)

	for n: int in _body_sources.size():
		var bodies: Array[Asteroid] = _body_sources[n].call()

		for body: Asteroid in bodies:
			if not is_instance_valid(body):
				continue

			var radius: float = maxf((body.size.x + body.size.y) * 0.25 * scale_factor, min_dot_radius)
			var point: Vector2 = _to_map(body.global_position, centre, scale_factor)

			if rect.grow(radius).has_point(point):
				draw_circle(point, radius, _body_colors[n])

func _draw_player(at: Vector2, forward: Vector2) -> void:
	draw_colored_polygon(HudGeometry.arrow(at + forward * marker_size, forward, marker_size), player_color)

func _draw_markers(rect: Rect2, centre: Vector2, scale_factor: float) -> void:
	if registry == null:
		return

	var inner: Rect2 = rect.grow(-edge_padding)

	for marker: MarkerRegistry.Marker in registry.markers():
		var point: Vector2 = _to_map(marker.position, centre, scale_factor)

		if inner.has_point(point):
			draw_colored_polygon(HudGeometry.diamond(point, marker_size), marker.style.color)
			continue

		var tip: Vector2 = HudGeometry.edge_point(inner, point)
		var forward: Vector2 = (point - inner.get_center()).normalized()
		draw_colored_polygon(HudGeometry.arrow(tip, forward, marker_size), marker.style.color)
