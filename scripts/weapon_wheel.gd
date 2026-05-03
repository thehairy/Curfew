extends Control

@onready var slots = [
	$RightSlot,   # Index 0 (0 degrees)
	$BottomSlot,  # Index 1 (90 degrees)
	$LeftSlot,    # Index 2 (180 degrees)
	$TopSlot      # Index 3 (270 degrees)
]

var selected_item: int = -1

func _process(delta):
	if not visible:
		return
		
	var mouse_pos = get_global_mouse_position()
	var center = get_viewport_rect().size / 2.0
	var direction = mouse_pos - center
	
	# Dim all slots by default
	for slot in slots:
		slot.modulate = Color(1, 1, 1, 0.5) 

	# If the mouse is pushed out from the center deadzone...
	if direction.length() > 40: 
		var angle = direction.angle() # Gets the angle in radians
		
		# Magic math to convert a 360 circle into 4 neat slices (0, 1, 2, 3)
		var slice = int(wrapf((angle + PI/4.0) / (PI/2.0), 0.0, 4.0))
		
		selected_item = slice
		slots[slice].modulate = Color(1.0, 0.8, 0.0, 1.0) # Highlight the hovered slot Yellow!
	else:
		selected_item = -1
