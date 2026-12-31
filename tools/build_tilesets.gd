## Builds one TileSet per map theme from the tile sheets in assets/arena/tiles.
## Every theme uses the same layout, so a map changes theme by swapping its TileSet.
## Overwrites the .tres files: edit this script, not them.
## Run: godot --headless --path . --script tools/build_tilesets.gd
extends SceneTree

const DIR := "res://assets/arena/tiles/"
const THEMES: Array[String] = ["tavern", "dungeon", "castle", "cavern"]
const TILE := 20
const CASE_COLUMNS := 12
const LIQUID_FRAMES := 6
const LIQUID_FRAME_TIME := 0.15
const SOURCE_TILES := 0
const SOURCE_LIQUID := 1
const SOURCE_RAILS := 2

## Terrain name: [source, first row, editor colour]. The order is the terrain set index.
const TERRAINS: Dictionary[String, Array] = {
	"Wall": [SOURCE_TILES, 0, Color("a59a94")],
	"Curb": [SOURCE_TILES, 4, Color("b5784b")],
	"Hole": [SOURCE_TILES, 8, Color("4a3e46")],
	"Liquid": [SOURCE_LIQUID, 0, Color("3f8a96")],
}
## The sheet repeats the still liquid here; only the animated source is used.
const STILL_LIQUID_ROWS: Array[int] = [12, 13, 14, 15]

## Neighbours clockwise from the top: bit n of a case is NEIGHBOURS[n].
const NEIGHBOURS: Array[TileSet.CellNeighbor] = [
	TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
	TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
	TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
	TileSet.CELL_NEIGHBOR_LEFT_SIDE, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER,
]

## Ready-made blocks for the Patterns tab: [source, first tile, size].
const PATTERNS: Array[Array] = [
	[SOURCE_TILES, Vector2i(0, 16), Vector2i(6, 4)],  # court floor
	[SOURCE_TILES, Vector2i(6, 16), Vector2i(6, 4)],  # walkway floor
	[SOURCE_TILES, Vector2i(0, 23), Vector2i(12, 8)],  # large court floor
	[SOURCE_TILES, Vector2i(0, 31), Vector2i(12, 8)],  # large walkway floor
	[SOURCE_TILES, Vector2i(0, 20), Vector2i(3, 2)],  # wall face
	[SOURCE_TILES, Vector2i(9, 20), Vector2i(2, 2)],  # door
	[SOURCE_RAILS, Vector2i(0, 0), Vector2i(2, 1)],  # vertical rail
	[SOURCE_RAILS, Vector2i(2, 0), Vector2i(2, 1)],  # worn vertical rail: split, crooked and half gone
	[SOURCE_RAILS, Vector2i(0, 6), Vector2i(2, 1)],
	[SOURCE_RAILS, Vector2i(2, 6), Vector2i(2, 1)],
	[SOURCE_RAILS, Vector2i(4, 0), Vector2i(2, 1)],  # top end
	[SOURCE_RAILS, Vector2i(6, 0), Vector2i(2, 1)],  # bottom end
	[SOURCE_RAILS, Vector2i(0, 1), Vector2i(1, 2)],  # horizontal rail
	[SOURCE_RAILS, Vector2i(1, 1), Vector2i(1, 2)],  # left end
	[SOURCE_RAILS, Vector2i(2, 1), Vector2i(1, 2)],  # right end
	[SOURCE_RAILS, Vector2i(3, 1), Vector2i(2, 2)],  # crossing
	[SOURCE_RAILS, Vector2i(0, 3), Vector2i(3, 3)],  # curves
	[SOURCE_RAILS, Vector2i(3, 3), Vector2i(3, 3)],
	[SOURCE_RAILS, Vector2i(6, 3), Vector2i(3, 3)],
	[SOURCE_RAILS, Vector2i(9, 3), Vector2i(3, 3)],
	[SOURCE_RAILS, Vector2i(8, 0), Vector2i(4, 1)],  # train track
	[SOURCE_RAILS, Vector2i(8, 1), Vector2i(4, 1)],  # worn train track: the same three
	[SOURCE_RAILS, Vector2i(4, 6), Vector2i(4, 1)],
	[SOURCE_RAILS, Vector2i(8, 6), Vector2i(4, 1)],
]


