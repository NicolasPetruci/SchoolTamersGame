extends "res://scenes/school/school_place.gd"
## O boneco de um NPC no mapa (Story 6.1), no hub ou na região: parado, com o
## nome na placa. Abre como os lugares (clique de perto ou `interact`, respeitando
## o `can_open`); quem o cria decide o que fazer. Desenho e nome vêm do NpcData.
## Enquanto a conversa ainda vale pontos, um balãozinho fica acima da placa
## (Story 6.2): ele se atualiza pelos sinais, nunca por quadro. Com os pontos
## travados e missão de grau (Story 6.3), no lugar dele vai um losango com "!".

const NpcFigure := preload("res://scenes/common/npc_figure.gd")
const QuestMark := preload("res://scenes/common/quest_mark.gd")
const PersonSprite := preload("res://scenes/common/person_sprite.gd")

## O balão fica acima da placa (topo em -62), com a ponta quase a tocando.
const BUBBLE := Rect2(-13, -87, 26, 18)
const COLOR_MARK := T.STAR_GOLD

var npc: NpcData
var _bubble := false
var _mission_mark := false
## Marca de missão de NPC (Story 6.4): Quests.Interaction. Ao lado do balão ou
## do losango, sem tirar nenhum.
var _quest_mark := 0


## Quadro da respiração mostrado agora.
var _frame := 0
var _time := 0.0


## Chamar antes do add_child.
func setup(data: NpcData) -> void:
	npc = data
	place_id = data.id


func _ready() -> void:
	super._ready()
	refresh_bubble()


func _enter_tree() -> void:
	if not GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.connect(_on_game_events_period_changed)
		GameEvents.friendship_points_changed.connect(_on_game_events_friendship_points_changed)
		GameEvents.quest_state_changed.connect(_on_game_events_quest_state_changed)
		GameEvents.quest_progressed.connect(_on_game_events_quest_progressed)
		GameEvents.inventory_changed.connect(refresh_bubble)
		GameEvents.beat_triggered.connect(_on_game_events_beat_triggered)


func _exit_tree() -> void:
	if GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.disconnect(_on_game_events_period_changed)
		GameEvents.friendship_points_changed.disconnect(_on_game_events_friendship_points_changed)
		GameEvents.quest_state_changed.disconnect(_on_game_events_quest_state_changed)
		GameEvents.quest_progressed.disconnect(_on_game_events_quest_progressed)
		GameEvents.inventory_changed.disconnect(refresh_bubble)
		GameEvents.beat_triggered.disconnect(_on_game_events_beat_triggered)


func has_bubble() -> bool:
	return _bubble


func has_mission_mark() -> bool:
	return _mission_mark


func quest_mark() -> int:
	return _quest_mark


## Também chamado por quem cria o boneco antes de o jogador (ou o save
## carregado) estar registrado.
func refresh_bubble() -> void:
	var value := npc != null and Friendship.can_earn(npc.id)
	var mark := npc != null and Friendship.mission_of(npc) != null
	var quest: int = Quests.mark_for(npc.id) if npc != null else 0
	if value != _bubble or mark != _mission_mark or quest != _quest_mark:
		_bubble = value
		_mission_mark = mark
		_quest_mark = quest
		queue_redraw()


## O dia só vira junto com um período.
func _on_game_events_period_changed(_day: int, _period: int) -> void:
	refresh_bubble()


## Um beat pode abrir a amizade com o hub aberto (Story 6.7).
func _on_game_events_beat_triggered(_beat_id: StringName) -> void:
	refresh_bubble()


## Qualquer NPC: o limite do período é de todos juntos.
func _on_game_events_friendship_points_changed(_npc_id: StringName, _points: int) -> void:
	refresh_bubble()


func _on_game_events_quest_state_changed(_quest_id: StringName, _state: int) -> void:
	refresh_bubble()


func _on_game_events_quest_progressed(_quest_id: StringName) -> void:
	refresh_bubble()


func _name_key() -> String:
	return npc.name_key


## Só redesenha quando o quadro muda.
func _process(delta: float) -> void:
	_time += delta
	var texture := ArtLibrary.npc(npc.id) if npc != null else null
	if texture == null:
		return
	var frame := ArtLibrary.frame_at(texture, _time, ArtLibrary.IDLE)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _draw() -> void:
	var texture := ArtLibrary.npc(npc.id)
	if texture == null:
		NpcFigure.draw_npc(self, npc)
	else:
		PersonSprite.draw(self, texture, _frame)


func _plaque_top() -> float:
	return -62.0 if ArtLibrary.npc(npc.id) == null else PersonSprite.PLAQUE_TOP


func _draw_overlay(canvas: CanvasItem) -> void:
	var top := _plaque_top()
	_draw_plaque(canvas, top)
	## O balão e as marcas descem junto com a placa.
	canvas.draw_set_transform(Vector2(0, top + 62.0))
	if _bubble:
		_draw_bubble(canvas)
	if _mission_mark:
		_draw_mission_mark(canvas)
	var beside := 28.0 if _bubble or _mission_mark else 0.0
	QuestMark.draw(canvas, Vector2(beside, BUBBLE.get_center().y - 2.0), _quest_mark)


## Balão de fala com três pontos: a forma diz o que é, sem depender de cor.
func _draw_bubble(canvas: CanvasItem) -> void:
	var tail := PackedVector2Array([Vector2(-5, BUBBLE.end.y - 2), Vector2(0, BUBBLE.end.y + 6), Vector2(5, BUBBLE.end.y - 2)])
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PLAQUE
	style.border_color = COLOR_INK
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	canvas.draw_style_box(style, BUBBLE)
	canvas.draw_colored_polygon(tail, COLOR_PLAQUE)
	canvas.draw_polyline(tail, COLOR_INK, 2.0)
	for i in range(-1, 2):
		canvas.draw_circle(BUBBLE.get_center() + Vector2(6 * i, 0), 2.0, COLOR_INK)


## Losango dourado com "!": outra forma, não só outra cor, que o balão.
func _draw_mission_mark(canvas: CanvasItem) -> void:
	var center := BUBBLE.get_center() + Vector2(0, -3)
	var diamond := PackedVector2Array([center + Vector2(0, -15), center + Vector2(12, 0), center + Vector2(0, 15), center + Vector2(-12, 0)])
	canvas.draw_colored_polygon(diamond, COLOR_MARK)
	diamond.append(diamond[0])
	canvas.draw_polyline(diamond, COLOR_INK, 2.0)
	canvas.draw_rect(Rect2(center + Vector2(-2, -9), Vector2(4, 11)), COLOR_INK)
	canvas.draw_rect(Rect2(center + Vector2(-2, 5), Vector2(4, 4)), COLOR_INK)
