extends Reference

# Every effect knows its age in frames and draws itself flat, behind or in front
# of the fighters. Shapes are redrawn every second frame, like animation on twos.

const Palette = preload("Palette.gd")


class Effect:
	extends Reference
	var age := 0
	var life := 10
	var delay := 0
	var rng := RandomNumberGenerator.new()

	func step() -> void:
		if delay > 0:
			delay -= 1
		else:
			age += 1

	func is_over() -> bool:
		return age >= life

	func draw(_back, _front) -> void:
		pass

	# Whether it is tied to something that is still out there.
	func is_attached() -> bool:
		var held = get("target")
		return held != null and is_instance_valid(held) and not held.disabled

	func progress() -> float:
		return clamp(float(age) / max(1, life), 0.0, 1.0)

	# Fast at first, slow at the end.
	func ease_out(t: float, power := 3.0) -> float:
		return 1.0 - pow(1.0 - clamp(t, 0.0, 1.0), power)


# What a blow does where it lands.
class Impact:
	extends Effect
	var at := Vector2()
	var along := 0.0
	var power := 1.0
	var hue := {}
	var form := "torn"
	var _needles := []
	var _sparks := []
	var _spikes := []
	var _gaps := []

	func _init(where: Vector2, direction: Vector2, strength: float, colors: Dictionary, sd: int, shape := "torn") -> void:
		at = where
		form = shape
		along = direction.angle()
		power = strength
		hue = colors
		rng.seed = sd
		life = int(16 + 12 * strength)
		for index in range(int(5 + 11 * strength)):
			var spread = rng.randfn(0.0, 0.38)
			if index % 5 == 4:
				spread += PI
			_needles.append([
				spread, rng.randf_range(24.0, 62.0) * (0.45 + 0.75 * strength),
				rng.randf_range(1.5, 4.2) * (0.6 + 0.5 * strength), rng.randi_range(0, 3),
				rng.randf_range(0.7, 1.2), rng.randi() % 3,
			])
		for _index in range(int(4 + 10 * strength)):
			var way = Vector2(1, 0).rotated(along + rng.randfn(0.0, 0.7)) * rng.randf_range(1.6, 6.5) * (0.6 + 0.5 * strength)
			_sparks.append([at, way + Vector2(0, -1.4), rng.randf_range(1.0, 3.2), rng.randi_range(14, life + 6)])
		for beat in range(3):
			var reach = []
			for index in range(11):
				reach.append(rng.randf_range(0.55, 1.0) * (1.45 if index % 3 == beat else 1.0))
			_spikes.append(reach)
		for _index in range(9):
			_gaps.append(rng.randi() % 28)

	func step() -> void:
		.step()
		for spark in _sparks:
			spark[1] = spark[1] * 0.93 + Vector2(0, _fall())
			spark[0] += spark[1]

	func draw(back, front) -> void:
		if age < 6:
			var beat = min(2, age / 2)
			var size = [30.0, 36.0, 27.0][beat] * (0.42 + 0.72 * power)
			var core = size * [0.42, 0.3, 0.16][beat]
			var reach = []
			for spike in _spikes[beat]:
				reach.append(spike * size)
			var big = []
			for spike in reach:
				big.append(spike * 1.35 + 3.0)
			back.burst(form, at, big, core * 1.5 + 2.0, along, 1.35, age * 0.22, hue["deep"] if age > 1 else hue["main"])
			front.burst(form, at, reach, core, along, 1.35, age * 0.22, Palette.PAPER if age < 2 else hue["core"] if age < 4 else hue["main"])
		var opened = ease_out(age / 9.0)
		if age < 10 and power > 0.35:
			var thick = (1.0 - age / 10.0) * (3.0 + 4.0 * power)
			back.ring(
				at, (12.0 + 58.0 * power) * opened, thick, hue["core"] if age < 3 else hue["main"],
				0.42, along + PI / 2.0, _gaps
			)
		for needle in _needles:
			var t = (age - needle[3]) / 11.0
			if t < 0.0 or t >= 1.0:
				continue
			var way = Vector2(1, 0).rotated(along + needle[0])
			var head = needle[1] * (0.35 + ease_out(t) * needle[4])
			var tail = needle[1] * (0.12 + ease_out(t - 0.12, 2.0) * needle[4])
			var color = [Palette.PAPER, hue["core"], hue["main"]][needle[5]] if t < 0.45 else hue["main"]
			front.needle(at + way * tail, at + way * head, needle[2] * (1.0 - t * t), color, 0.75)
		for spark in _sparks:
			if age < spark[3]:
				var left = 1.0 - float(age) / spark[3]
				_draw_spark(front, spark, left, hue["core"] if left > 0.6 else hue["main"])

	# Embers and splinters fall, magic and wind do not.
	func _fall() -> float:
		return -0.05 if form == "rune" else 0.0 if form == "gust" else 0.34 if form in ["plate", "splat"] else 0.26

	func _draw_spark(front, spark: Array, left: float, color: Color) -> void:
		match form:
			"rune":
				front.glint(spark[0], spark[2] * (1.5 + 3.0 * left), color)
			"plate":
				front.square(spark[0], spark[2] * (0.8 + 1.4 * left), color)
			"splat":
				front.disc(spark[0], spark[2] * (0.4 + 0.9 * left), color, 1.0, 7)
			_:
				front.needle(spark[0] - spark[1] * 1.6, spark[0], spark[2] * (0.5 + left), color, 0.8)


