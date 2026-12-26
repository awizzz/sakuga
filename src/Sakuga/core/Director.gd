extends Node2D

# Watches the match and decides what deserves which effect. It only ever reads:
# fighters, hitboxes and objects are never touched.

const Batch = preload("../fx/Batch.gd")
const Cast = preload("Cast.gd")
const Effects = preload("../fx/Effects.gd")
const Ghosts = preload("../fx/Ghosts.gd")
const Palette = preload("../fx/Palette.gd")
const Screen = preload("../fx/Screen.gd")

# Frames the effects get to finish once the match stops for the next choice.
const LINGER := 26
const MOST_EFFECTS := 90
# Damage that counts as a full-blown hit.
const HEAVY := 110.0
const HEAVY_GAP := 16
const LEAP := 46.0
# Freezes shorter than this are no super worth stopping the show for.
const CUT_IN_FROM := 9
# Nobody gets two cut-ins in a row.
const CUT_IN_GAP := 150
const SHOULDER := Vector2(0, -19)
# The base game's own sparks, replaced here. Their sounds still play, and the
# sparks players make for themselves are kept.
const REPLACED := [
	"HitEffect1.tscn", "HitEffect1Alt.tscn", "HitEffect2Alt.tscn", "DashParticle.tscn", "DashFloorParticle.tscn", "ParryEffect.tscn",
	"ClashEffect.tscn", "MuzzleFlash.tscn", "MuzzleFlash2.tscn",
]
const DASHES := ["Dash", "AirDash", "ChargeDash"]
const OWN_RAMP := [Color(1, 1, 1), Color(1, 1, 1), Color(1, 1, 1), Color(0.7, 0.7, 0.75), Color(0.42, 0.42, 0.5)]
const SILENT_SWINGS := ["Burst", "ParrySuper", "HurtAerial", "Taunt", "Guntrick"]

var game = null
var config := {}

var _back := Node2D.new()
var _back_batch = Batch.new()
var _front_batch = Batch.new()
var _ghosts = Ghosts.new()
var _screen = Screen.new()
var _effects := []
var _known := {}
var _objects := {}
var _frame := 0
var _idle := 0
var _last_heavy := -100
var _punch := 0.0
var _seed := 1
var _over := false
var _fresh := false
var _dim = null
var _was_on := true


func setup(next_game, next_config: Dictionary) -> void:
	game = next_game
	config = next_config
	name = "Sakuga"


func _ready() -> void:
	# After the match itself: it sets the camera every frame.
	process_priority = 100
	# The game pushes whoever is being hit back a step: stay further behind.
	_back.z_index = -40
	_ghosts.z_index = -30
	game.add_child(_back)
	game.move_child(_back, 0)
	game.add_child(_ghosts)
	game.move_child(_ghosts, 1)
	_screen.config = config
	add_child(_screen)
	_dim = get_tree().root.find_node("SuperDim", true, false)
	for id in [1, 2]:
		var fighter = game.get_player(id)
		fighter.connect("got_hit", self, "_on_got_hit", [fighter])
		_known[id] = _look(fighter)


func is_on() -> bool:
	return config.get("on", true)


func _look(fighter) -> Dictionary:
	return {
		"state": fighter.current_state().state_name, "tick": fighter.current_state().current_tick,
		"hp": fighter.hp, "at": fighter.get_pos_visual(), "texture": null, "hit": false, "boxes": {},
		"trail": 0, "falling": 0.0, "cut_in": -1000,
	}


# ------------------------------------------------------------------- time ---

func _physics_process(_delta) -> void:
	if not is_instance_valid(game) or not game.game_started:
		return
	# The game darkens everything on a super, the cut-in included.
	if is_instance_valid(_dim):
		_dim.modulate.a = 0.3 if _screen.is_cutting_in() else 1.0
	if not is_on():
		if _was_on:
			_effects = []
			_clear()
		_was_on = false
		return
	_was_on = true
	if not game.playback_speed_allows_tick():
		return
	# While someone is choosing, what is in the air gets to finish, no more.
	_idle = _idle + 1 if _is_waiting() else 0
	if _idle > LINGER:
		if _idle == LINGER + 1:
			_clear()
		return
	_step()


