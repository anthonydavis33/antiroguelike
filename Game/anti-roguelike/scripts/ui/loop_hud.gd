class_name LoopHud
extends CanvasLayer
## Step meter, loop messages and the end-of-day fade. All placeholder visuals.
##
## The step meter is hidden on the first loop and shown from the second
## (wiki: time-loop, Step meter). Steps still count on the first loop.

@export var turn_manager: TurnManager
## Tinted toward red when the catastrophe starts.
@export var world_tint: CanvasModulate

var _message_tween: Tween

@onready var step_meter: Label = $StepMeter
@onready var message: Label = $Message
@onready var fade: ColorRect = $Fade


func _ready() -> void:
	step_meter.visible = LoopState.step_meter_visible()
	fade.color = Color(0, 0, 0, 1)
	var t := create_tween()
	t.tween_property(fade, "color:a", 0.0, 1.0)
	# Only when waking up, not when walking in from another area.
	if LoopState.loop_number > 1 and DayState.arrival == &"":
		show_message("Loop %d. You wake up in bed. It's the same morning." % LoopState.loop_number, 3.5)
	if turn_manager:
		turn_manager.steps_changed.connect(_on_steps_changed)
		turn_manager.catastrophe_started.connect(_on_catastrophe)
		turn_manager.overrun.connect(_on_overrun)
		turn_manager.player_died.connect(_on_player_died)
		_on_steps_changed(turn_manager.step, turn_manager.steps_left())


func _on_steps_changed(step: int, steps_left: int) -> void:
	if turn_manager.catastrophe_happened:
		var to_go := turn_manager.step_budget + turn_manager.steps_to_overrun - step
		step_meter.text = "The demons are coming: %d" % maxi(0, to_go)
	else:
		step_meter.text = "Steps left: %d / %d" % [steps_left, turn_manager.step_budget]


func _on_catastrophe() -> void:
	show_message("[placeholder] The catastrophe! Something has broken.", 3.0)
	if world_tint:
		# Redden whatever tint the area already has (e.g. a dark cave).
		create_tween().tween_property(world_tint, "color", world_tint.color * Color(1.0, 0.55, 0.5), 1.5)


func _on_overrun() -> void:
	show_message("[placeholder] The demons overrun you.", 0.0)
	create_tween().tween_property(fade, "color:a", 1.0, turn_manager.restart_delay * 0.8)


func _on_player_died() -> void:
	show_message("You died.", 0.0)
	create_tween().tween_property(fade, "color:a", 1.0, turn_manager.restart_delay * 0.8)


## Show [param text] in the middle of the screen. 0 seconds = until replaced.
func show_message(text: String, seconds: float) -> void:
	message.text = text
	message.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	if seconds > 0.0:
		_message_tween = create_tween()
		_message_tween.tween_interval(seconds)
		_message_tween.tween_property(message, "modulate:a", 0.0, 0.6)
