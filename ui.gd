extends CanvasLayer

const MAX_LIVES = 10
const VIEW = 5        # tiles each side: 5 gives an 11 x 11 minimap
const CELL = 14       # minimap tile size in pixels
const SEE_FAR = 10.0  # how far you can see (smaller = thicker fog)
const SAVE_PATH = "user://save.json"

const GOLD = Color(0.95, 0.75, 0.35)
const BRONZE = Color(0.55, 0.38, 0.18)
const STONE = Color(0.13, 0.11, 0.1, 0.95)

@onready var player = $"../Player"
@onready var dungeon = $"../Dungeon"
@onready var game = $"../Game"

var lives = MAX_LIVES
var playing = false
var lives_label = Label.new()
var minimap = Control.new()
var menu = ColorRect.new()
var box = VBoxContainer.new()
var save_timer = Timer.new()
var style = Theme.new()

func _ready():
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS  # works while paused
	player.music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_fog()
	make_style()

	add_child(lives_label)
	make_plaque(lives_label, Vector2(20, 85))
	make_plaque(game.label, Vector2(20, 20))
	update_lives()

	add_child(minimap)
	minimap.draw.connect(draw_map)

	add_child(menu)
	menu.theme = style
	menu.color = Color(0.03, 0.02, 0.02, 0.92)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Stone wall background
	if ResourceLoader.exists("res://assets/wall.jpg"):
		var picture = TextureRect.new()
		picture.texture = load("res://assets/wall.jpg")
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_TILE
		picture.modulate = Color(0.4, 0.4, 0.4)  # darken it
		menu.add_child(picture)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center = CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	center.add_child(panel)
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	# Autosave every 5 seconds
	add_child(save_timer)
	save_timer.process_mode = Node.PROCESS_MODE_PAUSABLE
	save_timer.timeout.connect(save_game)
	save_timer.start(5)

	player.died.connect(lose_life)
	game.exit_area.body_entered.connect(check_win)
	start_menu()

# ---------- Look ----------

func stone_box(fill, border, margin):
	var s = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(4)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0, 0, 0, 0.6)
	s.shadow_size = 8
	return s

func make_style():
	if ResourceLoader.exists("res://assets/font.ttf"):
		style.default_font = load("res://assets/font.ttf")
	style.set_color("font_color", "Label", GOLD)
	style.set_color("font_outline_color", "Label", Color.BLACK)
	style.set_constant("outline_size", "Label", 6)
	style.set_stylebox("panel", "PanelContainer", stone_box(STONE, BRONZE, 36))
	style.set_stylebox("normal", "Button", stone_box(Color(0.22, 0.18, 0.15), BRONZE, 10))
	style.set_stylebox("hover", "Button", stone_box(Color(0.35, 0.22, 0.12), GOLD, 10))
	style.set_stylebox("pressed", "Button", stone_box(Color(0.1, 0.07, 0.05), GOLD, 10))
	style.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	style.set_color("font_color", "Button", GOLD)
	style.set_color("font_hover_color", "Button", Color(1, 0.92, 0.7))
	style.set_font_size("font_size", "Button", 24)

func make_plaque(label, pos):
	label.theme = style
	label.position = pos
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_stylebox_override("normal", stone_box(STONE, BRONZE, 10))

# ---------- Fog ----------

func add_fog():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color.BLACK
	env.fog_depth_begin = 2.0
	env.fog_depth_end = SEE_FAR
	var world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

# ---------- Menus ----------

func show_menu(title, buttons):
	get_tree().paused = true
	playing = false
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

	var heading = Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	box.add_child(heading)
	box.add_child(HSeparator.new())

	for text in buttons:
		var button = Button.new()
		button.text = text
		button.custom_minimum_size = Vector2(300, 54)
		button.pressed.connect(buttons[text])
		box.add_child(button)
	menu.show()

func start_menu():
	var buttons = {}
	if FileAccess.file_exists(SAVE_PATH):
		buttons["Continue"] = load_game
	buttons["New Game"] = new_game
	buttons["Quit"] = get_tree().quit
	show_menu("DIAMOND DUNGEON", buttons)

func resume():
	menu.hide()
	playing = true
	get_tree().paused = false

func new_game():
	delete_save()
	resume()

func main_menu():
	get_tree().paused = false
	get_tree().reload_current_scene()