func _is_waiting() -> bool:
	return not ReplayManager.playback and not game.game_finished and game.is_waiting_on_player()


func _step() -> void:
	_frame += 1
	var alive = []
	for effect in _effects:
		effect.step()
		if not effect.is_over():
			alive.append(effect)
	_effects = alive
	_ghosts.step()
	_screen.step()
	_punch *= 0.8
	_redraw()


func _process(_delta) -> void:
	if not is_instance_valid(game) or not is_on() or _punch < 0.004 or _is_waiting():
		return
	game.camera.zoom *= 1.0 - _punch * config.get("zoom", 1.0)


func _redraw() -> void:
	_back_batch.clear()
	_front_batch.clear()
	# Nothing but the torn star may come near the two shapes of an impact frame.
	var inked = _screen.is_inked()
	for effect in _effects:
		if not inked or effect is Effects.Backdrop:
			effect.draw(_back_batch, _front_batch)
	VisualServer.canvas_item_clear(_back.get_canvas_item())
	VisualServer.canvas_item_clear(get_canvas_item())
	_back_batch.flush(_back.get_canvas_item())
	_front_batch.flush(get_canvas_item())


# A bullet in the air keeps its tail until the match goes on.
func _clear() -> void:
	var flying = []
	for effect in _effects:
		if effect.is_attached():
			flying.append(effect)
	_effects = flying
	_punch = 0.0
	_ghosts.clear()
	_screen.clear()
	_redraw()


func _add(effect) -> void:
	if _effects.size() < MOST_EFFECTS:
		_effects.append(effect)
		_fresh = true


func _next_seed() -> int:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return _seed


func _on_screen(at: Vector2) -> Vector2:
	return (at - game.camera.get_camera_screen_center()) / game.camera.zoom.x + Vector2(320, 180)


func _shake(way: Vector2, amount: float, time: float) -> void:
	var strength = config.get("shake", 1.0)
	if strength > 0.0:
		game.camera.bump(way, amount * strength, time)


# -------------------------------------------------------------- each tick ---

func after_tick() -> void:
	# An undo plays the match again in one go: just keep up with it.
	if ReplayManager.resimulating:
		for id in [1, 2]:
			_known[id] = _look(game.get_player(id))
		return
	for id in [1, 2]:
		var fighter = game.get_player(id)
		if is_instance_valid(fighter):
			_follow(fighter, _known[id])
	_follow_objects()
	# Whatever just started shows on this very frame.
	if _fresh:
		_fresh = false
		_redraw()


func _follow(fighter, known: Dictionary) -> void:
	var look = Cast.of(fighter)
	var state = fighter.current_state()
	var at = fighter.get_pos_visual()
	var moved = at - known["at"]
	var entered = state.state_name != known["state"] or state.current_tick < known["tick"]

	if known["hit"]:
		known["hit"] = false
		_land_hit(fighter, known["hp"] - fighter.hp)
	if moved.length() > LEAP and known["hp"] - fighter.hp <= 0 and not state.is_hurt_state:
		_vanish(known["at"], at, look)
	if entered:
		known["boxes"] = {}
		_enter(fighter, state, at, look, known)
	_watch_swings(fighter, state, look, known)

	if known["trail"] > 0:
		known["trail"] -= 1
		if known["trail"] % 4 == 0:
			_ghosts.leave(fighter, [look["trail"]["main"], look["trail"]["deep"], look["trail"]["deep"]], 12)
	if fighter.is_grounded() and known["falling"] > 9.0:
		_add(Effects.Dust.new(at, Vector2(-1.8, 0), 4, 7.0, _next_seed()))
		_add(Effects.Dust.new(at, Vector2(1.8, 0), 4, 7.0, _next_seed()))
	known["falling"] = 0.0 if fighter.is_grounded() else moved.y

	known["state"] = state.state_name
	known["tick"] = state.current_tick
	known["hp"] = fighter.hp
	known["at"] = at


