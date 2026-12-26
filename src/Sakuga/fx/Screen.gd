extends CanvasLayer

# What happens to the whole picture: focus lines, impact frames, cut-ins. It sits
# above the match and below the health bars.

const Batch = preload("Batch.gd")
const Palette = preload("Palette.gd")
const SIZE := Vector2(640, 360)
# Two flashes a second at most, and the knockout on top: past three, it gets
# dangerous for people with photosensitive epilepsy.
const FLASH_GAP := 30
const BAND_AT := 108.0
const HAT := Color("23283d")
const IMPACT := """
shader_type canvas_item;
uniform int mode = 0;
uniform float split = 0.0;
uniform vec2 focus = vec2(0.5);
uniform vec4 paper : hint_color = vec4(1.0);
uniform vec4 ink : hint_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 away = (SCREEN_UV - focus) * split;
	vec3 seen = textureLod(SCREEN_TEXTURE, SCREEN_UV, 0.0).rgb;
	if (split > 0.0 && mode == 0) {
		seen.r = textureLod(SCREEN_TEXTURE, SCREEN_UV - away, 0.0).r;
		seen.b = textureLod(SCREEN_TEXTURE, SCREEN_UV + away, 0.0).b;
	}
	if (mode > 0) {
		float light = max(seen.r, max(seen.g, seen.b));
		bool hot = seen.r > 0.55 && seen.g < 0.45 && seen.b < 0.5;
		if (mode == 1) seen = distance(seen, paper.rgb) < 0.12 ? paper.rgb : ink.rgb;
		else seen = light > 0.62 && !hot ? paper.rgb : ink.rgb;
	}
	COLOR = vec4(seen, 1.0);
}
"""
var config := {}

var _lines: Node2D
var _paper: ColorRect
var _impact: ColorRect
var _above: CanvasLayer
var _band: Node2D
var _batch = Batch.new()
var _band_batch = Batch.new()
var _rng := RandomNumberGenerator.new()
var _age := 0
var _focus := {"left": 0, "life": 1, "at": SIZE / 2.0, "power": 1.0, "hue": Palette.STEEL}
var _papers := []
var _modes := []
var _split := 0.0
var _last_flash := -100
var _cut := {"left": 0, "life": 1, "hue": Palette.BLOOD, "side": 1, "hat": false}


# Two sheets: coloured paper and focus lines go behind the fighters, the camera
# tricks and the cut-in in front of them, and both stay below the health bars.
func _ready() -> void:
	layer = 1
	_paper = ColorRect.new()
	_paper.rect_size = SIZE
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.visible = false
	add_child(_paper)
	_lines = Node2D.new()
	add_child(_lines)

	_above = CanvasLayer.new()
	_above.layer = 1
	get_parent().add_child(_above)
	_impact = ColorRect.new()
	_impact.rect_size = SIZE
	_impact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact.material = _shaded(IMPACT)
	_impact.visible = false
	_above.add_child(_impact)
	_band = Node2D.new()
	_above.add_child(_band)
	_stack()


func _shaded(code: String) -> ShaderMaterial:
	var material = ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = code
	return material


# Layers with the same number are ordered by their place among their siblings.
# The match and the health bars are both on layer 1: slide in between.
func _stack() -> void:
	var port = get_viewport().get_viewport_rid()
	var main = get_parent().game.get_parent()
	var match_place = main.get_index() if main is CanvasLayer else 2
	VisualServer.viewport_set_canvas_stacking(port, get_canvas(), 1, match_place - 1)
	VisualServer.viewport_set_canvas_stacking(port, _above.get_canvas(), 1, match_place + 1)


func clear() -> void:
	_focus["left"] = 0
	_papers = []
	_modes = []
	_split = 0.0
	_cut["left"] = 0
	_refresh()


# Lines rushing in from the edges towards `at`.
func focus(at: Vector2, frames: int, power: float, hue: Dictionary) -> void:
	if config.get("focus_lines", true) and (frames >= _focus["left"] or power > _focus["power"]):
		_focus = {"left": frames, "life": frames, "at": at, "power": power, "hue": hue}


# Impact frames. `papers` is the colour behind the fighters, one per frame, and
# `modes` how the fighters themselves are drawn: 1 all black, 2 white on black.
func flash(papers: Array, modes: Array, at: Vector2, last := false) -> bool:
	# The knockout gets its flash whatever came just before: nothing follows it.
	if not config.get("flashes", true) or _age - _last_flash < FLASH_GAP and not last:
		return false
	_last_flash = _age
	_papers = papers.duplicate()
	_modes = modes.duplicate()
	_impact.material.set_shader_param("focus", _shader_spot(at))
	_refresh()
	return true


