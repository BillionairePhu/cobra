class_name WorldGenerator
extends RefCounted


static func generate_chunk(chunk_coord: Vector2i, world_seed: int, config: WorldConfig = null) -> Array[int]:
	var active_config := config if config != null else WorldConfig.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = _chunk_seed(world_seed, chunk_coord)

	var tiles: Array[int] = []
	var chunk_size := GameConstants.CHUNK_SIZE
	tiles.resize(chunk_size * chunk_size)

	for y in range(chunk_size):
		for x in range(chunk_size):
			tiles[y * chunk_size + x] = _roll_tile(rng, active_config)

	return tiles


static func _roll_tile(rng: RandomNumberGenerator, config: WorldConfig) -> int:
	var total := config.total_weight()
	if total <= 0:
		return GridTypes.TileType.GRASS
	var roll := rng.randi_range(1, total)
	if roll <= config.grass_weight:
		return GridTypes.TileType.GRASS
	roll -= config.grass_weight
	if roll <= config.bush_weight:
		return GridTypes.TileType.BUSH
	roll -= config.bush_weight
	if roll <= config.rock_weight:
		return GridTypes.TileType.ROCK
	return GridTypes.TileType.POND


static func _chunk_seed(world_seed: int, chunk_coord: Vector2i) -> int:
	var h: int = int(world_seed)
	h ^= int(chunk_coord.x) * 73856093
	h ^= int(chunk_coord.y) * 19349663
	h = (h ^ (h >> 16)) * 0x45d9f3b
	h = (h ^ (h >> 16)) * 0x45d9f3b
	h = h ^ (h >> 16)
	return abs(h)
