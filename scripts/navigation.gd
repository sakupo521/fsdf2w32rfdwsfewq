extends VBoxContainer

@onready var mute = $mute
@onready var unmute = $unmute
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_mute_pressed() -> void:
	mute.hide()
	unmute.show()
	AudioServer.set_bus_mute(0, false)


func _on_unmute_pressed() -> void:
	unmute.hide()
	mute.show()
	AudioServer.set_bus_mute(0, true)
