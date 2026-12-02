class_name HudGeometry extends RefCounted

static func edge_point(rect: Rect2, point: Vector2) -> Vector2:
	var centre: Vector2 = rect.get_center()
	var direction: Vector2 = point - centre

	if direction.is_zero_approx():
		return centre

	var half: Vector2 = rect.size * 0.5
	var reach_x: float = half.x / absf(direction.x) if not is_zero_approx(direction.x) else INF
	var reach_y: float = half.y / absf(direction.y) if not is_zero_approx(direction.y) else INF

	return centre + direction * minf(reach_x, reach_y)

static func arrow(tip: Vector2, forward: Vector2, size: float) -> PackedVector2Array:
	var side: Vector2 = forward.orthogonal()

	return PackedVector2Array([
		tip,
		tip - forward * size * 1.6 + side * size * 0.8,
		tip - forward * size * 1.6 - side * size * 0.8,
	])

static func diamond(centre: Vector2, size: float) -> PackedVector2Array:
	return PackedVector2Array([
		centre + Vector2(0.0, -size),
		centre + Vector2(size, 0.0),
		centre + Vector2(0.0, size),
		centre + Vector2(-size, 0.0),
	])
