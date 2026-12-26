extends CanvasLayer

# What happens to the whole picture: focus lines, impact frames, cut-ins. It sits
# above the match and below the health bars.

const Batch = preload("Batch.gd")
const CutIn = preload("CutIn.gd")
const Palette = preload("Palette.gd")
const SIZE := Vector2(640, 360)
# Two flashes a second at most, and the knockout on top: past three, it gets
# dangerous for people with photosensitive epilepsy.
const FLASH_GAP := 30
const IMPACT := """
shader_type canvas_item;
uniform int mode = 0;
uniform float split = 0.0;
uniform vec2 focus = vec2(0.5);
uniform vec4 paper : hint_color = vec4(1.0);
// The colour of the blow: on the black frames its big shape goes dark.
uniform vec4 hue : hint_color = vec4(1.0);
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
		bool hot = distance(seen, hue.rgb) < 0.2 || (seen.r > 0.55 && seen.g < 0.45 && seen.b < 0.5);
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
# One on top, one below when both fighters go for it at once.
var _bands := []
var _batch = Batch.new()
var _rng := RandomNumberGenerator.new()
var _age := 0
var _focus := {"left": 0, "life": 1, "at": SIZE / 2.0, "power": 1.0, "hue": Palette.STEEL}
var _papers := []
var _modes := []
var _split := 0.0
var _last_flash := -100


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
	for height in [108.0, 246.0]:
		var band = CutIn.new()
		band.middle = height
		_above.add_child(band)
		_bands.append(band)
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
	for band in _bands:
		band.shut()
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
	_impact.material.set_shader_param("hue", papers[0])
	_refresh()
	return true


func split(amount: float, at: Vector2) -> void:
	if config.get("flashes", true):
		_split = max(_split, amount)
		_impact.material.set_shader_param("focus", _shader_spot(at))


# The shader counts from the bottom.
func _shader_spot(at: Vector2) -> Vector2:
	return Vector2(at.x / SIZE.x, 1.0 - at.y / SIZE.y)


func cut_in(face: String, side: int, frames: int, hue: Dictionary) -> void:
	if not config.get("cut_in", true):
		return
	for band in _bands:
		if not band.is_open():
			band.open(face, side, frames, hue)
			return


func is_cutting_in() -> bool:
	return _bands[0].is_open() or _bands[1].is_open()


# Whether the fighters are down to black shapes on coloured paper.
func is_inked() -> bool:
	return not _modes.empty() and _modes[0] == 1


func is_busy() -> bool:
	return _focus["left"] > 0 or not _papers.empty() or not _modes.empty() or _split > 0.0 or is_cutting_in()


func step() -> void:
	_age += 1
	_focus["left"] = max(0, _focus["left"] - 1)
	for band in _bands:
		band.step()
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
