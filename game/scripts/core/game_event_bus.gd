extends Node
class_name GameEventBus
## 全局领域事件总线。系统只发布事实，不直接依赖 UI 或其他系统。

signal day_started(absolute_day: int, season: String)
signal day_ended(absolute_day: int)
signal time_changed(minutes_of_day: int)
signal location_will_change(from_id: String, to_id: String)
signal location_changed(location_id: String, spawn_id: String)
signal npc_interacted(npc_id: String, interaction_id: String)
signal relationship_changed(npc_id: String, old_value: int, new_value: int)
signal inventory_changed(item_id: String, delta: int, new_count: int)
signal quest_state_changed(quest_id: String, new_state: String)
signal world_event_started(event_id: String)
signal world_event_finished(event_id: String, outcome: String)
signal save_completed(slot_id: String)
signal save_failed(slot_id: String, reason: String)
