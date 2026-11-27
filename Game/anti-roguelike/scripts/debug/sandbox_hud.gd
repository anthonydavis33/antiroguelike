extends CanvasLayer
## Shows the current gear in the sandbox.

@export var gear: CharacterGear

@onready var status: Label = $Status


func _ready() -> void:
	if gear:
		gear.gear_changed.connect(_show)
		_show(gear.describe())


func _show(description: String) -> void:
	status.text = "Seth: " + description
