extends Node2D
## O acompanhante de uma missão de escolta (Story 6.4): anda atrás do aluno pelo
## mesmo rastro (assim não atravessa casa nem mar) e não colide com nada.
## Desenho provisório.

const NpcFigure := preload("res://scenes/common/npc_figure.gd")

## Distância (px) que ele guarda do aluno, velocidade (um pouco acima da dele) e
## passo do rastro.
const FOLLOW_DISTANCE := 34.0
const SPEED := 190.0
const TRAIL_STEP := 8.0
const FONT_SIZE := 13

var quest: QuestData
var _target: Node2D
var _trail: Array[Vector2] = []


## Chamar antes do add_child. Nasce em `start` e segue `target`.
func setup(data: QuestData, target: Node2D, start: Vector2) -> void:
	quest = data
	_target = target
	position = start
	z_index = int(start.y)


func _process(delta: float) -> void:
	if _target == null or not _target.is_physics_processing():
		return
	if _trail.is_empty() or _trail.back().distance_to(_target.position) >= TRAIL_STEP:
		_trail.append(_target.position)
	var left := SPEED * delta
	while left > 0.0 and not _trail.is_empty() and position.distance_to(_target.position) > FOLLOW_DISTANCE:
		var next := _trail[0]
		var step := minf(left, position.distance_to(next))
		position = position.move_toward(next, step)
		left -= step
		if position.is_equal_approx(next):
			_trail.pop_front()
	z_index = int(position.y)


func _draw() -> void:
	NpcFigure.draw_person(self, quest.companion_cloth, quest.companion_skin)
	NpcFigure.draw_ellipse(self, Vector2(0, -36), Vector2(8, 5), quest.companion_hair)
	var font := ThemeDB.fallback_font
	var text := tr(quest.companion_name_key)
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var plaque := Rect2(-size.x / 2.0 - 4.0, -58.0, size.x + 8.0, size.y + 2.0)
	draw_rect(plaque, Color("#f2ecdd"))
	draw_rect(plaque, Color("#141a2e"), false, 1.0)
	draw_string(font, Vector2(-size.x / 2.0, plaque.position.y + size.y - 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color("#141a2e"))
