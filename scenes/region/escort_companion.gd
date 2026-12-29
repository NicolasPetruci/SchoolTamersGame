extends Node2D
## O acompanhante de uma missão de escolta (Story 6.4): anda atrás do aluno pelo
## mesmo rastro (assim não atravessa casa nem mar) e não colide com nada.
## Em pixel art (Story 9.4), andando de frente ou de costas; a placa usa a fonte
## do tema.

const NpcFigure := preload("res://scenes/common/npc_figure.gd")
const WorldLabel := preload("res://scenes/common/world_label.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const PersonSprite := preload("res://scenes/common/person_sprite.gd")
const LitReceiver := preload("res://common/lit_receiver.gd")
const MapOverlay := preload("res://scenes/common/map_overlay.gd")

## Distância (px) que ele guarda do aluno, velocidade (um pouco acima da dele) e
## passo do rastro.
const FOLLOW_DISTANCE := 34.0
const SPEED := 190.0
const TRAIL_STEP := 8.0

var quest: QuestData
var _target: Node2D
var _trail: Array[Vector2] = []
## Para onde andou por último e se está andando: escolhem a linha e a folha.
var _facing := Vector2.DOWN
var _moving := false
var _time := 0.0


## Chamar antes do add_child. Nasce em `start` e segue `target`.
func setup(data: QuestData, target: Node2D, start: Vector2) -> void:
	quest = data
	_target = target
	position = start
	z_index = int(start.y)


func _ready() -> void:
	## Escurece de noite como as outras pessoas; a placa fica fora da luz.
	material = LitReceiver.shared_material()
	MapOverlay.attach(self, _draw_overlay)


func _process(delta: float) -> void:
	if _target == null or not _target.is_physics_processing():
		return
	if _trail.is_empty() or _trail.back().distance_to(_target.position) >= TRAIL_STEP:
		_trail.append(_target.position)
	var left := SPEED * delta
	var before := position
	while left > 0.0 and not _trail.is_empty() and position.distance_to(_target.position) > FOLLOW_DISTANCE:
		var next := _trail[0]
		var step := minf(left, position.distance_to(next))
		position = position.move_toward(next, step)
		left -= step
		if position.is_equal_approx(next):
			_trail.pop_front()
	_moving = not position.is_equal_approx(before)
	if _moving:
		_facing = position - before
	_time += delta
	z_index = int(position.y)
	queue_redraw()


func _draw() -> void:
	## Em movimento ele fica entre pixels: o desenho é encaixado.
	draw_set_transform(ArtLibrary.snap_offset(global_position))
	var state := ArtLibrary.WALK if _moving else ArtLibrary.IDLE
	var texture := ArtLibrary.npc(quest.id, state)
	if texture == null:
		NpcFigure.draw_person(self, quest.companion_cloth, quest.companion_skin)
		NpcFigure.draw_ellipse(self, Vector2(0, -36), Vector2(8, 5), quest.companion_hair)
	else:
		var row := ArtLibrary.ROW_BACK if _facing.y < 0.0 else ArtLibrary.ROW_FRONT
		PersonSprite.draw(self, texture, ArtLibrary.frame_at(texture, _time, state), row, _facing.x < 0.0)


func _draw_overlay(canvas: CanvasItem) -> void:
	canvas.draw_set_transform(ArtLibrary.snap_offset(global_position))
	var top := -58.0 if ArtLibrary.npc(quest.id) == null else PersonSprite.PLAQUE_TOP
	WorldLabel.draw(canvas, tr(quest.companion_name_key), top)
