extends Reference

# Who looks like what. `form` is the shape of an explosion, `swing` the way the
# air is cut, `face` what shows in the cut-in. `moves` gives some moves another
# hue, by the start of their name.

const Palette = preload("../fx/Palette.gd")

const FIGHTERS := {
	"SwordGuy": {
		"hit": Palette.BLOOD, "blade": Palette.STEEL, "trail": Palette.BLOOD, "shot": Palette.POWDER,
		"form": "torn", "swing": "blade", "face": "hat", "moves": {"Shoot": Palette.POWDER, "PointBlank": Palette.POWDER},
	},
	"NinjaGuy": {
		"hit": Palette.GALE, "blade": Palette.GALE, "trail": Palette.GALE, "shot": Palette.GALE,
		"form": "gust", "swing": "fist", "face": "mask", "moves": {},
	},
	"Wizard": {
		"hit": Palette.ARCANE, "blade": Palette.ARCANE, "trail": Palette.ARCANE, "shot": Palette.ARCANE,
		"form": "rune", "swing": "spell", "face": "mage", "own_smears": true,
		"moves": {
			"Flame": Palette.FIRE, "BoltOfMagma": Palette.FIRE, "Combust": Palette.FIRE,
			"IceSpike": Palette.ICE, "Geyser": Palette.ICE, "ConjureWeapon": Palette.ICE,
			"ConjureStorm": Palette.SPARK, "SparkBomb": Palette.SPARK,
			"Gust": Palette.WIND, "WindForce": Palette.WIND, "Zephyr": Palette.WIND,
		},
	},
	"Robot": {
		"hit": Palette.VOLT, "blade": Palette.VOLT, "trail": Palette.VOLT, "shot": Palette.VOLT,
		"form": "plate", "swing": "heavy", "face": "visor", "own_smears": true,
		"moves": {"Flamethrower": Palette.FIRE, "EyeBeam": Palette.BLOOD, "LOIC": Palette.ICE},
	},
	"Mutant": {
		"hit": Palette.ACID, "blade": Palette.ACID, "trail": Palette.ACID, "shot": Palette.ACID,
		"form": "splat", "swing": "claw", "face": "beast", "moves": {},
	},
}
# Characters made by other people.
const ANYONE := {
	"hit": Palette.DUSK, "blade": Palette.DUSK, "trail": Palette.DUSK, "shot": Palette.DUSK,
	"form": "torn", "swing": "blade", "face": "plain", "moves": {},
}

