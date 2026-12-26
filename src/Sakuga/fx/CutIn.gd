extends Node2D

# A slanted band across the picture with whoever is about to hurt someone in it.
# Every face is only a few shapes: it is on screen for half a second.

const Batch = preload("Batch.gd")
const Palette = preload("Palette.gd")
const HALF := 47.0
const HAT := Color("23283d")
const CLOTH := Color("123244")
const FELT := Color("2c1656")
const PLATE := Color("262c38")
const RIVET := Color("667085")

# Eyes, from the nose outwards.
const SHARP := [Vector2(-46, 3), Vector2(-12, -10), Vector2(30, -17), Vector2(48, -20), Vector2(38, -2), Vector2(14, 8), Vector2(-18, 10)]
const NARROW := [Vector2(-46, 5), Vector2(-14, -5), Vector2(28, -13), Vector2(54, -19), Vector2(36, 0), Vector2(8, 7), Vector2(-22, 9)]
const ALMOND := [Vector2(-40, 6), Vector2(-18, -10), Vector2(14, -17), Vector2(44, -15), Vector2(34, 2), Vector2(8, 11), Vector2(-20, 12)]
const WILD := [Vector2(-42, 8), Vector2(-24, -9), Vector2(8, -20), Vector2(42, -25), Vector2(48, -10), Vector2(28, 8), Vector2(-8, 14)]

var middle := 108.0

var _face := "plain"
var _side := 1
var _hue := {}
var _left := 0
var _life := 1
var _batch = Batch.new()
var _rng := RandomNumberGenerator.new()


func open(face: String, side: int, frames: int, hue: Dictionary) -> void:
	_face = face
	_side = side
	_hue = hue
	_left = frames
	_life = frames
	_redraw()


func is_open() -> bool:
	return _left > 0


func shut() -> void:
	_left = 0
	_redraw()


func step() -> void:
	if _left > 0:
		_left -= 1
		_redraw()


func _redraw() -> void:
	_batch.clear()
	VisualServer.canvas_item_clear(get_canvas_item())
	if _left > 0:
		_draw_band()
		_batch.flush(get_canvas_item())


func _draw_band() -> void:
	var age = float(_life - _left)
	var opened = 1.0 - pow(1.0 - clamp(age / 4.0, 0.0, 1.0), 3.0)
	var half = HALF * opened * clamp(_left / 4.0, 0.0, 1.0)
	if half < 1.0:
		return
	_panel(half + 5.0, Palette.PAPER)
	_panel(half, _hue["deep"])
	_rng.seed = 104729 + int(age) / 2
	for index in range(24):
		var x = _rng.randf_range(-380, 260)
		var y = _rng.randf_range(-0.95, 0.95) * half
		var length = _rng.randf_range(90, 330)
		_stroke(Vector2(x, y), Vector2(x + length, y), _rng.randf_range(1.5, 6.0), _hue["main"] if index % 4 else _hue["core"], 0.5)

	var slide = 70.0 * pow(1.0 - clamp(age / 7.0, 0.0, 1.0), 3.0) - age * 0.5
	if _face == "visor":
		_draw_machine(slide, half, age)
		return
	# The face is all shadow, torn at the sides by speed.
	for index in range(15):
		var y = lerp(-half, half, (index + 0.5) / 15.0)
		var wide = _rng.randf_range(168.0, 250.0)
		_bar(Vector2(slide - wide, y), Vector2(slide + wide * 0.92, y), half / 15.0 + 1.2, Palette.INK)
	if half < 30.0:
		return
	# Shut, then wide open, then narrowed.
	var lids = 0.06 if age < 5.0 else 1.25 if age < 7.0 else 1.0
	match _face:
		"hat":
			_draw_brim(slide, half, -9.0, -26.0, HAT, Palette.PAPER)
			_draw_eyes(slide, 15.0, lids, SHARP, "round")
		"mask":
			_draw_mask(slide, half, age)
			_draw_eyes(slide, 5.0, lids, NARROW, "small")
		"mage":
			if lids > 0.5:
				_draw_runes(slide, 19.0, age)
			_draw_brim(slide, half, -19.0, 27.0, FELT, _hue["main"])
			for speck in [Vector2(-176, -20), Vector2(-118, -37), Vector2(-62, -29), Vector2(8, -36), Vector2(70, -30), Vector2(131, -36), Vector2(186, -18)]:
				_twinkle(Vector2(slide, 0) + speck, 5.0 + 3.0 * sin(age * 0.5 + speck.x))
			_draw_eyes(slide, 19.0, lids, ALMOND, "star")
		"beast":
			_draw_jaws(slide, half, age)
			_draw_eyes(slide, -8.0, lids, WILD, "slit")
		_:
			_draw_eyes(slide, 4.0, lids, SHARP, "round")
	if lids > 0.5:
		_draw_wake(slide, {"hat": 9.0, "mask": 0.0, "mage": 14.0, "beast": -15.0}.get(_face, -2.0))


