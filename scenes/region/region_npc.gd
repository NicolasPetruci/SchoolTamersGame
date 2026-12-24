extends "res://scenes/school/school_place.gd"
## Morador, barraca ou ponte da vila (Story 5.1): parado, com o nome na placa.
## Abre como os lugares da escola (clique de perto ou `interact`, respeitando o
## `can_open`); quem decide o que falar é a região. Desenho provisório.

const NpcFigure := preload("res://scenes/common/npc_figure.gd")
const QuestMark := preload("res://scenes/common/quest_mark.gd")

## Chave do nome de cada um.
const NAME_KEYS := {
	&"xama": "REGION.NPC.XAMA",
	&"fisher": "REGION.NPC.FISHER",
	&"resident": "REGION.NPC.RESIDENT",
	&"boy": "REGION.NPC.BOY",
	&"stall": "REGION.NPC.STALL",
	&"bridge": "REGION.NPC.BRIDGE",
}
## Roupa e pele das pessoas.
const CLOTHES := {
	&"xama": Color("#1f8f8a"),
	&"fisher": Color("#d6a23a"),
	&"resident": Color("#a8476b"),
	&"boy": Color("#e06a3c"),
}
const SKINS := {
	&"xama": Color("#7fb8c4"),
	&"fisher": Color("#c98e62"),
	&"resident": Color("#e2b48c"),
	&"boy": Color("#b97a52"),
}
const WOOD := Color("#7a5433")

## Marca de missão (Story 6.4): Quests.Interaction, atualizada pelos sinais.
var _mark := 0


func _ready() -> void:
	super._ready()
	refresh_mark()


func _enter_tree() -> void:
	if not GameEvents.quest_state_changed.is_connected(_on_game_events_quest_state_changed):
		GameEvents.quest_state_changed.connect(_on_game_events_quest_state_changed)
		GameEvents.quest_progressed.connect(_on_game_events_quest_progressed)
		GameEvents.inventory_changed.connect(refresh_mark)
		GameEvents.day_advanced.connect(_on_game_events_quest_progressed)


func _exit_tree() -> void:
	if GameEvents.quest_state_changed.is_connected(_on_game_events_quest_state_changed):
		GameEvents.quest_state_changed.disconnect(_on_game_events_quest_state_changed)
		GameEvents.quest_progressed.disconnect(_on_game_events_quest_progressed)
		GameEvents.inventory_changed.disconnect(refresh_mark)
		GameEvents.day_advanced.disconnect(_on_game_events_quest_progressed)


func quest_mark() -> int:
	return _mark


func refresh_mark() -> void:
	var value := Quests.mark_for(place_id)
	if value != _mark:
		_mark = value
		queue_redraw()


func _on_game_events_quest_state_changed(_quest_id: StringName, _state: int) -> void:
	refresh_mark()


func _on_game_events_quest_progressed(_what: Variant) -> void:
	refresh_mark()


func _name_key() -> String:
	return NAME_KEYS.get(place_id, "")


func _draw() -> void:
	var top := -58.0 if place_id != &"boy" else -50.0
	match place_id:
		&"stall":
			_draw_stall()
			top = -70.0
		&"bridge":
			_draw_barrier()
			top = -52.0
		_:
			_draw_person()
	_draw_plaque(top)
	QuestMark.draw(self, Vector2(0, top - 17.0), _mark)


func _draw_person() -> void:
	var cloth: Color = CLOTHES.get(place_id, DEFAULT_COLOR)
	var skin: Color = SKINS.get(place_id, COLOR_PLAQUE)
	## O menino é menor que os adultos.
	var tall := 0.78 if place_id == &"boy" else 1.0
	NpcFigure.draw_person(self, cloth, skin, tall)
	match place_id:
		&"xama":
			## Cajado com uma concha e a crista de tritão.
			draw_line(Vector2(13, 4), Vector2(13, -36), WOOD, 3.0)
			draw_circle(Vector2(13, -38), 5.0, Color("#f2d6c8"))
			draw_colored_polygon(PackedVector2Array([Vector2(-4, -36), Vector2(0, -46), Vector2(4, -36)]), Color("#2f6f9e"))
		&"fisher":
			draw_rect(Rect2(-11, -37, 22, 3), Color("#e8d28a"))
			draw_rect(Rect2(-6, -43, 12, 7), Color("#e8d28a"))
			draw_line(Vector2(-10, -12), Vector2(-22, -42), WOOD, 2.0)
			draw_line(Vector2(-22, -42), Vector2(-24, -16), COLOR_PLAQUE, 1.0)
		&"resident":
			_ellipse(Vector2(0, -35), Vector2(8, 5), Color("#4a2e22"))
			draw_circle(Vector2(8, -34), 3.0, Color("#4a2e22"))
			draw_rect(Rect2(7, -14, 9, 8), Color("#a57a45"))
		&"boy":
			_ellipse(Vector2(0, -28), Vector2(6, 3), Color("#2b1a12"))
			draw_circle(Vector2(11, -4), 4.0, Color("#d8484f"))


func _draw_stall() -> void:
	_ellipse(Vector2(0, 4), Vector2(30, 10), Color(0, 0, 0, 0.3))
	draw_line(Vector2(-26, 2), Vector2(-26, -48), WOOD, 3.0)
	draw_line(Vector2(26, 2), Vector2(26, -48), WOOD, 3.0)
	## Balcão aberto, com a mercadoria em cima: peixe, conchas e um ovo.
	draw_rect(Rect2(-24, -16, 48, 18), Color("#9a7045"))
	draw_rect(Rect2(-27, -20, 54, 5), WOOD)
	_ellipse(Vector2(-15, -23), Vector2(8, 3), Color("#8fb6c9"))
	draw_circle(Vector2(-1, -23), 3.0, Color("#f2d6c8"))
	draw_circle(Vector2(5, -23), 3.0, Color("#e89a8a"))
	_ellipse(Vector2(16, -25), Vector2(4, 5), COLOR_PLAQUE)
	for i in 6:
		var stripe := Color("#c2483a") if i % 2 == 0 else COLOR_PLAQUE
		draw_rect(Rect2(-30 + i * 10, -54, 10, 10), stripe)
		draw_circle(Vector2(-25 + i * 10, -44), 5.0, stripe)


func _draw_barrier() -> void:
	_ellipse(Vector2(0, 4), Vector2(28, 8), Color(0, 0, 0, 0.3))
	draw_line(Vector2(-22, 4), Vector2(-22, -22), WOOD, 4.0)
	draw_line(Vector2(22, 4), Vector2(22, -22), WOOD, 4.0)
	for y: float in [-22.0, -10.0]:
		for i in 8:
			var stripe := Color("#f2c14e") if i % 2 == 0 else COLOR_INK
			draw_rect(Rect2(-28 + i * 7, y, 7, 7), stripe)


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	NpcFigure.draw_ellipse(self, center, radii, color)
