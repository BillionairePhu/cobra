class_name GridTypes
extends RefCounted

enum TileType {
	GRASS,
	BUSH,
	ROCK,
	POND,
}


static func is_passable(tile_type: TileType) -> bool:
	return tile_type == TileType.GRASS or tile_type == TileType.BUSH


static func is_hazard(tile_type: TileType) -> bool:
	return tile_type == TileType.ROCK or tile_type == TileType.POND
