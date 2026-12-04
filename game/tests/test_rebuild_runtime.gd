extends SceneTree

const MainScript = preload("res://scripts/main.gd")
const ScheduleScript = preload("res://scripts/npc_schedule.gd")
const StrideSyncScript = preload("res://scripts/stride_sync.gd")
const CalendarRules = preload("res://scripts/calendar_rules.gd")
const WorldClock = preload("res://scripts/world_clock.gd")

func _initialize() -> void:
	call_deferred("_run_runtime_checks")

func _run_runtime_checks() -> void:
	var game = MainScript.new()
	root.add_child(game)
	await process_frame
	assert(game.player.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING, "The top-down player must use floating motion so every collision is treated as a wall.")
	assert(game.player.collision_layer == 1 and game.player.collision_mask == 3, "Player collision bits must continue to detect world blockers and NPC bodies.")
	for resident in game.npc_data:
		var resident_body: CharacterBody2D = resident.node
		assert(resident_body.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING, "Every top-down resident must use floating motion.")
	assert(game.calendar_year == 1982 and game.calendar_month == 3 and game.calendar_day == 1, "A new game should begin on March 1, 1982.")
	assert(CalendarRules.next_date(1982, 3, 31) == {"year":1982, "month":4, "day":1}, "Calendar rules should roll month boundaries correctly.")
	assert(CalendarRules.next_date(1984, 2, 28) == {"year":1984, "month":2, "day":29}, "Calendar rules should preserve leap days.")
	assert(CalendarRules.next_date(2000, 2, 28) == {"year":2000, "month":2, "day":29}, "Calendar rules should handle Gregorian century leap years.")
	assert(CalendarRules.next_date(1900, 2, 28) == {"year":1900, "month":3, "day":1}, "Calendar rules should reject non-leap century years.")
	assert(CalendarRules.season_name(3) == "春季" and CalendarRules.season_name(12) == "冬季", "Calendar rules should expose the correct seasonal labels.")
	assert(WorldClock.advance(8 * 60 + 30, 60) == {"minutes":9 * 60 + 30, "days_elapsed":0}, "World clock should advance within the same day.")
	assert(WorldClock.advance(23 * 60 + 30, 60) == {"minutes":6 * 60 + 30, "days_elapsed":1}, "Crossing midnight should resume at the established 06:00 morning start.")
	assert(WorldClock.advance(23 * 60, 3 * 24 * 60 + 30) == {"minutes":23 * 60 + 30, "days_elapsed":4}, "Large advances should preserve the existing overnight-skip behavior.")
	assert(WorldClock.advance(-20, -5) == {"minutes":0, "days_elapsed":0}, "Invalid negative clock inputs should be safely clamped.")
	assert(StrideSyncScript.frame_index(0.0, 4) == 0, "Stride animation should begin at frame zero.")
	assert(StrideSyncScript.frame_index(StrideSyncScript.STRIDE_PX_PER_FRAME - 0.01, 4) == 0, "Stride animation must not advance before enough movement.")
	assert(StrideSyncScript.frame_index(StrideSyncScript.STRIDE_PX_PER_FRAME, 4) == 1, "One stride interval should advance one animation frame.")
	assert(StrideSyncScript.frame_index(StrideSyncScript.STRIDE_PX_PER_FRAME * 4.0, 4) == 0, "Stride animation should wrap after a complete four-frame cycle.")
	assert(StrideSyncScript.frame_index(100.0, 0) == 0, "Stride animation should handle empty frame sets safely.")
	game.player.set_virtual_input(Vector2.RIGHT)
	for _frame in range(6):
		await physics_frame
	assert(game.player.stride_distance > 0.0, "Player stride phase should accumulate only after real movement.")
	assert(not game.player.sprite.is_playing(), "Distance-driven player walk animation should be paused between explicit frame advances.")
	game.player.set_virtual_input(Vector2.ZERO)
	await physics_frame
	assert(is_zero_approx(game.player.stride_distance), "Player stride phase should reset when movement stops.")
	game._update_npc_walk(0.016)
	var visible_activity_labels := 0
	for npc in game.npc_data:
		if npc.activity_label.visible:
			visible_activity_labels += 1
	assert(visible_activity_labels <= 1, "Only the nearest resident activity caption should be visible to avoid stacked labels.")
	var starting_location := game.current_location
	var starting_position: Vector2 = game.player.position
	game._travel_to_location("market")
	assert(game.current_location == starting_location and game.player.position == starting_position, "Choosing a destination on the route map must not teleport the player.")
	assert(game.route_destination == "market" and not game.player.auto_route.is_empty(), "Choosing a destination should create a walkable route.")
	game.player.cancel_route()
	game.route_destination = ""
	assert(game._season_name() == "春季", "March should be spring in the Qinghe calendar.")
	game.calendar_day = 31
	game._advance_calendar_date()
	assert(game.calendar_month == 4 and game.calendar_day == 1, "The calendar should roll from March 31 to April 1.")
	game.calendar_year = 1982
	game.calendar_month = 12
	game.calendar_day = 31
	game._advance_calendar_date()
	assert(game.calendar_year == 1983 and game.calendar_month == 1 and game.calendar_day == 1, "The calendar should roll into the next year.")
	game.calendar_year = 1984
	game.calendar_month = 2
	game.calendar_day = 28
	game._advance_calendar_date()
	assert(game.calendar_day == 29, "Leap years should include February 29.")
	game.calendar_year = 1982
	game.calendar_month = 3
	game.calendar_day = 1
	assert(game.weather == "晴", "March 1 should begin with clear spring weather.")
	assert(game.weather_layer != null and game.rain_particles != null and game.snow_particles != null, "Rain and snow weather layers should be available.")
	game.calendar_day = 4
	game._update_weather()
	assert(game.weather == "小雨" and game.rain_particles.emitting and not game.snow_particles.emitting, "The spring weather cycle should produce a light rain day.")
	game.calendar_month = 12
	game.calendar_day = 3
	game._update_weather()
	assert(game.weather == "小雪" and game.snow_particles.emitting and not game.rain_particles.emitting, "The winter weather cycle should produce a snow day.")
	game.calendar_month = 3
	game.calendar_day = 1
	game._update_weather()
	assert(game.npc_data.size() == 7, "The rebuilt world should spawn seven distinct residents, including Zhao master.")
	for npc in game.npc_data:
		assert(npc.has("sprite_base_position") and npc.has("sprite_base_scale"), "Every resident should retain a stable sprite transform for idle breathing.")
	assert(game.foreground_layers.get_child_count() == 4 and game.foreground_patches.size() == 3, "The old street should include two animated awnings, the hanging lantern, and falling leaves without duplicate background residents.")
	assert(game.foreground_layers.visible, "Street foreground details should be visible on the old street.")
	assert(game.foreground_layers.get_node_or_null("HutongFallingLeaves") is CPUParticles2D, "The old street should show subtle falling leaf particles.")
	assert(game.cycling_rigs.size() == 1, "The market should include one animated bicycle rig.")
	assert(game.cycling_rigs[0].has("rider") and game.cycling_rigs[0].rider is AnimatedSprite2D, "The bicycle must have a visible animated rider, not an empty bicycle over a baked person.")
	assert(game.cycling_rigs[0].rider.sprite_frames.has_animation("walk_right"), "The bicycle rider should animate while cycling.")
	assert(game.cycling_rigs[0].node.position.y > 350.0, "The animated bicycle must use the lower open lane and not overlap the cyclist painted into the market background.")
	var saved_test_position: Vector2 = game.player.position
	game._apply_location("school", false)
	assert(game.background_sprite.material.get_shader_parameter("animate_school_flag"), "The baked school flag should animate in place without a duplicate overlay.")
	game._apply_location("street", false)
	game.player.position = saved_test_position
	game.minutes = 23 * 60
	game._update_world_lighting()
	var night_tint: Color = game.world_modulate.color
	game.minutes = 12 * 60
	game._update_world_lighting()
	var day_tint: Color = game.world_modulate.color
	assert(night_tint.r < day_tint.r, "The street should be darker at night than at noon.")
	game.minutes = 8 * 60 + 30
	game._update_world_lighting()
	assert(game.dialogue_text.text.contains("1982年·清河"), "A new game should show the arrival prologue.")
	assert(game.memories.has("回到清河县"), "The arrival prologue should be recorded as a real memory.")
	assert(ScheduleScript.validate_routines(), "Every resident routine should cover the full day without gaps.")
	var resident_names := ["王大爷", "方婶", "小明", "刘大爷", "小女孩", "邮递员", "赵师傅"]
	for resident_name in resident_names:
		for minute_of_day in range(0, 24 * 60, 15):
			var resident_state: Dictionary = ScheduleScript.state_for(resident_name, minute_of_day)
			assert(resident_state.get("present", false), "Every scheduled resident should resolve to a visible/valid state.")
			assert(resident_state.get("target") is Vector2, "Every resident schedule entry should resolve to a world target.")
			assert(not str(resident_state.get("activity", "")).is_empty(), "Every resident schedule state should have an activity.")
			assert(str(resident_state.get("location", "")) in ["street", "home", "school", "market", "factory"], "Resident schedules must resolve only to known locations.")
	assert(ScheduleScript.state_for("王大爷", 24 * 60).activity == ScheduleScript.state_for("王大爷", 0).activity, "Schedule lookup should wrap cleanly at midnight.")
	assert(ScheduleScript.state_for("王大爷", -1).activity == ScheduleScript.state_for("王大爷", 24 * 60 - 1).activity, "Negative schedule minutes should wrap to the previous day's final minute.")
	assert(game.npc_data[0].activity == "街口下棋", "Wang should follow his morning street routine at 08:30.")
	var wang_expected_target: Vector2 = ScheduleScript.state_for("王大爷", 8 * 60 + 30).target
	game.npc_data[0]["target"] = Vector2(-999, -999)
	game._refresh_npc_schedules()
	assert(game.npc_data[0].target.is_equal_approx(wang_expected_target), "NPC target changes must refresh even when the activity label remains unchanged.")
	assert(ScheduleScript.state_for("小明", 10 * 60).activity == "在学校上课", "Xiaoming should be at school during the morning.")
	assert(ScheduleScript.state_for("小明", 10 * 60).location == "school", "Xiaoming should move to the school during class hours.")
	assert(ScheduleScript.state_for("小明", 17 * 60).location == "street", "Xiaoming should return to the street after school.")
	assert(ScheduleScript.state_for("王大爷", 14 * 60).present, "Wang should be visible at the chess corner in the afternoon.")
	assert(ScheduleScript.state_for("刘大爷", 8 * 60 + 30).location == "street", "Liu should be at his street stall during the opening errand.")
	assert(ScheduleScript.state_for("刘大爷", 10 * 60).location == "market", "Liu should move to the dedicated market later in the morning.")
	assert(ScheduleScript.state_for("赵师傅", 10 * 60).location == "factory", "Zhao master should be at the factory during the morning shift.")
	assert(ScheduleScript.state_for("王大爷", 14 * 60).activity == "街口下棋", "Wang should return to the chess corner in the afternoon.")
	game.dialogue_panel.visible = false
	game.interaction_cooldown = 0.0
	print("Prologue checks passed.")

	game.player.position = Vector2(490, 465)
	game.player.set("facing", "right")
	game._interact()
	assert(game.met_npcs.has("wang"), "Talking to Wang should register the first meeting.")
	assert(int(game.relationships["wang"]["familiarity"]) == 8, "A first meeting should establish initial familiarity.")
	assert(game.memories.has("初次认识：王大爷"), "A first meeting should create a real memory entry.")
	assert(game.dialogue_actions.get_child_count() >= 1, "A neighbor should offer gift actions for available food.")
	var gift_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action) == "送一个窝头":
			gift_button = action
	assert(gift_button != null, "Wang should offer a selectable favorite gift.")
	gift_button.emit_signal("pressed")
	assert(int(game.bag.get("窝头", 0)) == 0, "Giving a gift should consume one food item.")
	assert(int(game.relationships["wang"]["closeness"]) == 4, "A favorite gift should build extra closeness.")
	assert(int(game.relationships["wang"]["trust"]) == 5, "A favorite gift should build extra trust.")
	assert(int(game.relationships["wang"]["respect"]) == 1, "A favorite gift should also build respect.")
	assert(game.memories.has("给王大爷送了一个窝头"), "A gift should create a shared memory.")
	assert(game.memories.has("王大爷提起了多年前的老棋友"), "A favorite gift should unlock a personal resident story memory.")
	print("Gift checks passed.")

	game.dialogue_panel.visible = false
	game.interaction_cooldown = 0.0
	game._interact()
	assert(int(game.relationships["wang"]["familiarity"]) == 11, "Repeated same-day conversation must not farm familiarity.")
	assert(game.dialogue_actions.get_child_count() == 0, "A neighbor should not accept repeated gifts on the same day.")
	print("Daily interaction limit checks passed.")

	game.dialogue_panel.visible = false
	game.interaction_cooldown = 0.0
	game.player.position = Vector2(660, 390)
	game.player.set("facing", "down")
	game._interact()
	assert(game.dialogue_actions.get_child_count() == 5, "The supply coop should show five selectable goods.")
	var cash_before: float = game.cash
	var cabbage_before: int = int(game.bag.get("白菜", 0))
	var cabbage_button: Button = game.dialogue_actions.get_child(0)
	cabbage_button.emit_signal("pressed")
	assert(is_equal_approx(game.cash, cash_before - 0.20), "Buying cabbage should deduct the listed price.")
	assert(int(game.bag.get("白菜", 0)) == cabbage_before + 1, "Buying cabbage should add one item to the bag.")
	assert(int(game.shop_stock["白菜"]) == 9, "Shop stock should decrease after a purchase.")
	var wotou_button: Button = game.dialogue_actions.get_child(4)
	wotou_button.emit_signal("pressed")
	assert(int(game.bag.get("窝头", 0)) == 1, "Buying staple food should add it to the bag.")
	assert(int(game.shop_stock["窝头"]) == 19, "Staple food stock should decrease after purchase.")
	print("Shop purchase checks passed.")
	assert(game.first_shop_purchase_done, "The first purchase should complete the opening errand.")
	assert(game.story_stage == 2, "Buying supplies after meeting Wang should advance the opening chapter to the market errand.")
	assert(game.quest_label.text.contains("刘大爷"), "The next story objective should point to the market stall.")

	game.dialogue_panel.visible = false
	game.interaction_cooldown = 0.0
	game.player.position = Vector2(1060, 390)
	game.player.set("facing", "right")
	game._interact()
	assert(game.dialogue_text.text.contains("百货商店"), "The department-store doorway should open a shop interior interaction.")
	var soap_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action).contains("肥皂"):
			soap_button = action
	assert(soap_button != null, "The department store should offer household goods.")
	var soap_cash_before: float = game.cash
	soap_button.emit_signal("pressed")
	assert(int(game.bag.get("肥皂", 0)) == 1 and is_equal_approx(game.cash, soap_cash_before - 0.25), "Buying soap should update the bag and cash.")
	game.dialogue_panel.visible = false
	game.interaction_cooldown = 0.0
	game.player.position = Vector2(1430, 455)
	game.player.set("facing", "right")
	game._interact()
	assert(game.met_npcs.has("laoliu"), "The market meeting should register Liu as known.")
	assert(game.story_stage == 3, "Meeting Wang and Liu after the supply errand should complete the opening chapter loop.")
	assert(game.memories.has("在清河老街认识了街坊"), "Completing the opening chapter should record a real memory.")
	var ring_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action) == "玩套圈":
			ring_button = action
	assert(ring_button != null, "The market stall should offer a playable ring-toss challenge.")
	var cash_before_game: float = game.cash
	ring_button.emit_signal("pressed")
	_play_ring_toss_round(game, 30.0)
	assert(game.ring_round == 1 and game.ring_score == 2, "A precise first throw should score a bullseye.")
	_play_ring_toss_round(game, 59.0)
	_play_ring_toss_round(game, 73.0)
	assert(game.ring_toss_day == game.day, "Completing ring toss should use the daily play.")
	assert(is_equal_approx(game.cash, cash_before_game + 1.00), "A high-scoring ring-toss game should pay its listed prize.")
	assert(game.memories.has("在集市玩套圈，三投得6分"), "Completing ring toss should create a real memory.")

	game.dialogue_panel.visible = false
	game.interaction_cooldown = 0.0
	game._interact()
	var work_button: Button
	var repeated_ring_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action).begins_with("帮刘大爷搬货"):
			work_button = action
		if action is Button and _action_caption(action) == "玩套圈":
			repeated_ring_button = action
	assert(work_button != null, "The market stall should offer a daily paid work activity.")
	assert(repeated_ring_button == null, "The ring-toss game should be limited to once per day.")
	var cash_before_work: float = game.cash
	var energy_before_work: int = game.energy
	work_button.emit_signal("pressed")
	assert(game.energy == energy_before_work - 12, "Market work should consume energy.")
	assert(game.daily_work_day == game.day, "Market work should be limited to once per day.")
	assert(game.memories.has("帮刘大爷搬货，挣了1.20元"), "Paid work should create a real memory.")
	var time_before_rest: int = game.minutes
	var energy_before_rest: int = game.energy
	game._rest_for_hour()
	assert(game.minutes == time_before_rest + 60, "Resting should advance the world clock by one hour.")
	assert(game.energy == mini(100, energy_before_rest + 30), "Resting should restore energy.")
	assert(game.memories.has("在街边歇了一会儿（第1天）"), "Resting should be recorded in the memory album.")

	game.energy = 50
	var energy_before: int = game.energy
	var wotou_before: int = int(game.bag.get("窝头", 0))
	game._show_bag()
	assert(game.dialogue_actions.get_child_count() == 1, "The bag should offer an action for edible food.")
	var eat_button: Button = game.dialogue_actions.get_child(0)
	eat_button.emit_signal("pressed")
	assert(int(game.bag.get("窝头", 0)) == wotou_before - 1, "Eating should consume one staple food item.")
	assert(game.energy == mini(100, energy_before + 18), "Eating should restore energy.")
	assert(game.memories.has("在街边吃了一个热乎窝头"), "Eating should create a real memory.")
	print("Food use checks passed.")

	var saved_cash: float = game.cash
	var saved_position: Vector2 = game.player.position
	game._save_game()
	game.cash = 0.0
	game.bag.clear()
	game.memories.clear()
	game.met_npcs.clear()
	game.relationships.clear()
	game.shop_stock.clear()
	game.player.position = Vector2.ZERO
	game._load_game()
	assert(is_equal_approx(game.cash, saved_cash), "Save/load should restore cash.")
	assert(game.player.position == saved_position, "Save/load should restore the player's position.")
	assert(int(game.bag.get("白菜", 0)) == cabbage_before + 1, "Save/load should restore the bag.")
	assert(int(game.bag.get("窝头", 0)) == 0, "Save/load should preserve consumed food.")
	assert(game.energy == 68, "Save/load should restore energy after eating.")
	assert(game.met_npcs.has("wang"), "Save/load should restore first meetings.")
	assert(int(game.relationships["wang"]["familiarity"]) == 11, "Save/load should restore neighbor relationships.")
	assert(int(game.relationships["wang"]["closeness"]) == 4, "Save/load should restore closeness from a gift.")
	assert(game.story_stage == 3, "Save/load should preserve the current chapter objective.")
	assert(game.daily_work_day == game.day, "Save/load should preserve the daily work limit.")
	assert(game.ring_toss_day == game.day, "Save/load should preserve the daily ring-toss limit.")
	assert(int(game.shop_stock["白菜"]) == 9, "Save/load should restore shop stock.")
	assert(game.memories.has("初次认识：王大爷"), "Save/load should restore real memories.")
	assert(game.memories.has("给王大爷送了一个窝头"), "Save/load should restore gift memories.")
	assert(game.memories.has("王大爷提起了多年前的老棋友"), "Save/load should preserve resident story memories.")
	assert(game.memories.has("在街边吃了一个热乎窝头"), "Save/load should preserve the eating memory.")
	print("Direct save/load checks passed.")

	game._show_travel_menu()
	assert(game.map_panel != null, "The map button should open a full route map.")
	var home_map_marker: Button
	for marker in game.map_panel.find_children("*", "Button", true, false):
		if marker.tooltip_text == "居民大院":
			home_map_marker = marker
	assert(home_map_marker != null, "The full map should expose a selectable home marker.")
	home_map_marker.emit_signal("pressed")
	assert(game.current_location == "street", "Choosing a destination on the map must not teleport the player.")
	assert(not game.player.auto_route.is_empty(), "Choosing a destination should create a physical walking route.")
	game.player.cancel_route()
	game.route_destination = ""
	game._apply_location("home", true)
	assert(game.current_location == "home", "The test should enter the residential courtyard after route behavior is verified.")
	assert(not game.foreground_layers.visible, "Street-only foreground overlays should hide in the courtyard.")
	assert(_has_visible_npc(game, "方婶"), "Fang should be present at home during her morning routine.")
	assert(game.background_sprite.texture.resource_path.ends_with("scene-home.jpg"), "The courtyard should use its supplied pixel-art background.")
	game._interact_location()
	assert(game.dialogue_text.text.contains("居民大院"), "The courtyard should provide a location-specific interaction.")
	var cook_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action).begins_with("蒸一笼窝头"):
			cook_button = action
	assert(cook_button != null, "The home courtyard should offer a cooking recipe when cornmeal is available.")
	var cornmeal_before: int = int(game.bag.get("玉米面", 0))
	var buns_before: int = int(game.bag.get("窝头", 0))
	var cooking_energy_before: int = game.energy
	var wotou_cooking_time_before: int = game.minutes
	cook_button.emit_signal("pressed")
	assert(int(game.bag.get("玉米面", 0)) == cornmeal_before - 1, "Cooking should consume one cornmeal.")
	assert(int(game.bag.get("窝头", 0)) == buns_before + 2, "Cooking should produce two steamed buns.")
	assert(game.energy == cooking_energy_before - 5, "Cooking should consume a little energy.")
	assert(game.minutes == wotou_cooking_time_before + 5, "Cooking should take five in-game minutes.")
	assert(game.memories.has("在家蒸了一笼窝头（第1天）"), "Cooking should create a real memory.")
	game.bag["玉米面"] = 1
	game.bag["鸡蛋"] = 1
	game.bag["白菜"] = 1
	game.bag["土豆"] = 1
	game._interact_location()
	var egg_pancake_button: Button
	var egg_cooking_time_before: int = game.minutes
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action).begins_with("做鸡蛋饼"):
			egg_pancake_button = action
	assert(egg_pancake_button != null, "The home kitchen should offer an egg pancake when ingredients are available.")
	egg_pancake_button.emit_signal("pressed")
	assert(int(game.bag.get("鸡蛋饼", 0)) == 1, "The egg pancake recipe should produce one dish.")
	assert(int(game.bag.get("玉米面", 0)) == 0 and int(game.bag.get("鸡蛋", 0)) == 0, "The egg pancake recipe should consume its ingredients.")
	assert(game.minutes == egg_cooking_time_before + 5, "The egg pancake should take five in-game minutes.")
	game._interact_location()
	var stew_button: Button
	var stew_cooking_time_before: int = game.minutes
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action).begins_with("炖白菜土豆"):
			stew_button = action
	assert(stew_button != null, "The home kitchen should offer cabbage-potato stew when ingredients are available.")
	stew_button.emit_signal("pressed")
	assert(int(game.bag.get("白菜炖土豆", 0)) == 1, "The stew recipe should produce one dish.")
	assert(int(game.bag.get("白菜", 0)) == 0 and int(game.bag.get("土豆", 0)) == 0, "The stew recipe should consume its ingredients.")
	assert(game.minutes == stew_cooking_time_before + 5, "The stew should take five in-game minutes.")
	var eating_energy_before: int = game.energy
	game.health = 90
	game._eat_food("鸡蛋饼")
	assert(game.energy == mini(100, eating_energy_before + 25), "Eating an egg pancake should restore its listed energy.")
	assert(game.health == 93, "Eating an egg pancake should restore its listed health.")
	assert(game.memories.has("吃了一张热乎鸡蛋饼"), "Eating cooked food should create a memory.")
	game._apply_location("school", true)
	assert(game.current_location == "school", "Travel should switch to the school.")
	assert(_has_visible_npc(game, "小明") and _has_visible_npc(game, "小女孩"), "Schoolchildren should appear at school during class hours.")
	game._interact_location()
	assert(game.memories.has("看了清河小学的春季公告"), "Reading the school notice should create a memory.")
	game._apply_location("market", true)
	game._update_foreground_animation(0.1)
	assert(game.current_location == "market", "Travel should switch to the market scene.")
	assert(game.market_lanterns.size() == 6 and game.market_lantern_layer.visible, "Market red lanterns should sway in the market scene.")
	assert(game.cycling_rigs[0].node.visible, "The market bicycle should animate in the market scene.")
	assert(game.market_crowd.size() == 2 and game.market_crowd[0].node.visible and game.market_crowd[1].node.visible, "The market crowd should have breathing idle animations.")
	assert(_has_visible_npc(game, "刘大爷"), "Liu should be present at his market stall during market hours.")
	game._interact_location()
	assert(game.dialogue_actions.get_child_count() == 7, "The market should provide five supply-shop actions and two sell actions for carried food.")
	var sell_wotou_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action).begins_with("卖出一份窝头"):
			sell_wotou_button = action
	assert(sell_wotou_button != null, "The market should offer a price for carried home-cooked food.")
	var sale_cash_before: float = game.cash
	var sale_wotou_before: int = int(game.bag.get("窝头", 0))
	var sale_time_before: int = game.minutes
	sell_wotou_button.emit_signal("pressed")
	assert(is_equal_approx(game.cash, sale_cash_before + 0.15), "Selling a wotou should pay the displayed market price.")
	assert(int(game.bag.get("窝头", 0)) == sale_wotou_before - 1, "Selling food should remove one item from the bag.")
	assert(game.minutes == sale_time_before + 5, "Selling at the market should take five in-game minutes.")
	assert(game.memories.has("在集市卖出了一份窝头"), "Selling goods should create a memory.")
	game.dialogue_panel.visible = false
	game._apply_location("factory", true)
	assert(game.current_location == "factory", "Travel should switch to the machinery factory.")
	var zhao_entry: Dictionary
	for item in game.npc_data:
		if item.node.name == "赵师傅":
			zhao_entry = item
	assert(zhao_entry.size() > 0 and _has_visible_npc(game, "赵师傅"), "Zhao master should appear in the factory during his shift.")
	game._talk_to_npc(zhao_entry)
	assert(game.dialogue_text.text.contains("我姓赵"), "Zhao master should have his own dialogue.")
	assert(game.story_stage == 4, "Meeting Zhao master should complete the opening chapter introduction chain.")
	var puzzle_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action) == "跟赵师傅学检修":
			puzzle_button = action
	assert(puzzle_button != null, "Zhao master should offer a mechanical repair puzzle.")
	var repair_cash_before: float = game.cash
	var repair_energy_before: int = game.energy
	puzzle_button.emit_signal("pressed")
	_choose_repair_option(game, "拆下旧件")
	assert(game.dialogue_text.text.contains("顺序不对"), "An unsafe repair order should explain the mistake.")
	assert(game.repair_puzzle_day != game.day, "A failed attempt should not consume the daily puzzle.")
	game.dialogue_panel.visible = false
	game._talk_to_npc(zhao_entry)
	var retry_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action) == "跟赵师傅学检修":
			retry_button = action
	assert(retry_button != null, "A failed repair attempt should allow another try.")
	retry_button.emit_signal("pressed")
	_choose_repair_option(game, "先断电")
	_choose_repair_option(game, "拆下旧件")
	_choose_repair_option(game, "装上新件")
	assert(game.repair_puzzle_day == game.day, "Completing the repair sequence should use the daily puzzle.")
	assert(game.zhao_repair_learned and game.story_stage == 5, "Learning the repair sequence should complete the opening chapter introduction.")
	assert(is_equal_approx(game.cash, repair_cash_before + 1.50), "A correct repair sequence should earn the listed wage.")
	assert(game.energy == repair_energy_before - 8, "The repair puzzle should consume a little energy.")
	assert(game.memories.has("跟赵师傅学会了机器检修的基本顺序"), "Completing the repair puzzle should create a memory.")
	game.dialogue_panel.visible = false
	game._talk_to_npc(zhao_entry)
	var replay_puzzle_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action) == "跟赵师傅学检修":
			replay_puzzle_button = action
	assert(replay_puzzle_button == null, "The repair puzzle should be limited to once per day.")
	var factory_button: Button
	for action in game.dialogue_actions.get_children():
		if action is Button and _action_caption(action).begins_with("整理工具"):
			factory_button = action
	assert(factory_button != null, "The factory should offer a daily paid work activity.")
	var factory_cash_before: float = game.cash
	var factory_energy_before: int = game.energy
	factory_button.emit_signal("pressed")
	assert(is_equal_approx(game.cash, factory_cash_before + 2.00), "Factory work should pay the listed wage.")
	assert(game.energy == factory_energy_before - 20, "Factory work should consume energy.")
	assert(game.factory_work_day == game.day, "Factory work should be limited to once per day.")
	assert(game.memories.has("初次认识：赵师傅"), "Meeting Zhao master should be recorded in the memory album.")
	game._apply_location("street", true)
	assert(game.current_location == "street", "The player should be able to return to the old street.")
	assert(game.foreground_layers.visible, "Street foreground overlays should return with the old-street scene.")
	assert(_has_visible_npc(game, "王大爷") and _has_visible_npc(game, "邮递员"), "Street residents should return to their scheduled old-street positions.")
	assert(game.background_sprite.texture.resource_path.ends_with("reference-scene-live.jpg"), "Returning should restore the old-street background.")
	assert(game.fishing_system.is_valid(), "The integrated fishing catalog should load in the live game.")
	game._show_fishing_menu("西岸钓鱼点")
	assert(game.dialogue_text.text.contains("钓鱼熟练度"), "The riverside fishing interaction should expose its skill and catch status.")
	var fishing_action_found := false
	for action in game.dialogue_actions.get_children():
		if action is Button and action.text == "抛竿试试":
			fishing_action_found = true
	assert(fishing_action_found, "The fishing menu should provide a cast action.")
	game.met_npcs.append("zhao")
	game.relationships["zhao"] = {"familiarity":12,"trust":8,"closeness":12,"respect":3,"last_talk_day":game.day,"last_gift_day":0}
	game._show_relationships()
	assert(game.dialogue_text.text.contains("赵师傅"), "The relationship journal should list every resident, including Zhao.")
	assert(game.dialogue_text.text.contains("亲近 12/25"), "The relationship journal should show progress toward the next personal memory.")
	assert(game.dialogue_text.text.contains("赵师傅的钢尺"), "The relationship journal should list each resident keepsake.")
	game.fishing_skill = 2
	game.fish_caught_total = 6
	saved_position = game.player.position
	game._save_game()
	var save_probe := ConfigFile.new()
	assert(save_probe.load("user://qinghe_rebuild_save.cfg") == OK, "Versioned save file should be readable.")
	assert(int(save_probe.get_value("meta", "schema_version", 0)) == 2, "Save file should carry the current schema version.")

	var day_before_rollover: int = game.day
	game.minutes = 23 * 60 + 30
	game.shop_stock["白菜"] = 0
	game._advance_time(60)
	assert(game.day == day_before_rollover + 1, "Passing midnight should advance the calendar day.")
	assert(game.minutes == 6 * 60 + 30, "The new day should resume at 06:30 after the overnight skip.")
	assert(int(game.shop_stock["白菜"]) == 10, "The supply coop should restock at the start of a new day.")
	assert(game.memories.has("第%d天的清河清晨" % game.day), "A new morning should be recorded in the memory album.")
	game._load_game()
	assert(game.day == day_before_rollover, "Loading should restore the saved day after a simulated rollover.")
	assert(game.calendar_year == 1982 and game.calendar_month == 3 and game.calendar_day == 1, "Save/load should restore the 1982 calendar date.")
	assert(game.factory_work_day == game.day, "Save/load should preserve the daily factory work limit.")
	assert(game.repair_puzzle_day == game.day, "Save/load should preserve the daily repair puzzle limit.")
	assert(game.story_stage == 5, "Save/load should preserve the completed opening chapter introduction.")
	assert(game.zhao_repair_learned, "Save/load should preserve the factory repair skill milestone.")
	assert(game.fishing_skill == 2 and game.fish_caught_total == 6, "Save/load should preserve fishing skill progression.")
	assert(game.current_location == "street", "Save/load should restore the saved location.")
	assert(game.memories.has("在家蒸了一笼窝头（第1天）"), "Save/load should preserve cooking memories.")
	assert(game.memories.has("吃了一张热乎鸡蛋饼"), "Save/load should preserve cooked-food memories.")

	game.set_process(false)
	game.queue_free()
	var resumed_game = MainScript.new()
	root.add_child(resumed_game)
	resumed_game.set_process(false)
	resumed_game.set_physics_process(false)
	resumed_game.player.set_physics_process(false)
	await process_frame
	assert(not resumed_game.dialogue_text.text.contains("1982年·清河"), "A resumed game should not replay the arrival prologue.")
	assert(resumed_game.player.position == saved_position, "A fresh game instance should resume at the saved position.")
	assert(resumed_game.met_npcs.has("wang"), "A fresh game instance should restore known neighbors.")
	assert(int(resumed_game.shop_stock["白菜"]) == 9, "A fresh game instance should restore shop stock.")
	assert(int(resumed_game.relationships["wang"]["closeness"]) == 4, "A fresh game instance should restore relationship dimensions.")
	assert(resumed_game.story_stage == 5, "A fresh game instance should resume the completed opening chapter introduction.")
	assert(resumed_game.zhao_repair_learned, "A fresh game instance should restore the factory repair skill milestone.")
	assert(resumed_game.fishing_skill == 2 and resumed_game.fish_caught_total == 6, "A fresh game instance should restore fishing progression.")
	assert(resumed_game.daily_work_day == resumed_game.day, "A fresh game instance should restore the daily work limit.")
	assert(resumed_game.factory_work_day == resumed_game.day, "A fresh game instance should restore the daily factory work limit.")
	assert(resumed_game.repair_puzzle_day == resumed_game.day, "A fresh game instance should restore the daily repair puzzle limit.")
	assert(resumed_game.met_npcs.has("zhao"), "A fresh game instance should restore the relationship with Zhao master.")
	assert(resumed_game.current_location == "street", "A fresh game instance should restore the saved location.")
	assert(resumed_game.calendar_year == 1982 and resumed_game.calendar_month == 3 and resumed_game.calendar_day == 1, "A fresh game instance should restore the calendar date.")
	assert(resumed_game.memories.has("在家蒸了一笼窝头（第1天）"), "A fresh game instance should restore cooking memories.")
	assert(resumed_game.memories.has("吃了一张热乎鸡蛋饼"), "A fresh game instance should restore cooked-food memories.")
	assert(resumed_game.ring_toss_day == resumed_game.day, "A fresh game instance should restore the daily ring-toss limit.")
	print("Fresh-instance resume checks passed.")

	print("Rebuild runtime interaction and save tests passed.")
	resumed_game.queue_free()
	quit(0)

func _action_caption(button: Button) -> String:
	return button.tooltip_text if not button.tooltip_text.is_empty() else button.text

func _play_ring_toss_round(game, power: float) -> void:
	var slider: HSlider
	var throw_button: Button
	for child in game.dialogue_actions.get_children():
		if child is HSlider:
			slider = child
		elif child is Button and _action_caption(child) == "投掷":
			throw_button = child
	assert(slider != null and throw_button != null, "Each ring-toss round should present a power control and throw action.")
	slider.value = power
	throw_button.emit_signal("pressed")

func _has_visible_npc(game, npc_name: String) -> bool:
	for item in game.npc_data:
		var body: CharacterBody2D = item.node
		if body.name == npc_name:
			return body.visible
	return false

func _choose_repair_option(game, option: String) -> void:
	var option_button: Button
	for child in game.dialogue_actions.get_children():
		if child is Button and _action_caption(child) == option:
			option_button = child
	assert(option_button != null, "The repair puzzle should offer the expected next operation.")
	option_button.emit_signal("pressed")
