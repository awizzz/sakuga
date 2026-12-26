extends Reference

# Collects flat triangles and hands them to the engine in one go. Everything in
# the mod is cut out of these: no textures, so it stays as crisp as the sprites.

var _points := PoolVector2Array()
var _colors := PoolColorArray()
var _indices := PoolIntArray()


func clear() -> void:
	_points = PoolVector2Array()
	_colors = PoolColorArray()
	_indices = PoolIntArray()


func flush(item: RID) -> void:
	if _indices.size() > 0:
		VisualServer.canvas_item_add_triangle_array(item, _indices, _points, _colors)


func triangle(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	var first = _points.size()
	_points.append(a)
	_points.append(b)
	_points.append(c)
	for index in range(3):
		_colors.append(color)
		_indices.append(first + index)


# Corners in order, all around.
func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	var first = _points.size()
	_points.append(a)
	_points.append(b)
	_points.append(c)
	_points.append(d)
	for _index in range(4):
		_colors.append(color)
	for index in [0, 1, 2, 0, 2, 3]:
		_indices.append(first + index)


# A stroke with a point at each end, thickest at `belly` (0 to 1) of its length.
func needle(from: Vector2, to: Vector2, width: float, color: Color, belly := 0.3) -> void:
	var side = (to - from).tangent().normalized() * width * 0.5
	var middle = from.linear_interpolate(to, belly)
	quad(from, middle + side, to, middle - side, color)


func square(center: Vector2, size: float, color: Color) -> void:
	var half = size * 0.5
	quad(
		center + Vector2(-half, -half), center + Vector2(half, -half),
		center + Vector2(half, half), center + Vector2(-half, half), color
	)


func disc(center: Vector2, radius: float, color: Color, squash := 1.0, sides := 14) -> void:
	var last = center + Vector2(radius, 0)
	for index in range(1, sides + 1):
		var angle = TAU * index / sides
		var next = center + Vector2(cos(angle) * radius, sin(angle) * radius * squash)
		triangle(center, last, next, color)
		last = next


# A star with uneven spikes. `reach` holds one length per spike, `lean` stretches
# it along `along`.
func star(center: Vector2, reach: Array, core: float, along: float, lean: float, color: Color) -> void:
	var count = reach.size()
	for index in range(count):
		var angle = TAU * index / count
		var half = PI / count
		var tip = _leaned(angle, reach[index], along, lean)
		var left = _leaned(angle - half, core, along, lean)
		var right = _leaned(angle + half, core, along, lean)
		triangle(center, center + left, center + right, color)
		triangle(center + left, center + tip, center + right, color)


func _leaned(angle: float, radius: float, along: float, lean: float) -> Vector2:
	return Vector2(cos(angle) * radius * lean, sin(angle) * radius).rotated(along)


# Part of a ring, thick in the middle of the sweep and pointed at both ends.
func crescent(
	center: Vector2, radius: float, thickness: float, from: float, to: float, color: Color,
	squash := 1.0, tilt := 0.0, peak := 0.65, steps := 14
) -> void:
	var before_out = Vector2()
	var before_in = Vector2()
	for index in range(steps + 1):
		var t = float(index) / steps
		var angle = lerp(from, to, t)
		var swell = t / peak if t < peak else (1.0 - t) / (1.0 - peak)
		swell = sqrt(clamp(swell, 0.0, 1.0))
		var spoke = Vector2(cos(angle), sin(angle) * squash)
		var outer = center + (spoke * radius).rotated(tilt)
		var inner = center + (spoke * (radius - thickness * swell)).rotated(tilt)
		if index > 0:
			quad(before_out, outer, inner, before_in, color)
		before_out = outer
		before_in = inner


func ring(
	center: Vector2, radius: float, thickness: float, color: Color, squash := 1.0, tilt := 0.0,
	gaps := [], steps := 28
) -> void:
	for index in range(steps):
		if index in gaps:
			continue
		var a = TAU * index / steps
		var b = TAU * (index + 1) / steps
		var one = Vector2(cos(a), sin(a) * squash).rotated(tilt)
		var two = Vector2(cos(b), sin(b) * squash).rotated(tilt)
		quad(
			center + one * radius, center + two * radius,
			center + two * (radius - thickness), center + one * (radius - thickness), color
		)


# Four long thin points and four short ones: a glint.
func glint(center: Vector2, size: float, color: Color, turn := 0.0) -> void:
	for index in range(4):
		var way = Vector2(1, 0).rotated(turn + index * PI / 2.0)
		var side = way.tangent() * max(1.0, size * 0.07)
		var length = size if index % 2 == 0 else size * 0.6
		triangle(center + side, center + way * length, center - side, color)
	square(center, max(2.0, size * 0.16), color)


# A crooked line, for cracks and lightning.
func bolt(points: Array, width: float, color: Color) -> void:
	for index in range(points.size() - 1):
		var thin = width * (1.0 - float(index) / points.size() * 0.7)
		var side = (points[index + 1] - points[index]).tangent().normalized() * thin * 0.5
		quad(
			points[index] + side, points[index + 1] + side * 0.8,
			points[index + 1] - side * 0.8, points[index] - side, color
		)


# An arm of a whirlwind: wide at the root, bent, pointed.
func arm(center: Vector2, angle: float, inner: float, outer: float, width: float, bend: float, color: Color) -> void:
	var left = Vector2()
	var right = Vector2()
	for index in range(7):
		var t = index / 6.0
		var spoke = Vector2(1, 0).rotated(angle + bend * t * t)
		var spot = center + spoke * lerp(inner, outer, t)
		var side = spoke.tangent() * width * 0.5 * (1.0 - t * t)
		if index > 0:
			quad(left, spot + side, spot - side, right, color)
		left = spot + side
		right = spot - side


# The filled shape of an explosion. `reach` holds one length per ray, `spin` how
# far it has turned.
func burst(form: String, center: Vector2, reach: Array, core: float, along: float, lean: float, spin: float, color: Color) -> void:
	var count = reach.size()
	match form:
		"gust":
			disc(center, core, color)
			for index in range(count):
				arm(center, along + TAU * index / count + spin, core * 0.3, reach[index] * 1.2, core * 0.95, 1.0, color)
		"rune":
			var most = 0.0
			for ray in reach:
				most = max(most, ray)
			var even = []
			for index in range(16):
				even.append(most * ([1.0, 0.5, 0.74, 0.5][index % 4]))
			star(center, even, core * 1.25, spin * 0.3, 1.0, color)
		"plate":
			disc(center, core * 1.15, color, 1.0, 8)
			for index in range(count):
				var tip = _leaned(TAU * index / count, reach[index] * 0.92, along, lean)
				var side = tip.tangent().normalized() * core * (0.3 if index % 2 == 0 else 0.17)
				quad(center + side, center + tip + side, center + tip - side, center - side, color)
		"splat":
			disc(center, core * 1.3, color, 0.88, 18)
			var most = 1.0
			for ray in reach:
				most = max(most, ray)
			for index in range(count):
				var odd = reach[index] / most
				var tip = _leaned(TAU * (index + (odd - 0.6) * 1.3) / count, reach[index] * 0.86, along, lean)
				var side = tip.tangent().normalized() * core
				# A finger of slime: broad where it leaves, thin where it is about to let go.
				var last = [center + side * 0.85, center - side * 0.85]
				for part in [[0.38, 0.4], [0.62, 0.17], [0.84, 0.12], [0.95, 0.09]]:
					var next = [center + tip * part[0] + side * part[1], center + tip * part[0] - side * part[1]]
					quad(last[0], next[0], next[1], last[1], color)
					last = next
				triangle(last[0], center + tip, last[1], color)
				if index % 3 != 0:
					disc(center + tip * 1.1, core * (0.2 - 0.03 * (index % 3)), color, 1.0, 10)
				if index % 4 == 1:
					disc(center + tip * 1.3, core * 0.1, color, 1.0, 7)
		_:
			star(center, reach, core, along, lean, color)