func _enter(fighter, state, at: Vector2, look: Dictionary, known: Dictionary) -> void:
	var name = state.state_name
	var face = Vector2(fighter.get_facing_int(), 0)
	for prefix in DASHES:
		if name.begins_with(prefix):
			known["trail"] = 10
			var way = -face if "Back" in name else face
			_add(Effects.Streaks.new(at + SHOULDER - way * 34.0, at + SHOULDER + way * 58.0, 34.0, 11, look["trail"], _next_seed()))
			if fighter.is_grounded():
				_add(Effects.Dust.new(at, -way * 2.4, 7, 8.0, _next_seed()))
			return
	if name in ["Jump", "SuperJump", "DoubleJump"]:
		_add(Effects.Dust.new(at, Vector2(0, -0.4), 5, 7.0, _next_seed()))
		if name == "SuperJump":
			known["trail"] = 12
			_add(Effects.Ring.new(at, 4.0, 46.0, 6.0, Palette.DUST, 12, 0.24))
	elif name in ["Knockdown", "HardKnockdown"]:
		_add(Effects.Cracks.new(at, 0.8, Palette.DUST, _next_seed()))
		_add(Effects.Dust.new(at, Vector2(-1.6, -0.2), 5, 9.0, _next_seed()))
		_add(Effects.Dust.new(at, Vector2(1.6, -0.2), 5, 9.0, _next_seed()))
		_shake(Vector2(0, 1), 3.0, 0.12)
	elif name == "WallSlam":
		_add(Effects.Ring.new(at + SHOULDER, 6.0, 70.0, 9.0, Palette.GOLD, 14, 0.3, PI / 2.0))
		_add(Effects.Dust.new(at + SHOULDER, Vector2(sign(-at.x) * 2.0, 0), 9, 10.0, _next_seed()))
		_shake(Vector2(1, 0), 8.0, 0.2)
	elif "InstantCancel" in name:
		_add(Effects.Ring.new(at + SHOULDER, 8.0, 54.0, 7.0, look["trail"], 12))
		_add(Effects.Glint.new(at + SHOULDER, 46.0, look["trail"], 14))
		known["trail"] = 6
	elif "Burst" in name:
		_add(Effects.Backdrop.new(at + SHOULDER, Vector2(1, 0), 96.0, Palette.GOLD, _next_seed(), 5))
		_add(Effects.Ring.new(at + SHOULDER, 10.0, 120.0, 14.0, Palette.GOLD, 18))
		_add(Effects.Ring.new(at + SHOULDER, 6.0, 84.0, 8.0, Palette.GOLD, 22, 0.3))
		_screen.focus(_on_screen(at + SHOULDER), 14, 0.9, Palette.GOLD)
		_screen.split(0.05, _on_screen(at + SHOULDER))
		_shake(Vector2(), 9.0, 0.25)
		_punch = max(_punch, 0.1)


