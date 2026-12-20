class_name World
extends Node2D

const GRASS_TEXTURES: Array[Texture2D] = [
	preload("res://assets/tiles/grass_1.png"),
	preload("res://assets/tiles/grass_2.png"),
	preload("res://assets/tiles/grass_3.png"),
	preload("res://assets/tiles/grass_4.png"),
]
const ROCK_TEXTURES: Array[Texture2D] = [
	preload("res://assets/tiles/rock_1.png"),
	preload("res://assets/tiles/rock_2.png"),
]
const BUSH_TEXTURE: Texture2D = preload("res://assets/tiles/bush.png")
const LAKE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/tiles/lake_1.png"),
	preload("res://assets/tiles/lake_2.png"),
]

var world_seed: int = 0
var world_grid: WorldGrid

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var terrain_layer: TileMapLayer = $TerrainLayer
@onready var bush_layer: TileMapLayer = $BushLayer
@onready var shade_layer: TileMapLayer = $ShadeLayer

var _grass_source_ids: Array[int] = []
var _rock_source_ids: Array[int] = []
var _lake_source_ids: Array[int] = []
var _bush_source_id: int = -1
var _shade_source_id: int = -1


func _ready() -> void:
	world_grid = WorldGrid.new()
	_setup_tileset()


func reset(new_seed: int, config: WorldConfig = null) -> void:
	world_seed = new_seed
	if config != null:
		world_grid.set_terrain_config(config)
	world_grid.clear()
	world_grid.world_seed = new_seed
	ground_layer.clear()
	terrain_layer.clear()
	bush_layer.clear()
	shade_layer.clear()


func set_terrain_config(config: WorldConfig) -> void:
	world_grid.set_terrain_config(config)


func get_tile(cell: Vector2i) -> GridTypes.TileType:
	return world_grid.get_tile(cell)


func is_passable(cell: Vector2i) -> bool:
	return world_grid.is_passable(cell)


func is_hazard(cell: Vector2i) -> bool:
	return world_grid.is_hazard(cell)


func render_visible_area(visible_rect: Rect2i) -> void:
	ground_layer.clear()
	terrain_layer.clear()
	bush_layer.clear()
	shade_layer.clear()
	for y in range(visible_rect.position.y, visible_rect.end.y + 1):
		for x in range(visible_rect.position.x, visible_rect.end.x + 1):
			var cell := Vector2i(x, y)
			var tile_type := world_grid.get_tile(cell)

			# Every cell gets a grass underlay; rocks, bushes, and lakes overlay it.
			var grass_id := _grass_source_ids[_variant_index(cell, _grass_source_ids.size(), 0)]
			ground_layer.set_cell(cell, grass_id, Vector2i.ZERO)

			match tile_type:
				GridTypes.TileType.ROCK:
					var rock_id := _rock_source_ids[_variant_index(cell, _rock_source_ids.size(), 1)]
					terrain_layer.set_cell(cell, rock_id, Vector2i.ZERO)
				GridTypes.TileType.BUSH:
					# Drawn on its own layer above the entities so animals appear inside it.
					bush_layer.set_cell(cell, _bush_source_id, Vector2i.ZERO)
				GridTypes.TileType.POND:
					var lake_id := _lake_source_ids[_variant_index(cell, _lake_source_ids.size(), 2)]
					terrain_layer.set_cell(cell, lake_id, Vector2i.ZERO)

			# Alternating checkerboard shade so tile edges stay readable.
			var shade_index := posmod(x + y, 2)
			shade_layer.set_cell(cell, _shade_source_id, Vector2i(shade_index, 0))


func _setup_tileset() -> void:
	var tileset := TileSet.new()
	tileset.tile_size = GameConstants.CELL_SIZE

	_grass_source_ids.clear()
	for texture: Texture2D in GRASS_TEXTURES:
		var source_id := tileset.get_next_source_id()
		tileset.add_source(_make_tile_source(texture, 1), source_id)
		_grass_source_ids.append(source_id)

	_rock_source_ids.clear()
	for texture: Texture2D in ROCK_TEXTURES:
		var source_id := tileset.get_next_source_id()
		tileset.add_source(_make_tile_source(texture, 1), source_id)
		_rock_source_ids.append(source_id)

	_lake_source_ids.clear()
	for texture: Texture2D in LAKE_TEXTURES:
		var source_id := tileset.get_next_source_id()
		tileset.add_source(_make_tile_source(texture, 1), source_id)
		_lake_source_ids.append(source_id)

	_bush_source_id = tileset.get_next_source_id()
	tileset.add_source(_make_tile_source(BUSH_TEXTURE, 1), _bush_source_id)

	_shade_source_id = tileset.get_next_source_id()
	tileset.add_source(_make_tile_source(_make_shade_texture(), 2), _shade_source_id)

	ground_layer.tile_set = tileset
	terrain_layer.tile_set = tileset
	bush_layer.tile_set = tileset
	shade_layer.tile_set = tileset


func _make_tile_source(texture: Texture2D, tile_columns: int) -> TileSetAtlasSource:
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = GameConstants.CELL_SIZE
	for column in range(tile_columns):
		source.create_tile(Vector2i(column, 0))
	return source


# Even cells are slightly lightened, odd cells slightly darkened, so the grid
# edges remain visible without hiding the tile art.
func _make_shade_texture() -> ImageTexture:
	var cell := GameConstants.CELL_SIZE
	var image := Image.create(cell.x * 2, cell.y, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, cell.x, cell.y), Color(1.0, 1.0, 1.0, 0.02)) # even
	image.fill_rect(Rect2i(cell.x, 0, cell.x, cell.y), Color(0.0, 0.0, 0.0, 0.04)) # odd
	return ImageTexture.create_from_image(image)


# Deterministic per-cell variant so tiles do not flicker while scrolling.
func _variant_index(cell: Vector2i, count: int, salt: int) -> int:
	if count <= 1:
		return 0
	var h: int = int(world_seed)
	h ^= cell.x * 73856093
	h ^= cell.y * 19349663
	h ^= salt * 83492791
	h = (h ^ (h >> 16)) * 0x45d9f3b
	h = (h ^ (h >> 16)) * 0x45d9f3b
	h = h ^ (h >> 16)
	return posmod(h, count)