func _draw_eyes(slide: float, height: float, lids: float, shape: Array, pupil: String) -> void:
	for side in [-1, 1]:
		var eye = Vector2(slide + side * 74.0, height)
		var ring = []
		for corner in shape:
			ring.append(eye + Vector2(corner.x * side, corner.y * lids))
		_fan(ring, _hue["main"] if pupil == "star" else _hue["core"])
		if lids < 0.5:
			continue
		var iris = eye + Vector2(side * 4.0 + _side * 4.0, -3.0 * lids)
		match pupil:
			"round":
				_blob(iris, 11.0, 12.0 * lids, _hue["main"])
				_blob(iris, 4.0, 9.0 * lids, Palette.INK)
				_blob(iris + Vector2(-4, -5), 3.0, 3.0, Palette.PAPER)
			"small":
				_blob(iris, 8.0, 8.0 * lids, _hue["main"])
				_blob(iris, 3.0, 3.5 * lids, Palette.INK)
			"slit":
				_blob(iris, 15.0, 15.0 * lids, _hue["main"])
				_blob(iris, 3.2, 14.0 * lids, Palette.INK)
				_blob(iris + Vector2(-7, -6), 3.0, 3.0, Palette.PAPER)
			"star":
				var inner = []
				for corner in shape:
					inner.append(eye + Vector2(corner.x * side, corner.y * lids) * 0.72)
				_fan(inner, _hue["core"])
				for turn in range(4):
					var way = Vector2(17.0 if turn % 2 == 0 else 10.0, 0).rotated(turn * PI / 2.0)
					_stroke(iris - way, iris + way, 4.0, Palette.PAPER, 0.5)
		if pupil == "star":
			continue
		var brow = 9.0 if pupil == "slit" else 7.0
		_stroke(eye + Vector2(-side * 52, 1), eye + Vector2(side * 58, (shape[3].y - 5.0) * lids), brow, Palette.INK, 0.6)
		if pupil != "small" and pupil != "slit":
			for index in range(3):
				_stroke(eye + Vector2(-side * 20 + index * side * 14, 16 + index), eye + Vector2(-side * 2 + index * side * 16, 21 + index * 2), 2.0, _hue["deep"], 0.4)


# What the light of the eyes leaves behind.
func _draw_wake(slide: float, height: float) -> void:
	for index in range(4):
		var y = height + index * 3.5
		var far = 330.0 - index * 40.0
		_stroke(Vector2(slide - _side * far, y - 2.0), Vector2(slide - _side * 40.0, y), 4.5 - index, _hue["main"] if index % 2 == 0 else _hue["core"], 0.85)


# The edge of a hat, `bend` higher or lower at its ends.
func _draw_brim(slide: float, half: float, height: float, bend: float, color: Color, edge: Color) -> void:
	var before = Vector2()
	for index in range(17):
		var u = index / 8.0 - 1.0
		var spot = Vector2(slide + u * 226.0, height + bend * u * u)
		if index > 0:
			_patch(Vector2(before.x, -half), Vector2(spot.x, -half), spot, before, color)
			_patch(before, spot, spot + Vector2(0, 2.5), before + Vector2(0, 2.5), edge)
		before = spot