# A smear is left behind for every drawing of a swing, and the air it pushes is
# drawn from the hitbox that comes out with it.
func _watch_swings(fighter, state, look: Dictionary, known: Dictionary) -> void:
	var blade = Cast.hue(fighter, "blade")
	var sprite = fighter.sprite
	var texture = sprite.frames.get_frame(sprite.animation, sprite.frame)
	if texture != known["texture"]:
		known["texture"] = texture
		if not state.is_hurt_state and _ghosts.has_smear(fighter):
			if look.get("own_smears", false):
				_ghosts.leave(fighter, OWN_RAMP, 13, true, true)
			else:
				_ghosts.leave(fighter, [Palette.PAPER, blade["core"], blade["main"], blade["main"], blade["deep"]], 13, true)
	if state.state_name in SILENT_SWINGS:
		return
	var fresh = []
	for box in fighter.get_active_hitboxes():
		if not known["boxes"].has(box):
			known["boxes"][box] = true
			fresh.append(box)
	if fresh.empty():
		return
	var facing = fighter.get_facing_int()
	var shoulder = fighter.get_pos_visual() + SHOULDER
	# All the boxes that come out together are one swing.
	var middle = Vector2()
	var reach = 0.0
	for box in fresh:
		middle += Vector2(box.x * facing, box.y) / fresh.size()
	for box in fresh:
		var corner = Vector2(box.x * facing, box.y) - SHOULDER + Vector2(box.width * facing, 0)
		reach = max(reach, corner.length())
	var spoke = middle - SHOULDER
	if spoke.length() < 14.0 or reach > 150.0:
		return
	var push = Vector2(float(fresh[0].dir_x) * facing, float(fresh[0].dir_y)).normalized()
	var wide = float(fresh[0].width) > 2.4 * float(fresh[0].height)
	var weight = clamp(float(fresh[0].damage) / HEAVY, 0.5, 1.3)
	if wide and abs(push.angle_to(spoke)) < 0.35:
		_add(Effects.Lunge.new(shoulder + spoke * 0.25, shoulder + spoke.normalized() * (reach + 12.0), 7.0 + 5.0 * weight, blade, _next_seed()))
	else:
		var turn = sign(spoke.cross(push))
		if turn == 0.0:
			turn = 1.0
		var angle = spoke.angle()
		_add(Effects.Swing.new(shoulder, reach * 0.94, angle - turn * 1.5, angle + turn * 0.75, 9.0 + 8.0 * weight, blade, _next_seed(), look["swing"]))


func _vanish(from: Vector2, to: Vector2, look: Dictionary) -> void:
	_add(Effects.Slit.new(from + SHOULDER, look["trail"], _next_seed()))
	_add(Effects.Slit.new(to + SHOULDER, look["trail"], _next_seed()))
	_add(Effects.Streaks.new(from + SHOULDER, to + SHOULDER, 20.0, 9, look["trail"], _next_seed()))


func _follow_objects() -> void:
	for object in game.objects:
		if not is_instance_valid(object) or _objects.has(object):
			continue
		_objects[object] = true
		if object.disabled or object.is_in_group("Fighter"):
			continue
		var look = Cast.OBJECTS.get(object.filename.get_file())
		var owner = game.get_player(object.id) if object.id in [1, 2] else null
		if look != null and owner != null:
			_appear(object, owner, look)


func _appear(object, owner, look: Dictionary) -> void:
	var at = object.get_pos_visual()
	var hue = look["hue"]
	var size = look["size"]
	match look["kind"]:
		"tail":
			_add(Effects.Tail.new(object, size, hue))
		"bullet":
			_add(Effects.Tail.new(object, size, hue))
			var way = Vector2(float(object.dir_x), float(object.dir_y)) if object.get("dir_x") != null else Vector2(owner.get_facing_int(), 0)
			if way.length() < 0.1:
				way = Vector2(owner.get_facing_int(), 0)
			_add(Effects.Muzzle.new(at, way, hue, _next_seed()))
			_add(Effects.Dust.new(at, way.normalized() * 1.2 + Vector2(0, -0.3), 4, 7.0, _next_seed()))
			_shake(-way.normalized(), 5.0, 0.1)
		"blast":
			_add(Effects.Backdrop.new(at, Vector2(0, -1), size, hue, _next_seed(), 4, Cast.of(owner)["form"]))
			_add(Effects.Ring.new(at, size * 0.15, size * 1.05, size * 0.11, hue, 15))
			for side in [-1, 1]:
				_add(Effects.Dust.new(at, Vector2(side * 1.6, -0.8), 5, size * 0.17, _next_seed(), Palette.SOOT))
			_screen.focus(_on_screen(at), 10, 0.35, hue)
			_shake(Vector2(), 3.0 + size * 0.05, 0.2)
			_punch = max(_punch, size * 0.0009)
		"quake":
			_add(Effects.Cracks.new(Vector2(at.x, 0), size, hue, _next_seed()))
			_add(Effects.Ring.new(Vector2(at.x, 0), 8.0, 90.0 * size, 9.0, hue, 16, 0.2))
			for side in [-1, 1]:
				_add(Effects.Dust.new(Vector2(at.x, 0), Vector2(side * 3.0, -0.4), 6, 10.0, _next_seed()))
			_shake(Vector2(0, 1), 8.0 * size, 0.25)
		"rise":
			_add(Effects.Rise.new(Vector2(at.x, min(at.y, 0.0)), size, hue, _next_seed()))
			_add(Effects.Dust.new(at, Vector2(0, -0.6), 5, 7.0, _next_seed()))
		"pillar":
			_add(Effects.Pillar.new(object, size, hue, _next_seed()))


