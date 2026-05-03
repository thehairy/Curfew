extends Node3D

@onready var spot_light: SpotLight3D = $SpotLight3D
@onready var streetlight: MeshInstance3D = $streetlight2/streetlight

var is_on: bool = false
var lamp_material: StandardMaterial3D
var color_on = Color(1.353, 1.112, 0.537) * 3
var color_off = Color(1.353, 1.112, 0.537)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	add_to_group("streetlights")
	spot_light.hide()
	
	lamp_material = streetlight.get_surface_override_material(1).duplicate()
	streetlight.set_surface_override_material(1, lamp_material)
	
	lamp_material.albedo_color = color_off

func turn_on():
	if not is_on:
		is_on = true
		
		spot_light.show()
		lamp_material.albedo_color = color_on
		await get_tree().create_timer(0.5).timeout
		spot_light.hide()
		lamp_material.albedo_color = color_off
		await get_tree().create_timer(1).timeout
		spot_light.show()
		lamp_material.albedo_color = color_on

func turn_off():
	if is_on:
		is_on = false
		spot_light.hide()
		lamp_material.albedo_color = color_off

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