func split(amount: float, at: Vector2) -> void:
	if config.get("flashes", true):
		_split = max(_split, amount)
		_impact.material.set_shader_param("focus", _shader_spot(at))


# The shader counts from the bottom.
func _shader_spot(at: Vector2) -> Vector2:
	return Vector2(at.x / SIZE.x, 1.0 - at.y / SIZE.y)


func cut_in(fighter, frames: int, hue: Dictionary) -> void:
	if not config.get("cut_in", true):
		return
	_cut = {"left": frames, "life": frames, "hue": hue, "side": fighter.get_facing_int(), "hat": fighter.filename.get_file() == "SwordGuy.tscn"}


func is_cutting_in() -> bool:
	return _cut["left"] > 0


# Whether the fighters are down to black shapes on coloured paper.
func is_inked() -> bool:
	return not _modes.empty() and _modes[0] == 1


func is_busy() -> bool:
	return _focus["left"] > 0 or not _papers.empty() or not _modes.empty() or _split > 0.0 or _cut["left"] > 0


func step() -> void:
	_age += 1
	_focus["left"] = max(0, _focus["left"] - 1)
	_cut["left"] = max(0, _cut["left"] - 1)
	_split = 0.0 if _split < 0.004 else _split * 0.72
	if _age > _last_flash + 1:
		_papers.pop_front()
		_modes.pop_front()
	_refresh()


func _refresh() -> void:
	_paper.visible = not _papers.empty()
	if _paper.visible:
		_paper.color = _papers[0]
	_impact.visible = not _modes.empty() or _split > 0.0
	if _impact.visible:
		_impact.material.set_shader_param("mode", _modes[0] if not _modes.empty() else 0)
		_impact.material.set_shader_param("split", _split)
		_impact.material.set_shader_param("ink", Palette.INK)
		_impact.material.set_shader_param("paper", _papers[0] if not _papers.empty() and not _modes.empty() and _modes[0] == 1 else Palette.PAPER)
	_batch.clear()
	VisualServer.canvas_item_clear(_lines.get_canvas_item())
	if _focus["left"] > 0:
		_draw_focus()
	_batch.flush(_lines.get_canvas_item())
	_band_batch.clear()
	VisualServer.canvas_item_clear(_band.get_canvas_item())
	if _cut["left"] > 0:
		_draw_cut_in()
	_band_batch.flush(_band.get_canvas_item())


func _draw_focus() -> void:
	var t = 1.0 - float(_focus["left"]) / _focus["life"]
	_rng.seed = 7919 + _age / 2
	var at = _focus["at"]
	var power = _focus["power"]
	var clear_ring = lerp(165.0 - 45.0 * power, 330.0, t * t)
	for index in range(int(26 + 26 * power)):
		var angle = TAU * (index + _rng.randf_range(-0.45, 0.45)) / int(26 + 26 * power)
		var way = Vector2(cos(angle), sin(angle) * 0.72)
		var tip = at + way * clear_ring * _rng.randf_range(0.85, 1.6)
		var root = at + way * 760.0
		var side = way.tangent() * _rng.randf_range(2.0, 11.0) * (0.6 + 0.6 * power) * (1.0 - t * 0.7)
		var color = Palette.PAPER if index % 4 != 0 else _focus["hue"]["main"]
		_batch.triangle(root + side, tip, root - side, color)