func _twinkle(at: Vector2, size: float) -> void:
	_stroke(at - Vector2(size, 0), at + Vector2(size, 0), 2.6, _hue["core"], 0.5)
	_stroke(at - Vector2(0, size), at + Vector2(0, size), 2.6, _hue["core"], 0.5)


# A band of cloth around the head, its ends in the wind, and a scarf up to the nose.
func _draw_mask(slide: float, half: float, age: float) -> void:
	var back = -_side
	for tail in range(2):
		var before = Vector2(slide + back * 150.0, -24.0 + tail * 5.0)
		for index in range(1, 9):
			var spot = Vector2(
				slide + back * (150.0 + index * 23.0),
				-24.0 + tail * 9.0 + sin(age * 0.55 - index * 0.8 + tail * 1.4) * index * 1.5
			)
			var wide = 7.5 - index * 0.35
			_patch(before + Vector2(0, -wide), spot + Vector2(0, -wide), spot + Vector2(0, wide), before + Vector2(0, wide), _hue["main"] if tail == 0 else _hue["deep"])
			before = spot
	_patch(Vector2(slide - 196, -37), Vector2(slide + 196, -37), Vector2(slide + 190, -15), Vector2(slide - 190, -15), _hue["main"])
	_patch(Vector2(slide - 196, -37), Vector2(slide + 196, -37), Vector2(slide + 195, -33), Vector2(slide - 195, -33), _hue["core"])
	for index in range(5):
		var x = slide - 150.0 + index * 74.0
		_stroke(Vector2(x, -31), Vector2(x + 48.0, -20), 2.4, _hue["deep"], 0.3)
	var before = Vector2()
	for index in range(13):
		var u = index / 6.0 - 1.0
		var spot = Vector2(slide + u * 205.0, 30.0 - 15.0 * max(0.0, 1.0 - abs(u) * 2.6))
		if index > 0:
			_patch(before, spot, Vector2(spot.x, half), Vector2(before.x, half), CLOTH)
			_patch(before, spot, spot + Vector2(0, 2.2), before + Vector2(0, 2.2), _hue["main"])
		before = spot
	for side in [-1, 1]:
		for index in range(3):
			_stroke(Vector2(slide + side * (26.0 + index * 34.0), 30.0 + index * 3.0), Vector2(slide + side * (80.0 + index * 38.0), 42.0), 2.2, Palette.INK, 0.3)


# Two spinning circles behind the eyes.
func _draw_runes(slide: float, height: float, age: float) -> void:
	for side in [-1, 1]:
		var eye = Vector2(slide + side * 74.0, height)
		var turn = age * 0.09 * side
		for ring in [[54.0, 2.0], [44.0, 1.2]]:
			for index in range(24):
				var a = Vector2(ring[0], 0).rotated(turn + TAU * index / 24.0)
				var b = Vector2(ring[0], 0).rotated(turn + TAU * (index + 1) / 24.0)
				_patch(eye + _inside(a), eye + _inside(b), eye + _inside(b * (1.0 - ring[1] / 40.0)), eye + _inside(a * (1.0 - ring[1] / 40.0)), _hue["main"])
		for index in range(7):
			var a = Vector2(44, 0).rotated(turn + TAU * index / 7.0)
			var b = Vector2(44, 0).rotated(turn + TAU * (index + 3) / 7.0)
			_stroke(eye + _inside(a), eye + _inside(b), 2.2, _hue["deep"], 0.5)


# Keeps a circle from running over the edge of the band.
func _inside(off: Vector2) -> Vector2:
	return Vector2(off.x, clamp(off.y, -HALF, HALF - 20.0))


