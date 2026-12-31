extends HangingMenu
## Asks a question. With a time limit, no answer means no.

signal answered(yes: bool)

var _seconds_left := 0.0
var _question := ""


func _ready() -> void:
	super()
	%Yes.pressed.connect(_answer.bind(true))
	%No.pressed.connect(_answer.bind(false))


func _process(delta: float) -> void:
	super(delta)
	if _seconds_left <= 0.0 or state != State.HANGING:
		return
	_seconds_left -= delta
	_show_question()
	if _seconds_left <= 0.0:
		_answer(false)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.HANGING and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_answer(false)


## The safe answer is the one chosen at first.
func ask(question: String, seconds: float = 0.0) -> bool:
	_question = question
	_seconds_left = seconds
	_show_question()
	_current = %No
	open(true)
	return await answered


func _show_question() -> void:
	%Message.text = _question if _seconds_left <= 0.0 else "%s %d" % [_question, ceili(_seconds_left)]


func _answer(yes: bool) -> void:
	if state != State.HANGING:
		return
	_seconds_left = 0.0
	close()
	answered.emit(yes)
