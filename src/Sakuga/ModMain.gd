extends Node

# Display only: nothing here changes a move, a hitbox or a number, and the hidden
# matches that predictions and AIs play out are left alone.

const HOOKS := "res://Sakuga/hooks/SakugaGameHooks.gd"
const CONFIG_PATH := "user://sakuga.json"
const VERSION := "1.0.0"
const DEFAULTS := {
	"on": true,
	# Whole-screen flashes on heavy hits and knockouts.
	"flashes": true,
	"shake": 1.0,
	"zoom": 1.0,
	"focus_lines": true,
	"cut_in": true,
}

var config := {}


func _init(mod_loader = null) -> void:
	if mod_loader == null or not mod_loader.has_method("installScriptExtension"):
		printerr("Sakuga could not register its hooks")
		return
	mod_loader.installScriptExtension(HOOKS)


func _ready() -> void:
	add_to_group("sakuga")
	config = _load()
	print("Sakuga %s loaded" % VERSION)


# F7 turns everything on or off, in the middle of a match too.
func _input(event) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_F7:
		config["on"] = not config["on"]
		_save()
		print("Sakuga ", "on" if config["on"] else "off")


func _load() -> Dictionary:
	var result = DEFAULTS.duplicate()
	var file = File.new()
	if file.open(CONFIG_PATH, File.READ) == OK:
		var read = parse_json(file.get_as_text())
		file.close()
		if read is Dictionary:
			for key in DEFAULTS:
				if read.has(key) and typeof(read[key]) == typeof(DEFAULTS[key]):
					result[key] = read[key]
	else:
		config = result
		_save()
	return result


func _save() -> void:
	var file = File.new()
	if file.open(CONFIG_PATH, File.WRITE) == OK:
		file.store_string(JSON.print(config, "\t"))
		file.close()