# The line a blade leaves through its target.
class Cut:
	extends Effect
	var at := Vector2()
	var way := Vector2()
	var length := 90.0
	var width := 6.0
	var hue := {}

	func _init(where: Vector2, angle: float, reach: float, thick: float, colors: Dictionary, wait := 0) -> void:
		at = where
		way = Vector2(1, 0).rotated(angle)
		length = reach
		width = thick
		hue = colors
		delay = wait
		life = 13

	func draw(back, front) -> void:
		if delay > 0:
			return
		var opened = [0.75, 1.0, 1.06, 1.1][min(3, age)]
		var thick = width * ([0.25, 1.0, 0.85, 0.7][age] if age < 4 else 0.7 * (1.0 - (age - 3) / 10.0))
		var slide = way * length * 0.06 * age / 4.0
		var from = at - way * length * 0.5 * opened + slide
		var to = at + way * length * 0.5 * opened + slide
		back.needle(from - way * 6.0, to + way * 6.0, thick * 2.4 + 2.0, hue["deep"], 0.5)
		front.needle(from, to, thick * 1.5 + 1.0, hue["main"], 0.5)
		front.needle(from + way * 5.0, to - way * 5.0, thick * 0.8, Palette.PAPER, 0.5)


# A huge shape behind the fighters: they turn into silhouettes on it.
class Backdrop:
	extends Effect
	var at := Vector2()
	var along := 0.0
	var size := 120.0
	var hue := {}
	var hold := 4
	var form := "torn"
	var _reach := []

	func _init(where: Vector2, direction: Vector2, radius: float, colors: Dictionary, sd: int, held := 4, shape := "torn") -> void:
		at = where
		form = shape
		along = direction.angle()
		size = radius
		hue = colors
		hold = held
		life = held + 9
		rng.seed = sd
		for beat in range(4):
			var reach = []
			for index in range(19 if form == "torn" else 13):
				reach.append(rng.randf_range(0.42, 0.85) * (1.75 if (index * 5 + beat) % 5 == 0 else 0.85))
			_reach.append(reach)

	func draw(back, _front) -> void:
		var beat = (age / 2) % 4
		if form in ["gust", "rune", "splat"]:
			# These turn or drip instead of being drawn anew.
			beat = 0
		var left = 1.0 if age < hold else 1.0 - float(age - hold) / (life - hold)
		var grown = 0.8 if age == 0 else 1.0
		var outer = []
		var inner = []
		for spike in _reach[beat]:
			outer.append(spike * size * grown * (0.55 + 0.45 * left))
			inner.append(spike * size * grown * 0.72 * left)
		var lean = 1.9 if form == "torn" else 1.35
		back.burst(form, at, outer, size * 0.36 * left * left, along, lean, age * 0.16, hue["deep"])
		if left > 0.35:
			back.burst(form, at, inner, size * 0.26 * left, along, lean, age * 0.16, hue["main"])
		if form == "rune":
			_draw_circle(back, size * (0.8 + 0.3 * ease_out(age / 6.0)), left)

	# The circle a spell is cast through.
	func _draw_circle(back, radius: float, left: float) -> void:
		var turn = age * 0.05
		back.ring(at, radius, 3.5 * left, hue["core"], 1.0, turn, [], 36)
		back.ring(at, radius * 0.86, 1.8 * left, hue["main"], 1.0, turn, [], 32)
		for index in range(8):
			var a = Vector2(radius * 0.86, 0).rotated(turn + TAU * index / 8.0)
			var b = Vector2(radius * 0.86, 0).rotated(turn + TAU * (index + 3) / 8.0)
			back.needle(at + a, at + b, 2.6 * left, hue["core"] if index % 2 == 0 else hue["main"], 0.5)
		for index in range(24):
			var spoke = Vector2(1, 0).rotated(-turn * 1.6 + TAU * index / 24.0)
			back.needle(at + spoke * radius * 0.9, at + spoke * radius * (1.12 if index % 3 == 0 else 1.0), 2.4 * left, hue["core"], 0.2)


