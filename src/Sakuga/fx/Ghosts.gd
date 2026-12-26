extends Node2D

# Copies of a fighter's current drawing that stay behind: whole silhouettes on a
# dash, or only the smear of the blade, which then burns away.

const Smears = preload("Smears.gd")
const POOL := 28
const SHADER := """
shader_type canvas_item;
uniform vec4 tint : hint_color = vec4(1.0);
uniform float eaten = 0.0;
uniform bool smear = false;
// Keeps the colours of the drawing and only lights or darkens them.
uniform bool own = false;

float grain(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 drawn = texture(TEXTURE, UV);
	bool body = min(drawn.r, min(drawn.g, drawn.b)) > 0.97;
	bool steel = distance(drawn.rgb, vec3(0.431, 0.525, 0.588)) < 0.06;
	bool dark = max(drawn.r, max(drawn.g, drawn.b)) < 0.05;
	bool staff = distance(drawn.rgb, vec3(0.831, 0.251, 0.714)) < 0.05;
	bool kept = drawn.a > 0.5 && (!smear || (!body && !steel && !dark && !staff));
	vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / 3.0);
	kept = kept && mix(grain(cell), grain(floor(cell / vec2(5.0, 1.0))), 0.6) >= eaten;
	COLOR = vec4(own ? drawn.rgb * tint.rgb : tint.rgb, kept ? tint.a : 0.0);
}
"""

var _sprites := []
var _next := 0
var _smears := {}


func _ready() -> void:
	for folder in Smears.DRAWN:
		for name in Smears.DRAWN[folder]:
			_smears["res://characters/%s/%s" % [folder, name if "." in name else name + ".png"]] = true
	var shader = Shader.new()
	shader.code = SHADER
	for _index in range(POOL):
		var sprite = Sprite.new()
		sprite.material = ShaderMaterial.new()
		sprite.material.shader = shader
		sprite.visible = false
		add_child(sprite)
		_sprites.append({"node": sprite, "age": 0, "life": 0, "ramp": [], "holds": 0.25})


func clear() -> void:
	for ghost in _sprites:
		ghost["node"].visible = false


# `ramp` lists the colours it goes through.
func leave(fighter, ramp: Array, life: int, smear := false, own := false) -> void:
	var sprite = fighter.sprite
	var texture = sprite.frames.get_frame(sprite.animation, sprite.frame)
	if texture == null:
		return
	var ghost = _sprites[_next]
	_next = (_next + 1) % POOL
	var node = ghost["node"]
	node.texture = texture
	node.centered = sprite.centered
	node.offset = sprite.offset
	node.flip_h = sprite.flip_h
	node.global_transform = sprite.global_transform
	node.material.set_shader_param("smear", smear)
	node.material.set_shader_param("own", own)
	node.visible = true
	ghost["age"] = 0
	ghost["life"] = life
	ghost["ramp"] = ramp
	# A silhouette starts to crumble at once, a smear hangs in the air first.
	ghost["holds"] = 0.25 if smear else -0.35
	_paint(ghost)


func step() -> void:
	for ghost in _sprites:
		if not ghost["node"].visible:
			continue
		ghost["age"] += 1
		if ghost["age"] >= ghost["life"]:
			ghost["node"].visible = false
		else:
			_paint(ghost)


func _paint(ghost: Dictionary) -> void:
	var t = float(ghost["age"]) / ghost["life"]
	var ramp = ghost["ramp"]
	var node = ghost["node"]
	node.material.set_shader_param("tint", ramp[int(min(ramp.size() - 1, t * ramp.size()))])
	node.material.set_shader_param("eaten", clamp((t - ghost["holds"]) / (1.0 - ghost["holds"]), 0.0, 1.0))


# Whether the drawing on screen has a real smear in it.
func has_smear(fighter) -> bool:
	var sprite = fighter.sprite
	var texture = sprite.frames.get_frame(sprite.animation, sprite.frame)
	return texture != null and _smears.has(texture.resource_path)
