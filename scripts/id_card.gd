extends Panel

@onready var name_label: Label = $NameLabel
@onready var age_label: Label = $AgeLabel
@onready var instruction_label: Label = $"../InstructionLabel"
@onready var db_progress: ProgressBar = $"../DBProgress"
@onready var record_label: Label = $"../RecordLabel"

var current_npc = null

func open_card(npc):
	current_npc = npc
	name_label.text = npc.npc_name
	age_label.text = str(npc.age)
	
	db_progress.value = 0
	record_label.hide()
	instruction_label.show()
	show()

func close_card():
	hide()
	record_label.text = ""
	record_label.hide()
	db_progress.value = 0
	db_progress.hide()
	instruction_label.hide()
	current_npc = null

func _process(delta):
	if not visible or current_npc == null:
		return
		
	# Handle holding 'O'
	if Input.is_action_pressed("request_data") and db_progress.value < 100:
		db_progress.show()
		db_progress.value += delta * 50 # Takes 2 seconds to fill
		
		if db_progress.value >= 100:
			show_database_results()
	# Slowly drain if they let go early
	elif not Input.is_action_pressed("request_data") and db_progress.value < 100:
		db_progress.value = max(0, db_progress.value - delta * 100)
		if db_progress.value == 0:
			db_progress.hide()

func show_database_results():
	instruction_label.hide()
	db_progress.hide()
	record_label.show()
	
	var record_text = "--- DATABASE MATCH ---\n"
	if current_npc.is_wanted:
		record_text += "STATUS: WANTED!\n"
	else:
		record_text += "STATUS: CLEAR\n"
		
	if current_npc.criminal_record.size() > 0:
		record_text += "\nPrior Infractions:\n"
		for crime in current_npc.criminal_record:
			record_text += "- " + crime + "\n"
	else:
		record_text += "\nNo prior infractions."
		
	record_label.text = record_text
