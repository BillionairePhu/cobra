class_name WorldConfig
extends RefCounted

# Tile weights used by WorldGenerator. Obstacles are Rock and Pond.
var grass_weight: int = 80
var bush_weight: int = 12
var rock_weight: int = 5
var pond_weight: int = 3


func _init(p_grass: int = 80, p_bush: int = 12, p_rock: int = 5, p_pond: int = 3) -> void:
	grass_weight = maxi(0, p_grass)
	bush_weight = maxi(0, p_bush)
	rock_weight = maxi(0, p_rock)
	pond_weight = maxi(0, p_pond)


func total_weight() -> int:
	return grass_weight + bush_weight + rock_weight + pond_weight


func obstacle_weight() -> int:
	return rock_weight + pond_weight


# Adventure levels 1-3 (0-based level indices). Obstacle chance (Rock + Pond)
# rises from 8% on level 1 to 16% on level 2 and 24% on level 3.
static func for_level(level: int) -> WorldConfig:
	match clampi(level, 0, 2):
		0:
			return WorldConfig.new(80, 12, 5, 3)
		1:
			return WorldConfig.new(72, 12, 10, 6)
		_:
			return WorldConfig.new(64, 12, 15, 9)
