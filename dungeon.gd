extends Node3D

const TILE = 2.0
const H = 4.0  # height of one level
const KEEP_ONE_IN = 4  # higher number = fewer pitfalls

const WALL_COLOR = Color(0.5, 0.35, 0.25)
const FLOOR_COLOR = Color(0.25, 0.25, 0.28)
const LAVA_COLOR = Color(1, 0.3, 0)
const WOOD_COLOR = Color(0.8, 0.6, 0.2)
const STONE_COLOR = Color(0.6, 0.5, 0.35)
const METAL_COLOR = Color(0.6, 0.6, 0.65)

const TEXTURES = {
	WALL_COLOR: "res://assets/wall.jpg",
	FLOOR_COLOR: "res://assets/floor.jpg",
	LAVA_COLOR: "res://assets/lava.jpg",
	WOOD_COLOR: "res://assets/wood.jpg",
	STONE_COLOR: "res://assets/stone.jpg",
	METAL_COLOR: "res://assets/metal.jpg",
}

@onready var player = $"../Player"
var body = StaticBody3D.new()
var meshes = {}
var spike_mesh
var levels = [[]]  # the map, also used by game.gd

func _ready():
	add_child(body)

	# Read the floors
	for line in FileAccess.get_file_as_string("res://map.txt").split("\n"):
		line = line.strip_edges()
		if line.begins_with("UPPER") or line == "---":
			levels.append([])
		elif line.begins_with("#"):
			levels[-1].append(line)

	clean_map()

	for level in levels.size():
		var map = levels[level]
		for z in map.size():
			for x in map[z].length():
				build_tile(map, x, z, level)

# ---------- Fixing the map ----------

func clean_map():
	for level in levels.size():
		var map = levels[level]
		for z in map.size():
			for x in map[z].length():
				var c = map[z][x]
				# Always open the space above ladders and stairs
				if level > 0 and ["H", ">", "<", "^", "v"].has(tile_at(levels[level - 1], x, z)):
					set_tile(map, x, z, "O")
				elif c == "O" or c == "L":
					var crowded = false
					for n in [tile_at(map, x + 1, z), tile_at(map, x - 1, z), tile_at(map, x, z + 1), tile_at(map, x, z - 1)]:
						if n == "O" or n == "L":
							crowded = true
					var extra = c == "O" and (x * 7 + z * 13) % KEEP_ONE_IN != 0
					if crowded or extra:
						set_tile(map, x, z, ".")

func tile_at(map, x, z):
	if z < 0 or z >= map.size() or x < 0 or x >= map[z].length():
		return "#"
	return map[z][x]

func set_tile(map, x, z, c):
	map[z] = map[z].substr(0, x) + c + map[z].substr(x + 1)

# ---------- Building the dungeon ----------

func build_tile(map, x, z, level):
	var c = map[z][x]
	var pos = Vector3(x * TILE, level * H, z * TILE)

	if c == "#":
		add_block(pos + Vector3(0, H / 2, 0), Vector3(TILE, H, TILE), WALL_COLOR)
	elif c == "L":
		add_block(pos + Vector3(0, -0.75, 0), Vector3(TILE, 0.3, TILE), LAVA_COLOR, false)
		add_danger(pos + Vector3(0, -0.7, 0), Vector3(TILE, 0.4, TILE))
	elif c == "H":
		if level == 0:
			add_floor(pos)
		add_ladder(pos)
	elif [">", "<", "^", "v"].has(c):
		add_floor(pos)
		add_stair(map, x, z, pos, c)
	elif c != "O":
		add_floor(pos)
		if c == "S":
			add_spikes(pos)
		if c == "P":
			player.position = pos + Vector3(0, 1.5, 0)
			player.start_position = player.position

func add_floor(pos):
	add_block(pos + Vector3(0, -0.25, 0), Vector3(TILE, 0.5, TILE), FLOOR_COLOR)

func get_material(color):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color

	var path = TEXTURES.get(color, "")
	if path != "" and ResourceLoader.exists(path):
		mat.albedo_color = Color.WHITE  # don't tint the texture
		mat.albedo_texture = load(path)
		mat.uv1_triplanar = true  # stops stretching
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3(0.5, 0.5, 0.5)

	if color == LAVA_COLOR:  # make lava glow
		mat.emission_enabled = true
		mat.emission = LAVA_COLOR
		mat.emission_energy_multiplier = 0.5
	return mat

func add_block(pos, size, color, solid = true):
	# Reuse identical meshes so big maps run faster
	var key = str(size) + str(color)
	if not meshes.has(key):
		var m = BoxMesh.new()
		m.size = size
		m.material = get_material(color)
		meshes[key] = m

	var mesh = MeshInstance3D.new()
	mesh.mesh = meshes[key]
	mesh.position = pos
	add_child(mesh)

	if solid:
		var col = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = size
		col.shape = shape
		col.position = pos
		body.add_child(col)

# An invisible zone that notices when something enters it
func add_area(pos, size):
	var area = Area3D.new()
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	area.add_child(col)
	area.position = pos
	add_child(area)
	return area

func add_danger(pos, size):
	var area = add_area(pos, size)
	area.body_entered.connect(func(b):
		if b == player:
			player.respawn())

func add_spikes(pos):
	if spike_mesh == null:  # make the cone only once
		spike_mesh = CylinderMesh.new()
		spike_mesh.top_radius = 0.0
		spike_mesh.bottom_radius = 0.2
		spike_mesh.height = 0.4
		spike_mesh.material = get_material(METAL_COLOR)
	for dx in [-0.4, 0.4]:
		for dz in [-0.4, 0.4]:
			var spike = MeshInstance3D.new()
			spike.mesh = spike_mesh
			spike.position = pos + Vector3(dx, 0.2, dz)
			add_child(spike)
	add_danger(pos + Vector3(0, 0.2, 0), Vector3(0.8, 0.4, 0.8))

func add_ladder(pos):
	for side in [-0.5, 0.5]:
		add_block(pos + Vector3(side, H / 2, 0), Vector3(0.1, H, 0.1), WOOD_COLOR, false)
	for i in range(1, 9):
		add_block(pos + Vector3(0, i * 0.5, 0), Vector3(1, 0.08, 0.08), WOOD_COLOR, false)

	var area = add_area(pos + Vector3(0, (H + 0.5) / 2, 0), Vector3(1.2, H + 0.5, 1.2))
	area.body_entered.connect(func(b):
		if b == player:
			player.ladders += 1)
	area.body_exited.connect(func(b):
		if b == player:
			player.ladders -= 1)

# Three stair symbols in a row make one ramp up to the next level
func add_stair(map, x, z, pos, c):
	var dirs = {">": Vector2i(1, 0), "<": Vector2i(-1, 0), "^": Vector2i(0, -1), "v": Vector2i(0, 1)}
	var yaws = {">": 0.0, "<": PI, "^": PI / 2, "v": -PI / 2}
	var d = dirs[c]

	# How many of the same symbol are behind this one?
	var step = 0
	while tile_at(map, x - d.x * (step + 1), z - d.y * (step + 1)) == c:
		step += 1

	var rise = H / 3
	var angle = atan(rise / TILE)
	var size = Vector3(sqrt(TILE * TILE + rise * rise), 0.3, TILE)
	var center = pos + Vector3(0, step * rise + rise / 2 - 0.15 / cos(angle), 0)

	add_block(center, size, STONE_COLOR)
	var mesh = get_child(get_child_count() - 1)
	var col = body.get_child(body.get_child_count() - 1)
	mesh.rotation = Vector3(0, yaws[c], angle)
	col.rotation = mesh.rotation
