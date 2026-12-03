extends SceneTree

const Farming = preload("res://scripts/farming_system.gd")

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var farm = Farming.new()
	assert(farm.is_valid(), "Farming catalog failed: " + farm.load_error)
	var plot: Dictionary = farm.create_plot("yard_01")
	assert(farm.plant(plot, "cabbage", 10, "spring").ok, "Spring cabbage should plant.")
	assert(not farm.plant(plot, "potato", 10, "spring").ok, "Occupied plot must reject another seed.")
	assert(farm.water(plot, 10).ok, "First watering should succeed.")
	assert(not farm.water(plot, 10).ok, "A plot must not be watered twice per day.")
	assert(farm.advance_day(plot, 11, "晴").ok, "Watered crop should grow on next day.")
	assert(is_equal_approx(farm.progress(plot), 0.2), "Growth progress should be 20 percent.")
	for day in range(12, 16):
		farm.water(plot, day - 1)
		farm.advance_day(plot, day, "晴")
	assert(bool(plot.ready), "Cabbage should mature after five watered days.")
	var harvest: Dictionary = farm.harvest(plot)
	assert(harvest.ok, "Mature crop should be harvestable.")
	assert(str(harvest.reward.item) == "白菜" and int(harvest.reward.count) == 1, "Harvest reward should match crop data.")
	assert(str(plot.crop_id).is_empty(), "Harvest should clear the plot.")
	var winter_plot: Dictionary = farm.create_plot("winter_01")
	assert(not farm.plant(winter_plot, "cabbage", 20, "winter").ok, "Out-of-season planting must fail.")
	var rain_plot: Dictionary = farm.create_plot("rain_01")
	assert(farm.plant(rain_plot, "green_onion", 20, "spring").ok, "Spring onion should plant.")
	assert(farm.advance_day(rain_plot, 21, "小雨").ok, "Rain should water crops automatically.")
	assert(int(rain_plot.growth) == 1, "Rain should advance growth.")
	assert(farm.validate_plot(rain_plot), "Persisted plot state should validate.")
	var saved := farm.serialize_plots([plot, rain_plot, {"crop_id":"unknown"}])
	assert(saved.size() == 2, "Only valid plots should be serialized.")
	var restored := farm.restore_plots(saved)
	assert(restored.size() == 2, "Valid plot states should survive save/load.")
	assert(str(restored[1].crop_id) == "green_onion", "Restored plot identity should be preserved.")
	print("Qinghe farming system tests passed.")
	quit()
