extends SceneTree

const WorldClock = preload("res://scripts/world_clock.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var no_rollover: Dictionary = WorldClock.advance(8 * 60 + 30, 15 * 60)
	assert(no_rollover.minutes == 23 * 60 + 30)
	assert(no_rollover.days_elapsed == 0)

	var midnight_rollover: Dictionary = WorldClock.advance(23 * 60 + 30, 60)
	assert(midnight_rollover.minutes == 6 * 60 + 30)
	assert(midnight_rollover.days_elapsed == 1, "Crossing midnight starts the next in-game day at 06:00.")

	var multi_day: Dictionary = WorldClock.advance(8 * 60 + 30, 36 * 60)
	assert(multi_day.minutes == 8 * 60 + 30)
	assert(multi_day.days_elapsed == 2, "Long advances must count every crossed in-game day.")

	var negative_advance: Dictionary = WorldClock.advance(8 * 60 + 30, -60)
	assert(negative_advance.minutes == 8 * 60 + 30)
	assert(negative_advance.days_elapsed == 0)

	var invalid_minute: Dictionary = WorldClock.advance(-50, 0)
	assert(invalid_minute.minutes == 0 and invalid_minute.days_elapsed == 0)
	print("World clock rollover tests passed.")
	quit()