func _initialize() -> void:
	var failed := false
	for theme in THEMES:
		var error := ResourceSaver.save(_build(theme), DIR + theme + ".tres")
		print(theme, ": ", error_string(error))
		failed = failed or error != OK
	quit(1 if failed else 0)


func _build(theme: String) -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	for terrain_name in TERRAINS:
		var index := tile_set.get_terrain_sets_count()
		tile_set.add_terrain_set()
		tile_set.set_terrain_set_mode(index, TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES)
		tile_set.add_terrain(index)
		tile_set.set_terrain_name(index, 0, terrain_name)
		tile_set.set_terrain_color(index, 0, TERRAINS[terrain_name][2])
	_add_source(tile_set, SOURCE_TILES, theme)
	_add_source(tile_set, SOURCE_LIQUID, theme + "_liquid")
	_add_source(tile_set, SOURCE_RAILS, "rails")
	_add_terrain_bits(tile_set)
	for pattern in PATTERNS:
		tile_set.add_pattern(_pattern(pattern[0], pattern[1], pattern[2]))
	return tile_set


func _add_source(tile_set: TileSet, id: int, sheet: String) -> void:
	var texture := CanvasTexture.new()
	texture.diffuse_texture = load(DIR + sheet + ".png")
	texture.normal_texture = load(DIR + sheet + "_n.png")
	var source := TileSetAtlasSource.new()
	source.resource_name = sheet
	source.texture = texture
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, id)
	var image := texture.diffuse_texture.get_image()
	var grid := source.get_atlas_grid_size()
	if id == SOURCE_LIQUID:
		grid.x = CASE_COLUMNS
	for y in grid.y:
		if id == SOURCE_TILES and y in STILL_LIQUID_ROWS:
			continue
		for x in grid.x:
			var cell := Vector2i(x, y)
			var region := image.get_region(Rect2i(cell * TILE, Vector2i(TILE, TILE)))
			# The case with every neighbour is transparent in the curb, but the terrain needs it.
			if region.is_invisible() and not _is_case(id, cell):
				continue
			source.create_tile(cell)
			if id == SOURCE_LIQUID:
				_animate(source, cell)


func _animate(source: TileSetAtlasSource, cell: Vector2i) -> void:
	source.set_tile_animation_separation(cell, Vector2i(CASE_COLUMNS - 1, 0))
	source.set_tile_animation_frames_count(cell, LIQUID_FRAMES)
	for frame in LIQUID_FRAMES:
		source.set_tile_animation_frame_duration(cell, frame, LIQUID_FRAME_TIME)


func _add_terrain_bits(tile_set: TileSet) -> void:
	var cases := _cases()
	for terrain_set in TERRAINS.size():
		var info: Array = TERRAINS.values()[terrain_set]
		var source := tile_set.get_source(info[0]) as TileSetAtlasSource
		for i in cases.size():
			var data := source.get_tile_data(_case_cell(info[1], i), 0)
			data.terrain_set = terrain_set
			data.terrain = 0
			for bit in NEIGHBOURS.size():
				if cases[i] & (1 << bit):
					data.set_terrain_peering_bit(NEIGHBOURS[bit], 0)


func _is_case(source: int, cell: Vector2i) -> bool:
	for info: Array in TERRAINS.values():
		var index := (cell.y - int(info[1])) * CASE_COLUMNS + cell.x
		if info[0] == source and cell.y >= info[1] and index < _cases().size():
			return true
	return false


func _case_cell(first_row: int, index: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(index % CASE_COLUMNS, first_row + index / CASE_COLUMNS)


## The 47 neighbour cases in sheet order. A corner only counts between two filled sides.
func _cases() -> Array[int]:
	var cases: Array[int] = []
	for mask in 256:
		var valid := true
		for corner: int in [1, 3, 5, 7]:
			var sides := (1 << (corner - 1)) | (1 << ((corner + 1) % 8))
			if mask & (1 << corner) and mask & sides != sides:
				valid = false
		if valid:
			cases.append(mask)
	return cases


func _pattern(source: int, first: Vector2i, size: Vector2i) -> TileMapPattern:
	var pattern := TileMapPattern.new()
	pattern.set_size(size)
	for y in size.y:
		for x in size.x:
			pattern.set_cell(Vector2i(x, y), source, first + Vector2i(x, y))
	return pattern
