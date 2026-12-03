extends SceneTree

const Catalog = preload("res://scripts/npc_catalog.gd")
const Schedules = preload("res://scripts/npc_schedule.gd")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	assert(Catalog.validate(), "NPC catalog validation failed: " + Catalog.load_error())
	assert(Schedules.validate_routines(), "NPC schedule validation failed: " + Schedules.load_error())
	var expected_ids := ["wang", "fang", "xiaoming", "laoliu", "girl", "postman", "zhao"]
	var entries := Catalog.characters()
	assert(entries.size() == expected_ids.size(), "NPC catalog should expose seven characters.")
	for index in range(expected_ids.size()):
		var entry: Dictionary = entries[index]
		assert(str(entry.get("id", "")) == expected_ids[index], "NPC catalog order/ID mismatch.")
		assert(not Catalog.character_for_name(str(entry.get("display_name", ""))).is_empty(), "NPC name lookup failed.")
		assert(not Catalog.character_for_id(expected_ids[index]).is_empty(), "NPC ID lookup failed.")
		var gift_profile: Dictionary = Catalog.gift_profile_for_id(expected_ids[index])
		assert(not str(gift_profile.get("favorite_item", "")).is_empty(), "NPC favorite gift should be data-driven.")
		assert(not str(gift_profile.get("memory", "")).is_empty(), "NPC gift memory should be data-driven.")
		assert(not str(gift_profile.get("response", "")).is_empty(), "NPC gift response should be data-driven.")
		var sprite_path := str(entry.get("sprite_path", ""))
		var sprite_texture := load(sprite_path) as Texture2D
		assert(sprite_texture != null, "NPC sprite sheet failed to import: " + sprite_path)
		assert(sprite_texture.get_size() == Vector2(320, 384), "NPC sprite sheet must be 5x4 cells of 64x96: " + sprite_path)
	assert(Catalog.character_for_id("zhao").get("movement") == "scheduled", "Zhao should use his own animated daily schedule.")
	assert(Catalog.character_for_id("wang").get("movement") == "scheduled", "Wang should remain schedule-driven.")
	var player_texture := load("res://assets/characters/player.svg") as Texture2D
	assert(player_texture != null, "Player sprite sheet failed to import.")
	assert(player_texture.get_size() == Vector2(320, 384), "Player sprite sheet must be 5x4 cells of 64x96.")
	print("Data-driven NPC catalog tests passed.")
	quit()