# A slanted band across the picture, and two eyes in it.
func _draw_cut_in() -> void:
	var life = float(_cut["life"])
	var age = life - _cut["left"]
	var opened = 1.0 - pow(1.0 - clamp(age / 4.0, 0.0, 1.0), 3.0)
	var half = 47.0 * opened * clamp(_cut["left"] / 4.0, 0.0, 1.0)
	var hue = _cut["hue"]
	if half < 1.0:
		return
	_panel(half + 5.0, Palette.PAPER)
	_panel(half, hue["deep"])
	_rng.seed = 104729 + int(age) / 2
	for index in range(24):
		var x = _rng.randf_range(-380, 260)
		var y = _rng.randf_range(-0.95, 0.95) * half
		var length = _rng.randf_range(90, 330)
		_stroke(Vector2(x, y), Vector2(x + length, y), _rng.randf_range(1.5, 6.0), hue["main"] if index % 4 else hue["core"], 0.5)

	# The face is all shadow, torn at the sides by speed.
	var slide = 70.0 * pow(1.0 - clamp(age / 7.0, 0.0, 1.0), 3.0) - age * 0.5
	for index in range(15):
		var y = lerp(-half, half, (index + 0.5) / 15.0)
		var wide = _rng.randf_range(168.0, 250.0)
		_bar(Vector2(slide - wide, y), Vector2(slide + wide * 0.92, y), half / 15.0 + 1.2, Palette.INK)
	if half < 30.0:
		return
	if _cut["hat"]:
		var before = Vector2()
		for index in range(17):
			var u = index / 8.0 - 1.0
			var edge = Vector2(slide + u * 226.0, -9.0 - 26.0 * u * u)
			if index > 0:
				_patch(Vector2(before.x, -half), Vector2(edge.x, -half), edge, before, HAT)
				_patch(before, edge, edge + Vector2(0, 2.5), before + Vector2(0, 2.5), Palette.PAPER)
			before = edge
	# Shut, then wide open, then narrowed.
	var lids = 0.06 if age < 5.0 else 1.25 if age < 7.0 else 1.0
	for side in [-1, 1]:
		var eye = Vector2(slide + side * 74.0, 15.0)
		var ring = [Vector2(-46, 3), Vector2(-12, -10), Vector2(30, -17), Vector2(48, -20), Vector2(38, -2), Vector2(14, 8), Vector2(-18, 10)]
		var shape = []
		for corner in ring:
			shape.append(eye + Vector2(corner.x * side, corner.y * lids))
		_fan(shape, hue["core"])
		if lids > 0.5:
			var iris = eye + Vector2(side * 4.0 + _cut["side"] * 4.0, -3.0 * lids)
			_blob(iris, 11.0, 12.0 * lids, hue["main"])
			_blob(iris, 4.0, 9.0 * lids, Palette.INK)
			_blob(iris + Vector2(-4, -5), 3.0, 3.0, Palette.PAPER)
			_stroke(eye + Vector2(-side * 52, 1), eye + Vector2(side * 58, -25.0 * lids), 7.0, Palette.INK, 0.6)
			for index in range(3):
				_stroke(eye + Vector2(-side * 20 + index * side * 14, 16 + index), eye + Vector2(-side * 2 + index * side * 16, 21 + index * 2), 2.0, hue["deep"], 0.4)
	# What the light of the eyes leaves behind.
	if lids > 0.5:
		for index in range(4):
			var y = 9.0 + index * 3.5
			var far = 330.0 - index * 40.0
			_stroke(Vector2(slide - _cut["side"] * far, y - 2.0), Vector2(slide - _cut["side"] * 40.0, y), 4.5 - index, hue["main"] if index % 2 == 0 else hue["core"], 0.85)


# Everything on the band leans with it: from its middle to the picture.
func _leaning(at: Vector2) -> Vector2:
	return Vector2(320.0 + at.x, BAND_AT + at.y - at.x * 0.13 * _cut["side"])


func _panel(half: float, color: Color) -> void:
	_patch(Vector2(-330, -half), Vector2(330, -half), Vector2(330, half), Vector2(-330, half), color)


func _patch(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	_band_batch.quad(_leaning(a), _leaning(b), _leaning(c), _leaning(d), color)


func _bar(from: Vector2, to: Vector2, half: float, color: Color) -> void:
	_patch(from + Vector2(-26, 0), from + Vector2(0, -half), to + Vector2(0, -half), to + Vector2(26, 0), color)
	_patch(from + Vector2(-26, 0), to + Vector2(26, 0), to + Vector2(0, half), from + Vector2(0, half), color)


func _stroke(from: Vector2, to: Vector2, width: float, color: Color, belly: float) -> void:
	_band_batch.needle(_leaning(from), _leaning(to), width, color, belly)


func _fan(corners: Array, color: Color) -> void:
	for index in range(1, corners.size() - 1):
		_band_batch.triangle(_leaning(corners[0]), _leaning(corners[index]), _leaning(corners[index + 1]), color)


func _blob(center: Vector2, wide: float, tall: float, color: Color) -> void:
	var corners = []
	for index in range(12):
		corners.append(center + Vector2(cos(TAU * index / 12.0) * wide, sin(TAU * index / 12.0) * tall))
	_fan(corners, color)