class Ring:
	extends Effect
	var at := Vector2()
	var from := 6.0
	var to := 60.0
	var thick := 6.0
	var squash := 1.0
	var tilt := 0.0
	var hue := {}
	var _turn := 0.0
	var _strokes := []

	func _init(where: Vector2, small: float, big: float, width: float, colors: Dictionary, frames := 12, flat := 1.0, lean := 0.0) -> void:
		at = where
		from = small
		to = big
		thick = width
		hue = colors
		life = frames
		squash = flat
		tilt = lean
		rng.seed = int(where.x * 31 + where.y + big)
		_turn = rng.randf_range(0.0, TAU)
		for _index in range(3):
			_strokes.append(rng.randf_range(0.7, 1.1))

	func draw(back, front) -> void:
		if delay > 0:
			return
		var t = progress()
		var radius = lerp(from, to, ease_out(t))
		var width = thick * (1.0 - t * t)
		var color = Palette.PAPER if t < 0.25 else hue["core"] if t < 0.45 else hue["main"]
		# Three brush strokes chasing each other rather than a perfect circle.
		for index in range(3):
			var start = _turn + index * TAU / 3.0 + t * 0.9
			var sweep = (2.5 - t * 1.1) * _strokes[index]
			var out = radius * (1.0 + 0.07 * (index - 1))
			back.crescent(at, out + width * 0.5, width * 1.9, start - 0.1, start + sweep + 0.1, hue["deep"], squash, tilt, 0.4, 18)
			front.crescent(at, out, width, start, start + sweep, color, squash, tilt, 0.35, 18)