# A grin from ear to ear, and what drips from it.
func _draw_jaws(slide: float, half: float, age: float) -> void:
	var gape = 0.35 + 0.65 * clamp((age - 5.0) / 3.0, 0.0, 1.0)
	var before = [Vector2(), Vector2()]
	for index in range(21):
		var lips = _lips(index / 10.0 - 1.0, slide, half, gape)
		if index > 0:
			_patch(before[0], lips[0], lips[1], before[1], _hue["deep"])
		before = lips
	# No two teeth alike, and the long ones towards the corners.
	var teeth = [0.5, 0.85, 0.62, 1.25, 0.7, 0.9, 0.55, 0.6, 0.95, 0.72, 1.3, 0.6, 0.8, 0.5]
	for jaw in [1, 0]:
		var u = -0.93 + jaw * 0.05
		for index in range(14):
			var wide = 0.1 + 0.05 * teeth[(index * 5 + jaw * 3) % 14]
			var a = _lips(u, slide, half, gape)
			var b = _lips(min(1.0, u + wide), slide, half, gape)
			var tall = (a[1].y - a[0].y + b[1].y - b[0].y) * 0.5 * min(0.92, 0.62 * teeth[(index + jaw * 4) % 14])
			var lean = 6.0 * (u + wide * 0.5)
			if jaw == 0:
				_tri(a[0], b[0], (a[0] + b[0]) * 0.5 + Vector2(-lean, tall), Palette.PAPER)
			else:
				_tri(a[1], b[1], (a[1] + b[1]) * 0.5 + Vector2(-lean, -tall), _hue["core"])
			u += wide * 0.94
			if u > 0.95:
				break
	before = []
	for index in range(21):
		var lips = _lips(index / 10.0 - 1.0, slide, half, gape)
		if index > 0:
			for edge in range(2):
				_patch(before[edge], lips[edge], lips[edge] + Vector2(0, 2.4 - edge * 4.8), before[edge] + Vector2(0, 2.4 - edge * 4.8), _hue["main"])
		before = lips
	for index in range(4):
		var root = _lips([-0.62, -0.2, 0.33, 0.71][index], slide, half, gape)[0]
		var long = 8.0 + fmod(age * 1.3 + index * 9.0, 18.0)
		_stroke(root, root + Vector2(0, long), 4.0, _hue["main"], 0.75)


# Upper and lower lip at `u`, from -1 to 1.
func _lips(u: float, slide: float, half: float, gape: float) -> Array:
	var center = 31.0 - 21.0 * u * u
	var open = (14.0 * sqrt(max(0.0, 1.0 - u * u)) + 1.0) * gape
	var x = slide + u * 172.0
	return [Vector2(x, center - open), Vector2(x, min(half - 1.0, center + open))]


