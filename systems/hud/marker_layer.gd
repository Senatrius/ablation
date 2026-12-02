class_name MarkerLayer extends Control

@export var font_size: int = 8
@export_range(0.0, 64.0, 1.0, "suffix:px") var chevron_offset: float = 14.0
@export_range(0.0, 64.0, 1.0, "suffix:px") var distance_gap: float = 4.0

var registry: MarkerRegistry

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if registry == null:
		return

	var canvas: Transform2D = get_viewport().get_canvas_transform()
	var screen: Rect2 = Rect2(Vector2.ZERO, size)
	var world_centre: Vector2 = canvas.affine_inverse() * screen.get_center()

	for marker: MarkerRegistry.Marker in registry.markers():
		_draw_marker(canvas * marker.position, world_centre.distance_to(marker.position), screen, marker.style)

func _draw_marker(point: Vector2, distance: float, screen: Rect2, style: MarkerStyle) -> void:
	var inner: Rect2 = screen.grow(-style.edge_margin)

	if inner.has_point(point):
		if style.show_on_screen:
			var chevron_tip: Vector2 = point - Vector2(0.0, chevron_offset)
			draw_colored_polygon(HudGeometry.arrow(chevron_tip, Vector2.DOWN, style.arrow_size * 0.75), style.color)

		return

	if not style.show_off_screen:
		return

	var tip: Vector2 = HudGeometry.edge_point(inner, point)
	var forward: Vector2 = (point - inner.get_center()).normalized()

	draw_colored_polygon(HudGeometry.arrow(tip, forward, style.arrow_size), style.color)

	if style.show_distance:
		var label_centre: Vector2 = tip - forward * (style.arrow_size * 1.6 + distance_gap + font_size * 0.5)
		_draw_centred_text(Format.number(roundi(distance)), label_centre, style.color)

func _draw_centred_text(text: String, centre: Vector2, color: Color) -> void:
	const BOX_WIDTH: float = 80.0

	var font: Font = get_theme_default_font()
	var baseline: Vector2 = centre + Vector2(-BOX_WIDTH * 0.5, font_size * 0.35)

	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, BOX_WIDTH, font_size, color)