# Cel-shaded puffs that swell, drift and shrink away instead of fading.
class Dust:
	extends Effect
	var hue := {}
	var _puffs := []

	func _init(where: Vector2, way: Vector2, amount: int, size: float, sd: int, colors := Palette.DUST) -> void:
		hue = colors
		life = 26
		rng.seed = sd
		for _index in range(amount):
			var push = way * rng.randf_range(0.5, 1.7) + Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.9, -0.1))
			_puffs.append([where + Vector2(rng.randf_range(-6, 6), rng.randf_range(-3, 0)), push, size * rng.randf_range(0.5, 1.15), rng.randi_range(12, 26)])

	func step() -> void:
		.step()
		for puff in _puffs:
			puff[0] += puff[1]
			puff[1] = puff[1] * 0.88 + Vector2(0, -0.03)

	func draw(back, front) -> void:
		for puff in _puffs:
			var t = float(age) / puff[3]
			if t >= 1.0:
				continue
			var radius = puff[2] * (ease_out(t * 3.0) if t < 0.33 else 1.0 - pow((t - 0.33) / 0.67, 1.6))
			back.disc(puff[0], radius + 1.0, hue["deep"], 0.85)
			front.disc(puff[0] + Vector2(-radius * 0.18, -radius * 0.22), radius * 0.72, hue["main"], 0.85)
			if t < 0.4:
				front.disc(puff[0] + Vector2(-radius * 0.3, -radius * 0.38), radius * 0.36, hue["core"], 0.85, 9)


# Wind left behind by someone who just shot past.
class Streaks:
	extends Effect
	var hue := {}
	var _lines := []

	func _init(from: Vector2, to: Vector2, height: float, amount: int, colors: Dictionary, sd: int) -> void:
		hue = colors
		life = 15
		rng.seed = sd
		var way = to - from
		var side = way.tangent().normalized()
		for index in range(amount):
			var off = side * rng.randf_range(-0.5, 0.5) * height
			var a = rng.randf_range(-0.15, 0.35)
			_lines.append([from + way * a + off, from + way * rng.randf_range(0.7, 1.1) + off, rng.randf_range(1.0, 3.2), rng.randi_range(0, 4), index % 3])

	func draw(back, front) -> void:
		for line in _lines:
			var t = (age - line[3]) / 10.0
			if t < 0.0 or t >= 1.0:
				continue
			var tail = line[0].linear_interpolate(line[1], ease_out(t, 2.0))
			var color = [Palette.PAPER, hue["core"], hue["main"]][line[4]]
			(front if line[4] == 0 else back).needle(tail, line[1], line[2] * (1.0 - t * 0.6), color, 0.85)


# The air a blade pushes: thin crescents that keep going after the swing.
class Swing:
	extends Effect
	var at := Vector2()
	var radius := 50.0
	var from := 0.0
	var to := 1.0
	var thick := 10.0
	var hue := {}
	var style := "blade"

	func _init(center: Vector2, reach: float, start: float, end: float, width: float, colors: Dictionary, sd: int, way := "blade") -> void:
		at = center
		style = way
		radius = reach
		from = start
		to = end
		thick = width
		hue = colors
		life = 12
		rng.seed = sd

	func draw(back, front) -> void:
		var t = progress()
		var start = lerp(from, to, ease_out(max(0.0, t - 0.1), 1.8) * 0.92)
		var end = lerp(from, to, [0.7, 1.0, 1.04][min(2, age)]) + t * 0.12 * sign(to - from)
		var grow = radius * (1.0 + 0.16 * ease_out(t))
		if style == "claw":
			# Three marks side by side, the middle one ahead.
			for index in range(3):
				var out = grow + 4.0 - index * 10.0
				var ahead = 0.1 * sign(to - from) * (1 if index == 1 else 0)
				back.crescent(at, out + 2.0, thick * 0.7 * (1.15 - t), start + ahead, end + ahead, hue["deep"])
				front.crescent(at, out, thick * 0.4 * (1.0 - t), start + ahead, end + ahead, hue["core"] if t < 0.4 else hue["main"])
			return
		# A machine swings in straight cuts.
		var steps = 5 if style == "heavy" else 14
		var bulk = 1.3 if style == "heavy" else 0.75 if style == "fist" else 1.0
		back.crescent(at, grow + 5.0, thick * bulk * (1.2 - t), start, end, hue["deep"], 1.0, 0.0, 0.65, steps)
		front.crescent(at, grow, thick * bulk * 0.62 * (1.0 - t), start, end, hue["main"], 1.0, 0.0, 0.65, steps)
		front.crescent(at, grow, max(1.4, thick * bulk * 0.24 * (1.0 - t)), lerp(start, end, 0.25), end, Palette.PAPER, 1.0, 0.0, 0.65, steps)
		if style == "spell":
			for index in range(5):
				var spot = at + Vector2(grow + 5.0 + 9.0 * (index % 2) + age * 1.1, 0).rotated(lerp(start, end, 0.2 + index * 0.19))
				front.glint(spot, (8.0 - index % 3 * 2.0) * (1.0 - t), hue["core"], age * 0.12)
		for index in range(3):
			var out = grow + 6.0 + index * 5.0 + age * 0.9
			var a = lerp(start, end, 0.15 + index * 0.18)
			front.crescent(at, out, 1.5, a, lerp(a, end, 0.75), hue["core"] if index == 0 else hue["main"], 1.0, 0.0, 0.7, 8)