# What flies, bursts or grows on the stage, by scene.
const OBJECTS := {
	"Gun.tscn": {"kind": "tail", "hue": Palette.STEEL, "size": 3.5},
	"NewBullet.tscn": {"kind": "bullet", "hue": Palette.POWDER, "size": 5.0},
	"bullet.tscn": {"kind": "bullet", "hue": Palette.POWDER, "size": 5.0},
	"NewTimeBullet.tscn": {"kind": "bullet", "hue": Palette.ICE, "size": 5.0},
	"gun_throw_bullet.tscn": {"kind": "bullet", "hue": Palette.POWDER, "size": 5.0},
	"frozen_bullet.tscn": {"kind": "bullet", "hue": Palette.ICE, "size": 5.0},
	"frozen_bullet_fast.tscn": {"kind": "bullet", "hue": Palette.ICE, "size": 5.0},
	"AfterImageExplosion.tscn": {"kind": "blast", "hue": Palette.BLOOD, "size": 56.0},

	"Kunai.tscn": {"kind": "tail", "hue": Palette.STEEL, "size": 3.0},
	"Stackriken.tscn": {"kind": "tail", "hue": Palette.STEEL, "size": 4.0},
	"StickmanFireball.tscn": {"kind": "tail", "hue": Palette.GALE, "size": 7.0},
	"StickmanAirFireball.tscn": {"kind": "tail", "hue": Palette.GALE, "size": 7.0},
	"WhipWave.tscn": {"kind": "tail", "hue": Palette.STEEL, "size": 6.0},
	"HeavyWhipWave.tscn": {"kind": "tail", "hue": Palette.BLOOD, "size": 9.0},
	"HeavyWhipWaveHigh.tscn": {"kind": "tail", "hue": Palette.BLOOD, "size": 9.0},
	"grappling_hook.tscn": {"kind": "tail", "hue": Palette.STEEL, "size": 2.5},

	"MagicMissile.tscn": {"kind": "tail", "hue": Palette.ARCANE, "size": 6.0},
	"OrbDart.tscn": {"kind": "tail", "hue": Palette.ARCANE, "size": 5.0},
	"OrbDartLocked.tscn": {"kind": "tail", "hue": Palette.ARCANE, "size": 5.0},
	"SparkBomb.tscn": {"kind": "still", "hue": Palette.SPARK, "size": 0.0},
	"OrbFire.tscn": {"kind": "blast", "hue": Palette.FIRE, "size": 50.0},
	"OrbLightning.tscn": {"kind": "rise", "hue": Palette.SPARK, "size": 60.0},
	"FlameWave.tscn": {"kind": "rise", "hue": Palette.FIRE, "size": 46.0},
	"GeyserProjectile.tscn": {"kind": "rise", "hue": Palette.ICE, "size": 60.0},
	"GeyserProjectile2.tscn": {"kind": "rise", "hue": Palette.ICE, "size": 90.0},
	"GeyserProjectile3.tscn": {"kind": "rise", "hue": Palette.ICE, "size": 130.0},
	"VileClutch.tscn": {"kind": "rise", "hue": Palette.ARCANE, "size": 58.0},
	"TelekinesisBoulder.tscn": {"kind": "tail", "hue": Palette.ARCANE, "size": 8.0},
	"TelekinesisBoulder2.tscn": {"kind": "tail", "hue": Palette.ARCANE, "size": 9.0},
	"TelekinesisBoulder3.tscn": {"kind": "tail", "hue": Palette.ARCANE, "size": 10.0},
	"TelekinesisPebble.tscn": {"kind": "tail", "hue": Palette.ARCANE, "size": 4.0},
	"TelekinesisIce.tscn": {"kind": "tail", "hue": Palette.ICE, "size": 7.0},
	"TelekinesisBomb.tscn": {"kind": "tail", "hue": Palette.FIRE, "size": 6.0},
	"TelekinesisBombExplosion.tscn": {"kind": "blast", "hue": Palette.FIRE, "size": 90.0},

	"Missile.tscn": {"kind": "tail", "hue": Palette.VOLT, "size": 5.0},
	"MissileArc.tscn": {"kind": "tail", "hue": Palette.VOLT, "size": 5.0},
	"RobotGrenade.tscn": {"kind": "tail", "hue": Palette.VOLT, "size": 3.0},
	"MissileExplosion.tscn": {"kind": "blast", "hue": Palette.VOLT, "size": 66.0},
	"NadeExplosion.tscn": {"kind": "blast", "hue": Palette.VOLT, "size": 92.0},
	"LandingShockwave.tscn": {"kind": "quake", "hue": Palette.VOLT, "size": 1.0},
	"GroundFire.tscn": {"kind": "rise", "hue": Palette.FIRE, "size": 40.0},
	"GroundFireLoic.tscn": {"kind": "rise", "hue": Palette.FIRE, "size": 40.0},
	"orbital_strike.tscn": {"kind": "pillar", "hue": Palette.ICE, "size": 84.0},

	"GasBomb.tscn": {"kind": "tail", "hue": Palette.ACID, "size": 5.0},
	"CausticThorn.tscn": {"kind": "tail", "hue": Palette.ACID, "size": 3.0},
	"CausticSpike.tscn": {"kind": "rise", "hue": Palette.ACID, "size": 80.0},
	"Shockwave.tscn": {"kind": "quake", "hue": Palette.ACID, "size": 1.0},
}


static func of(fighter) -> Dictionary:
	return FIGHTERS.get(fighter.filename.get_file().get_basename(), ANYONE)


# The hue of one move, `usual` being "hit" or "blade".
static func hue(fighter, usual: String) -> Dictionary:
	var look = of(fighter)
	var name = fighter.current_state().state_name
	for start in look["moves"]:
		if name.begins_with(start):
			return look["moves"][start] if usual == "hit" or look.get("own_smears", false) else look[usual]
	return look[usual]
