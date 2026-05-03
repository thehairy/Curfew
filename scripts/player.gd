extends CharacterBody3D

const WALK_SPEED = 2.0
const SPRINT_SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.003

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

# UPDATED NODE PATHS
@onready var camera_pivot = $CameraPivot
@onready var camera = $CameraPivot/Camera3D
@onready var raycast = $CameraPivot/Camera3D/RayCast3D
@onready var tooltip = $HUD/InteractTooltip
@onready var id_card = $HUD/IDCardPanel
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var adventurer: Node3D = $Adventurer
@onready var crosshair: ColorRect = $HUD/CenterContainer/Crosshair
@onready var weapon_wheel: Control = $HUD/WeaponWheel
@onready var flashlight: SpotLight3D = $Adventurer/CharacterArmature/Skeleton3D/HandAttachment/Flashlight
@onready var anim_state = animation_tree.get("parameters/playback")

# MENU VARIABLES
@onready var main_menu = $Menus/MainMenu
@onready var pause_menu = $Menus/PauseMenu
@onready var menu_camera = $MenuCamera

var is_transitioning: bool = false
var in_main_menu: bool = true
var menu_cam_pos: Vector3
var menu_cam_rot: Vector3
var adventurer_start_rot: float
var target_npc = null

# 0: Taser, 1: Flashlight, 2: Baton, 3: Handcuffs, -1: Unarmed
var equipped_item: int = -1 

func _ready():
	# Connect menu events
	$Menus/MainMenu/PlayButton.pressed.connect(_on_play_pressed)
	$Menus/MainMenu/QuitButton.pressed.connect(_on_quit_pressed)
	$Menus/PauseMenu/ResumeButton.pressed.connect(_on_resume_pressed)
	$Menus/PauseMenu/QuitButton.pressed.connect(_on_quit_pressed)
	
	# Save the initial local positions so the camera knows where to return to
	menu_cam_pos = menu_camera.position
	menu_cam_rot = menu_camera.rotation
	adventurer_start_rot = adventurer.rotation.y
	
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	
	raycast.add_exception(self)
	camera_pivot.add_excluded_object(self)

func _input(event): 
	if in_main_menu:
		return
	
	if Input.is_action_just_pressed("ui_cancel") and not is_transitioning:
		if get_tree().paused:
			_on_resume_pressed()
		else:
			_pause_game()

	# 3. Only rotate the camera IF the mouse is currently captured!
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		camera_pivot.rotation.x -= event.relative.y * MOUSE_SENSITIVITY
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-80), deg_to_rad(80))
			
	if event.is_action_pressed("interact"):
		if id_card.visible:
			id_card.close_card()
			if target_npc != null and target_npc.has_method("end_interaction"):
				target_npc.end_interaction()
		elif target_npc != null:
			if target_npc.has_method("start_interaction"):
				target_npc.start_interaction()
			id_card.open_card(target_npc)
	
		# OPEN THE WHEEL
	if event.is_action_pressed("weapon_wheel"):
		weapon_wheel.show()
		Engine.time_scale = 0.1 # Matrix slow-motion!
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		
	# CLOSE THE WHEEL
	if event.is_action_released("weapon_wheel"):
		weapon_wheel.hide()
		Engine.time_scale = 1.0 # Back to normal speed
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		
		if weapon_wheel.selected_item != -1:
			equipped_item = weapon_wheel.selected_item
			print("Equipped item index: ", equipped_item)
	
	# USE EQUIPPED ITEM
	if event.is_action_pressed("use_item") and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		match equipped_item:
			1: # FLASHLIGHT
				flashlight.visible = !flashlight.visible
				if flashlight.visible:
					anim_state.travel("Armed")
				else:
					anim_state.travel("Unarmed")
			0: # TASER
				print("Pew pew! (Taser not built yet)")
			2: # BATON
				print("Whack! (Baton not built yet)")
			3: # HANDCUFFS
				print("Click! (Handcuffs not built yet)")

