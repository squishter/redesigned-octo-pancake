class_name AnimalMeshGenerator
extends RefCounted
## Production animal source: frozen rig poses + seeded surface coats -> the
## app's ordinary polylines, motif families and closed paintable regions.

const CATALOG = preload("res://assets/animals/posed/catalog.json")


## A seeded model, skipping the last 3 `recent` records ({"model": id}).
static func pick_model(rng: RandomNumberGenerator, recent: Array = []) -> String:
	var used := []
	for row: Variant in recent.slice(maxi(0, recent.size() - 3)):
		if row is Dictionary:
			used.append(row.get("model", ""))
	var choices: Array = CATALOG.data.models.keys().filter(func(key): return key not in used)
	return choices[rng.randi_range(0, choices.size() - 1)]


## A seeded pick is retried with derived seeds until it has at least MIN_AREAS
## paintable areas roomy enough for stones (inscribed radius MIN_DEPTH in unit
## space; specks of a photo texture vanish at puzzle scale), so a plain coat on
## a close crop or a bird in plain plumage doesn't make a near-empty puzzle.
## The first KEEP_MODEL retries keep the animal and ask for a decorative coat
## (animals with flat natural colors would otherwise rarely appear); later ones
## pick afresh. Options that pin a choice (as a saved replay does) are never
## retried, so replays regrow exactly.
const MIN_AREAS := 5
const MIN_DEPTH := 0.03
const ATTEMPTS := 8
const KEEP_MODEL := 3
const PINNING := ["model", "pose", "pose_record", "camera", "coat"]


static func generate(seed_value: int, options: Dictionary = {}) -> Dictionary:
	var design := _attempt(seed_value, seed_value, options)
	if PINNING.any(func(key: String) -> bool: return options.has(key)) or design.is_empty():
		return design
	var keep := options.duplicate()
	keep.model = design.model
	if not options.has("coat_mode"):
		keep.coat_mode = "decorative"
	var attempt := 1
	while attempt < ATTEMPTS and not design.is_empty() and roomy_areas(design) < MIN_AREAS:
		var retry_options: Dictionary = keep if attempt <= KEEP_MODEL else options
		design = _attempt(seed_value, seed_value * 31 + attempt * 7919, retry_options)
		attempt += 1
	return design


static func roomy_areas(design: Dictionary) -> int:
	return design.marks.filter(func(mark: Dictionary) -> bool: return mark.depth >= MIN_DEPTH).size()


## One seeded try. `pick_seed` drives every hidden choice (and the default coat
## seed, which the saved coat record keeps); the picture keeps `seed_value`.
static func _attempt(seed_value: int, pick_seed: int, options: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = pick_seed
	var id: String = options.get("model", "")
	if id not in CATALOG.data.models:
		id = pick_model(rng, options.get("recent", []))
	var info: Dictionary = CATALOG.data.models[id]
	var file := FileAccess.open_compressed(info.file, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		push_error("Missing animal pose data: " + id)
		return {}
	var stored: Dictionary = file.get_var()
	file.close()
	var states: Array = stored.states
	var pose_name: String = options.get("pose", "")
	var candidates := states.filter(func(row): return row.pose.preset == pose_name)
	var saved_pose: Variant = options.get("pose_record", {})
	if saved_pose is Dictionary and not saved_pose.is_empty():
		candidates = states.filter(
			func(row):
				return (
					row.pose.preset == saved_pose.get("preset")
					and row.pose.seed == saved_pose.get("seed")
					and is_equal_approx(row.pose.phase, saved_pose.get("phase", -1))
				)
		)
	if candidates.is_empty():
		candidates = states
	var state: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	var views: Array = state.cameras.keys()
	var view: String = options.get("camera", "")
	if view not in views:
		var portraits := views.filter(func(key): return str(key).begins_with("head_"))
		var body := views.filter(func(key): return not str(key).begins_with("head_"))
		var pool: Array = portraits if not portraits.is_empty() and rng.randf() < 0.24 else body
		view = pool[rng.randi_range(0, pool.size() - 1)]
	var data: Dictionary = stored.attributes.duplicate()
	data.vertices = AnimalPoseData.vertices(stored, state)
	var whole := data
	if view.begins_with("head_"):
		data = AnimalSkinSampler.subset(data, stored.head_indices)
	var mode: String = options.get("coat_mode", "mixed")
	if mode == "mixed":
		mode = "natural" if rng.randf() < 0.65 else "decorative"
	var styles := AnimalSurfaceCoat.available(id, mode)
	var saved_coat: Variant = options.get("coat", "")
	var coat_record: Dictionary = saved_coat if saved_coat is Dictionary else {}
	var style: String = (
		coat_record.get("style", "") if saved_coat is Dictionary else str(saved_coat)
	)
	if style not in AnimalSurfaceCoat.available(id):
		style = styles[rng.randi_range(0, styles.size() - 1)]
	var coat := AnimalSurfaceCoat.make(
		id,
		style,
		options.get("coat_seed", coat_record.get("seed", pick_seed)),
		options.get("coat_scale", coat_record.get("scale", 1.0))
	)
	if coat != null:
		coat.fit(whole)  # Head crops share the full body's motif layout.
	var result := AnimalSurfaceProjection.project(data, state.cameras[view], coat, 320)
	if result.is_empty():
		return {}
	var design: Dictionary = result.design
	var pose_record := {}
	for key in [
		"version", "preset", "seed", "amount", "overrides", "phase", "clip", "time", "grounding"
	]:
		pose_record[key] = state.pose[key]
	design.merge(
		{
			"seed": seed_value,
			"species": info.name,
			"blend": "",
			"plan": info.anatomy,
			"pose": state.pose.preset,
			"facing": "front" if view.begins_with("head_") or view == "front" else "side",
			"scene": "none",
			"feet": "",
			"ears": "",
			"horns": "",
			"tail": "",
			"mane": "",
			"markings": style,
			"model": id,
			"camera": view,
			"pose_record": pose_record,
			"pose_data_sha256": info.data_sha256,
			"source_sha256": info.source_sha256,
			"projection": "orthographic",
			"backend": "rigged surface"
		}
	)
	return design
