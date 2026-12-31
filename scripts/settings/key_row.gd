@tool
class_name KeyRow
extends PanelContainer
## The keys of one action, for each player or for both at once.

@export var title := "":
	set(value):
		title = value
		if is_node_ready():
			%Title.text = title
@export var first_action: StringName
## Leave it empty when both players share the key.
@export var second_action: StringName


func _ready() -> void:
	%Title.text = title
	%SecondPlace.visible = second_action != &""
	if Engine.is_editor_hint():
		return
	%First.action = first_action
	%Second.action = second_action
	for key: KeyButton in [%First, %Second]:
		key.focus_entered.connect(set.bind(&"theme_type_variation", &"SettingRowFocus"))
		key.focus_exited.connect(set.bind(&"theme_type_variation", &""))