# ------------------------------------------------------------------- hits ---

func _on_got_hit(fighter) -> void:
	_known[fighter.id]["hit"] = true


func _land_hit(victim, damage: int) -> void:
	var attacker = victim.opponent
	var look = Cast.of(attacker)
	var body = victim.get_pos_visual() + Vector2(victim.hurtbox.x * victim.get_facing_int(), victim.hurtbox.y)
	var box = victim.current_state().get("hitbox")
	var way = Vector2(attacker.get_facing_int(), -0.4)
	var counter = false
	if box != null:
		way = Vector2(float(box.dir_x) * (1 if float(box.dir_x) == 0.0 else sign(body.x - attacker.get_pos_visual().x) * sign(float(box.dir_x))), float(box.dir_y))
		counter = box.get("counter_hit") == true
	if way.length() < 0.1:
		way = Vector2(attacker.get_facing_int(), 0)
	way = way.normalized()
	var at = body - way * 5.0
	var source = _source(box)
	var colors = source["hue"] if source != null else Cast.hue(attacker, "hit")
	var power = clamp(damage / HEAVY, 0.22, 1.45)
	_add(Effects.Impact.new(at, way, power, colors, _next_seed(), look["form"]))
	if source == null and look["swing"] in ["blade", "claw"] and _ghosts.has_smear(attacker):
		var angle = way.angle() + (0.5 if victim.id == 1 else -0.5)
		var marks = 3 if look["swing"] == "claw" else 1
		for index in range(marks):
			var off = way.rotated(PI / 2.0 + 0.5) * (index - (marks - 1) / 2.0) * 13.0
			_add(Effects.Cut.new(at + off, angle, 70.0 + 110.0 * power, (3.0 + 5.0 * power) / (1.0 if marks == 1 else 1.7), colors, 1 + index))
	_shake(way, 2.0 + 7.0 * power, 0.08 + 0.12 * power)
	if damage < HEAVY * 0.8 and not counter:
		return
	if _frame - _last_heavy < HEAVY_GAP:
		return
	_last_heavy = _frame
	_heavy(at, way, power, colors, counter, look["form"])


# The look of the object that did it, or null when it was the fighter.
func _source(box):
	if box == null or not box.get("host") is String:
		return null
	var object = game.objs_map.get(box.host)
	if object == null or not is_instance_valid(object) or object.is_in_group("Fighter"):
		return null
	return Cast.OBJECTS.get(object.filename.get_file())


func _heavy(at: Vector2, way: Vector2, power: float, colors: Dictionary, counter: bool, form: String) -> void:
	var spot = _on_screen(at)
	_add(Effects.Backdrop.new(at, way, 92.0 + 40.0 * power, colors, _next_seed(), 5, form))
	_add(Effects.Ring.new(at, 10.0, 96.0 * power, 9.0, colors, 14, 0.45, way.angle() + PI / 2.0))
	_screen.focus(spot, 13 + int(5 * power), min(1.0, 0.45 + 0.4 * power), colors)
	_screen.split(0.035 * power, spot)
	_punch = max(_punch, 0.1 + 0.06 * power)
	if counter or power > 1.2:
		_screen.flash([colors["main"], colors["main"], colors["deep"]], [], spot)


func clash(a, b) -> void:
	var at = (a.get_pos_visual() + b.get_pos_visual()) / 2.0 + SHOULDER
	_add(Effects.Impact.new(at, Vector2(0, -1), 0.9, Palette.GOLD, _next_seed()))
	_add(Effects.Glint.new(at, 90.0, Palette.GOLD, 16))
	_add(Effects.Ring.new(at, 6.0, 70.0, 8.0, Palette.GOLD, 14))
	_screen.focus(_on_screen(at), 12, 0.6, Palette.GOLD)
	_shake(Vector2(), 7.0, 0.18)


