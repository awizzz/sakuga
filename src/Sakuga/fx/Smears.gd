extends Reference

# Which of the base game's drawings hold a motion smear, by folder and name.
# Counting coloured pixels during a match takes far longer than a frame.

const DRAWN := {
	"mutant/sprites": [
		"acid_blade5", "acid_slash_h4", "acid_slash_h5", "acid_slash_h6", "acid_slash_v4", "acid_slash_v5", "acid_slash_v6",
		"air_spin3", "air_spin4", "air_swipe5", "anti_air_forward5", "anti_air_forward6", "anti_air_up5", "anti_air_up6",
		"anti_air_up7", "caustic_spike3", "caustic_spike4", "dash_through_attack5", "forward_dash_attack3", "forward_dash_attack4",
		"forward_dash_attack7", "grab3", "kick3", "low_poke3", "overhead_swipe5", "projectile_grab2", "slash3", "slash4", "sweep5",
		"swipe2", "swipe_alt2", "swipe_up2", "thorn_barrage3", "thorn_barrage4", "thorn_barrage_air3.PNG", "thorn_barrage_air4.PNG",
		"throw3", "twist_attack3", "twist_attack4", "wall_trick3", "wall_trick4", "wall_trick5",
	],
	"robo/sprites": [
		"EYE_BEAM2", "EYE_BEAM3", "EYE_BEAM_AIR2", "air_grab_super_spin1", "air_grab_super_spin2", "air_grab_super_spin3",
		"air_grab_super_spin4", "air_grab_super_spin5", "air_grab_super_spin6", "air_kick3", "air_to_ground_grab13",
		"air_to_ground_grab14", "air_to_ground_grab15", "air_to_ground_grab16", "anti_air_grab4", "anti_air_grab_followup1",
		"chainsaw3", "chainsaw4", "chainsaw5", "clap3", "clap4", "drift4", "flamethrower5", "flamethrower6", "flamethrower7",
		"missile10", "missile9", "side_kick3",
	],
	"stickman/sprites": [
		"chuk_jump1", "chuk_jump2", "chuk_jump3", "chuk_spin2", "chuk_spin3", "chuk_spin4", "chuk_spin5", "chuk_spin6", "chuk_wave1",
		"chuk_wave2", "chuk_wave3", "chuk_wave4", "chuk_wave5", "nunchuk_heavy1", "nunchuk_heavy2", "nunchuk_heavy3", "nunchuk_light1",
		"nunchuk_light2", "nunchuk_light3", "nunchuk_light_up1", "nunchuk_light_up2", "nunchuk_light_up3", "stickman19", "stickman20",
		"stickman21", "stickman22", "stickman29", "stickman54", "stickman55", "stickman56",
	],
	"swordandgun/sprites": [
		"1000cuts1", "1000cutsend2", "1000cutsend3", "ankle_cutter3", "ankle_cutter4", "back_slash3", "back_slash4", "back_slash5",
		"burst", "down_cleave1", "down_cleave2", "down_cleave3", "down_cleave4", "gun_twirl2", "gun_twirl3", "h_air_slash1",
		"h_air_slash2", "impale1", "impale2", "impale3", "impale4", "impale5", "impale6", "lasso1", "poke1", "poke2", "shield1",
		"shield2", "sword_slash_horiz2", "sword_slash_horiz3", "sword_slash_horiz_up2", "sword_slash_horiz_up3", "sword_slash_vert1",
		"sword_slash_vert2", "sword_slash_vert3", "sword_slash_vert4", "triple_ass_smacker1", "triple_ass_smacker2",
		"triple_ass_smacker3", "triple_ass_smacker4", "triple_ass_smacker5", "triple_ass_smacker6", "triple_ass_smacker7",
		"triple_ass_smacker8", "triple_ass_smacker_down1", "triple_ass_smacker_down2", "triple_ass_smacker_down3",
		"triple_ass_smacker_down4", "triple_ass_smacker_down5", "triple_ass_smacker_down6", "triple_ass_smacker_down7",
		"triple_ass_smacker_down8", "upward_swipe3", "upward_swipe4", "v_air_slash2", "v_air_slash3",
	],
	"wizard/sprites": [
		"cast2", "cast3", "conjure_storm3", "conjure_storm4", "conjure_storm6", "conjure_storm7", "conjure_storm8", "conjure_weapon2",
		"conjure_weapon3", "conjure_weapon4", "conjure_weapon5", "grab2_1", "grab2_2", "grab2_3", "ice_spike2", "ice_spike3",
		"ice_spike4", "ice_spike_ground2", "ice_spike_ground3", "ice_spike_ground4", "magma_bolt3", "magma_bolt4", "orb_teleport",
		"orb_teleport2",
	],
}
