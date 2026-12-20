class_name WorldGrid
extends RefCounted

const SPAWN_SAFE_RADIUS: int = 4

var world_seed: int = 0
var hazards_enabled := true
var terrain_config: WorldConfig = WorldConfig.new()
var _chunks: Dictionary = {}  # Vector2i -> Array[int]


func _init(seed_value: int = 0) -> void:
	world_seed = seed_value


func set_terrain_config(config: WorldConfig) -> void:
	terrain_config = config if config != null else WorldConfig.new()


func get_tile(cell: Vector2i) -> GridTypes.TileType:
	# Keep the starting area clear so the snake and initial entities never spawn on hazards.
	if _is_spawn_safe_cell(cell):
		return GridTypes.TileType.GRASS

	var chunk_coord := GridUtils.cell_to_chunk(cell)
	var chunk := _ensure_chunk(chunk_coord)
	var local := GridUtils.cell_to_local(cell)
	var index := local.y * GameConstants.CHUNK_SIZE + local.x
	return chunk[index] as GridTypes.TileType


func _is_spawn_safe_cell(cell: Vector2i) -> bool:
	return absi(cell.x) <= SPAWN_SAFE_RADIUS and absi(cell.y) <= SPAWN_SAFE_RADIUS


func is_passable(cell: Vector2i) -> bool:
	return GridTypes.is_passable(get_tile(cell))


func is_hazard(cell: Vector2i) -> bool:
	return GridTypes.is_hazard(get_tile(cell))


func has_chunk(chunk_coord: Vector2i) -> bool:
	return _chunks.has(chunk_coord)


func get_chunk_tiles(chunk_coord: Vector2i) -> Array[int]:
	return _ensure_chunk(chunk_coord)


func _ensure_chunk(chunk_coord: Vector2i) -> Array[int]:
	if not _chunks.has(chunk_coord):
		var tiles := WorldGenerator.generate_chunk(chunk_coord, world_seed, terrain_config)
		if not hazards_enabled:
			for i in tiles.size():
				if GridTypes.is_hazard(tiles[i]):
					tiles[i] = GridTypes.TileType.GRASS
		_chunks[chunk_coord] = tiles
	return _chunks[chunk_coord]


func unload_far_chunks(center_chunk: Vector2i, radius: int) -> void:
	var to_remove: Array[Vector2i] = []
	for key: Vector2i in _chunks.keys():
		var dx: int = absi(key.x - center_chunk.x)
		var dy: int = absi(key.y - center_chunk.y)
		if dx > radius or dy > radius:
			to_remove.append(key)
	for chunk_coord: Vector2i in to_remove:
		_chunks.erase(chunk_coord)


func clear() -> void:
	_chunks.clear()