# A lunge: one long spear of light with rings around it.
class Lunge:
	extends Effect
	var from := Vector2()
	var to := Vector2()
	var thick := 9.0
	var hue := {}

	func _init(start: Vector2, end: Vector2, width: float, colors: Dictionary, sd: int) -> void:
		from = start
		to = end
		thick = width
		hue = colors
		life = 12
		rng.seed = sd

	func draw(back, front) -> void:
		var t = progress()
		var way = (to - from).normalized()
		var tail = from.linear_interpolate(to, ease_out(max(0.0, t - 0.15), 1.6) * 0.8)
		var head = to + way * (10.0 * ease_out(t))
		back.needle(tail - way * 12.0, head + way * 8.0, thick * 2.0 * (1.0 - t) + 1.0, hue["deep"], 0.8)
		front.needle(tail, head, thick * (1.0 - t) + 1.0, hue["main"], 0.82)
		front.needle(tail + way * 8.0, head, thick * 0.45 * (1.0 - t) + 0.8, Palette.PAPER, 0.85)
		for index in range(3):
			var spot = from.linear_interpolate(to, 0.45 + index * 0.24) + way * age * 1.2
			var size = (7.0 + 6.0 * index) * (0.5 + ease_out(t))
			back.ring(spot, size, 2.6 * (1.0 - t), hue["core"], 0.3, way.angle() + PI / 2.0)


class Muzzle:
	extends Effect
	var at := Vector2()
	var way := Vector2()
	var hue := {}
	var _spikes := []

	func _init(where: Vector2, direction: Vector2, colors: Dictionary, sd: int) -> void:
		at = where
		way = direction.normalized()
		hue = colors
		life = 9
		rng.seed = sd
		for _index in range(9):
			_spikes.append(rng.randf_range(0.5, 1.2))

	func draw(back, front) -> void:
		if age < 6:
			var size = [22.0, 26.0, 16.0][age / 2]
			var reach = []
			for spike in _spikes:
				reach.append(spike * size)
			back.star(at, reach, size * 0.42, way.angle(), 1.7, hue["deep"] if age > 1 else hue["main"])
			front.needle(at - way * 6.0, at + way * size * 3.4, size * 0.75, hue["main"], 0.25)
			front.needle(at - way * 3.0, at + way * size * 2.4, size * 0.4, Palette.PAPER, 0.22)
			for turn in [-0.75, 0.75]:
				front.needle(at, at + way.rotated(turn) * size * 1.5, size * 0.26, hue["core"], 0.25)


