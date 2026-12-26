extends Reference

# Which of the base game's drawings hold a motion smear, by folder and name.
# Counting coloured pixels during a match takes far longer than a frame.

const DRAWN := {
	"mutant/sprites": [
		"acid_blade1", "acid_blade2", "acid_blade3", "acid_blade4", "acid_blade5", "acid_blade6", "acid_blade7", "acid_slash_h1",
		"acid_slash_h2", "acid_slash_h3", "acid_slash_h4", "acid_slash_h5", "acid_slash_h6", "acid_slash_h7", "acid_slash_v1", "acid_slash_v2",
		"acid_slash_v3", "acid_slash_v4", "acid_slash_v5", "acid_slash_v6", "acid_slash_v7", "air_spin3", "air_spin4", "air_swipe1",
		"air_swipe2", "air_swipe3", "air_swipe4", "air_swipe5", "air_swipe6", "air_swipe7", "air_swipe8", "anti_air_forward1",
		"anti_air_forward2", "anti_air_forward3", "anti_air_forward4", "anti_air_forward5", "anti_air_forward6", "anti_air_forward7",
		"anti_air_up1", "anti_air_up2", "anti_air_up3", "anti_air_up4", "anti_air_up5", "anti_air_up6", "anti_air_up7", "bite_grab4",
		"bite_grab5", "bite_throw1", "bite_throw2", "bite_throw5", "bite_throw6", "bite_throw7", "burst", "caustic_spike1", "caustic_spike3",
		"caustic_spike4", "caustic_spike5", "dash_through_attack4", "dash_through_attack5", "dash_through_attack6", "forward_dash",
		"forward_dash_alt1", "forward_dash_alt2", "forward_dash_alt3", "forward_dash_alt4", "forward_dash_alt5", "forward_dash_alt6",
		"forward_dash_attack2", "forward_dash_attack3", "forward_dash_attack4", "forward_dash_attack5", "forward_dash_attack7",
		"forward_dash_attack8", "gasbomb1", "gasbomb2", "gasbomb3", "gasbomb4", "grab1", "grab2", "grab3", "grab4", "grab5", "howl3", "howl4",
		"howl5", "hurt2", "hurt3", "jump2", "kick1", "kick3", "kick4", "low_poke3", "low_poke4", "overhead_swipe4", "overhead_swipe5",
		"overhead_swipe6", "overhead_swipe7", "parry_high1", "parry_high2", "projectile_grab1", "projectile_grab2", "projectile_grab3",
		"rebirth1", "rebirth2", "rebirth3", "slash3", "slash4", "slash5", "sweep2", "sweep3", "sweep4", "sweep5", "sweep6", "sweep7", "swipe1",
		"swipe2", "swipe_alt1", "swipe_alt2", "swipe_alt3", "swipe_up1", "swipe_up2", "swipe_up3", "thorn_barrage1", "thorn_barrage2",
		"thorn_barrage3", "thorn_barrage4", "thorn_barrage5", "thorn_barrage6", "throw3", "twist_attack1", "twist_attack2", "twist_attack3",
		"twist_attack4", "wall_trick1", "wall_trick3", "wall_trick4", "wall_trick5",
	],
	"robo/sprites": [
		"EYE_BEAM2", "EYE_BEAM3", "EYE_BEAM_AIR2", "air_grab_super_spin1", "air_grab_super_spin2", "air_grab_super_spin3",
		"air_grab_super_spin4", "air_grab_super_spin5", "air_grab_super_spin6", "air_kick3", "air_to_ground_grab13", "air_to_ground_grab14",
		"air_to_ground_grab15", "air_to_ground_grab16", "anti_air_grab4", "anti_air_grab_followup1", "burst", "chainsaw3", "chainsaw4",
		"chainsaw5", "clap3", "clap4", "drift4", "flamethrower5", "flamethrower6", "flamethrower7", "missile10", "missile9", "side_kick3",
		"slap5",
	],
	"stickman/sprites": [
		"chuk_jump1", "chuk_jump2", "chuk_jump3", "chuk_spin2", "chuk_spin3", "chuk_spin4", "chuk_spin5", "chuk_spin6", "chuk_wave1",
		"chuk_wave2", "chuk_wave3", "chuk_wave4", "chuk_wave5", "nunchuk_heavy1", "nunchuk_heavy2", "nunchuk_heavy3", "nunchuk_light1",
		"nunchuk_light2", "nunchuk_light3", "nunchuk_light_up1", "nunchuk_light_up2", "nunchuk_light_up3", "stickman19", "stickman20",
		"stickman21", "stickman22", "stickman29", "stickman54", "stickman55", "stickman56", "taunt1", "taunt2", "taunt3",
	],
	"swordandgun/sprites": [
		"1000cuts1", "1000cutsend2", "1000cutsend3", "ankle_cutter3", "ankle_cutter4", "back_slash3", "back_slash4", "back_slash5", "burst",
		"down_cleave1", "down_cleave2", "down_cleave3", "down_cleave4", "gun_twirl2", "gun_twirl3", "h_air_slash1", "h_air_slash2", "impale1",
		"impale2", "impale3", "impale4", "impale5", "impale6", "lasso1", "poke1", "poke2", "shield1", "shield2", "sword_slash_horiz2",
		"sword_slash_horiz3", "sword_slash_horiz_up2", "sword_slash_horiz_up3", "sword_slash_vert1", "sword_slash_vert2", "sword_slash_vert3",
		"sword_slash_vert4", "triple_ass_smacker1", "triple_ass_smacker2", "triple_ass_smacker3", "triple_ass_smacker4", "triple_ass_smacker5",
		"triple_ass_smacker6", "triple_ass_smacker7", "triple_ass_smacker8", "triple_ass_smacker_down1", "triple_ass_smacker_down2",
		"triple_ass_smacker_down3", "triple_ass_smacker_down4", "triple_ass_smacker_down5", "triple_ass_smacker_down6",
		"triple_ass_smacker_down7", "triple_ass_smacker_down8", "upward_swipe3", "upward_swipe4", "v_air_slash2", "v_air_slash3",
	],
	"wizard/sprites": [
		"air_kick2", "air_kick3", "burst", "cast2", "cast3", "combust2", "conjure_storm2", "conjure_storm3", "conjure_storm4", "conjure_storm6",
		"conjure_storm7", "conjure_storm8", "conjure_weapon1", "conjure_weapon2", "conjure_weapon3", "conjure_weapon4", "conjure_weapon5",
		"fireball2", "geyser1", "geyser2", "grab2_1", "grab2_2", "grab2_3", "ice_spike2", "ice_spike3", "ice_spike4", "ice_spike_ground2",
		"ice_spike_ground3", "ice_spike_ground4", "launch2", "magma_bolt3", "magma_bolt4", "orb_teleport", "orb_teleport2", "sandstorm3",
		"shieldbetter1", "shieldbetter2", "taunt10", "taunt11", "taunt12", "taunt13", "taunt14", "taunt15", "taunt4", "taunt5", "taunt6",
		"taunt7", "taunt8", "taunt9", "throw3", "vile_clutch3",
	],
}