func _process(_delta):
	if id_card.visible:
		tooltip.hide()
		return
	
	# Check what the player is looking at
	if raycast.is_colliding():
		var collider = raycast.get_collider()
		# Check if the object we hit has the "npc_name" variable (meaning it's an NPC)
		if "npc_name" in collider and collider.has_method("can_interact") and collider.can_interact(): 
			target_npc = collider
			if not id_card.visible:
				tooltip.show()
		else:
			target_npc = null
			tooltip.hide()
	else:
		target_npc = null
		tooltip.hide()

func _physics_process(delta):
	if get_tree().paused or in_main_menu:
		return
	
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	
	# Get movement direction relative to where the CAMERA is looking
	var direction = (camera_pivot.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y))
	direction = direction.normalized()
	
	var active_speed = WALK_SPEED
	if Input.is_action_pressed("sprint"):
		active_speed = SPRINT_SPEED

	# If the ID card is open, stop the player from walking around
	if id_card.visible:
		velocity.x = move_toward(velocity.x, 0, WALK_SPEED)
		velocity.z = move_toward(velocity.z, 0, WALK_SPEED)
		
		animation_tree.set("parameters/Unarmed/blend_position", 0.0)
		animation_tree.set("parameters/Armed/blend_position", 0.0)
	else:
		if direction:
			velocity.x = direction.x * active_speed
			velocity.z = direction.z * active_speed
			
			var target_angle = atan2(direction.x, direction.z)
			adventurer.global_rotation.y = lerp_angle(adventurer.global_rotation.y, target_angle, delta * 15.0)
		else:
			velocity.x = move_toward(velocity.x, 0, active_speed)
			velocity.z = move_toward(velocity.z, 0, active_speed)
		
		var current_speed = Vector2(velocity.x, velocity.z).length() / SPRINT_SPEED
		animation_tree.set("parameters/Unarmed/blend_position", current_speed)
		animation_tree.set("parameters/Armed/blend_position", current_speed)

	move_and_slide()

# --- MENU FUNCTIONS ---
func _on_play_pressed():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	main_menu.hide()
	
	# Create a smooth animation (Tween) to fly the camera
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Animate the MenuCamera to exactly match the PlayerCamera's position and rotation over 1.5 seconds
	tween.tween_property(menu_camera, "global_position", camera.global_position, 1.5)
	tween.tween_property(menu_camera, "global_rotation", camera.global_rotation, 1.5)
	
	# When the animation finishes, run the finish_transition function
	tween.chain().tween_callback(_finish_transition)

func _finish_transition():
	# Swap the active camera to the normal gameplay one
	camera.make_current()
	in_main_menu = false
	crosshair.visible = true
	get_tree().paused = false

func _pause_game():
	is_transitioning = true
	get_tree().paused = true # Freeze the game world immediately
	crosshair.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Snap the menu camera to exactly where the player camera is, and make it active
	menu_camera.global_position = camera.global_position
	menu_camera.global_rotation = camera.global_rotation
	menu_camera.make_current()
	
	# Create a faster tween (0.8 seconds)
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Fly the menu camera to the front of the player
	tween.tween_property(menu_camera, "position", menu_cam_pos, 0.8)
	tween.tween_property(menu_camera, "rotation", menu_cam_rot, 0.8)
	
	# Spin the character model to face the camera
	tween.tween_property(adventurer, "rotation:y", adventurer_start_rot, 0.8)
	
	# Once the camera arrives, show the pause menu UI
	tween.chain().tween_callback(func():
		pause_menu.show()
		is_transitioning = false
	)

func _on_resume_pressed():
	if is_transitioning: 
		return
		
	is_transitioning = true
	pause_menu.hide() # Hide UI immediately
	
	var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Fly the menu camera BACK to the current position of the gameplay camera
	tween.tween_property(menu_camera, "global_position", camera.global_position, 0.8)
	tween.tween_property(menu_camera, "global_rotation", camera.global_rotation, 0.8)
	
	# Once the camera gets behind the player, swap back to normal gameplay
	tween.chain().tween_callback(func():
		camera.make_current()
		get_tree().paused = false # Unfreeze the game!
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		crosshair.visible = true
		is_transitioning = false
	)

func _on_quit_pressed():
	get_tree().quit()
