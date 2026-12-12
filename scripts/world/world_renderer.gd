class_name WorldRenderer
extends Node2D

const TILE_SOURCE_ID: int = 0

var world_seed: int = 0
var world_grid: WorldGrid

@onready var terrain_layer: TileMapLayer = $TerrainLayer


func _ready() -> void:
	world_grid = WorldGrid.new()
	_setup_tileset()


func reset(new_seed: int) -> void:
	world_seed = new_seed
	world_grid.clear()
	world_grid.world_seed = new_seed
	terrain_layer.clear()


func get_tile(cell: Vector2i) -> GridTypes.TileType:
	return world_grid.get_tile(cell)


func is_passable(cell: Vector2i) -> bool:
	return world_grid.is_passable(cell)


func is_hazard(cell: Vector2i) -> bool:
	return world_grid.is_hazard(cell)


func render_visible_area(visible_rect: Rect2i) -> void:
	terrain_layer.clear()
	for y in range(visible_rect.position.y, visible_rect.end.y + 1):
		for x in range(visible_rect.position.x, visible_rect.end.x + 1):
			var cell := Vector2i(x, y)
			var tile_type := world_grid.get_tile(cell)
			terrain_layer.set_cell(cell, TILE_SOURCE_ID, _atlas_coords_for_tile(tile_type))


func _setup_tileset() -> void:
	var image := Image.create(GameConstants.CELL_SIZE.x * 4, GameConstants.CELL_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, GameConstants.CELL_SIZE.x, GameConstants.CELL_SIZE.y), Color(0.36, 0.62, 0.28, 1.0)) # grass
	image.fill_rect(Rect2i(GameConstants.CELL_SIZE.x, 0, GameConstants.CELL_SIZE.x, GameConstants.CELL_SIZE.y), Color(0.18, 0.45, 0.18, 1.0)) # bush
	image.fill_rect(Rect2i(GameConstants.CELL_SIZE.x * 2, 0, GameConstants.CELL_SIZE.x, GameConstants.CELL_SIZE.y), Color(0.45, 0.45, 0.48, 1.0)) # rock
	image.fill_rect(Rect2i(GameConstants.CELL_SIZE.x * 3, 0, GameConstants.CELL_SIZE.x, GameConstants.CELL_SIZE.y), Color(0.22, 0.42, 0.82, 1.0)) # pond

	var texture := ImageTexture.create_from_image(image)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = GameConstants.CELL_SIZE
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	source.create_tile(Vector2i(2, 0))
	source.create_tile(Vector2i(3, 0))

	var tileset := TileSet.new()
	tileset.tile_size = GameConstants.CELL_SIZE
	tileset.add_source(source, TILE_SOURCE_ID)
	terrain_layer.tile_set = tileset


func _atlas_coords_for_tile(tile_type: GridTypes.TileType) -> Vector2i:
	match tile_type:
		GridTypes.TileType.GRASS:
			return Vector2i(0, 0)
		GridTypes.TileType.BUSH:
			return Vector2i(1, 0)
		GridTypes.TileType.ROCK:
			return Vector2i(2, 0)
		GridTypes.TileType.POND:
			return Vector2i(3, 0)
	return Vector2i(0, 0)
