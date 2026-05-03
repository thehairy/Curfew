extends DirectionalLight3D

@export var day_length_seconds: float = 60
@export var is_sun: bool = true
@export var world_environment: WorldEnvironment

var rotation_speed: float
var max_energy: float
var max_ambient_energy: float = 1.0
var was_day: bool = true 

func _ready() -> void:
	rotation_speed = TAU / day_length_seconds
	max_energy = light_energy
	
	# If this is the Sun, remember your daytime ambient light setting!
	if is_sun and world_environment and world_environment.environment:
		max_ambient_energy = world_environment.environment.ambient_light_energy

func _process(delta: float) -> void:
	rotate_x(rotation_speed * delta)
	
	var height = global_transform.basis.z.y
	light_energy = max_energy * clamp(height * 5.0, 0.0, 1.0)
	
	if is_sun:
		var is_day = height > 0.0
		
		# --- THE NUCLEAR AMBIENT FADE ---
		if world_environment and world_environment.environment:
			var fade_factor = clamp(height * 4.0, 0.0, 1.0)
			
			# Fade energy to true zero
			world_environment.environment.ambient_light_energy = lerp(0.05, max_ambient_energy, fade_factor)
			# Tell Godot to completely ignore the sky for ambient lighting at night!
			world_environment.environment.ambient_light_sky_contribution = lerp(0.025, 1.0, fade_factor)

		# --- STREETLIGHT TOGGLES ---
		if is_day and not was_day:
			get_tree().call_group("streetlights", "turn_off")
			was_day = true
		elif not is_day and was_day:
			get_tree().call_group("streetlights", "turn_on")
			was_day = false