func save_and_leave():
	save_game()
	main_menu()

func _input(event):
	if event.is_action_pressed("ui_cancel") and playing:
		save_game()
		show_menu("PAUSED", {"Resume": resume, "Main Menu": save_and_leave})

# ---------- Lives and winning ----------

func update_lives():
	lives_label.text = "Lives: %d" % lives

func lose_life():
	lives -= 1
	update_lives()
	if lives <= 0:
		delete_save()
		show_menu("GAME OVER", {"Main Menu": main_menu})

func check_win(b):
	if b == player and game.collected == game.TOTAL:
		delete_save()
		show_menu("YOU ESCAPED!", {"Main Menu": main_menu})

# ---------- Saving ----------

func save_game():
	if lives <= 0 or not player.is_on_floor():
		return  # don't save mid-fall
	var gems = []
	for d in game.diamonds:
		gems.append([d.position.x, d.position.y, d.position.z])
	var data = {
		"pos": [player.position.x, player.position.y, player.position.z],
		"turn": player.rotation.y,
		"lives": lives,
		"gems": gems,
	}
	FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_string(JSON.stringify(data))

func load_game():
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data == null:
		new_game()
		return
	player.position = to_vector(data["pos"])
	player.rotation.y = data["turn"]
	lives = int(data["lives"])

	# Put the remaining diamonds back and remove the collected ones
	while game.diamonds.size() > data["gems"].size():
		game.diamonds.pop_back().queue_free()
	for i in game.diamonds.size():
		game.diamonds[i].position = to_vector(data["gems"][i])
	game.collected = game.TOTAL - game.diamonds.size()
	if game.collected == game.TOTAL:
		game.exit_mesh.material = game.glow(Color.GREEN)
	game.update_label()
	update_lives()
	resume()

func to_vector(a):
	return Vector3(a[0], a[1], a[2])

func delete_save():
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)

# ---------- Minimap ----------

func _process(_delta):
	var size = (VIEW * 2 + 1) * CELL
	minimap.position = Vector2(get_viewport().get_visible_rect().size.x - size - 28, 28)
	minimap.queue_redraw()

func draw_map():
	var level = clamp(int(round((player.position.y - 1) / dungeon.H)), 0, dungeon.levels.size() - 1)
	var px = int(round(player.position.x / dungeon.TILE))
	var pz = int(round(player.position.z / dungeon.TILE))
	var size = (VIEW * 2 + 1) * CELL
	var colors = {"#": Color(0.4, 0.29, 0.18), "L": Color.ORANGE_RED, "S": Color.GRAY,
		"O": Color.BLACK, "H": Color.YELLOW}

	# Frame
	minimap.draw_rect(Rect2(-8, -8, size + 16, size + 16), BRONZE)
	minimap.draw_rect(Rect2(-4, -4, size + 8, size + 8), STONE)

	for dz in range(-VIEW, VIEW + 1):
		for dx in range(-VIEW, VIEW + 1):
			var c = dungeon.tile_at(dungeon.levels[level], px + dx, pz + dz)
			var spot = Vector2(dx + VIEW, dz + VIEW) * CELL
			minimap.draw_rect(Rect2(spot, Vector2(CELL, CELL)), colors.get(c, Color(0.2, 0.18, 0.16)))

	for d in game.diamonds:
		draw_dot(d.position, level, Color.CYAN)
	draw_dot(game.exit_area.position, level, Color.GREEN if game.collected == game.TOTAL else Color.RED)
	if is_instance_valid(game.portal):
		draw_dot(game.portal.position, level, Color.PURPLE)

	# You, with a line showing where you're facing
	var middle = Vector2.ONE * (VIEW + 0.5) * CELL
	var forward = -player.transform.basis.z
	minimap.draw_circle(middle, 5, GOLD)
	minimap.draw_line(middle, middle + Vector2(forward.x, forward.z) * 14, GOLD, 3)

func draw_dot(pos, level, color):
	if int(round(pos.y / dungeon.H)) != level:
		return
	var offset = Vector2(pos.x - player.position.x, pos.z - player.position.z) / dungeon.TILE
	if abs(offset.x) <= VIEW and abs(offset.y) <= VIEW:
		minimap.draw_circle((offset + Vector2.ONE * (VIEW + 0.5)) * CELL, 4, color)
