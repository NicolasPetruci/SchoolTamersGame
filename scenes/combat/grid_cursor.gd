extends Node
## Cursor de célula do combate (Story 9.8, UX-DR16): é o "mouse" do teclado e do
## controle. Anda uma célula por aperto (acelerando ao segurar), confirma pelo
## mesmo caminho do clique (`_on_cell_pressed`), então as regras são as mesmas, e
## volta com o cancelar. Só existe para quem joga nesta máquina: em rede cada
## lado tem o seu. Entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const RepeatStepper := preload("res://common/repeat_stepper.gd")

## Cima na tela é um passo em -y da grade (cima e direita na vista isométrica);
## os outros seguem girando. Duas direções juntas andam reto na tela.
const DIRECTIONS := {
	&"move_up": Vector2i(0, -1),
	&"move_down": Vector2i(0, 1),
	&"move_left": Vector2i(-1, 0),
	&"move_right": Vector2i(1, 0),
}

var active := false
var cell := Vector2i(-1, -1)
## A cena de combate.
var _combat: Node
var _mark: Node2D
var _held := {}
var _stepper := RepeatStepper.new()


func _init(combat: Node) -> void:
	_combat = combat
	name = "GridCursor"


func mark() -> Node2D:
	return _mark


func enter() -> void:
	if active or not _combat.can_use_cursor():
		return
	active = true
	_held.clear()
	_stepper.reset()
	get_viewport().gui_release_focus()
	var unit: CombatUnit = _combat.current_unit
	cell = unit.grid_pos if unit != null else Vector2i.ZERO
	if not _combat.valid_cells.has(cell):
		cell = _combat.valid_cells.keys()[0]
	_build_mark()
	_combat.on_cursor_moved(cell)


## `refocus` devolve o foco ao menu de ações.
func leave(refocus: bool = true) -> void:
	if not active:
		return
	active = false
	_held.clear()
	if is_instance_valid(_mark):
		_mark.visible = false
	_combat.on_cursor_left(refocus)


## Um passo na grade, pulando os buracos da arena.
func step(direction: Vector2i) -> void:
	if not active or direction == Vector2i.ZERO:
		return
	var next := cell + direction
	var size: Vector2i = _combat.grid_size
	while next.x >= 0 and next.y >= 0 and next.x < size.x and next.y < size.y:
		if _combat.valid_cells.has(next):
			cell = next
			_place_mark()
			_combat.on_cursor_moved(cell)
			return
		next += direction


func confirm() -> void:
	if active:
		_combat.confirm_cursor(cell)


func back() -> void:
	if active:
		_combat.cancel_cursor()


## Antes do resto da interface: com o cursor ligado as direções e o confirmar
## são dele.
func _input(event: InputEvent) -> void:
	if _combat.cursor_blocked():
		return
	if event.is_action_pressed(&"combat_cursor"):
		if active:
			leave()
		else:
			enter()
		get_viewport().set_input_as_handled()
		return
	if not active:
		return
	if event is InputEventMouseButton and event.pressed:
		leave(false)
		return
	var used := false
	var changed := false
	for action: StringName in DIRECTIONS:
		if not event.is_action(action):
			continue
		used = true
		var pressed := event.is_action_pressed(action)
		if pressed != _held.has(action):
			changed = true
			if pressed:
				_held[action] = true
			else:
				_held.erase(action)
	if changed:
		step(_stepper.update(_direction(), 0.0))
	if not used:
		if event.is_action(&"ui_accept"):
			used = true
			if event.is_action_pressed(&"ui_accept") and not event.is_echo():
				confirm()
		elif event.is_action(&"ui_cancel"):
			used = true
			if event.is_action_pressed(&"ui_cancel"):
				back()
	if used:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not active:
		return
	if _combat.cursor_blocked():
		leave(false)
		return
	step(_stepper.update(_direction(), delta))


func _direction() -> Vector2i:
	var out := Vector2i.ZERO
	for action: StringName in _held:
		out += DIRECTIONS[action]
	return out


## Contorno duplo e uma seta em cima: se vê sobre qualquer chão e não se
## confunde com o foco de um inimigo.
func _build_mark() -> void:
	if not is_instance_valid(_mark):
		_mark = Node2D.new()
		_mark.name = "CursorMark"
		_mark.z_index = 4
		var points: PackedVector2Array = _combat.cell_outline(1.0)
		for entry: Array in [[4.0, T.NIGHT_900], [2.0, T.STAR_GOLD]]:
			var line := Line2D.new()
			line.points = points
			line.width = entry[0]
			line.default_color = entry[1]
			_mark.add_child(line)
		var arrow := Polygon2D.new()
		arrow.polygon = PackedVector2Array([Vector2(-5, -38), Vector2(5, -38), Vector2(0, -30)])
		arrow.color = T.STAR_GOLD
		_mark.add_child(arrow)
		_combat.grid_container.add_child(_mark)
	_mark.visible = true
	_place_mark()


func _place_mark() -> void:
	if is_instance_valid(_mark):
		_mark.position = _combat.cell_center(cell)
