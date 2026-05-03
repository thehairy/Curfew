extends Node

# This allows us to drag and drop the NPC scene in the Inspector!
@export var npc_scene: PackedScene
@export var max_npcs: int = 15

func _ready():
	# Wait just a tiny bit for the world to load before spawning
	await get_tree().create_timer(1.0).timeout
	
	for i in range(max_npcs):
		spawn_npc()
		await get_tree().create_timer(0.1).timeout

func spawn_npc():
	var new_npc = npc_scene.instantiate()
	add_child(new_npc)

	# 1. Pick a completely random "wild guess" coordinate
	var random_x = randf_range(-25.0, 25.0) 
	var random_z = randf_range(-25.0, 25.0)
	var wild_guess = Vector3(random_x, 0, random_z)

	# 2. Ask the NEW NPC for the active Navigation Map
	var nav_map = new_npc.get_world_3d().navigation_map
	
	# 3. Ask Godot to find the closest ACTUAL walkable spot on the NavMesh
	var safe_position = NavigationServer3D.map_get_closest_point(nav_map, wild_guess)
	print(wild_guess)
	print(safe_position)

	# 4. Set their position to the safe spot, and bump them up slightly so they drop to the floor
	new_npc.global_position = safe_position
