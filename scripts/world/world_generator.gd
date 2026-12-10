class_name WorldGenerator
extends RefCounted

const WEIGHT_GRASS: int = 80
const WEIGHT_BUSH: int = 12
const WEIGHT_ROCK: int = 5
const WEIGHT_POND: int = 3
const WEIGHT_TOTAL: int = WEIGHT_GRASS + WEIGHT_BUSH + WEIGHT_ROCK + WEIGHT_POND


static func generate_chunk(chunk_coord: Vector2i, world_seed: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = _chunk_seed(world_seed, chunk_coord)

	var tiles: Array[int] = []
	var chunk_size := GameConstants.CHUNK_SIZE
	tiles.resize(chunk_size * chunk_size)

	for y in range(chunk_size):
		for x in range(chunk_size):
			tiles[y * chunk_size + x] = _roll_tile(rng)

	return tiles


static func _roll_tile(rng: RandomNumberGenerator) -> int:
	var roll := rng.randi_range(1, WEIGHT_TOTAL)
	if roll <= WEIGHT_GRASS:
		return GridTypes.TileType.GRASS
	roll -= WEIGHT_GRASS
	if roll <= WEIGHT_BUSH:
		return GridTypes.TileType.BUSH
	roll -= WEIGHT_BUSH
	if roll <= WEIGHT_ROCK:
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
