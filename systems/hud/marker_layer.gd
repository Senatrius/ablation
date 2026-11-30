class_name MarkerLayer extends Control

## Points at things in the world. Off screen: an arrow on the screen edge (plus distance).
## On screen: a small chevron above the spot.
##
## Systems register a *source*: a Callable that returns Array[Vector2] of world positions,
## polled every frame. Pull instead of push means a source never has to tell the layer when
## something moved, appeared or died; it just returns what's true right now (or an empty array).
## Sources whose object is freed are dropped automatically.

@export var font_size: int = 8
@export_range(0.0, 64.0, 1.0, "suffix:px") var chevron_offset: float = 14.0
@export_range(0.0, 64.0, 1.0, "suffix:px") var distance_gap: float = 4.0

var _sources: Array[Callable] = []
var _styles: Array[MarkerStyle] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func add_source(source: Callable, style: MarkerStyle) -> void:
	if _sources.has(source):
		return

	_sources.append(source)
	_styles.append(style if style != null else MarkerStyle.new())

func remove_source(source: Callable) -> void:
	var index: int = _sources.find(source)

	if index == -1:
		return

	_sources.remove_at(index)
	_styles.remove_at(index)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	# The HUD's CanvasLayer draws in screen space; the viewport's canvas transform is the
	# camera, so it maps world positions onto this layer.
	var canvas: Transform2D = get_viewport().get_canvas_transform()
	var screen: Rect2 = Rect2(Vector2.ZERO, size)
	var world_centre: Vector2 = canvas.affine_inverse() * screen.get_center()

	for n: int in range(_sources.size() - 1, -1, -1):
		if not _sources[n].is_valid():
			_sources.remove_at(n)
			_styles.remove_at(n)

	for n: int in _sources.size():
		var positions: Array[Vector2] = _sources[n].call()

		for world_position: Vector2 in positions:
			_draw_marker(canvas * world_position, world_centre.distance_to(world_position), screen, _styles[n])

func _draw_marker(point: Vector2, distance: float, screen: Rect2, style: MarkerStyle) -> void:
	var inner: Rect2 = screen.grow(-style.edge_margin)

	if inner.has_point(point):
		if style.show_on_screen:
			_draw_chevron(point - Vector2(0.0, chevron_offset), style)

		return

	var centre: Vector2 = inner.get_center()
	var direction: Vector2 = point - centre

	if direction.is_zero_approx():
		return

	# Slide along the ray from the centre until it leaves the inner rect on either axis.
	var half: Vector2 = inner.size * 0.5
	var reach_x: float = half.x / absf(direction.x) if not is_zero_approx(direction.x) else INF
	var reach_y: float = half.y / absf(direction.y) if not is_zero_approx(direction.y) else INF
	var tip: Vector2 = centre + direction * minf(reach_x, reach_y)

	var forward: Vector2 = direction.normalized()
	var side: Vector2 = forward.orthogonal()
	var s: float = style.arrow_size

	draw_colored_polygon(PackedVector2Array([
		tip,
		tip - forward * s * 1.6 + side * s * 0.8,
		tip - forward * s * 1.6 - side * s * 0.8,
	]), style.color)

	if style.show_distance:
		var label_centre: Vector2 = tip - forward * (s * 1.6 + distance_gap + font_size * 0.5)
		_draw_centred_text(Format.number(roundi(distance)), label_centre, style.color)

func _draw_chevron(tip: Vector2, style: MarkerStyle) -> void:
	var s: float = style.arrow_size

	draw_colored_polygon(PackedVector2Array([
		tip,
		tip + Vector2(-s * 0.8, -s * 1.2),
		tip + Vector2(s * 0.8, -s * 1.2),
	]), style.color)

func _draw_centred_text(text: String, centre: Vector2, color: Color) -> void:
	const BOX_WIDTH: float = 80.0

	var font: Font = get_theme_default_font()
	var baseline: Vector2 = centre + Vector2(-BOX_WIDTH * 0.5, font_size * 0.35)

	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, BOX_WIDTH, font_size, color)
