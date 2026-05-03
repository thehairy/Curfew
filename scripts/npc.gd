extends CharacterBody3D

@onready var nav_agent: NavigationAgent3D = $NavAgent
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var punk: Node3D = $Punk

# --- NPC Identity ---
var npc_name: String
var age: int
var criminal_record: PackedStringArray = []
var is_wanted: bool = false

# --- Psychological Traits ---
var police_affinity: float # 0.0 (hates police) to 1.0 (loves police)
var courage: float         # 0.0 (coward) to 1.0 (brave)

# --- AI & Movement ---
enum State { IDLE, WANDER, FLEE, ATTACK, INTERACT }
var current_state = State.IDLE
var state_timer: float = 0.0
var move_dir: Vector3 = Vector3.ZERO

const WALK_SPEED = 2.0
const RUN_SPEED = 4.5
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var player: Node3D = null

func _ready():
	# Ensure random numbers are truly random every time you play
	randomize() 
	generate_background()
	print_npc_info()
	
	player = get_tree().get_first_node_in_group("police")

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta

	var dist_to_player = 100.0
	if player:
		dist_to_player = global_position.distance_to(player.global_position)

	state_timer -= delta

	match current_state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0, WALK_SPEED)
			velocity.z = move_toward(velocity.z, 0, WALK_SPEED)
			
			if state_timer <= 0:
				current_state = State.WANDER
				state_timer = randf_range(2.0, 5.0)
				
				# Pick a random point 10 meters away and tell the NavAgent to find a path to it
				var random_target = global_position + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10))
				nav_agent.target_position = random_target
				
			check_police_reaction(dist_to_player)

		State.WANDER:
			_navigate_to_target(WALK_SPEED, delta)
			
			if state_timer <= 0 or nav_agent.is_navigation_finished():
				current_state = State.IDLE
				state_timer = randf_range(1.0, 4.0)
				
			check_police_reaction(dist_to_player)

		State.FLEE:
			if player:
				# Calculate a point far away from the player and pathfind to it
				var run_dir = (global_position - player.global_position).normalized()
				# The NavAgent will automatically clamp this to the edge of the blue NavMesh!
				nav_agent.target_position = global_position + (run_dir * 15.0) 
				
			_navigate_to_target(RUN_SPEED, delta)
			
			if dist_to_player > 15.0:
				current_state = State.IDLE

		State.ATTACK:
			if player:
				nav_agent.target_position = player.global_position
				_navigate_to_target(RUN_SPEED, delta)
				
				if dist_to_player < 1.5:
					pass # TODO combat logic
					
			if dist_to_player > 20.0:
				current_state = State.IDLE

		State.INTERACT:
			velocity.x = move_toward(velocity.x, 0, WALK_SPEED)
			velocity.z = move_toward(velocity.z, 0, WALK_SPEED)
			
			if player:
				var look_dir = (player.global_position - global_position).normalized()
				_smooth_rotate(look_dir, delta)

	var current_speed = Vector2(velocity.x, velocity.z).length() / RUN_SPEED
	animation_tree.set("parameters/blend_position", current_speed)
	move_and_slide()

func _navigate_to_target(speed: float, delta: float):
	if nav_agent.is_navigation_finished():
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
		return

	# Get the next point on the smart path
	var next_path_position = nav_agent.get_next_path_position()
	
	# Calculate direction to that specific point
	move_dir = (next_path_position - global_position).normalized()
	move_dir.y = 0 # Prevent them from looking/flying up or down
	
	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed
	
	_smooth_rotate(move_dir, delta)

# --- Helper Functions ---
func check_police_reaction(dist: float):
	if dist < 8.0:
		# If they hate you and are brave, they fight!
		if police_affinity < 0.2 and courage > 0.7:
			current_state = State.ATTACK
			print(npc_name + " is attacking the police!")
		# If they are wanted OR just dislike you, they run!
		elif is_wanted or police_affinity < 0.3:
			current_state = State.FLEE
			print(npc_name + " is fleeing the scene!")

func _smooth_rotate(direction: Vector3, delta: float):
	if direction.length_squared() > 0.01:
		var target_angle = atan2(direction.x, direction.z)
		punk.global_rotation.y = lerp_angle(punk.global_rotation.y, target_angle, delta * 10.0)

func generate_background():
	# 1. Generate Name and Age
	var first_names = ["Alex", "Sam", "Jordan", "Taylor", "Casey", "Morgan", "Riley", "Jamie", "Marcus", "Elena"]
	var last_names = ["Smith", "Doe", "Johnson", "Brown", "Miller", "Davis", "Garcia", "Rodriguez", "Chen", "Kowalski"]
	
	npc_name = first_names.pick_random() + " " + last_names.pick_random()
	age = randi_range(18, 65)
	
	# 2. Generate Personality
	police_affinity = randf() # Returns a random float between 0.0 and 1.0
	courage = randf()
	
	# 3. Generate Criminal Record
	var possible_crimes = ["Jaywalking", "Shoplifting", "Vandalism", "Grand Theft Auto", "Arson", "Public Intoxication"]
	
	# 30% chance this NPC has committed crimes in the past
	if randf() < 0.3:
		var num_crimes = randi_range(1, 3)
		for i in range(num_crimes):
			criminal_record.append(possible_crimes.pick_random())
		
		# If they have a record, there's a 40% chance they are CURRENTLY wanted
		if randf() < 0.4:
			is_wanted = true
			# Wanted criminals naturally dislike the police more!
			police_affinity = clamp(police_affinity - 0.4, 0.0, 1.0)

# --- INTERACTION FUNCTIONS ---
func can_interact() -> bool:
	# Only allow interaction if they aren't running away or fighting!
	return current_state == State.IDLE or current_state == State.WANDER

func start_interaction():
	current_state = State.INTERACT

func end_interaction():
	current_state = State.IDLE
	state_timer = 2.0 # Wait a couple of seconds before wandering off again

# A helper function to print their details to the output console
func print_npc_info():
	print("--- NEW NPC SPAWNED ---")
	print("Name: ", npc_name, " (Age: ", age, ")")
	print("Affinity: ", snapped(police_affinity, 0.01), " | Courage: ", snapped(courage, 0.01))
	if criminal_record.size() > 0:
		print("Record: ", ", ".join(criminal_record))
		if is_wanted:
			print(">>> CURRENTLY WANTED! <<<")
	else:
		print("Record: Clean")
	print("-----------------------")
