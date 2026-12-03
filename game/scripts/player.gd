extends CharacterBody2D
class_name RebuildPlayer

const STRIDE_SYNC = preload("res://scripts/stride_sync.gd")

@export var speed: float = 178.0
var virtual_input: Vector2 = Vector2.ZERO
var facing: String = "down"
var sprite: AnimatedSprite2D
var auto_route: Array[Vector2] = []
var stride_distance: float = 0.0

func _ready() -> void:
	# This is a top-down world: every contact is a blocking side, never a floor.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 1
	collision_mask = 3
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 10.0
	capsule.height = 30.0
	shape.shape = capsule
	shape.position = Vector2(0, -15)
	add_child(shape)
	var shadow := Polygon2D.new()
	shadow.name = "FootShadow"
	shadow.color = Color(0.10, 0.08, 0.06, 0.16)
	shadow.polygon = _ellipse_points(12.0, 4.0, 24)
	shadow.position = Vector2(0, 0)
	add_child(shadow)
	sprite = AnimatedSprite2D.new()
	sprite.name = "Character"
	sprite.position = Vector2(0, -55)
	sprite.scale = Vector2(0.25, 0.25)
	sprite.sprite_frames = _make_frames(load("res://assets/migration/walk-player.png"), Vector2i(376, 444))
	add_child(sprite)
	sprite.play("idle_down")

func set_virtual_input(value: Vector2) -> void:
	virtual_input = value.limit_length(1.0)
	if virtual_input.length() > 0.05:
		auto_route.clear()

func follow_route(points: Array[Vector2]) -> void:
	auto_route.clear()
	for point in points:
		auto_route.append(point)

func cancel_route() -> void:
	auto_route.clear()

func _physics_process(_delta: float) -> void:
	var keyboard := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var manual := keyboard if keyboard.length() > 0.05 else virtual_input
	var direction := manual
	if manual.length() <= 0.05 and not auto_route.is_empty():
		var delta_to_target: Vector2 = auto_route[0] - global_position
		if delta_to_target.length() <= 13.0:
			auto_route.pop_front()
			if not auto_route.is_empty():
				delta_to_target = auto_route[0] - global_position
		direction = delta_to_target.normalized() if not auto_route.is_empty() else Vector2.ZERO
	velocity = direction * speed
	var position_before := global_position
	move_and_slide()
	var travelled := global_position.distance_to(position_before)
	if direction.length() > 0.08:
		if absf(direction.x) > absf(direction.y):
			facing = "right" if direction.x > 0.0 else "left"
		else:
			facing = "down" if direction.y > 0.0 else "up"
		var walk_animation := "walk_" + facing
		if sprite.animation != walk_animation:
			sprite.animation = walk_animation
		# 只有真正移动时才推进帧；顶住障碍物时冻结当前脚步姿势。
		if travelled > 0.001:
			stride_distance += travelled
			sprite.frame = STRIDE_SYNC.frame_index(stride_distance, sprite.sprite_frames.get_frame_count(walk_animation))
		sprite.pause()
	else:
		stride_distance = 0.0
		var idle_animation := "idle_" + facing
		if sprite.animation != idle_animation:
			sprite.animation = idle_animation
		sprite.frame = 0
		sprite.stop()

func _make_frames(texture: Texture2D, cell: Vector2i) -> SpriteFrames:
	var result := SpriteFrames.new()
	var directions: Array[String] = ["down", "up", "right", "left"]
	for row in range(4):
		var walk_name: String = "walk_" + directions[row]
		result.add_animation(walk_name)
		result.set_animation_speed(walk_name, 9.0)
		result.set_animation_loop(walk_name, true)
		for col in range(1, 5):
			var frame := AtlasTexture.new()
			frame.atlas = texture
			frame.region = Rect2(Vector2i(col * cell.x, row * cell.y), cell)
			result.add_frame(walk_name, frame)
		var idle_name: String = "idle_" + directions[row]
		result.add_animation(idle_name)
		result.set_animation_speed(idle_name, 1.0)
		result.set_animation_loop(idle_name, true)
		var idle_frame := AtlasTexture.new()
		idle_frame.atlas = texture
		idle_frame.region = Rect2(Vector2i(0, row * cell.y), cell)
		result.add_frame(idle_name, idle_frame)
	return result

func _ellipse_points(radius_x: float, radius_y: float, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(segments):
		var angle := TAU * float(index) / float(segments)
		points.append(Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	return points