# Plates, rivets, and two square lights that go looking for you.
func _draw_machine(slide: float, half: float, age: float) -> void:
	_patch(Vector2(slide - 214, -half), Vector2(slide + 226, -half), Vector2(slide + 208, half), Vector2(slide - 232, half), Palette.INK)
	for side in [-1, 1]:
		for index in range(5):
			var x = slide + side * (214.0 + index * 26.0) + (0.0 if side > 0 else -26.0)
			_patch(Vector2(x + 9, -half), Vector2(x + 23, -half), Vector2(x + 5, half), Vector2(x - 9, half), _hue["main"] if index % 2 == 0 else Palette.INK)
	if half < 30.0:
		return
	_patch(Vector2(slide - 204, -half + 4), Vector2(slide + 212, -half + 4), Vector2(slide + 197, half - 4), Vector2(slide - 219, half - 4), PLATE)
	var power = clamp((age - 4.0) / 2.0, 0.0, 1.0)
	var look = _side * 17.0 * sin(max(0.0, age - 6.0) * 0.3)
	for side in [-1, 1]:
		# Socket, light, and what is left of a pupil.
		_patch(_eyed(side, 16, -26, slide), _eyed(side, 150, -26, slide), _eyed(side, 150, 31, slide), _eyed(side, 16, 31, slide), Palette.INK)
		if power > 0.0:
			var tall = 22.0 * power
			_patch(_eyed(side, 25, 4 - tall, slide), _eyed(side, 141, 4 - tall, slide), _eyed(side, 141, 4 + tall, slide), _eyed(side, 25, 4 + tall, slide), _hue["deep"])
			_patch(_eyed(side, 32, 4 - tall * 0.72, slide), _eyed(side, 134, 4 - tall * 0.72, slide), _eyed(side, 134, 4 + tall * 0.72, slide), _eyed(side, 32, 4 + tall * 0.72, slide), _hue["main"])
			var x = 83.0 + look * side
			_patch(_eyed(side, x - 24, 4 - tall * 0.72, slide), _eyed(side, x + 24, 4 - tall * 0.72, slide), _eyed(side, x + 24, 4 + tall * 0.72, slide), _eyed(side, x - 24, 4 + tall * 0.72, slide), Palette.PAPER)
			_patch(_eyed(side, x - 8, 4 - tall * 0.4, slide), _eyed(side, x + 8, 4 - tall * 0.4, slide), _eyed(side, x + 8, 4 + tall * 0.4, slide), _eyed(side, x - 8, 4 + tall * 0.4, slide), Palette.INK)
		# The brow comes down on it, lower in the middle.
		_patch(Vector2(slide + side * 200, -42), Vector2(slide + side * 3, -42), Vector2(slide + side * 3, 7), Vector2(slide + side * 198, -20), PLATE)
		_patch(Vector2(slide + side * 198, -20), Vector2(slide + side * 3, 7), Vector2(slide + side * 3, 11), Vector2(slide + side * 198, -16), Palette.INK)
		_stroke(Vector2(slide + side * 190, -24), Vector2(slide + side * 10, 1), 2.6, RIVET, 0.3)
		for bolt in [Vector2(182, -34), Vector2(96, -30), Vector2(20, -31), Vector2(178, 36)]:
			_blob(Vector2(slide + side * bolt.x, bolt.y), 4.0, 4.0, RIVET)
			_blob(Vector2(slide + side * bolt.x, bolt.y), 1.6, 1.6, Palette.INK)
	for index in range(5):
		var x = slide - 32.0 + index * 15.0
		_patch(Vector2(x, 33), Vector2(x + 7, 33), Vector2(x + 5, 43), Vector2(x - 2, 43), Palette.INK)
	if power >= 1.0:
		_stroke(Vector2(slide + look - 250.0, 5), Vector2(slide + look + 250.0, 5), 3.4, Palette.PAPER, 0.5)


# A corner of an eye socket, counted from the middle of the face.
func _eyed(side: int, x: float, y: float, slide: float) -> Vector2:
	return Vector2(slide + side * x, y - (x - 83.0) * 0.06)


# Everything on the band leans with it: from its middle to the picture.
func _leaning(at: Vector2) -> Vector2:
	return Vector2(320.0 + at.x, middle + at.y - at.x * 0.13 * _side)


func _panel(half: float, color: Color) -> void:
	_patch(Vector2(-330, -half), Vector2(330, -half), Vector2(330, half), Vector2(-330, half), color)


func _patch(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	_batch.quad(_leaning(a), _leaning(b), _leaning(c), _leaning(d), color)


func _tri(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	_batch.triangle(_leaning(a), _leaning(b), _leaning(c), color)


func _bar(from: Vector2, to: Vector2, half: float, color: Color) -> void:
	_patch(from + Vector2(-26, 0), from + Vector2(0, -half), to + Vector2(0, -half), to + Vector2(26, 0), color)
	_patch(from + Vector2(-26, 0), to + Vector2(26, 0), to + Vector2(0, half), from + Vector2(0, half), color)


func _stroke(from: Vector2, to: Vector2, width: float, color: Color, belly: float) -> void:
	_batch.needle(_leaning(from), _leaning(to), width, color, belly)


func _fan(corners: Array, color: Color) -> void:
	for index in range(1, corners.size() - 1):
		_tri(corners[0], corners[index], corners[index + 1], color)


func _blob(center: Vector2, wide: float, tall: float, color: Color) -> void:
	var corners = []
	for index in range(12):
		corners.append(center + Vector2(cos(TAU * index / 12.0) * wide, sin(TAU * index / 12.0) * tall))
	_fan(corners, color)
