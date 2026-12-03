extends CharacterBody2D
class_name RebuildPlayer

@export var speed: float = 178.0
var virtual_input: Vector2 = Vector2.ZERO
var facing: String = "down"
var sprite: AnimatedSprite2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 3
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 10.0
	capsule.height = 30.0
	shape.shape = capsule
	shape.position = Vector2(0, -15)
	add_child(shape)
	sprite = AnimatedSprite2D.new()
	sprite.name = "Character"
	sprite.position = Vector2(0, -55)
	sprite.scale = Vector2(0.25, 0.25)
	sprite.sprite_frames = _make_frames(load("res://assets/migration/walk-player.png"), Vector2i(376, 444))
	add_child(sprite)
	sprite.play("idle_down")

func set_virtual_input(value: Vector2) -> void:
	virtual_input = value.limit_length(1.0)

func _physics_process(_delta: float) -> void:
	var keyboard := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := keyboard if keyboard.length() > 0.05 else virtual_input
	velocity = direction * speed
	move_and_slide()
	if direction.length() > 0.08:
		if absf(direction.x) > absf(direction.y):
			facing = "right" if direction.x > 0.0 else "left"
		else:
			facing = "down" if direction.y > 0.0 else "up"
		sprite.play("walk_" + facing)
	else:
		sprite.play("idle_" + facing)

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