func parry(parrier, _attacker) -> void:
	var at = parrier.get_pos_visual() + SHOULDER + Vector2(parrier.get_facing_int() * 12, 0)
	_add(Effects.Backdrop.new(at, Vector2(1, 0), 70.0, Palette.STEEL, _next_seed(), 3))
	_add(Effects.Glint.new(at, 110.0, Palette.STEEL, 18))
	_add(Effects.Ring.new(at, 8.0, 80.0, 9.0, Palette.STEEL, 16))
	_screen.focus(_on_screen(at), 12, 0.6, Palette.STEEL)
	_punch = max(_punch, 0.1)


func block(blocker, attacker) -> void:
	var side = sign(attacker.get_pos_visual().x - blocker.get_pos_visual().x)
	var at = blocker.get_pos_visual() + SHOULDER + Vector2(side * 14, 0)
	_add(Effects.Impact.new(at, Vector2(-side, -0.6), 0.35, Palette.STEEL, _next_seed()))
	_add(Effects.Ring.new(at, 6.0, 30.0, 5.0, Palette.STEEL, 9, 1.0, 0.0))


func super_move(ticks: int, fighter) -> void:
	if fighter == null or ticks < 4:
		return
	var look = Cast.of(fighter)
	var hue = Cast.hue(fighter, "hit")
	var known = _known[fighter.id]
	var at = fighter.get_pos_visual() + SHOULDER
	_screen.focus(_on_screen(at), int(max(14, ticks + 6)), 1.0, hue)
	_add(Effects.Glint.new(at + Vector2(fighter.get_facing_int() * 4, -8), 60.0, hue, 16, 2))
	_add(Effects.Ring.new(at, 60.0, 14.0, 6.0, hue, 12))
	if ticks >= CUT_IN_FROM and _frame - known["cut_in"] > CUT_IN_GAP:
		known["cut_in"] = _frame
		_screen.cut_in(look["face"], fighter.get_facing_int(), ticks + 13, look["hit"])


func knockout(winner: int) -> void:
	if _over or not winner in [1, 2]:
		return
	_over = true
	var loser = game.get_player(3 - winner)
	if loser.hp > 0:
		return
	var look = Cast.of(game.get_player(winner))
	var hue = look["hit"]
	var at = loser.get_pos_visual() + SHOULDER
	var spot = _on_screen(at)
	var way = Vector2(game.get_player(winner).get_facing_int(), -0.3)
	_last_heavy = _frame
	_add(Effects.Backdrop.new(at, way, 190.0, hue, _next_seed(), 26, look["form"]))
	_add(Effects.Impact.new(at, way, 1.45, hue, _next_seed(), look["form"]))
	for index in range(3):
		_add(Effects.Cut.new(at + Vector2(0, -6 + index * 6), way.angle() + [-0.5, 0.35, -0.06][index], 420.0, 11.0, hue, index * 5))
	_add(Effects.Ring.new(at, 12.0, 210.0, 20.0, hue, 30))
	_add(Effects.Ring.new(at, 6.0, 130.0, 10.0, Palette.GOLD, 36, 0.35))
	_add(Effects.Cracks.new(Vector2(at.x, 0), 1.6, hue, _next_seed()))
	_screen.focus(spot, 46, 1.0, hue)
	_screen.split(0.09, spot)
	var red = hue["main"]
	# Colour, then ink, once: anything quicker is a strobe.
	_screen.flash([red, red, red, red, red, red, red, red, hue["deep"], hue["deep"]], [1, 1, 1, 1, 2, 2, 2, 2], spot, true)
	_punch = 0.3
	_shake(Vector2(), 16.0, 0.5)


func base_effect(fx) -> void:
	var file = fx.filename.get_file()
	if file in REPLACED:
		fx.visible = false
	elif file == "CustomHitEffect.tscn":
		# Someone made this one: the particles stay, the stock drawing goes.
		for child in fx.get_children():
			if child is AnimatedSprite:
				child.visible = false
