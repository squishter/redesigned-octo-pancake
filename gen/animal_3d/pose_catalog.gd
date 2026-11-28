class_name AnimalPoseCatalog
extends RefCounted
## Pose names describe the animal and the actual source action, not merely
## whatever happens to share a rig. Death/hit-reaction clips are not offered.

## Mesh2Motion bird clips, by lower-case clip name.
const BIRD_CLIPS := ["hop", "flap", "glide", "take_off", "land"]
## Kelgar poultry clips by lower-case clip name (the first match wins).
const FOWL_CLIPS := {"eating": "peck", "pecking1": "peck", "pecking.001": "peck", "pecking_001": "peck", "screaming": "crow"}
## Snabisch's rabbit clips by lower-case clip name (the first match wins).
const RABBIT_CLIPS := {
	"basic": "idle", "guarding": "alert", "running": "run", "jump": "jump",
	"sitting.000": "sit", "sitting_000": "sit"
}
## Sketchfab animals' clips by model and lower-case clip name. Single-clip
## models name their one clip for what it shows.
const MODEL_CLIPS := {
	"sketchfab_african_penguin":
	{
		"idle": "idle", "walk": "walk", "penguin swim": "swim", "penguin_swim": "swim",
		"sit1": "sit", "sleep": "sleep", "preen": "preen", "bray": "call", "shake": "shake"
	},
	"sketchfab_flamingo": {"animation": "idle"},
	"sketchfab_giraffe": {"take 01": "walk", "take_01": "walk"},
	"sketchfab_seahorse": {"animation": "swim"}
}
## Bird clips (and their airborne span, as fractions of the clip) for a mesh
## marked `airborne_only`. The eagle's broad wings drape past its legs when
## perched, so it keeps only the frames where it is in the air.
const AIRBORNE := {
	"flap": Vector2(0, 1), "glide": Vector2(0, 1), "take_off": Vector2(0.25, 1), "land": Vector2(0, 0.5)
}


static func anatomy(id: String) -> String:
	if id in AnimalCustomPoses.CANINES:
		return "canine"
	if id in AnimalCustomPoses.FELINES:
		return "feline"
	if id in AnimalCustomPoses.EQUINES:
		return "equine"
	if id in ["ultimate_cow", "ultimate_bull", "farm_cow"]:
		return "bovine"
	if id in ["ultimate_deer", "ultimate_stag"]:
		return "cervid"
	if id in ["ultimate_alpaca", "farm_llama"]:
		return "camelid"
	if id == "farm_sheep":
		return "ovine"
	if id == "farm_pig":
		return "porcine"
	if id == "daydaze_elephant":
		return "elephant"
	if id.begins_with("m2m_"):
		return "bird"
	if id.begins_with("kelgar_"):
		return "fowl"
	if id.begins_with("quaternius_"):
		return "dinosaur"
	if id == "snabisch_rabbit":
		return "lagomorph"
	if id == "sketchfab_flamingo":
		return "bird"
	if id == "sketchfab_african_penguin":
		return "penguin"
	if id == "sketchfab_giraffe":
		return "giraffe"
	if id == "sketchfab_seahorse":
		return "seahorse"
	return "other"


static func build(animal, player: AnimationPlayer) -> Dictionary:
	var poses := {
		"rest": {"clip": "", "start": 0.0, "end": 0.0, "origin": "rest", "grounding": "surface"}
	}
	var kind := anatomy(animal.model_id)
	if player != null:
		var clips := player.get_animation_list()
		clips.sort()
		for clip in clips:
			var leaf := clip.get_slice("|", clip.get_slice_count("|") - 1).to_lower()
			var preset := ""
			if leaf in ["idle", "idlenorm"]:
				preset = "idle"
			elif leaf in ["idle_2", "idletailswoosh"]:
				preset = "alert"
			elif leaf in ["walk", "walking", "walkcycle", "walkslow"]:
				preset = "walk"
			elif kind == "fowl" and leaf in FOWL_CLIPS:
				preset = FOWL_CLIPS[leaf]
			elif kind == "dinosaur":
				# "TRex_Walk" and the like; attack and death clips are not offered.
				preset = leaf.get_slice("_", leaf.get_slice_count("_") - 1)
				if preset not in ["idle", "walk", "run", "jump"]:
					preset = ""
			elif kind == "lagomorph" and leaf in RABBIT_CLIPS:
				preset = RABBIT_CLIPS[leaf]
			elif MODEL_CLIPS.has(animal.model_id):
				preset = MODEL_CLIPS[animal.model_id].get(leaf, "")
			elif leaf in ["eating", "eat", "graze"]:
				preset = (
					"eat"
					if kind in ["canine", "feline", "elephant"] and leaf != "graze"
					else "graze"
				)
			elif leaf in ["idle_headlow", "idle_2_headlow"]:
				preset = "head_low"
			elif leaf == "idlesit":
				preset = "sit"
			elif leaf in ["gallop", "run"] and animal.source_info.locomotion == "quadruped":
				preset = "gallop" if kind == "equine" and leaf == "gallop" else "run"
			elif (
				leaf in ["jump", "gallop_jump", "run_jump"]
				and animal.source_info.locomotion == "quadruped"
			):
				preset = "jump"
			elif leaf in ["jump_toidle"]:
				preset = "landing"
			elif leaf == "attack_kick" and kind in ["equine", "bovine", "cervid", "camelid"]:
				preset = "kick"
			elif leaf == "attack_headbutt" and kind in ["bovine", "cervid"]:
				preset = "headbutt"
			elif kind == "bird" and leaf in BIRD_CLIPS:
				preset = leaf
			if preset.is_empty() or poses.has(preset):
				continue
			var action := preset in ["walk", "run", "gallop", "jump", "landing", "kick", "swim"]
			var length := player.get_animation(clip).length
			var span: Vector2 = Vector2(0, 1)
			if animal.source_info.get("airborne_only", false):
				if preset not in AIRBORNE:
					continue
				span = AIRBORNE[preset]
			poses[preset] = {
				"clip": clip,
				"start": length * span.x,
				"end": length * span.y,
				"origin": "authored",
				"grounding": "authored" if action or preset in AIRBORNE else "surface"
			}
		if animal.source_info.rig == "toon_cat":
			for clip in clips:
				if clip != "RESET":
					poses.source = {
						"clip": clip,
						"start": 0.0,
						"end": player.get_animation(clip).length,
						"origin": "authored",
						"grounding": "authored"
					}
					break
	for custom: String in AnimalCustomPoses.available(animal):
		if not poses.has(custom):
			poses[custom] = {
				"clip": "",
				"start": 0.0,
				"end": 0.0,
				"custom": custom,
				"origin": "procedural",
				"grounding": "contacts"
			}
	if kind == "bird":
		# The bind pose is a flat T-pose. Rest on the perched frame, or on
		# the start of a glide for birds that only fly.
		var still: Dictionary = poses.get("idle", poses.get("glide", {}))
		if not still.is_empty():
			poses.rest = {
				"clip": still.clip,
				"start": still.start,
				"end": still.start,
				"origin": "authored",
				"grounding": still.grounding
			}
	if kind == "elephant" and poses.has("idle"):
		# This source's bind pose has a folded-back head. Use its authored
		# neutral frame for a meaningful standing preset and head portraits.
		var time: float = poses.idle.end * 0.25
		poses.rest = {
			"clip": poses.idle.clip,
			"start": time,
			"end": time,
			"origin": "authored",
			"grounding": "surface"
		}
	return poses
