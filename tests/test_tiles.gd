extends RefCounted
## Every theme must offer the same tiles, with all 47 cases of each terrain, and the maps must use existing ones.

const TILESETS := "res://assets/arena/tiles/%s.tres"
const THEMES: Array[String] = ["tavern", "dungeon", "castle", "cavern"]
const MAPS: Array[String] = [
	"res://scenes/arena/tavern.tscn", "res://scenes/arena/dungeon.tscn",
	"res://scenes/arena/castle.tscn", "res://scenes/arena/cavern.tscn"]
const TERRAIN_CASES := 47
const LIQUID_SOURCE := 1
const LIQUID_FRAMES := 6
## Layers left empty on purpose: the wide castle wall takes the place of its water.
const EMPTY_LAYERS: Array[String] = ["res://scenes/arena/castle.tscn: Liquid"]

var _errors: Array[String] = []


func run(root: Node) -> Array[String]:
	var layout := _layout(load(TILESETS % THEMES[0]))
	for theme in THEMES:
		var tile_set: TileSet = load(TILESETS % theme)
		_check_terrains(theme, tile_set)
		_expect(_layout(tile_set) == layout, "%s does not share the common layout" % theme)
		var liquid := tile_set.get_source(LIQUID_SOURCE) as TileSetAtlasSource
		for i in liquid.get_tiles_count():
			var frames := liquid.get_tile_animation_frames_count(liquid.get_tile_id(i))
			_expect(frames == LIQUID_FRAMES, "%s liquid tile has %d frames" % [theme, frames])
	for map in MAPS:
		_check_map(root, map)
	return _errors


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)


func _layout(tile_set: TileSet) -> Array:
	var tiles := []
	for i in tile_set.get_source_count():
		var id := tile_set.get_source_id(i)
		var source := tile_set.get_source(id)
		for j in source.get_tiles_count():
			tiles.append([id, source.get_tile_id(j)])
	return tiles


func _check_terrains(theme: String, tile_set: TileSet) -> void:
	var seen: Dictionary[int, Dictionary] = {}
	for tile: Array in _layout(tile_set):
		var data := (tile_set.get_source(tile[0]) as TileSetAtlasSource).get_tile_data(tile[1], 0)
		if data.terrain_set < 0:
			continue
		var mask := 0
		for neighbor in 16:
			if data.is_valid_terrain_peering_bit(neighbor) and data.get_terrain_peering_bit(neighbor) == 0:
				mask |= 1 << neighbor
		seen.get_or_add(data.terrain_set, {})[mask] = true
	for terrain_set in tile_set.get_terrain_sets_count():
		var count := (seen.get(terrain_set, {}) as Dictionary).size()
		_expect(count == TERRAIN_CASES, "%s terrain %d has %d cases" % [theme, terrain_set, count])


func _check_map(root: Node, path: String) -> void:
	var map := (load(path) as PackedScene).instantiate()
	root.add_child(map)
	for layer: TileMapLayer in map.find_children("*", "TileMapLayer"):
		var id := "%s: %s" % [path, layer.name]
		_expect(not layer.get_used_cells().is_empty() or id in EMPTY_LAYERS, "%s is empty" % id)
		for cell in layer.get_used_cells():
			_expect(layer.get_cell_tile_data(cell) != null, "%s: %s has no tile at %s" % [path, layer.name, cell])
	for enabled: bool in [true, false]:
		map.set("rails", int(enabled))
		_expect(map.get_node("%MirrorRails").visible == enabled, "%s: the mirror rails switch fails" % path)
	map.free()
