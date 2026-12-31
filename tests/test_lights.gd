extends RefCounted
## Lighting rules of the art style: nothing over 1, soft glow and an environment that keeps the palette.

const FOLDERS: Array[String] = ["res://scenes", "res://assets"]
const MAX_ENERGY := 1.0

var _errors: Array[String] = []


func run(root: Node) -> Array[String]:
	_check_living_light(root)
	for folder in FOLDERS:
		_check_folder(folder)
	for path: String in ["res://scenes/match/match.tscn", "res://scenes/menu/backdrop.tscn"]:
		_check_environment(path)
	return _errors


func _check_folder(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if file.ends_with(".tscn"):
			var scene: Node = (load(path) as PackedScene).instantiate()
			for node in [scene] + scene.find_children("*", "", true, false):
				_check_node(node, path)
			scene.free()
		elif file.ends_with(".tres"):
			var resource := load(path)
			if resource is DayCycle:
				for i in 101:
					_expect(resource.torch_energy.sample(i / 100.0) <= MAX_ENERGY + 0.001, "%s: torches at %d %%" % [path, i])
					_check_color(resource.ambient.sample(i / 100.0), path)
					_check_color(resource.rays.sample(i / 100.0), path)
			elif resource is CanvasItemMaterial:
				_expect(resource.blend_mode != CanvasItemMaterial.BLEND_MODE_ADD, "%s: adds light" % path)
		elif file.ends_with(".gdshader"):
			_expect(not (load(path) as Shader).code.contains("blend_add"), "%s: adds light" % path)
	for child in DirAccess.get_directories_at(folder):
		_check_folder(folder.path_join(child))


## A light that trembles gets dimmer, never brighter than its energy.
func _check_living_light(root: Node) -> void:
	for tremble: float in [0.0, 1.0]:
		var light := LivingLight.new()
		light.energy = 0.8
		light.depth = 0.3
		light.tremble = tremble
		root.add_child(light)
		var lowest := 1.0
		var highest := 0.0
		for i in 600:
			light._process(1.0 / 60.0)
			lowest = minf(lowest, light.energy)
			highest = maxf(highest, light.energy)
		_expect(highest <= 0.801 and lowest >= 0.8 * 0.7 - 0.001, "living light: %.2f to %.2f" % [lowest, highest])
		_expect(highest - lowest > 0.1, "living light: it moves")
		light.free()


func _check_node(node: Node, path: String) -> void:
	var what := "%s, %s" % [path, node.name]
	if node is Light2D:
		_expect(node.energy <= MAX_ENERGY, "%s: energy %.2f" % [what, node.energy])
		_check_color(node.color, what)
	if node is CanvasItem:
		_check_color(node.modulate, what)
		_check_color(node.self_modulate, what)
	if node is Crystal:
		_expect(node.flash_energy <= MAX_ENERGY, "%s: flash %.2f" % [what, node.flash_energy])
	if node is Ball:
		_expect(node.ember_energy <= MAX_ENERGY, "%s: ember %.2f" % [what, node.ember_energy])
	if node is Cart:
		_check_color(node.frozen_color, what)


func _check_environment(path: String) -> void:
	var scene: Node = (load(path) as PackedScene).instantiate()
	var found := scene.find_children("*", "WorldEnvironment", true, false)
	_expect(found.size() == 1, "%s: %d environments" % [path, found.size()])
	if found.size() == 1:
		var environment: Environment = found[0].environment
		_expect(environment.background_mode == Environment.BG_CANVAS, "%s: it reaches the 2D picture" % path)
		_expect(environment.tonemap_mode == Environment.TONE_MAPPER_LINEAR, "%s: no tonemap" % path)
		_expect(is_equal_approx(environment.tonemap_exposure, 1.0), "%s: normal exposure" % path)
		if environment.glow_enabled:
			_expect(environment.glow_intensity < 0.3 and environment.glow_hdr_threshold >= 1.1, "%s: soft glow" % path)
	scene.free()


func _check_color(color: Color, what: String) -> void:
	_expect(maxf(color.r, maxf(color.g, color.b)) <= 1.0, "%s: color %s" % [what, color])


func _expect(passed: bool, what: String) -> void:
	if not passed:
		_errors.append(what)