# A tail behind something that flies. It outlives it.
class Tail:
	extends Effect
	var target = null
	var hue := {}
	var width := 6.0
	var _spots := []

	func _init(object, thick: float, colors: Dictionary) -> void:
		target = object
		width = thick
		hue = colors
		life = 1 << 20

	func step() -> void:
		.step()
		if target != null and (not is_instance_valid(target) or target.disabled):
			target = null
			life = age + 12
		if target != null:
			_spots.append(target.get_pos_visual())
			if _spots.size() > 9:
				_spots.pop_front()
		elif not _spots.empty():
			_spots.pop_front()

	func draw(back, front) -> void:
		var count = _spots.size()
		for index in range(count - 1):
			var a = _spots[index]
			var b = _spots[index + 1]
			var thick = width * (index + 1.0) / count
			var side = (b - a).tangent().normalized()
			back.quad(a + side * thick * 0.8, b + side * thick, b - side * thick, a - side * thick * 0.8, hue["deep"])
			front.quad(a + side * thick * 0.4, b + side * thick * 0.5, b - side * thick * 0.5, a - side * thick * 0.4, hue["main"] if index < count - 3 else hue["core"])


# The ground gives way.
class Cracks:
	extends Effect
	var hue := {}
	var _bolts := []
	var _rocks := []

	func _init(where: Vector2, strength: float, colors: Dictionary, sd: int) -> void:
		hue = colors
		life = 40
		rng.seed = sd
		for side in [-1, 1]:
			for index in range(2 + int(strength * 2.0)):
				var points = [where + Vector2(side * 4, 1)]
				for _joint in range(4 + rng.randi() % 3):
					points.append(points[-1] + Vector2(side * rng.randf_range(6, 18) * strength, rng.randf_range(-1.0, 6.0) if index > 0 else rng.randf_range(-1.5, 1.5)))
				_bolts.append(points)
		for _index in range(int(6 + 8 * strength)):
			_rocks.append([where + Vector2(rng.randf_range(-20, 20), 0), Vector2(rng.randf_range(-2.4, 2.4), rng.randf_range(-6.2, -2.0)) * (0.6 + strength * 0.5), rng.randf_range(1.5, 4.5)])

	func step() -> void:
		.step()
		for rock in _rocks:
			if rock[0].y <= 0.5:
				rock[0] += rock[1]
				rock[1].y += 0.34

	func draw(back, front) -> void:
		for points in _bolts:
			var shown = points.slice(0, int(min(points.size() - 1, 1 + age)))
			if shown.size() > 1:
				back.bolt(shown, 4.0 * (1.0 - progress()), hue["core"] if age < 5 else hue["main"] if age < 14 else Palette.DUST["main"])
		for rock in _rocks:
			if rock[0].y <= 0.5 or age < 24:
				front.square(rock[0], rock[2] * (1.0 - progress() * 0.6), Palette.DUST["core"] if rock[2] > 3.0 else Palette.DUST["main"])


class Glint:
	extends Effect
	var at := Vector2()
	var size := 40.0
	var hue := {}

	func _init(where: Vector2, reach: float, colors: Dictionary, frames := 14, wait := 0) -> void:
		at = where
		size = reach
		hue = colors
		life = frames
		delay = wait

	func draw(_back, front) -> void:
		if delay > 0:
			return
		var t = progress()
		var reach = size * (ease_out(t * 5.0) if t < 0.2 else 1.0 - pow((t - 0.2) / 0.8, 1.5))
		front.glint(at, reach * 1.25, hue["main"], t * 0.5)
		front.glint(at, reach * 0.8, Palette.PAPER, t * 0.5)


# Where someone vanished or came back: the air closes on a slit.
class Slit:
	extends Effect
	var at := Vector2()
	var hue := {}
	var _lines := []

	func _init(where: Vector2, colors: Dictionary, sd: int) -> void:
		at = where
		hue = colors
		life = 11
		rng.seed = sd
		for index in range(9):
			_lines.append([rng.randf_range(-22, 22), rng.randf_range(14, 46), rng.randf_range(1.0, 2.6), rng.randf_range(-6, 6)])

	func draw(back, front) -> void:
		var t = progress()
		var tall = 46.0 * (1.0 - t * 0.5)
		back.needle(at + Vector2(0, -tall), at + Vector2(0, tall), 11.0 * (1.0 - t), hue["main"], 0.5)
		front.needle(at + Vector2(0, -tall), at + Vector2(0, tall), 5.0 * (1.0 - t), Palette.PAPER, 0.5)
		for line in _lines:
			var half = line[1] * (1.0 - ease_out(t, 2.0)) * 0.9
			front.needle(at + Vector2(line[3] - half, line[0]), at + Vector2(line[3] + half, line[0]), line[2], hue["core"], 0.5)


