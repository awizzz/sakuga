extends "res://GameHooks.gd"

const Director = preload("res://Sakuga/core/Director.gd")

var _director = null


func game_started(match_data):
	.game_started(match_data)
	if game == null or game.is_ghost:
		return
	var mods = get_tree().get_nodes_in_group("sakuga")
	if mods.empty():
		return
	_director = Director.new()
	_director.setup(game, mods[0].config)
	game.add_child(_director)


func post_tick():
	.post_tick()
	if is_instance_valid(_director) and _director.is_on():
		_director.after_tick()


func particle_effect_spawned(fx):
	.particle_effect_spawned(fx)
	if _is_on():
		_director.base_effect(fx)


func clashed(a, b):
	.clashed(a, b)
	if _is_on():
		_director.clash(a, b)


func parried(parrier, attacker):
	.parried(parrier, attacker)
	if _is_on():
		_director.parry(parrier, attacker)


func blocked(blocker, attacker):
	.blocked(blocker, attacker)
	if _is_on():
		_director.block(blocker, attacker)


func super_started(ticks, player):
	.super_started(ticks, player)
	if _is_on():
		_director.super_move(ticks, player)


func game_ended(winner):
	.game_ended(winner)
	if _is_on():
		_director.knockout(winner)


func _is_on() -> bool:
	return is_instance_valid(_director) and _director.is_on() and not ReplayManager.resimulating
