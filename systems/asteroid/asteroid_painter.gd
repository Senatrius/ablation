class_name AsteroidPainter extends RefCounted

const DAMAGE_TINT: float = 0.25
const EDGE_TINT: float = 0.1
const CRACK_TINT: float = 0.55
const CRACK_START: float = 0.15
const HEAT_COLOUR: Color = Color(0.904, 0.449, 0.237, 1.0)
const HEAT_TINT: float = 0.35
const HEAT_START: float = 0.6

var debug_chunks: bool = false

var _size: Vector2i
var _palettes: Array[PackedColorArray] = []
var _durabilities: PackedFloat32Array = PackedFloat32Array()
var _tint: PackedByteArray
var _speck_colours: PackedColorArray = PackedColorArray()
var _speck_chances: PackedFloat32Array = PackedFloat32Array()
var _offset: Vector2i
var _seed: int

func _init(size: Vector2i, materials: Array[MaterialDefinition], paint_seed: int, offset: Vector2i = Vector2i.ZERO) -> void:
	_size = size
	_offset = offset
	_seed = paint_seed

	for material: MaterialDefinition in materials:
		_speck_colours.append(material.speck_colour)
		_speck_chances.append(material.speck_chance)
		_palettes.append(material.colours)
		_durabilities.append(maxf(material.durability, 0.001))

	var tint: FastNoiseLite = FastNoiseLite.new()
	tint.seed = paint_seed
	tint.frequency = 0.15
	tint.offset = Vector3(offset.x, offset.y, 0.0)
	_tint = tint.get_image(size.x, size.y, false, false, false).get_data()

func paint_all(cells: PackedByteArray, health: PackedFloat32Array, chunk_ids: PackedInt32Array) -> Image:
	var rgba: PackedByteArray = PackedByteArray()
	rgba.resize(_size.x * _size.y * 4)

	for y: int in _size.y:
		for x: int in _size.x:
			var i: int = y * _size.x + x

			if cells[i] == 0:
				continue

			var colour: Color = colour_at(cells, health, chunk_ids, i, x, y)
			var o: int = i * 4
			rgba[o] = colour.r8
			rgba[o + 1] = colour.g8
			rgba[o + 2] = colour.b8
			rgba[o + 3] = 255

	return Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, rgba)

func colour_at(cells: PackedByteArray, health: PackedFloat32Array, chunk_ids: PackedInt32Array, i: int, x: int, y: int) -> Color:
	var id: int = cells[i]
	if id == 0:
		return Color.TRANSPARENT

	var palette: PackedColorArray = _palettes[id - 1]
	var t: float = _tint[i] / 255.0
	var colour: Color = palette[mini(int(t * palette.size()), palette.size() - 1)]

	if _speck_chances[id - 1] > 0.0 and _hash01(x + _offset.x, y + _offset.y) < _speck_chances[id - 1]:
		colour = _speck_colours[id - 1]

	if debug_chunks:
		colour = colour.lerp(Color.from_hsv(fposmod(chunk_ids[i] * 0.618034, 1.0), 0.7, 0.9), 0.6)

	var damage: float = 1.0 - health[i] / _durabilities[id - 1]
	colour = colour.darkened(damage * DAMAGE_TINT)

	if _is_edge(cells, i, x, y):
		colour = colour.darkened(EDGE_TINT)
	elif damage > CRACK_START and _is_seam(chunk_ids, i):
		colour = colour.darkened(smoothstep(CRACK_START, 1.0, damage) * CRACK_TINT)

	return colour.lerp(HEAT_COLOUR, smoothstep(HEAT_START, 1.0, damage) * HEAT_TINT)

func _hash01(x: int, y: int) -> float:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ _seed
	h = (h ^ (h >> 13)) * 1274126177

	return float(h & 0xFFFF) / 65535.0

func _is_edge(cells: PackedByteArray, i: int, x: int, y: int) -> bool:
	if x == 0 or y == 0 or x == _size.x - 1 or y == _size.y - 1:
		return true

	return cells[i - 1] == 0 or cells[i + 1] == 0 or cells[i - _size.x] == 0 or cells[i + _size.x] == 0

func _is_seam(chunk_ids: PackedInt32Array, i: int) -> bool:
	var c: int = chunk_ids[i]

	return chunk_ids[i - 1] != c or chunk_ids[i + 1] != c or chunk_ids[i - _size.x] != c or chunk_ids[i + _size.x] != c
