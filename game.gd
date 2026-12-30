extends Node3D

const TILE = 2.0
const H = 4.0
const TOTAL = 10

# Portal timing in seconds (bigger = rarer)
const FIRST_PORTAL = 5
const PORTAL_MIN = 120
const PORTAL_MAX = 240

@onready var player = $"../Player"
@onready var dungeon = $"../Dungeon"

var spots = []      # safe, reachable tiles
var diamonds = []
var collected = 0
var exit_area
var exit_mesh
var portal
var portal_timer = Timer.new()
var label = Label.new()

func _ready():
	var edges = build_graph()
	var reverse = {}
	for a in edges:
		for b in edges[a]:
			if not reverse.has(b):
				reverse[b] = []
			reverse[b].append(a)

	# Only use places you can get to AND get back from
	var start = find_start()
	var there = search(start, edges)
	var back = search(start, reverse)
	for t in there:
		if back.has(t) and tile(t) == "." and there[t] > 5:
			spots.append(t)

	if spots.size() <= TOTAL:
		push_error("Not enough reachable floor in the map")
		return

	# Exit goes at the farthest spot
	var far = spots[0]
	for t in spots:
		if there[t] > there[far]:
			far = t
	spots.erase(far)
	exit_mesh = BoxMesh.new()
	exit_mesh.size = Vector3(1.2, 2.4, 0.3)
	exit_mesh.material = glow(Color.RED)
	exit_area = make_item(world(far), exit_mesh)
	exit_area.body_entered.connect(reach_exit)

	# Diamonds
	var gem = SphereMesh.new()
	gem.radius = 0.35
	gem.height = 0.9
	gem.radial_segments = 4
	gem.rings = 1
	gem.material = glow(Color.CYAN)
	spots.shuffle()
	for i in TOTAL:
		var d = make_item(world(spots[i]), gem)
		d.body_entered.connect(take_diamond.bind(d))
		diamonds.append(d)

	# Counter on screen
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(label)
	label.position = Vector2(20, 20)
	label.add_theme_font_size_override("font_size", 28)
	update_label()

	add_child(portal_timer)
	portal_timer.one_shot = true
	portal_timer.timeout.connect(spawn_portal)
	portal_timer.start(FIRST_PORTAL)

func _process(delta):
	for d in diamonds:
		d.rotate_y(delta * 2)

# ---------- Diamonds and exit ----------

func take_diamond(b, d):
	if b != player or not diamonds.has(d):
		return
	diamonds.erase(d)
	d.queue_free()
	collected += 1
	player.diamond_sound.play()
	if collected == TOTAL:
		exit_mesh.material = glow(Color.GREEN)
	update_label()

func update_label():
	label.text = "Diamonds: %d / %d" % [collected, TOTAL]
	if collected == TOTAL:
		label.text += "  Find the green exit!"

func reach_exit(b):
	if b == player and collected == TOTAL:
		label.text = "YOU ESCAPED!"
		get_tree().paused = true

# ---------- Portal ----------

func spawn_portal():
	portal_timer.start(randf_range(PORTAL_MIN, PORTAL_MAX))
	if portal:
		portal.queue_free()
		portal = null

	var nearby = spots.filter(func(t):
		var p = world(t)
		var dist = p.distance_to(player.position)
		return dist > 6 and dist < 16 and abs(p.y - player.position.y) < 2)
	if nearby.is_empty():
		portal_timer.start(10)  # no room here, try again soon
		return

	var quad = QuadMesh.new()
	quad.size = Vector2(1.6, 2.4)
	var mat = glow(Color.PURPLE)
	if ResourceLoader.exists("res://assets/portal.jpg"):
		mat = StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/portal.jpg")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y  # always faces you
	quad.material = mat

	portal = make_item(world(nearby.pick_random()), quad)
	portal.body_entered.connect(use_portal)
	player.portal_sound.play()

func use_portal(b):
	if b != player or portal == null:
		return

	# Target: nearest diamond, or the exit once you have all 10
	var target = exit_area.position
	var best = INF
	for d in diamonds:
		var dist = player.position.distance_to(d.position)
		if dist < best:
			best = dist
			target = d.position

	var now = player.position.distance_to(target)
	var lucky = randf() < 0.5
	var options = spots.filter(func(t):
		var dist = world(t).distance_to(target)
		if lucky:
			return dist < now * 0.5 and dist > TILE * 2
		return dist > now * 1.5)
	if options.is_empty():
		options = spots

	player.position = world(options.pick_random()) + Vector3(0, 1.2, 0)
	player.velocity = Vector3.ZERO
	portal.queue_free()
	portal = null

# ---------- Helpers ----------

func glow(color):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	return mat

func make_item(pos, mesh):
	var area = Area3D.new()
	var shape = CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.6
	shape.position.y = 1
	area.add_child(shape)
	var model = MeshInstance3D.new()
	model.mesh = mesh
	model.position.y = 1.2
	area.add_child(model)
	area.position = pos
	add_child(area)
	return area

# A tile is (x, level, z)
func world(t):
	return Vector3(t.x * TILE, t.y * H, t.z * TILE)

func tile(t):
	if t.y < 0 or t.y >= dungeon.levels.size():
		return "#"
	return dungeon.tile_at(dungeon.levels[t.y], t.x, t.z)

func walkable(t):
	return not ["#", "O", "L"].has(tile(t))

func find_start():
	for y in dungeon.levels.size():
		for z in dungeon.levels[y].size():
			var x = dungeon.levels[y][z].find("P")
			if x >= 0:
				return Vector3i(x, y, z)
	return Vector3i(1, 0, 1)

# Work out which tiles lead to which
func build_graph():
	var edges = {}
	var up = Vector3i(0, 1, 0)
	var stairs = {">": Vector3i(1, 0, 0), "<": Vector3i(-1, 0, 0), "^": Vector3i(0, 0, -1), "v": Vector3i(0, 0, 1)}
	for y in dungeon.levels.size():
		for z in dungeon.levels[y].size():
			for x in dungeon.levels[y][z].length():
				var a = Vector3i(x, y, z)
				if not walkable(a):
					continue
				var out = []
				var c = tile(a)
				for d in stairs.values():
					var b = a + d
					if walkable(b):
						out.append(b)
					elif tile(b) == "L" or tile(b) == "O":
						if walkable(b + d):  # jump across
							out.append(b + d)
						if tile(b) == "O" and walkable(b - up):  # drop down
							out.append(b - up)
				if c == "H" and walkable(a + up):
					out.append(a + up)
				if stairs.has(c) and tile(a + stairs[c]) != c and walkable(a + stairs[c] + up):
					out.append(a + stairs[c] + up)
				edges[a] = out
	return edges

func search(from, graph):
	var dist = {from: 0}
	var queue = [from]
	var i = 0
	while i < queue.size():
		var a = queue[i]
		i += 1
		for b in graph.get(a, []):
			if not dist.has(b):
				dist[b] = dist[a] + 1
				queue.append(b)
	return dist