# Something shoots out of the ground.
class Rise:
	extends Effect
	var hue := {}
	var _jets := []

	func _init(where: Vector2, height: float, colors: Dictionary, sd: int) -> void:
		hue = colors
		life = 22
		rng.seed = sd
		for index in range(11):
			var off = rng.randf_range(-1.0, 1.0)
			_jets.append([
				where + Vector2(off * height * 0.32, 2.0), Vector2(off * 0.35, -1).normalized() * height * rng.randf_range(0.5, 1.15) * (1.1 - abs(off) * 0.5),
				rng.randf_range(3.0, 8.0), rng.randi_range(0, 5), index % 3,
			])

	func draw(back, front) -> void:
		for jet in _jets:
			var t = (age - jet[3]) / 15.0
			if t < 0.0 or t >= 1.0:
				continue
			var head = jet[0] + jet[1] * ease_out(t * 1.6)
			var tail = jet[0] + jet[1] * ease_out(max(0.0, t - 0.25), 2.0)
			var wide = jet[2] * (1.0 - t * t)
			back.needle(tail, head + jet[1].normalized() * 5.0, wide * 1.7 + 1.5, hue["deep"], 0.3)
			if jet[4] < 2:
				front.needle(tail, head, wide, hue["main"] if jet[4] == 0 or t > 0.4 else hue["core"], 0.3)


# A column of light that comes down from the sky, for as long as `target` fires.
class Pillar:
	extends Effect
	var target = null
	var hue := {}
	var wide := 40.0
	var _at := Vector2()
	var _open := 0.0
	var _fired := false

	func _init(object, width: float, colors: Dictionary, sd: int) -> void:
		target = object
		wide = width
		hue = colors
		life = 1 << 20
		rng.seed = sd

	func step() -> void:
		.step()
		if target != null and (not is_instance_valid(target) or target.disabled):
			target = null
		var firing = target != null and target.get("active") == true
		if target != null:
			_at = target.get_pos_visual()
		if firing and not _fired:
			_fired = true
			_open = 0.8
		elif firing and target.get("deactivating") != true:
			_open = min(1.0, _open + 0.2)
		else:
			_open *= 0.87
		if target == null and _open < 0.04:
			life = age

	func draw(back, front) -> void:
		if _open < 0.04:
			return
		rng.seed = 90001 + age / 2
		var half = wide * 0.5 * _open * rng.randf_range(0.88, 1.12)
		var top = Vector2(_at.x, -900.0)
		var foot = Vector2(_at.x, 0.0)
		for layer in [[1.5, "deep"], [1.0, "main"]]:
			var side = Vector2(half * layer[0], 0)
			back.quad(top - side, top + side, foot + side, foot - side, hue[layer[1]])
		for index in range(12):
			var x = rng.randf_range(-2.3, 2.3) * half
			var y = rng.randf_range(-420.0, -20.0)
			var tall = rng.randf_range(40.0, 150.0)
			(back if index % 3 else front).needle(foot + Vector2(x, y), foot + Vector2(x, y - tall), rng.randf_range(1.5, 4.0), hue["core"] if index % 2 else hue["main"], 0.5)
		for index in range(14):
			var way = Vector2(rng.randf_range(-1.0, 1.0), -rng.randf_range(0.1, 0.8)).normalized()
			front.needle(foot + way * half * 0.8, foot + way * half * rng.randf_range(1.6, 3.4), rng.randf_range(2.0, 6.0), hue["core"] if index % 3 == 0 else hue["main"], 0.2)
