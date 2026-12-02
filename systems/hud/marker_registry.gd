class_name MarkerRegistry extends RefCounted

class Marker:
	var position: Vector2
	var style: MarkerStyle

var _sources: Array[Callable] = []
var _styles: Array[MarkerStyle] = []
var _cache: Array[Marker] = []
var _cached_frame: int = -1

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

func markers() -> Array[Marker]:
	var frame: int = Engine.get_process_frames()

	if frame == _cached_frame:
		return _cache

	_cached_frame = frame
	_cache = []

	for n: int in range(_sources.size() - 1, -1, -1):
		if not _sources[n].is_valid():
			_sources.remove_at(n)
			_styles.remove_at(n)

	for n: int in _sources.size():
		var positions: Array[Vector2] = _sources[n].call()

		for world_position: Vector2 in positions:
			var marker: Marker = Marker.new()
			marker.position = world_position
			marker.style = _styles[n]
			_cache.append(marker)

	return _cache
