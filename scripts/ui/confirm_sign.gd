extends HangingMenu
## Asks a question.

signal answered(yes: bool)


func _ready() -> void:
	super()
	%Yes.pressed.connect(_answer.bind(true))
	%No.pressed.connect(_answer.bind(false))


func _unhandled_input(event: InputEvent) -> void:
	if state == State.HANGING and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_answer(false)


## The safe answer is the one chosen at first.
func ask(question: String) -> bool:
	%Message.text = question
	_current = %No
	open(true)
	return await answered


func _answer(yes: bool) -> void:
	if state != State.HANGING:
		return
	close()
	answered.emit(yes)
