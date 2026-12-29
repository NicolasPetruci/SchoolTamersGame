extends "res://scenes/school/school_place.gd"
## Morador, barraca ou ponte da vila (Story 5.1): parado, com o nome na placa.
## Abre como os lugares da escola (clique de perto ou `interact`, respeitando o
## `can_open`); quem decide o que falar é a região. A barraca e a ponte são
## objetos em pixel art; as pessoas têm sprite (Story 9.4) e o boneco por código
## só sem o PNG.

const NpcFigure := preload("res://scenes/common/npc_figure.gd")
const QuestMark := preload("res://scenes/common/quest_mark.gd")
const PersonSprite := preload("res://scenes/common/person_sprite.gd")

## Chave do nome de cada um.
const NAME_KEYS := {
	&"fisher": "REGION.NPC.FISHER",
	&"resident": "REGION.NPC.RESIDENT",
	&"boy": "REGION.NPC.BOY",
	&"stall": "REGION.NPC.STALL",
	&"bridge": "REGION.NPC.BRIDGE",
}
## Roupa e pele das pessoas.
const CLOTHES := {
	&"fisher": Color("#d6a23a"),
	&"resident": Color("#a8476b"),
	&"boy": Color("#e06a3c"),
}
const SKINS := {
	&"fisher": Color("#c98e62"),
	&"resident": Color("#e2b48c"),
	&"boy": Color("#b97a52"),
}
const WOOD := Color("#7a5433")
## A barraca e a ponte não são gente: o desenho vem do PNG.
const OBJECT_ART := {&"stall": &"vila_barraca", &"bridge": &"vila_barreira"}

## Marca de missão (Story 6.4): Quests.Interaction, atualizada pelos sinais.
var _mark := 0
## Quadro da respiração mostrado agora.
var _frame := 0
var _time := 0.0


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


func art_name() -> StringName:
	return OBJECT_ART.get(place_id, &"")


## Só redesenha quando o quadro muda.
func _process(delta: float) -> void:
	_time += delta
	var texture := null if OBJECT_ART.has(place_id) else ArtLibrary.npc(place_id)
	if texture == null:
		return
	var frame := ArtLibrary.frame_at(texture, _time, ArtLibrary.IDLE)
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _draw() -> void:
	if OBJECT_ART.has(place_id):
		ArtLibrary.draw_prop(self, ArtLibrary.prop(art_name()), FOOT)
	elif ArtLibrary.npc(place_id) != null:
		PersonSprite.draw(self, ArtLibrary.npc(place_id), _frame)
	else:
		_draw_person()


func _plaque_top() -> float:
	if OBJECT_ART.has(place_id):
		return -86.0 if place_id == &"stall" else -52.0
	if ArtLibrary.npc(place_id) != null:
		return PersonSprite.PLAQUE_TOP
	return -58.0 if place_id != &"boy" else -50.0


func _draw_overlay(canvas: CanvasItem) -> void:
	var top := _plaque_top()
	_draw_plaque(canvas, top)
	QuestMark.draw(canvas, Vector2(0, top - 17.0), _mark)


func _draw_person() -> void:
	var cloth: Color = CLOTHES.get(place_id, COLOR_INK)
	var skin: Color = SKINS.get(place_id, COLOR_PLAQUE)
	## O menino é menor que os adultos.
	var tall := 0.78 if place_id == &"boy" else 1.0
	NpcFigure.draw_person(self, cloth, skin, tall)
	match place_id:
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


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	NpcFigure.draw_ellipse(self, center, radii, color)
