extends SceneTree

const Fishing = preload("res://scripts/fishing_system.gd")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var fishing = Fishing.new()
	assert(fishing.is_valid(), "Fishing catalog failed: " + fishing.load_error)
	var spring_catch: Dictionary = fishing.resolve_cast("spring", 600, "晴", 0, 0.1, 0.1)
	assert(bool(spring_catch.get("ok", false)), "Beginner should catch common spring fish.")
	assert(str(spring_catch.get("name", "")) == "鲫鱼", "Low weighted roll should select crucian carp.")
	var cloudy_catch: Dictionary = fishing.resolve_cast("spring", 600, "多云", 0, 0.1, 0.1)
	assert(bool(cloudy_catch.get("ok", false)), "Common fish should remain catchable on cloudy days.")
	var no_bite: Dictionary = fishing.resolve_cast("spring", 600, "晴", 0, 0.99, 0.1)
	assert(not bool(no_bite.get("ok", false)), "High bite roll should produce no catch.")
	var winter_evening: Dictionary = fishing.resolve_cast("winter", 1300, "晴", 3, 0.1, 0.1)
	assert(not bool(winter_evening.get("ok", false)), "Fish should respect time and season windows.")
	var advanced: Dictionary = fishing.resolve_cast("summer", 700, "晴", 2, 0.1, 0.95)
	assert(bool(advanced.get("ok", false)), "Advanced summer fishing should find eligible fish.")
	assert(str(advanced.get("name", "")) == "草鱼", "High roll should select grass carp.")
	print("Qinghe fishing system tests passed.")
	quit()
