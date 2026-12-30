extends CharacterBody3D

const SPEED = 5.0
const TURN_SPEED = 2.5
const LOOK_SPEED = 1.5
const JUMP_SPEED = 6.0
const GRAVITY = 9.8
const CLIMB_SPEED = 3.0

signal died  # ui.gd uses this to take away a life

var start_position
var ladders: int = 0  # how many ladders we are touching

# Sounds (number = volume, lower is quieter)
var music = make_sound("track", -6)
var walk_sound = make_sound("walk", 2)
var diamond_sound = make_sound("diamond", 0)
var scare_sound = make_sound("scare", 0)
var portal_sound = make_sound("portal", 0)
var scare_timer = Timer.new()

@onready var camera = $Camera3D

func _ready():
	start_position = position
	floor_snap_length = 0.5

	loop_sound(music)
	loop_sound(walk_sound)
	music.play()

	# Jump scares at random times
	add_child(scare_timer)
	scare_timer.one_shot = true
	scare_timer.timeout.connect(play_scare)
	scare_timer.start(randf_range(30, 90))

func make_sound(file_name, volume):
	var sound = AudioStreamPlayer.new()
	var path = "res://assets/" + file_name + ".mp3"
	if ResourceLoader.exists(path):
		sound.stream = load(path)
	sound.volume_db = volume
	add_child(sound)
	return sound

func loop_sound(sound):
	if sound.stream:
		sound.stream.loop = true

func play_scare():
	scare_sound.play()
	scare_timer.start(randf_range(30, 90))  # seconds until the next one

func respawn():
	position = start_position
	velocity = Vector3.ZERO
	died.emit()

func _physics_process(delta):
	var input = Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		input.z -= 1
	if Input.is_physical_key_pressed(KEY_S):
		input.z += 1
	if Input.is_physical_key_pressed(KEY_A):
		input.x -= 1
	if Input.is_physical_key_pressed(KEY_D):
		input.x += 1

	if ladders > 0:
		velocity.y = -input.z * CLIMB_SPEED
	elif not is_on_floor():
		var pull = GRAVITY * 2.0
		if velocity.y < 0:
			pull = GRAVITY * 3.0
		velocity.y -= pull * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = JUMP_SPEED

	rotate_y(Input.get_axis("ui_right", "ui_left") * TURN_SPEED * delta)
	camera.rotation.x += Input.get_axis("ui_down", "ui_up") * LOOK_SPEED * delta
	camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-80), deg_to_rad(80))

	var direction = transform.basis * input.normalized()
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED

	move_and_slide()

	# Footsteps
	var walking = is_on_floor() and input != Vector3.ZERO
	if walking and not walk_sound.playing:
		walk_sound.play()
	elif not walking and walk_sound.playing:
		walk_sound.stop()

	if position.y < -10:
		respawn()
