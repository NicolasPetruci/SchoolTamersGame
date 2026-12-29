extends Node
## Rola o ScrollContainer pai com o analógico direito (ou W/S): papéis de
## detalhe que o foco não alcança (Story 9.8). Entra por preload.

const SPEED := 220.0

var _rest := 0.0


static func attach(scroll: ScrollContainer) -> void:
	scroll.add_child((load("res://scenes/ui/stick_scroll.gd") as GDScript).new(), false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	var scroll := get_parent() as ScrollContainer
	if scroll == null or not scroll.is_visible_in_tree():
		return
	## Com um campo de texto em edição o W e o S são letras.
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var axis := Input.get_axis(&"camera_up", &"camera_down")
	if axis == 0.0:
		_rest = 0.0
		return
	_rest += axis * SPEED * delta
	var whole := int(_rest)
	_rest -= whole
	scroll.scroll_vertical += whole
